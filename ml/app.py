"""PhotoRack ML service: face detection and face embeddings.

One stateless endpoint, POST /v1/faces, takes raw JPEG or WebP bytes and returns the
detected faces with normalized boxes, landmarks, L2-normalized embeddings and the name of
the recognition model ("arcface": 512 values, or "sface": 128 values; embeddings of
different models cannot be compared).
Detection uses OpenCV FaceDetectorYN (YuNet). Recognition uses ArcFace (InsightFace
w600k_r50, through OpenCV DNN) when its file is in the cache directory, otherwise SFace,
which is built into the image. The ArcFace weights are licensed for non-commercial use
only, so they are not part of the image: `app.py fetch` downloads and verifies them (the
`ml-models` service of the compose file does that), because this service itself has no
network access.

Security notes: the shared token is compared in constant time and the service refuses to
start without one; the request body is size limited while streaming and image dimensions
are checked from the file header BEFORE the image is decoded (decompression bomb guard).
"""
import asyncio
import hashlib
import hmac
import logging
import os
import shutil
import struct
import sys
import threading
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor

import cv2
import numpy as np
from aiohttp import web

log = logging.getLogger("photorack-ml")

MIN_TOKEN_LEN = 16

# Pre-rename compatibility (accepted for one release): PF_ML_* environment variables and the
# X-PF-ML-Token request header.
LEGACY_ENV_PREFIX = "PF_"
LEGACY_TOKEN_HEADER = "X-PF-ML-Token"
TOKEN_HEADER = "X-PhotoRack-ML-Token"


def getenv(name, default=""):
    """Read a PHOTORACK_* variable, falling back to its legacy PF_* name."""
    v = os.environ.get(name, "").strip()
    if v:
        return v
    if name.startswith("PHOTORACK_"):
        v = os.environ.get(LEGACY_ENV_PREFIX + name[len("PHOTORACK_"):], "").strip()
        if v:
            return v
    return default


def legacy_env_names():
    return sorted(k for k in os.environ if k.startswith(LEGACY_ENV_PREFIX))

YUNET_FILE = "face_detection_yunet_2023mar.onnx"
SFACE_FILE = "face_recognition_sface_2021dec.onnx"

# ArcFace: w600k_r50.onnx of InsightFace's buffalo_l pack (release v0.7), pinned by checksum.
ARCFACE_FILE = "w600k_r50.onnx"
ARCFACE_SHA256 = "4c06341c33c2ca1f86781dab0e829f88ad5b64be9fba56e56bc9ebdefc619e43"
BUFFALO_URL = "https://github.com/deepinsight/insightface/releases/download/v0.7/buffalo_l.zip"
BUFFALO_SHA256 = "80ffe37d8a5940d59a7384c201a2a38d4741f2f3c51eef46ebb28218a7b0ca2f"
# Where the five landmarks go in the 112x112 crop ArcFace was trained on (eyes, nose tip,
# mouth corners; left and right as seen in the image, the order YuNet uses).
ARCFACE_TEMPLATE = np.array([[38.2946, 51.6963], [73.5318, 51.5014], [56.0252, 71.7366],
                             [41.5493, 92.3655], [70.7299, 92.2041]], dtype=np.float32)


def env_int(name, default, lo, hi):
    raw = getenv(name)
    if not raw:
        return default
    try:
        v = int(raw)
    except ValueError:
        sys.exit(f"{name} must be an integer")
    if v < lo or v > hi:
        sys.exit(f"{name} must be between {lo} and {hi}")
    return v


def env_float(name, default, lo, hi):
    raw = getenv(name)
    if not raw:
        return default
    try:
        v = float(raw)
    except ValueError:
        sys.exit(f"{name} must be a number")
    if v < lo or v > hi:
        sys.exit(f"{name} must be between {lo} and {hi}")
    return v


def read_token_file(path):
    if not path:
        return ""
    try:
        with open(path, encoding="utf-8") as f:
            return f.read().strip()
    except OSError as e:
        sys.exit(f"PHOTORACK_ML_TOKEN_FILE: {e}")


class Settings:
    def __init__(self):
        self.token = getenv("PHOTORACK_ML_TOKEN") or read_token_file(getenv("PHOTORACK_ML_TOKEN_FILE"))
        if len(self.token) < MIN_TOKEN_LEN:
            sys.exit(f"PHOTORACK_ML_TOKEN or PHOTORACK_ML_TOKEN_FILE is required and must be at least {MIN_TOKEN_LEN} characters")
        self.host = getenv("PHOTORACK_ML_HOST", "0.0.0.0")
        self.port = env_int("PHOTORACK_ML_PORT", 8090, 1, 65535)
        self.model_dir = getenv("PHOTORACK_ML_MODEL_DIR", "/models")
        self.cache_dir = getenv("PHOTORACK_ML_CACHE_DIR", "/cache")
        self.model = getenv("PHOTORACK_ML_MODEL", "arcface").lower()
        if self.model not in ("arcface", "sface"):
            sys.exit("PHOTORACK_ML_MODEL must be arcface or sface")
        self.max_bytes = env_int("PHOTORACK_ML_MAX_BYTES", 20 * 1024 * 1024, 1024, 256 * 1024 * 1024)
        self.max_dim = env_int("PHOTORACK_ML_MAX_DIM", 8192, 64, 32768)
        self.max_pixels = env_int("PHOTORACK_ML_MAX_PIXELS", 64_000_000, 4096, 1_000_000_000)
        # Images with a longer edge than this are downscaled before detection.
        self.detect_edge = env_int("PHOTORACK_ML_DETECT_EDGE", 1600, 320, 4096)
        self.workers = env_int("PHOTORACK_ML_WORKERS", 2, 1, 16)
        self.queue_limit = env_int("PHOTORACK_ML_QUEUE", 16, 1, 1024)
        self.score_threshold = env_float("PHOTORACK_ML_SCORE_THRESHOLD", 0.8, 0.1, 0.99)
        self.min_face_px = env_int("PHOTORACK_ML_MIN_FACE_PX", 24, 8, 512)
        self.max_faces = env_int("PHOTORACK_ML_MAX_FACES", 50, 1, 500)


class ImageError(Exception):
    def __init__(self, status, message):
        super().__init__(message)
        self.status = status
        self.message = message


def sniff_dimensions(data):
    """Return (kind, width, height) from the file header without decoding pixels."""
    if data[:3] == b"\xff\xd8\xff":
        return ("jpeg",) + jpeg_size(data)
    if data[:4] == b"RIFF" and data[8:12] == b"WEBP":
        return ("webp",) + webp_size(data)
    raise ImageError(415, "only JPEG and WebP images are accepted")


def jpeg_size(data):
    i = 2
    n = len(data)
    while i + 4 <= n:
        if data[i] != 0xFF:
            i += 1
            continue
        marker = data[i + 1]
        if marker == 0xFF:
            i += 1
            continue
        i += 2
        if marker in (0xD8, 0x01) or 0xD0 <= marker <= 0xD7:
            continue
        if i + 2 > n:
            break
        seglen = struct.unpack(">H", data[i:i + 2])[0]
        # SOF0..SOF15 except DHT (C4), JPG (C8) and DAC (CC)
        if 0xC0 <= marker <= 0xCF and marker not in (0xC4, 0xC8, 0xCC):
            if i + 7 > n:
                break
            h, w = struct.unpack(">HH", data[i + 3:i + 7])
            return w, h
        if marker == 0xDA:
            break
        i += seglen
    raise ImageError(422, "cannot read JPEG header")


def webp_size(data):
    if len(data) < 30:
        raise ImageError(422, "cannot read WebP header")
    fourcc = data[12:16]
    if fourcc == b"VP8 ":
        w, h = struct.unpack("<HH", data[26:30])
        return w & 0x3FFF, h & 0x3FFF
    if fourcc == b"VP8L":
        if data[20] != 0x2F:
            raise ImageError(422, "cannot read WebP header")
        b = struct.unpack("<I", data[21:25])[0]
        return (b & 0x3FFF) + 1, ((b >> 14) & 0x3FFF) + 1
    if fourcc == b"VP8X":
        w = 1 + int.from_bytes(data[24:27], "little")
        h = 1 + int.from_bytes(data[27:30], "little")
        return w, h
    raise ImageError(422, "cannot read WebP header")


class Engine:
    """Per-thread detector and recognizer (OpenCV DNN objects are not thread safe)."""

    def __init__(self, cfg):
        self.cfg = cfg
        self.local = threading.local()
        for f in (YUNET_FILE, SFACE_FILE):
            p = os.path.join(cfg.model_dir, f)
            if not os.path.isfile(p):
                sys.exit(f"model file missing: {p}")
        self.model = "sface"
        self.arcface = os.path.join(cfg.cache_dir, ARCFACE_FILE)
        if cfg.model == "arcface":
            if verified(self.arcface, ARCFACE_SHA256):
                self.model = "arcface"
            else:
                log.warning("ArcFace model not found in %s (run the ml-models service of the compose file); "
                            "using SFace, which tells similar faces apart less well", cfg.cache_dir)
        log.info("face recognition model: %s", self.model)
        # Fail fast: build one instance now so a broken model aborts startup. The worker threads
        # build their own, so this one is dropped again (ArcFace takes ~200 MB per copy).
        self._models()
        self.local = threading.local()

    def _models(self):
        m = getattr(self.local, "m", None)
        if m is None:
            det = cv2.FaceDetectorYN.create(
                os.path.join(self.cfg.model_dir, YUNET_FILE), "", (320, 320),
                self.cfg.score_threshold, 0.3, 200)
            if self.model == "arcface":
                rec = cv2.dnn.readNetFromONNX(self.arcface)
            else:
                rec = cv2.FaceRecognizerSF.create(os.path.join(self.cfg.model_dir, SFACE_FILE), "")
            m = (det, rec)
            self.local.m = m
        return m

    def embed(self, rec, img, row):
        if self.model == "sface":
            return rec.feature(rec.alignCrop(img, row))
        lm = np.asarray(row[4:14], dtype=np.float32).reshape(5, 2)
        m, _ = cv2.estimateAffinePartial2D(lm, ARCFACE_TEMPLATE, method=cv2.LMEDS)
        if m is None:
            return None
        crop = cv2.warpAffine(img, m, (112, 112), borderValue=0)
        rec.setInput(cv2.dnn.blobFromImage(crop, 1 / 127.5, (112, 112), (127.5, 127.5, 127.5), swapRB=True))
        return rec.forward()

    def process(self, data):
        cfg = self.cfg
        kind, w, h = sniff_dimensions(data)
        if w < 1 or h < 1 or w > cfg.max_dim or h > cfg.max_dim or w * h > cfg.max_pixels:
            raise ImageError(413, "image dimensions too large")
        buf = np.frombuffer(data, dtype=np.uint8)
        img = cv2.imdecode(buf, cv2.IMREAD_COLOR)
        if img is None or img.size == 0:
            raise ImageError(422, "cannot decode image")
        ih, iw = img.shape[:2]
        scale = 1.0
        edge = max(ih, iw)
        if edge > cfg.detect_edge:
            scale = cfg.detect_edge / edge
            img = cv2.resize(img, (max(1, round(iw * scale)), max(1, round(ih * scale))), interpolation=cv2.INTER_AREA)
            ih, iw = img.shape[:2]
        det, rec = self._models()
        det.setInputSize((iw, ih))
        _, rows = det.detect(img)
        out = []
        if rows is None:
            return out
        rows = sorted(rows, key=lambda r: -float(r[14]))[:cfg.max_faces]
        for r in rows:
            x, y, bw, bh = (float(v) for v in r[0:4])
            # Clamp the box to the image.
            x0, y0 = max(0.0, x), max(0.0, y)
            x1, y1 = min(float(iw), x + bw), min(float(ih), y + bh)
            if x1 - x0 < cfg.min_face_px or y1 - y0 < cfg.min_face_px:
                continue
            feat = self.embed(rec, img, r)
            if feat is None:
                continue
            feat = feat.reshape(-1).astype(np.float64)
            norm = np.linalg.norm(feat)
            if not np.isfinite(norm) or norm == 0:
                continue
            feat = feat / norm
            lm = [round(float(r[4 + k]) / (iw if k % 2 == 0 else ih), 5) for k in range(10)]
            out.append({
                "box": [round(x0 / iw, 5), round(y0 / ih, 5), round((x1 - x0) / iw, 5), round((y1 - y0) / ih, 5)],
                "score": round(float(r[14]), 4),
                "landmarks": lm,
                "embedding": [round(float(v), 6) for v in feat],
            })
        return out


def json_error(status, message):
    return web.json_response({"error": message}, status=status)


@web.middleware
async def security_headers(request, handler):
    try:
        resp = await handler(request)
    except web.HTTPException as e:
        resp = json_error(e.status, e.reason or "error")
    resp.headers["X-Content-Type-Options"] = "nosniff"
    resp.headers["Cache-Control"] = "no-store"
    return resp


async def healthz(request):
    return web.json_response({"status": "ok", "model": request.app["engine"].model})


async def faces(request):
    app = request.app
    cfg = app["cfg"]
    supplied = (request.headers.get(TOKEN_HEADER) or request.headers.get(LEGACY_TOKEN_HEADER) or "").encode("utf-8", "replace")
    # Constant-time comparison; digest-compare avoids leaking the token length.
    if not hmac.compare_digest(supplied, cfg.token.encode()):
        return json_error(401, "unauthorized")
    cl = request.content_length
    if cl is not None and cl > cfg.max_bytes:
        return json_error(413, "request too large")
    if cl == 0:
        return json_error(400, "empty body")
    busy = app["busy"]  # a dict: the app's own keys must not change once it runs
    if busy["pending"] >= cfg.queue_limit:
        resp = json_error(503, "busy")
        resp.headers["Retry-After"] = "5"
        return resp
    busy["pending"] += 1
    try:
        chunks, total = [], 0
        async for chunk in request.content.iter_chunked(64 * 1024):
            total += len(chunk)
            if total > cfg.max_bytes:
                return json_error(413, "request too large")
            chunks.append(chunk)
        if total == 0:
            return json_error(400, "empty body")
        data = b"".join(chunks)
        loop = asyncio.get_running_loop()
        try:
            result = await loop.run_in_executor(app["pool"], app["engine"].process, data)
        except ImageError as e:
            return json_error(e.status, e.message)
        except Exception:
            log.exception("face processing failed")
            return json_error(500, "processing failed")
        return web.json_response({"faces": result, "model": app["engine"].model})
    finally:
        busy["pending"] -= 1


def make_app(cfg=None):
    cfg = cfg or Settings()
    app = web.Application(middlewares=[security_headers], client_max_size=cfg.max_bytes + 1024)
    app["cfg"] = cfg
    app["engine"] = Engine(cfg)
    app["pool"] = ThreadPoolExecutor(max_workers=cfg.workers, thread_name_prefix="ml")
    app["busy"] = {"pending": 0}
    app.router.add_get("/healthz", healthz)
    app.router.add_post("/v1/faces", faces)
    return app


def sha256_file(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def verified(path, sha):
    try:
        return os.path.isfile(path) and sha256_file(path) == sha
    except OSError:
        return False


def fetch(cache_dir, url=BUFFALO_URL):
    """Download the ArcFace weights into cache_dir once. Returns True when they are there.

    The pack is checked against its pinned checksum before anything is taken out of it, and
    the extracted file again before it is put in place (atomically, so a half-written file
    is never used)."""
    target = os.path.join(cache_dir, ARCFACE_FILE)
    if verified(target, ARCFACE_SHA256):
        log.info("ArcFace model already present")
        return True
    os.makedirs(cache_dir, exist_ok=True)
    pack = os.path.join(cache_dir, "buffalo_l.zip.part")
    part = target + ".part"
    try:
        log.info("downloading %s", url)
        h = hashlib.sha256()
        req = urllib.request.Request(url, headers={"User-Agent": "photorack-ml"})
        with urllib.request.urlopen(req, timeout=60) as resp, open(pack, "wb") as out:
            for chunk in iter(lambda: resp.read(1 << 20), b""):
                h.update(chunk)
                out.write(chunk)
        if h.hexdigest() != BUFFALO_SHA256:
            log.error("downloaded model pack has the wrong checksum; not used")
            return False
        with zipfile.ZipFile(pack) as z, z.open(ARCFACE_FILE) as src, open(part, "wb") as out:
            shutil.copyfileobj(src, out, 1 << 20)
        if sha256_file(part) != ARCFACE_SHA256:
            log.error("extracted ArcFace model has the wrong checksum; not used")
            return False
        os.chmod(part, 0o444)
        os.replace(part, target)
        log.info("ArcFace model saved to %s", target)
        return True
    except (OSError, zipfile.BadZipFile, KeyError) as e:
        log.error("could not download the ArcFace model: %s", e)
        return False
    finally:
        for p in (pack, part):
            try:
                os.remove(p)
            except OSError:
                pass


def main():
    logging.basicConfig(level=getenv("PHOTORACK_ML_LOG_LEVEL", "INFO").upper(), format="%(asctime)s %(levelname)s %(message)s")
    if sys.argv[1:] == ["fetch"]:
        # Always exit 0: without the download the service falls back to SFace, and the next
        # start tries again.
        fetch(getenv("PHOTORACK_ML_CACHE_DIR", "/cache"))
        return
    cfg = Settings()
    legacy = legacy_env_names()
    if legacy:
        log.warning("deprecated PF_* environment variables are still accepted; rename them to PHOTORACK_*: %s", ",".join(legacy))
    app = make_app(cfg)
    log.info("listening on %s:%d (workers=%d)", cfg.host, cfg.port, cfg.workers)
    web.run_app(app, host=cfg.host, port=cfg.port, access_log=None, print=None, shutdown_timeout=10)


if __name__ == "__main__":
    main()
