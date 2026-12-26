# 015. Resource tool stack

- Date recorded: 2026-12-26
- Decided by: yokesh (review), Claude (details)
- Status: Accepted

**Decision.** Python: pydantic, requests, ImageHash, OpenCV, Pillow, loguru, Jinja2, pytest; EasyOCR and OpenCLIP optional. OpenCV's own detectors for blurring.

**Why.** Small, testable, no AGPL dependency.

**Alternatives.** YOLOv8 for faces (AGPL). YuNet is better but needs a model download.

**After yokesh's stack review.** Adopted: manifest with status and licence, retries and rate limits, content-type and size
guards, SHA-256 and perceptual hashes, WebP at quality 92 checked with SSIM and PSNR, folder layout, loguru, Jinja2, tests in CI.
Done differently, open to change: urllib3 retries instead of tenacity; one download at a time, because Wikimedia rate-limits;
OpenCV cascades instead of MediaPipe or YOLOv8, because they need no model download (they miss more); SSIM in NumPy and OpenCV
instead of Sewar or scikit-image.
