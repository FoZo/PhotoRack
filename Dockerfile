# syntax=docker/dockerfile:1

# ---- Stage 1: build the web UI -------------------------------------------------
FROM node:22.12-alpine3.21 AS web
WORKDIR /web
COPY web/package.json web/package-lock.json ./
RUN npm ci
COPY web/ ./
RUN npm run build

# ---- Stage 2: build the server (pure Go, no CGO) --------------------------------
FROM golang:1.26.0-bookworm AS server
WORKDIR /src
COPY server/go.mod server/go.sum ./
RUN go mod download
COPY server/ ./
# The version comes from the VERSION file at the repository root (single source of truth). The
# VERSION build arg overrides it (CI passes the tag); COMMIT and BUILD_DATE are optional. Without
# the VERSION file and the arg the binary reports "dev".
COPY VERSION /VERSION
ARG VERSION=""
ARG COMMIT=""
ARG BUILD_DATE=""
RUN V="${VERSION:-$(tr -d '[:space:]' < /VERSION)}"; \
    CGO_ENABLED=0 go build -trimpath -ldflags="-s -w \
      -X photorack/internal/config.Version=${V:-dev} \
      -X photorack/internal/config.Commit=${COMMIT} \
      -X photorack/internal/config.BuildDate=${BUILD_DATE}" \
      -o /out/photorack ./cmd/photorack

# ---- Stage 2b: the Android APK of the same version (optional) -----------------------
# Put the release APK and its version file in the build context before building:
#   app-dist/photorack.apk  and  app-dist/photorack.apk.json  ({"version":"1.3.0","versionCode":6})
# (deploy/build-apk.sh writes exactly that). The VERSION file is listed only so that the COPY has
# at least one match when app-dist/ is absent: the image then simply ships no APK.
FROM debian:13.3-slim AS apk
COPY VERSION app-dist/photorack.apk* /in/
RUN mkdir -p /out && for f in /in/photorack.apk*; do [ -e "$f" ] && cp "$f" /out/ || true; done

# ---- Stage 3: GeoNames place dataset (offline reverse geocoding) -------------------
# Downloaded at build time with the server's own `geodata update` command: https only, size
# limits, zip CRC verification and atomic replace. The files change upstream all the time, so
# there is deliberately no hash pin. Rebuild with --no-cache (or run `photorack geodata
# update` in the running container) to refresh. Data: GeoNames, CC BY 4.0.
FROM debian:13.3-slim AS geodata
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
 && rm -rf /var/lib/apt/lists/*
COPY --from=server /out/photorack /usr/local/bin/photorack
RUN photorack geodata update --dir /geonames && chmod -R a+rX /geonames

# ---- Stage 4: runtime ------------------------------------------------------------
FROM debian:13.3-slim
ARG VERSION=""
ARG COMMIT=""
LABEL org.opencontainers.image.title="PhotoRack" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${COMMIT}" \
      org.opencontainers.image.source="https://github.com/FoZo/PhotoRack" \
      org.opencontainers.image.licenses="AGPL-3.0-only" \
      org.opencontainers.image.description="Self-hosted photo and video library"
# ffmpeg: video thumbnails, transcoding, edits. imagemagick + libheif plugins: image
# thumbnails/edits incl. HEIC (libde265) and AVIF (aomdec). libimage-exiftool-perl: metadata. tini: PID 1.
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      ca-certificates tini ffmpeg imagemagick \
      libheif-plugin-libde265 libheif-plugin-aomdec \
      libimage-exiftool-perl \
 && rm -rf /var/lib/apt/lists/*

# Restrictive ImageMagick policy (resource limits + coder allowlist). Debian trixie ships
# ImageMagick 7, which reads /etc/ImageMagick-7/policy.xml (verified with `magick -list policy`).
COPY deploy/imagemagick-policy.xml /etc/ImageMagick-7/policy.xml

RUN useradd --uid 1000 --user-group --create-home --shell /usr/sbin/nologin photorack \
 && mkdir -p /photos /state /app/web \
 && chown -R 1000:1000 /photos /state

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

ENTRYPOINT ["/usr/bin/tini", "--", "photorack"]
CMD ["serve"]
