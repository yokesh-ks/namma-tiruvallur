"""Files on disk. Everything goes under reference_only/, which git ignores."""
import re
from pathlib import Path

from loguru import logger

from . import video
from .http import Throttled
from .models import Manifest, Record, Status

REPO = Path(__file__).resolve().parents[3]


class Store:
    def __init__(self, landmark: str, root: Path | None = None):
        self.root = (root or REPO / "reference_only") / "landmarks" / landmark
        self.raw = self.root / "raw"
        self.webp = self.root / "webp"
        self.reports = self.root / "reports"
        self.quarantine = self.root / "quarantine"
        self.manifest_path = self.root / "manifest" / "manifest.json"
        for folder in (self.raw, self.webp, self.reports, self.quarantine):
            folder.mkdir(parents=True, exist_ok=True)
        self.manifest = Manifest.load(self.manifest_path, landmark)

    def save(self) -> None:
        self.manifest.save(self.manifest_path)

    def path_for(self, record: Record) -> Path:
        stem = re.sub(r"[^A-Za-z0-9]+", "_", Path(record.title).stem).strip("_")[:60] or "image"
        suffix = Path(record.title).suffix.lower()
        if suffix not in (".jpg", ".jpeg", ".png", ".webp", ".tif", ".tiff"):
            suffix = ".jpg"
        number = self.manifest.records.index(record)
        return self.raw / f"{number:03d}_{stem}{suffix}"

    def fetch(self, client, limit: int = 0) -> int:
        """Download what may be used and is not here yet. Saved after every file."""
        done = 0
        for record in self.manifest.records:
            if record.status not in (Status.FOUND, Status.FAILED) or (limit and done >= limit):
                continue
            try:
                if record.source == "local":
                    body = Path(record.url).read_bytes()
                elif record.source == "video":
                    body = video.frame_jpeg(record.url)
                else:
                    body = client.image(record.url)
                target = self.path_for(record)
                target.write_bytes(body)
                record.file = str(target.relative_to(self.root))
                record.status = Status.ACCEPTED
                record.note = ""
                done += 1
                logger.info("saved {}", target.name)
            except Throttled as error:
                logger.warning("{}; the rest stay queued", error)
                break
            except Exception as error:
                record.status = Status.FAILED
                record.note = str(error)[:200]
                logger.warning("{}: {}", record.title, error)
            self.save()
        return done
