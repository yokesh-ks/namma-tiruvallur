"""Configuration and manifest records."""
import re
import tomllib
from enum import Enum
from pathlib import Path
from typing import Optional

from pydantic import BaseModel, Field, model_validator


class Status(str, Enum):
    FOUND = "found"
    ACCEPTED = "accepted"
    LOW_QUALITY = "low_quality"
    DUPLICATE = "duplicate"
    LINK_ONLY = "link_only"          # licence does not allow use: keep the link, never the file
    REJECTED = "rejected"            # wrong type or size
    QUARANTINED = "quarantined"      # not a readable image
    FAILED = "failed"


class Part(BaseModel):
    id: str
    name: str
    name_ta: str = ""
    keywords: list[str] = []


class Config(BaseModel):
    id: str
    name: str
    lat: float
    lon: float
    radius_m: int = 500
    searches: list[str]
    match: list[str]                 # a candidate must match one of these
    exclude: list[str] = []
    categories: list[str] = []
    wikipedia: list[str] = []        # "en:Title"
    archive_query: str = ""
    urls: list[dict] = []            # {url, licence, author, title}
    local_folders: list[str] = []    # the owner's own photos and recordings
    videos: list[dict] = []          # {path, author, licence or permission}
    parts: list[Part] = []
    labels: dict[str, list[str]] = {}  # manual: file title -> part ids

    @classmethod
    def load(cls, path: Path) -> "Config":
        return cls.model_validate(tomllib.loads(Path(path).read_text()))

    @model_validator(mode="after")
    def _safe(self):
        if not re.fullmatch(r"[a-z0-9-]+", self.id):
            raise ValueError("id must be lower case letters, digits and hyphens")
        return self


ALLOWED = re.compile(r"^(cc0|cc[ -]by(-sa)?( \d\.\d)?|cc-by(-sa)?(-\d\.\d)?|public domain|pdm|pd|godl-india|own)", re.I)


def licence_allows_use(licence: str) -> bool:
    """CC0, CC BY, CC BY-SA, public domain, GODL-India and the owner's own photos."""
    text = licence.strip()
    if not text or re.search(r"\b(nc|nd)\b|-nc|-nd", text, re.I):
        return False
    return bool(ALLOWED.match(text))


class Record(BaseModel):
    source: str                      # commons, openverse, archive, url, local, wikipedia
    title: str
    url: str                         # where the file is fetched from
    page: str                        # where a person can check the licence
    author: str = ""
    licence: str = ""
    attribution: str = ""
    permission: str = ""             # who allowed reuse, and when, if the licence does not
    publishable: bool = False        # worked out below; only these may reach the game or git
    taken: str = ""
    timestamp_seconds: Optional[float] = None  # for video frames
    description: str = ""
    categories: list[str] = []
    status: Status = Status.FOUND
    note: str = ""
    file: str = ""
    sha256: str = ""
    phash: str = ""
    width: int = 0
    height: int = 0
    blur: Optional[float] = None
    ssim: Optional[float] = None
    psnr: Optional[float] = None
    gps: Optional[tuple[float, float]] = None
    duplicate_of: str = ""
    parts: list[str] = []
    label_source: str = ""
    ocr: list[str] = []
    transcript: str = ""             # speech near a video frame
    clip: dict[str, float] = Field(default_factory=dict)

    @model_validator(mode="after")
    def _licensed(self):
        self.publishable = licence_allows_use(self.licence) or bool(self.permission.strip())
        if self.status not in (Status.LINK_ONLY, Status.FOUND, Status.FAILED):
            if not self.publishable:
                raise ValueError(f"{self.title}: a kept file needs a usable licence")
        if not self.attribution:
            self.attribution = f"{self.title} by {self.author or 'unknown'}, {self.licence or 'licence unknown'}, {self.page}"
        return self


class Manifest(BaseModel):
    landmark: str
    wikidata: list[dict] = []        # candidate items; a person confirms which one is meant
    records: list[Record] = []

    def add(self, record: Record) -> bool:
        """One entry per URL; returns False when it is already listed."""
        if any(r.url == record.url or r.page == record.page for r in self.records):
            return False
        self.records.append(record)
        return True

    @classmethod
    def load(cls, path: Path, landmark: str) -> "Manifest":
        if path.exists():
            return cls.model_validate_json(path.read_text())
        return cls(landmark=landmark)

    def save(self, path: Path) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        part = path.with_suffix(".tmp")
        part.write_text(self.model_dump_json(indent=1))
        part.replace(path)
