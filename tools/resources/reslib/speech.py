"""Speech in recordings (optional, faster-whisper). What is said near a frame is stored with it,
and part names or keywords heard there become labels."""
import re

from loguru import logger

NEAR_SECONDS = 4.0
MODEL = "small"


def heard(segments: list[tuple], at: float) -> str:
    """segments are (start, end, text)."""
    return " ".join(t.strip() for a, b, t in segments if a - NEAR_SECONDS <= at <= b + NEAR_SECONDS)


def keywords(config, text: str) -> list[str]:
    found = []
    for part in config.parts:
        words = part.keywords + [re.escape(w) for w in (part.name_ta,) if w]
        if any(re.search(w, text, re.I) for w in words):
            found.append(part.id)
    return found


def whisper(path: str, models: str) -> list[tuple]:
    from faster_whisper import WhisperModel
    model = WhisperModel(MODEL, device="cpu", compute_type="int8", download_root=models)
    segments, info = model.transcribe(path, vad_filter=True)
    logger.info("speech language: {}", info.language)
    return [(s.start, s.end, s.text) for s in segments]


def transcribe(store, config, engine=whisper) -> None:
    frames = [r for r in store.manifest.records if r.source == "video" and r.file]
    for path in sorted({r.url.rsplit("#t=", 1)[0] for r in frames}):
        try:
            segments = engine(path, str(store.root.parents[1] / "models"))
        except ImportError:
            logger.warning("transcription skipped: install requirements-speech.txt")
            return
        except Exception as error:  # no sound track, or a format it cannot read
            logger.warning("no transcript for {}: {}", path, error)
            continue
        for record in frames:
            if record.url.rsplit("#t=", 1)[0] == path:
                record.transcript = heard(segments, record.timestamp_seconds)
                found = keywords(config, record.transcript)
                if found and record.label_source != "manual":
                    record.parts = sorted(set(record.parts + found))
                    record.label_source = "speech"
    store.save()
