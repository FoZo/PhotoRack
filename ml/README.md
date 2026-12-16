# PhotoRack ML service

Small stateless Python service used by the PhotoRack server for the optional faces feature.
It never stores images, never talks to the internet while it serves, and is meant to be reachable
only from the PhotoRack server (internal Docker network, no published ports).

- Detection: OpenCV `FaceDetectorYN` with YuNet (`face_detection_yunet_2023mar.onnx`).
- Recognition (`PHOTORACK_ML_MODEL`, default `arcface`): ArcFace, InsightFace `w600k_r50.onnx` run through
  OpenCV DNN on a 112x112 crop aligned on the five landmarks, 512-d embeddings; or OpenCV
  `FaceRecognizerSF` with SFace (`face_recognition_sface_2021dec.onnx`), 128-d. ArcFace tells similar
  faces (siblings) apart much better. Embeddings are L2-normalized (cosine similarity = dot product).
  The ArcFace file is read from `PHOTORACK_ML_CACHE_DIR` (default `/cache`); when it is missing or its
  checksum is wrong the service logs a warning and uses SFace.
- `python app.py fetch` downloads InsightFace's `buffalo_l.zip` (v0.7 release), checks the pack's
  sha256, extracts `w600k_r50.onnx`, checks it and puts it into the cache directory, then exits (always
  with 0; an existing valid file is kept). The compose file runs this as the `ml-models` service, the
  only container of the ML part with internet access.
- HTTP: aiohttp. Dependencies are pinned in `requirements.txt` (Python 3.12).

## API

`GET /healthz` -> `{"status":"ok","model":"arcface"}` (no auth; `model` is `arcface` or `sface`).

`POST /v1/faces` with the raw image bytes (JPEG or WebP) as body and the header
`X-PhotoRack-ML-Token: <PHOTORACK_ML_TOKEN>` (constant-time comparison).

```json
{"faces":[{"box":[0.41,0.22,0.10,0.14],"score":0.97,
           "landmarks":[0.43,0.25, 0.47,0.25, 0.45,0.29, 0.43,0.32, 0.47,0.32],
           "embedding":[512 floats]}],
 "model":"arcface"}
```

Embeddings have 512 values with `arcface` and 128 with `sface`, and only embeddings of the same
model can be compared. `box` is `[x, y, width, height]`, `landmarks` are right eye, left eye, nose tip, right mouth
corner, left mouth corner as `x,y` pairs, all normalized to 0..1 of the submitted image.
Faces are sorted by score. Errors are `{"error":"..."}` with status 400 (empty body), 401 (bad
token), 413 (body larger than 20 MB or image dimensions too large), 415 (not JPEG/WebP), 422
(undecodable), 503 (queue full, retry later).

## Configuration (environment)

| Var | Default | Meaning |
|---|---|---|
| `PHOTORACK_ML_TOKEN` | required | shared secret, at least 16 characters; the service refuses to start without it |
| `PHOTORACK_ML_TOKEN_FILE` | - | file holding the secret, used when `PHOTORACK_ML_TOKEN` is empty |
| `PHOTORACK_ML_HOST` / `PHOTORACK_ML_PORT` | `0.0.0.0` / `8090` | listen address |
| `PHOTORACK_ML_MODEL_DIR` | `/models` | directory with the two ONNX files |
| `PHOTORACK_ML_MAX_BYTES` | `20971520` | max request body |
| `PHOTORACK_ML_MAX_DIM` / `PHOTORACK_ML_MAX_PIXELS` | `8192` / `64000000` | max width/height and pixel count, checked from the header before decoding |
| `PHOTORACK_ML_DETECT_EDGE` | `1600` | larger images are downscaled to this long edge before detection |
| `PHOTORACK_ML_WORKERS` | `2` | concurrent inference threads (each has its own model instances) |
| `PHOTORACK_ML_QUEUE` | `16` | requests in flight before answering 503 |
| `PHOTORACK_ML_SCORE_THRESHOLD` | `0.8` | minimum detection score |
| `PHOTORACK_ML_MIN_FACE_PX` | `24` | faces smaller than this (in the analysed image) are ignored |

Compatibility (one release): the pre-rename `PF_ML_*` environment variable names and the `X-PF-ML-Token`
request header are still accepted; the `PHOTORACK_ML_*` names and `X-PhotoRack-ML-Token` win when both
are present, and a warning lists any `PF_*` variables found.

## Run in development

```sh
uv venv --python 3.12 /tmp/mlvenv && uv pip install --python /tmp/mlvenv/bin/python -r requirements.txt
mkdir -p /tmp/mlmodels && cd /tmp/mlmodels
C=48b10fa505aeb51fbd127fc60a5c660040e823b7
curl -fLO https://media.githubusercontent.com/media/opencv/opencv_zoo/$C/models/face_detection_yunet/face_detection_yunet_2023mar.onnx
curl -fLO https://media.githubusercontent.com/media/opencv/opencv_zoo/$C/models/face_recognition_sface/face_recognition_sface_2021dec.onnx
cd - && PHOTORACK_ML_CACHE_DIR=/tmp/mlmodels /tmp/mlvenv/bin/python app.py fetch   # ArcFace, optional
PHOTORACK_ML_TOKEN=dev-token-0123456789 PHOTORACK_ML_MODEL_DIR=/tmp/mlmodels PHOTORACK_ML_CACHE_DIR=/tmp/mlmodels PHOTORACK_ML_HOST=127.0.0.1 /tmp/mlvenv/bin/python app.py
```

Then start the server with `PHOTORACK_ML_URL=http://127.0.0.1:8090 PHOTORACK_ML_TOKEN=dev-token-0123456789`.

Docker: `docker build -t photorack-ml ml/`; the image bakes YuNet and SFace in, runs as uid 10001 and
works with `read_only: true`. `/cache` (owned by uid 10001) is where `fetch` puts ArcFace; mount a
volume there, writable for `fetch` and read-only for the service. With two workers ArcFace needs about
750 MB of memory.

## Models and licenses

Both models come from the OpenCV Zoo (https://github.com/opencv/opencv_zoo), pinned to commit
`48b10fa505aeb51fbd127fc60a5c660040e823b7` and verified by sha256 during the image build
(the build fails on a mismatch).

| Model | File | sha256 | License |
|---|---|---|---|
| YuNet (face detection) | `face_detection_yunet_2023mar.onnx` | `8f2383e4dd3cfbb4553ea8718107fc0423210dc964f9f4280604804ed2552fa4` | MIT (Copyright (c) 2020 Shiqi Yu) |
| SFace (face recognition) | `face_recognition_sface_2021dec.onnx` | `0ba9fbfa01b5270c96627c4ef784da859931e02f04419c829e83484087c34e79` | Apache License 2.0 (Zhong et al., "SFace: Sigmoid-Constrained Hypersphere Loss for Robust Face Recognition") |

ArcFace is not in the image. `fetch` downloads it at install time:

| Model | Source | sha256 | License |
|---|---|---|---|
| ArcFace R50, WebFace600K (face recognition) | `w600k_r50.onnx` from `https://github.com/deepinsight/insightface/releases/download/v0.7/buffalo_l.zip` (pack sha256 `80ffe37d8a5940d59a7384c201a2a38d4741f2f3c51eef46ebb28218a7b0ca2f`) | `4c06341c33c2ca1f86781dab0e829f88ad5b64be9fba56e56bc9ebdefc619e43` | InsightFace's pretrained models are available for non-commercial research purposes only |

Python dependencies: OpenCV (Apache-2.0), NumPy (BSD-3-Clause), aiohttp (Apache-2.0) and their
dependencies (see `requirements.txt`).
