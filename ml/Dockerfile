# syntax=docker/dockerfile:1

# ---- Stage 1: fetch and verify the ONNX models (OpenCV Zoo, pinned commit) ----------
FROM debian:bookworm-slim AS models
ARG ZOO_COMMIT=48b10fa505aeb51fbd127fc60a5c660040e823b7
ARG YUNET_SHA256=8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4
ARG SFACE_SHA256=0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates curl \
 && rm -rf /var/lib/apt/lists/*
WORKDIR /models
# The .onnx files are Git LFS objects, served from media.githubusercontent.com.
RUN set -eux; \
    base="https://media.githubusercontent.com/media/opencv/opencv_zoo/${ZOO_COMMIT}/models"; \
    curl -fsSL --retry 3 -o face_detection_yunet_2023mar.onnx "${base}/face_detection_yunet/face_detection_yunet_2023mar.onnx"; \
    curl -fsSL --retry 3 -o face_recognition_sface_2021dec.onnx "${base}/face_recognition_sface/face_recognition_sface_2021dec.onnx"; \
    echo "${YUNET_SHA256}  face_detection_yunet_2023mar.onnx" >  SHA256SUMS; \
    echo "${SFACE_SHA256}  face_recognition_sface_2021dec.onnx" >> SHA256SUMS; \
    sha256sum -c SHA256SUMS; \
    chmod 0444 *.onnx

# ---- Stage 2: python dependencies ----------------------------------------------------
FROM python:3.12-slim-bookworm AS deps
ENV PIP_NO_CACHE_DIR=1 PIP_DISABLE_PIP_VERSION_CHECK=1
COPY requirements.txt /tmp/requirements.txt
RUN python -m venv /opt/venv && /opt/venv/bin/pip install --require-virtualenv -r /tmp/requirements.txt

# ---- Stage 3: runtime ---------------------------------------------------------------
FROM python:3.12-slim-bookworm
LABEL org.opencontainers.image.title="PhotoRack ML" \
      org.opencontainers.image.description="Face detection and embeddings for PhotoRack"
# libglib2.0-0 and libgomp1 are the only shared libraries the headless OpenCV wheel needs.
# `apt-get upgrade` brings the base image's own packages (libc, OpenSSL, ...) to the newest Debian
# security fixes, so that a rebuild picks them up even before the python image itself is refreshed.
RUN apt-get update && apt-get upgrade -y \
 && apt-get install -y --no-install-recommends libglib2.0-0 libgomp1 \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --uid 10001 --user-group --no-create-home --shell /usr/sbin/nologin pfml \
 && mkdir /cache && chown 10001:10001 /cache
COPY --from=deps /opt/venv /opt/venv
COPY --from=models /models /models
COPY app.py /app/app.py
ENV PATH=/opt/venv/bin:$PATH \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    OMP_NUM_THREADS=2 \
    PHOTORACK_ML_MODEL_DIR=/models \
    PHOTORACK_ML_CACHE_DIR=/cache \
    PHOTORACK_ML_PORT=8090
USER 10001:10001
# The ArcFace weights (non-commercial licence, so not baked in) are downloaded into /cache by
# `app.py fetch`; a new named volume mounted there takes this directory's owner.
EXPOSE 8090
# The container needs no writable filesystem (run it with read_only: true).
HEALTHCHECK --interval=30s --timeout=5s --start-period=15s --retries=3 \
  CMD ["python", "-c", "import os,sys,urllib.request as u; sys.exit(0 if u.urlopen('http://127.0.0.1:%s/healthz' % os.environ.get('PHOTORACK_ML_PORT','8090'), timeout=3).status == 200 else 1)"]
ENTRYPOINT ["python", "-u", "/app/app.py"]
