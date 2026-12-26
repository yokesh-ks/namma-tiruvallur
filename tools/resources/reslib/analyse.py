"""Duplicates, quality, EXIF, WebP copies, labels, and optional OCR, CLIP and blurring."""
import hashlib
import re
import shutil

import cv2
import imagehash
import numpy as np
from loguru import logger
from PIL import Image, ImageOps

from .models import Config, Status

# 64-bit perceptual hashes this many bits apart or fewer count as the same picture
# (resized or re-compressed). Different views of one building are usually above 16.
NEAR_DUPLICATE_BITS = 6
MIN_LONG_SIDE = 640
MIN_SHARPNESS = 60.0  # variance of the Laplacian on a copy scaled to 1024 pixels
WEBP_QUALITY = 92


def sharpness(image: Image.Image) -> float:
    grey = image.convert("L")
    grey.thumbnail((1024, 1024))
    return float(cv2.Laplacian(np.asarray(grey), cv2.CV_64F).var())


def ssim(a: np.ndarray, b: np.ndarray) -> float:
    a, b = a.astype(np.float64), b.astype(np.float64)
    blur = lambda x: cv2.GaussianBlur(x, (11, 11), 1.5)
    ma, mb = blur(a), blur(b)
    va, vb = blur(a * a) - ma * ma, blur(b * b) - mb * mb
    cov = blur(a * b) - ma * mb
    c1, c2 = (0.01 * 255) ** 2, (0.03 * 255) ** 2
    return float((((2 * ma * mb + c1) * (2 * cov + c2)) / ((ma ** 2 + mb ** 2 + c1) * (va + vb + c2))).mean())


def gps_of(exif) -> tuple[float, float] | None:
    block = exif.get_ifd(0x8825) if exif else {}
    try:
        degrees = lambda v: float(v[0]) + float(v[1]) / 60 + float(v[2]) / 3600
        lat = degrees(block[2]) * (-1 if block.get(1) == "S" else 1)
        lon = degrees(block[4]) * (-1 if block.get(3) == "W" else 1)
        return round(lat, 6), round(lon, 6)
    except (KeyError, TypeError, ZeroDivisionError, IndexError):
        return None


def label(config: Config, record) -> None:
    """Manual labels from the config win; otherwise keywords in the file's own metadata."""
    if record.title in config.labels:
        record.parts, record.label_source = config.labels[record.title], "manual"
        return
    text = " ".join([record.title, record.description, *record.categories])
    record.parts = [p.id for p in config.parts if any(re.search(k, text, re.I) for k in p.keywords)]
    record.label_source = "keywords" if record.parts else ""


def measure(store, record) -> None:
    path = store.root / record.file
    record.sha256 = hashlib.sha256(path.read_bytes()).hexdigest()
    try:
        with Image.open(path) as opened:
            exif = opened.getexif()
            image = ImageOps.exif_transpose(opened).convert("RGB")
    except Exception as error:
        record.status, record.note = Status.QUARANTINED, f"unreadable: {error}"[:200]
        shutil.move(path, store.quarantine / path.name)
        record.file = str((store.quarantine / path.name).relative_to(store.root))
        return
    record.width, record.height = image.size
    record.gps = gps_of(exif)
    record.taken = record.taken or str(exif.get(306, ""))[:10].replace(":", "-")
    record.phash = str(imagehash.phash(image))
    record.blur = round(sharpness(image), 1)
    problems = []
    if max(image.size) < MIN_LONG_SIDE:
        problems.append(f"small ({image.width}x{image.height})")
    if record.blur < MIN_SHARPNESS:
        problems.append(f"soft (sharpness {record.blur})")
    record.status = Status.LOW_QUALITY if problems else Status.ACCEPTED
    record.note = ", ".join(problems)
    # The WebP copy carries no EXIF, so no location travels with it. The original stays.
    target = store.webp / (path.stem + ".webp")
    image.save(target, "WEBP", quality=WEBP_QUALITY)
    before, after = np.asarray(image), np.asarray(Image.open(target).convert("RGB"))
    record.ssim = round(ssim(cv2.cvtColor(before, cv2.COLOR_RGB2GRAY), cv2.cvtColor(after, cv2.COLOR_RGB2GRAY)), 4)
    record.psnr = round(float(cv2.PSNR(before, after)), 1)


def find_duplicates(records) -> None:
    """The largest copy is kept; the others point to it."""
    kept = []
    live = [r for r in records if r.phash and r.status in (Status.ACCEPTED, Status.LOW_QUALITY, Status.DUPLICATE)]
    for record in sorted(live, key=lambda r: -r.width * r.height):
        twin = next((k for k in kept if k.sha256 == record.sha256 or
                     imagehash.hex_to_hash(k.phash) - imagehash.hex_to_hash(record.phash) <= NEAR_DUPLICATE_BITS), None)
        if twin:
            record.status, record.duplicate_of = Status.DUPLICATE, twin.title
        else:
            kept.append(record)


def run(store, config: Config, ocr: bool = False, clip: bool = False) -> None:
    present = [r for r in store.manifest.records
               if r.file and r.status in (Status.ACCEPTED, Status.LOW_QUALITY, Status.DUPLICATE)]
    for record in present:
        measure(store, record)
        label(config, record)
    find_duplicates(store.manifest.records)
    store.save()
    usable = [r for r in present if r.status in (Status.ACCEPTED, Status.LOW_QUALITY)]
    if ocr:
        read_signs(store, usable)
    if clip:
        clip_labels(store, config, usable)
    store.save()


def read_signs(store, records) -> None:
    try:
        import easyocr
    except ImportError:
        logger.warning("OCR skipped: install requirements-ocr.txt")
        return
    models = str(store.root.parents[1] / "models")
    load = lambda languages: easyocr.Reader(languages, gpu=False, verbose=False, model_storage_directory=models)
    try:
        reader = load(["ta", "en"])
    except RuntimeError:  # the published Tamil weights do not match some EasyOCR releases
        logger.warning("Tamil model would not load: reading English only")
        reader = load(["en"])
    for record in records:
        image = np.asarray(Image.open(store.webp / ((store.root / record.file).stem + ".webp")).convert("RGB"))
        record.ocr = [text for _, text, score in reader.readtext(image) if score >= 0.4 and len(text) > 2]
        logger.info("{}: {} lines of text", record.title, len(record.ocr))
        store.save()


def clip_labels(store, config: Config, records) -> None:
    """Zero-shot labels over the config's part names, stored with their confidence."""
    try:
        import open_clip
        import torch
    except ImportError:
        logger.warning("CLIP skipped: install requirements-clip.txt")
        return
    model, _, prepare = open_clip.create_model_and_transforms("ViT-B-32", pretrained="laion2b_s34b_b79k")
    names = [p.name for p in config.parts]
    with torch.no_grad():
        text = model.encode_text(open_clip.get_tokenizer("ViT-B-32")([f"a photo of {n}" for n in names]))
        text /= text.norm(dim=-1, keepdim=True)
        for record in records:
            image = prepare(Image.open(store.root / record.file).convert("RGB")).unsqueeze(0)
            seen = model.encode_image(image)
            seen /= seen.norm(dim=-1, keepdim=True)
            scores = (100 * seen @ text.T).softmax(dim=-1)[0].tolist()
            record.clip = {p.id: round(s, 3) for p, s in zip(config.parts, scores) if s >= 0.15}


def blur_private(image: np.ndarray, detectors=None) -> tuple[np.ndarray, int]:
    """Blur detected faces and number plates. Best effort: check the result by eye."""
    if detectors is None:
        detectors = [cv2.CascadeClassifier(cv2.data.haarcascades + name)
                     for name in ("haarcascade_frontalface_default.xml", "haarcascade_russian_plate_number.xml")]
    out, count = image.copy(), 0
    grey = cv2.cvtColor(image, cv2.COLOR_RGB2GRAY)
    for detector in detectors:
        for x, y, w, h in detector.detectMultiScale(grey, 1.1, 5, minSize=(24, 24)):
            out[y:y + h, x:x + w] = cv2.GaussianBlur(out[y:y + h, x:x + w], (0, 0), max(w, h) / 6)
            count += 1
    return out, count


def blur_copies(store) -> int:
    folder = store.root / "blurred"
    folder.mkdir(exist_ok=True)
    total = 0
    for path in sorted(store.webp.glob("*.webp")):
        out, count = blur_private(np.asarray(Image.open(path).convert("RGB")))
        Image.fromarray(out).save(folder / path.name, "WEBP", quality=WEBP_QUALITY)
        total += count
    return total
