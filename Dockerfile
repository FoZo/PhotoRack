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
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/photorack ./cmd/photorack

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
LABEL org.opencontainers.image.title="PhotoRack" \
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
# Place dataset shipped with the image; $PHOTORACK_STATE_DIR/geonames (from `geodata update`) wins if present.
COPY --from=geodata /geonames /usr/share/photorack/geonames

ENV PHOTORACK_LISTEN=:8080 \
    PHOTORACK_DATA_DIR=/photos \
    PHOTORACK_STATE_DIR=/state \
    PHOTORACK_WEB_DIR=/app/web \
    PHOTORACK_GEODATA_BUNDLED_DIR=/usr/share/photorack/geonames \
    HOME=/tmp

USER 1000:1000
VOLUME ["/photos", "/state"]
EXPOSE 8080

# The binary checks itself (no curl in the image): GET /api/v1/meta/info on the listen port.
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD ["photorack", "healthcheck"]

ENTRYPOINT ["/usr/bin/tini", "--", "photorack"]
CMD ["serve"]
