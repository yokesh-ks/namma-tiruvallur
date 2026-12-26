# 015. Resource tool stack

- Date recorded: 2026-12-26
- Decided by: yokesh (review), Claude (details)
- Status: Accepted

**Decision.** Python: pydantic, requests, ImageHash, OpenCV, Pillow, loguru, Jinja2, pytest; EasyOCR and OpenCLIP optional. OpenCV's own detectors for blurring.

**Why.** Small, testable, no AGPL dependency.

**Alternatives.** YOLOv8 for faces (AGPL). YuNet is better but needs a model download.
