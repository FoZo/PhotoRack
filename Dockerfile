# syntax=docker/dockerfile:1

# The web UI, the server binary and the place dataset are the same for every CPU, so those stages
# run on the build machine's own platform ($BUILDPLATFORM) and Go cross-compiles for the target.
# Only the runtime stage is built per target platform. Running npm and the Go compiler under
# QEMU emulation for arm64 was slow and could hang for hours.

# ---- Stage 1: build the web UI -------------------------------------------------
FROM --platform=$BUILDPLATFORM node:22.12-alpine3.21 AS web
WORKDIR /web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY web/ ./
RUN npm run build

# ---- Stage 2: build the server (pure Go, no CGO) --------------------------------
FROM --platform=$BUILDPLATFORM golang:1.27.5-bookworm AS gosrc
WORKDIR /src
COPY server/go.mod server/go.sum ./
RUN go mod download
COPY server/ ./

# A binary for the build machine itself, only to download the place dataset below.
FROM gosrc AS geotool
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/photorack ./cmd/photorack

FROM gosrc AS server
ARG TARGETOS
ARG TARGETARCH
# The version comes from the VERSION file at the repository root (single source of truth). The
# VERSION build arg overrides it (CI passes the tag); COMMIT and BUILD_DATE are optional. Without
# the VERSION file and the arg the binary reports "dev".
COPY VERSION /VERSION
ARG VERSION=""
ARG COMMIT=""
ARG BUILD_DATE=""
RUN V="${VERSION:-$(tr -d '[:space:]' < /VERSION)}"; \
    CGO_ENABLED=0 GOOS=${TARGETOS} GOARCH=${TARGETARCH} go build -trimpath -ldflags="-s -w \
      -X photorack/internal/config.Version=${V:-dev} \
      -X photorack/internal/config.Commit=${COMMIT} \
      -X photorack/internal/config.BuildDate=${BUILD_DATE}" \
      -o /out/photorack ./cmd/photorack

# ---- Stage 2b: the Android APK of the same version (optional) -----------------------
# Put the release APK and its version file in the build context before building:
#   app-dist/photorack.apk  and  app-dist/photorack.apk.json  ({"version":"1.3.0","versionCode":6})
# (deploy/build-apk.sh writes exactly that). Without app-dist/ the image simply ships no APK: the
# build context is mounted instead of COPYed, because COPY fails on a missing directory.
FROM --platform=$BUILDPLATFORM debian:13.8-slim AS apk
RUN --mount=type=bind,target=/ctx \
    mkdir -p /out \
 && for f in /ctx/app-dist/photorack.apk /ctx/app-dist/photorack.apk.json; do \
      if [ -e "$f" ]; then cp "$f" /out/; fi; \
    done

# ---- Stage 3: GeoNames place dataset (offline reverse geocoding) -------------------
# Downloaded at build time with the server's own `geodata update` command: https only, size
# limits, zip CRC verification and atomic replace. The files change upstream all the time, so
# there is deliberately no hash pin. Rebuild with --no-cache (or run `photorack geodata
# update` in the running container) to refresh. Data: GeoNames, CC BY 4.0.
FROM --platform=$BUILDPLATFORM debian:13.8-slim AS geodata
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY --from=geotool /out/photorack /usr/local/bin/photorack
RUN photorack geodata update --dir /geonames && chmod -R a+rX /geonames

# ---- Stage 4: runtime ------------------------------------------------------------
# Alpine: about 300 MB against 680 MB on Debian slim, whose ffmpeg pulls in Mesa and LLVM, and its
# ImageMagick can also write HEIC/AVIF and read/write JPEG XL.
FROM alpine:3.25
ARG VERSION=""
ARG COMMIT=""
# GPU drivers for hardware video encoding (PHOTORACK_HWACCEL=vaapi): "intel" (default, ~40 MB),
# "intel amd" (AMD needs Mesa with LLVM, ~220 MB more) or "none". Intel's driver exists for amd64 only.
ARG GPU_DRIVERS="intel"
LABEL org.opencontainers.image.title="PhotoRack" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${COMMIT}" \
      org.opencontainers.image.source="https://github.com/FoZo/PhotoRack" \
      org.opencontainers.image.licenses="AGPL-3.0-only" \
      org.opencontainers.image.description="Self-hosted photo and video library"
# ffmpeg: video thumbnails, transcoding, edits. imagemagick + coder modules: image thumbnails/edits
# incl. HEIC/AVIF (libheif with libde265/aom) and JPEG XL. exiftool: metadata. restic: backups.
# tini: PID 1.
# `apk upgrade` brings the base image's own packages (busybox, OpenSSL, ...) to the newest fixed
# versions, so that a rebuild picks up security fixes even before alpine:3.25 itself is refreshed.
RUN set -eux; \
    apk upgrade --no-cache; \
    gpu=""; \
    for d in $GPU_DRIVERS; do \
      case "$d" in \
        intel) [ "$(uname -m)" = x86_64 ] && gpu="$gpu libva intel-media-driver" || true ;; \
        amd) gpu="$gpu libva mesa-va-gallium" ;; \
        none) ;; \
        *) echo "unknown GPU driver: $d" >&2; exit 1 ;; \
      esac; \
    done; \
    apk add --no-cache ca-certificates tini ffmpeg \
      imagemagick imagemagick-jpeg imagemagick-heic imagemagick-webp imagemagick-tiff imagemagick-jxl \
      libheif aom-libs exiftool libraw-tools restic $gpu

# Restrictive ImageMagick policy (resource limits + coder allowlist). Alpine ships ImageMagick 7,
# which reads /etc/ImageMagick-7/policy.xml (verified with `magick -list policy`).
COPY deploy/imagemagick-policy.xml /etc/ImageMagick-7/policy.xml

RUN adduser -D -u 1000 -s /sbin/nologin photorack \
 && mkdir -p /photos /state /backup /app/web \
 && chown -R 1000:1000 /photos /state /backup

COPY --from=server /out/photorack /usr/local/bin/photorack
COPY --from=web /web/dist /app/web
# APK of this release, served through /meta/app and /download/photorack.apk. It lives outside the
# state volume on purpose: a named volume would keep an old copy forever. The server serves the
# higher versionCode of this directory and $PHOTORACK_APP_DIR.
COPY --from=apk /out/ /usr/share/photorack/app/
# Place dataset shipped with the image; $PHOTORACK_STATE_DIR/geonames (from `geodata update`) wins if present.
COPY --from=geodata /geonames /usr/share/photorack/geonames

ENV PHOTORACK_LISTEN=:8080 \
    PHOTORACK_DATA_DIR=/photos \
    PHOTORACK_STATE_DIR=/state \
    PHOTORACK_WEB_DIR=/app/web \
    PHOTORACK_GEODATA_BUNDLED_DIR=/usr/share/photorack/geonames \
    PHOTORACK_BUNDLED_APP_DIR=/usr/share/photorack/app \
    HOME=/tmp

USER 1000:1000
VOLUME ["/photos", "/state"]
EXPOSE 8080

# The binary checks itself (no curl in the image): GET /api/v1/meta/info on the listen port.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD ["photorack", "healthcheck"]

ENTRYPOINT ["/sbin/tini", "--", "photorack"]
CMD ["serve"]
