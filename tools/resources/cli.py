#!/usr/bin/env python3
"""python tools/resources/cli.py <command> <landmark.toml>; see README.md."""
import argparse
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

from loguru import logger  # noqa: E402

from reslib import analyse, index, places, report, sources, speech  # noqa: E402
from reslib.http import Client  # noqa: E402
from reslib.models import Config  # noqa: E402
from reslib.store import REPO, Store  # noqa: E402

ALL_SOURCES = ["commons", "wikipedia", "openverse", "archive", "url", "local", "video"]


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["search", "download", "analyse", "report", "blur", "places", "find", "all"])
    parser.add_argument("config", type=Path)
    parser.add_argument("--words", default="", help="for find")
    parser.add_argument("--sources", default=",".join(ALL_SOURCES))
    parser.add_argument("--limit", type=int, default=0, help="most files to download this run")
    parser.add_argument("--ocr", action="store_true")
    parser.add_argument("--clip", action="store_true")
    parser.add_argument("--transcribe", action="store_true", help="speech in recordings")
    parser.add_argument("--radius", type=int, default=6000, help="metres, for places")
    args = parser.parse_args(argv)
    logger.remove()
    logger.add(sys.stderr, level="INFO", format="{level}: {message}")
    config = Config.load(args.config)
    client = Client()

    if args.command == "places":
        found = places.fetch(client, config.lat, config.lon, args.radius)
        target = REPO / "docs" / "landmarks" / "index.md"
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(places.markdown(found, config.lat, config.lon, args.radius))
        logger.info("{} places written to {}", len(found), target)
        return 0

    store = Store(config.id)
    if args.command == "find":
        index.build(store, config)
        for title, licence, page in index.search(store, args.words):
            print(f"{title} | {licence} | {page}")
    if args.command in ("search", "all"):
        added = sum(store.manifest.add(r) for r in sources.gather(config, client, args.sources.split(",")))
        try:
            store.manifest.wikidata = sources.wikidata(config, client) or store.manifest.wikidata
        except Exception as error:
            logger.warning("wikidata failed: {}", error)
        store.save()
        logger.info("{} new entries, {} in all", added, len(store.manifest.records))
    if args.command in ("download", "all"):
        logger.info("{} files downloaded", store.fetch(client, args.limit))
    if args.command in ("analyse", "all"):
        analyse.run(store, config, args.ocr, args.clip)
        if args.transcribe:
            speech.transcribe(store, config)
    if args.command == "blur":
        logger.info("{} regions blurred; check the copies by eye", analyse.blur_copies(store))
    if args.command in ("report", "analyse", "all"):
        report.contact_sheet(store)
        index.build(store, config)
        logger.info("report: {}", report.html(store, config))
        (store.reports / "sources.md").write_text(report.markdown(store, config))
    return 0


if __name__ == "__main__":
    sys.exit(main())
