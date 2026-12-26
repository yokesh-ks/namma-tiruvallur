"""No network: images are drawn here and HTTP is faked."""
import sys
from pathlib import Path

import cv2
import numpy as np
import pytest
from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from reslib import analyse, index, places, report, sources, speech  # noqa: E402
from reslib.http import Client, Refused, Throttled, check_url  # noqa: E402
from reslib.models import Config, Record, Status, licence_allows_use  # noqa: E402
from reslib.store import Store  # noqa: E402

CONFIG = Config(id="test-temple", name="Test temple", lat=13.1, lon=79.9, searches=["x"], match=["temple"],
                parts=[{"id": "tank", "name": "tank", "keywords": ["tank"]}, {"id": "arch", "name": "arch", "keywords": ["arch"]}])


def picture(path: Path, seed: int, size=(900, 700)) -> None:
    noise = np.random.default_rng(seed).integers(0, 255, (14, 18, 3), dtype=np.uint8)
    Image.fromarray(noise).resize(size, Image.NEAREST).save(path, quality=92)


def record(path: Path, title: str) -> Record:
    return Record(source="local", title=title, url=str(path), page=str(path), author="owner", licence="own")


@pytest.mark.parametrize("licence,ok", [
    ("CC BY-SA 4.0", True), ("CC BY 2.0", True), ("CC0", True), ("Public domain", True), ("own", True),
    ("CC BY-NC 2.0", False), ("CC BY-ND 4.0", False), ("CC BY-NC-SA 3.0", False), ("All rights reserved", False), ("", False)])
def test_licences(licence, ok):
    assert licence_allows_use(licence) is ok


def test_publishable_is_worked_out_not_taken_on_trust():
    base = dict(source="url", title="t", url="https://a.example/x.jpg", page="https://a.example/")
    assert not Record(**base, publishable=True).publishable
    assert Record(**base, licence="CC BY 4.0").publishable
    assert Record(**base, permission="photographer, by email, 2026-12-26").publishable


def test_an_unlicensed_file_cannot_be_accepted():
    with pytest.raises(ValueError):
        Record(source="url", title="t", url="https://a.example/x.jpg", page="https://a.example/", status=Status.ACCEPTED)


@pytest.mark.parametrize("url", ["https://www.google.com/maps/place/x", "https://lh3.googleusercontent.com/p/abc",
                                 "https://maps.app.goo.gl/abc", "https://streetviewpixels-pa.googleapis.com/v1/t", "file:///etc/passwd"])
def test_google_and_local_addresses_are_refused(url):
    with pytest.raises(Refused):
        check_url(url)


def test_non_images_are_refused(monkeypatch):
    class Reply:
        headers = {"Content-Type": "text/html"}

        def __enter__(self):
            return self

        def __exit__(self, *_):
            return False

        def raise_for_status(self):
            pass

    client = Client(gap_seconds=0)
    monkeypatch.setattr(client.session, "get", lambda *a, **k: Reply())
    with pytest.raises(Refused):
        client.image("https://upload.example.org/a.jpg")


def test_a_rate_limit_stops_the_run_and_keeps_the_queue(tmp_path):
    class Busy:
        def image(self, url):
            raise Throttled("try later")

    store = Store("test-temple", tmp_path)
    store.manifest.add(Record(source="url", title="a.jpg", url="https://a.example/a.jpg", page="https://a.example/a",
                              licence="CC0"))
    assert store.fetch(Busy()) == 0
    assert store.manifest.records[0].status == Status.FOUND


def test_archive_licence_urls():
    assert sources.cc_from_url("https://creativecommons.org/licenses/by-sa/4.0/") == "CC BY-SA 4.0"
    assert sources.cc_from_url("http://creativecommons.org/publicdomain/zero/1.0/") == "CC0"
    assert not licence_allows_use(sources.cc_from_url("https://creativecommons.org/licenses/by-nc/4.0/"))


def test_pipeline_finds_duplicates_quality_and_gaps(tmp_path):
    photos = tmp_path / "photos"
    photos.mkdir()
    picture(photos / "temple tank.jpg", 1)
    picture(photos / "temple tank small.jpg", 1, (720, 560))
    picture(photos / "temple other.jpg", 2)
    picture(photos / "temple tiny.jpg", 3, (200, 150))
    (photos / "temple broken.jpg").write_bytes(b"not a picture")
    store = Store("test-temple", tmp_path / "store")
    for path in sorted(photos.iterdir()):
        assert store.manifest.add(record(path, path.name))
    assert not store.manifest.add(store.manifest.records[0])
    assert store.fetch(client=None) == 5
    analyse.run(store, CONFIG)
    state = {r.title: r for r in store.manifest.records}
    assert state["temple tank.jpg"].status == Status.ACCEPTED
    assert state["temple tank small.jpg"].status == Status.DUPLICATE
    assert state["temple other.jpg"].status == Status.ACCEPTED
    assert state["temple tiny.jpg"].status == Status.LOW_QUALITY
    assert state["temple broken.jpg"].status == Status.QUARANTINED
    assert state["temple tank.jpg"].ssim > 0.9 and state["temple tank.jpg"].parts == ["tank"]
    assert "arch" in report.markdown(store, CONFIG).splitlines()[-1]
    assert report.html(store, CONFIG).read_text().count("MISSING") == 1
    assert report.contact_sheet(store).exists()
    assert Store("test-temple", tmp_path / "store").manifest.records[0].sha256


def test_search_timeline_licences_and_map(tmp_path):
    store = Store("test-temple", tmp_path)
    store.manifest.add(Record(source="url", title="குளம் tank", url="https://a.example/a.jpg", page="https://a.example/a",
                              licence="CC0", taken="2016-01-02", parts=["tank"], status=Status.ACCEPTED, gps=(13.101, 79.9)))
    index.build(store, CONFIG)
    assert index.search(store, "குளம்")[0][1] == "CC0"
    assert index.search(store, 'tank "')
    assert report.timeline(store.manifest.records)[0][0] == "2016"
    assert report.licences(store.manifest.records) == [("CC0", 1, 1)]
    assert report.dots(CONFIG, store.manifest.records)[0][:2] == (200, 145)


def test_video_gives_one_sharp_frame_per_changed_view(tmp_path):
    clip = tmp_path / "walk.mp4"
    writer = cv2.VideoWriter(str(clip), cv2.VideoWriter_fourcc(*"mp4v"), 8, (640, 360))
    for seed in (1, 1, 2):  # three 4-second windows, the second unchanged
        noise = np.random.default_rng(seed).integers(0, 255, (9, 16, 3), dtype=np.uint8)
        for _ in range(32):
            writer.write(cv2.resize(noise, (640, 360), interpolation=cv2.INTER_NEAREST))
    writer.release()
    found = list(sources.frames(clip, author="owner", licence="own"))
    assert [int(r.timestamp_seconds // 4) for r in found] == [0, 2]
    store = Store("test-temple", tmp_path / "store")
    for r in found:
        store.manifest.add(r)
    assert store.fetch(client=None) == 2
    analyse.run(store, CONFIG)
    assert all(r.width == 640 and r.publishable for r in store.manifest.records)


def test_a_video_without_licence_or_permission_is_skipped(tmp_path):
    config = CONFIG.model_copy(update={"videos": [{"path": str(tmp_path / "other.mp4")}]})
    assert list(sources.permitted_videos(config, None)) == []


def test_speech_near_a_frame_is_stored_and_labels_it(tmp_path):
    store = Store("test-temple", tmp_path)
    store.manifest.add(Record(source="video", title="w at 10.0s.jpg", url="w.mp4#t=10.0", page="w.mp4#t=10.0",
                              licence="own", timestamp_seconds=10.0, file="raw/x.jpg", status=Status.ACCEPTED))
    speech.transcribe(store, CONFIG, engine=lambda path, models: [(8.0, 12.0, "this is the tank"), (60.0, 62.0, "an arch")])
    record = store.manifest.records[0]
    assert record.transcript == "this is the tank"
    assert record.parts == ["tank"] and record.label_source == "speech"


def test_places_are_grouped_and_measured():
    elements = [{"type": "node", "id": 1, "lat": 13.101, "lon": 79.9, "tags": {"amenity": "post_office", "name": "GPO"}}]
    text = places.markdown(elements, 13.1, 79.9, 6000)
    assert "## Post offices (1)" in text and "| GPO | 111 |" in text
