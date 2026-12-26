"""Frames from recordings we may use: the sharpest frame of each few seconds in which the view changed.
Nothing is downloaded; YouTube's terms do not allow it."""
from pathlib import Path

import cv2
import numpy as np

SUFFIXES = (".mp4", ".mov", ".m4v", ".avi", ".mkv")
WINDOW_SECONDS = 4.0
SAMPLES_PER_SECOND = 4
CHANGED = 8.0  # mean difference between small grey copies, out of 255


def pick_times(path: Path) -> list[float]:
    video = cv2.VideoCapture(str(path))
    rate = video.get(cv2.CAP_PROP_FPS)
    if not video.isOpened() or rate <= 0:
        raise ValueError(f"cannot read video: {path.name}")
    step = max(1, round(rate / SAMPLES_PER_SECOND))
    best: dict[int, tuple] = {}  # window -> (sharpness, time, small grey copy)
    number = 0
    while video.grab():
        if number % step == 0:
            ok, frame = video.retrieve()
            if ok:
                grey = cv2.cvtColor(frame, cv2.COLOR_BGR2GRAY)
                score = cv2.Laplacian(grey, cv2.CV_64F).var()
                window = int(number / rate / WINDOW_SECONDS)
                if window not in best or score > best[window][0]:
                    best[window] = (score, number / rate, cv2.resize(grey, (64, 36)))
        number += 1
    video.release()
    times, last = [], None
    for _, (_, time, small) in sorted(best.items()):
        if last is None or np.abs(small.astype(int) - last.astype(int)).mean() >= CHANGED:
            times.append(round(time, 2))
            last = small
    return times


def frame_jpeg(address: str) -> bytes:
    """address is 'path#t=seconds'."""
    path, seconds = address.rsplit("#t=", 1)
    video = cv2.VideoCapture(path)
    video.set(cv2.CAP_PROP_POS_MSEC, float(seconds) * 1000)
    ok, frame = video.read()
    video.release()
    if not ok:
        raise ValueError(f"no frame at {seconds}s in {Path(path).name}")
    return cv2.imencode(".jpg", frame, [cv2.IMWRITE_JPEG_QUALITY, 95])[1].tobytes()
