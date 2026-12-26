"""Where candidates come from. Each function yields Records; none saves a file."""
import re
from pathlib import Path
from urllib.parse import quote

from loguru import logger

from . import video
from .models import Config, Record, Status, licence_allows_use

COMMONS = "https://commons.wikimedia.org/w/api.php"
THUMB_WIDTH = 1920  # a standard Wikimedia size; others are throttled


def _plain(value: str) -> str:
    return re.sub(r"\s+", " ", re.sub(r"<[^>]*>", "", value or "")).strip()


def relevant(config: Config, *texts: str) -> bool:
    blob = " ".join(texts)
    if any(re.search(p, blob, re.I) for p in config.exclude):
        return False
    return any(re.search(p, blob, re.I) for p in config.match)


def _with_status(**fields) -> Record:
    if not (licence_allows_use(fields.get("licence", "")) or fields.get("permission")):
        fields["status"] = Status.LINK_ONLY
    return Record(**fields)


def _query(client, **params) -> dict:
    return client.json(COMMONS, params={"action": "query", "format": "json", **params}).get("query", {})


def commons_titles(config: Config, client) -> list[str]:
    titles: set[str] = set()
    for words in config.searches:
        found = _query(client, list="search", srsearch=words, srnamespace=6, srlimit=50)
        titles.update(hit["title"] for hit in found.get("search", []))
    found = _query(client, list="geosearch", gscoord=f"{config.lat}|{config.lon}",
                   gsradius=min(config.radius_m, 10000), gsnamespace=6, gslimit=200)
    titles.update(hit["title"] for hit in found.get("geosearch", []))
    for category in config.categories:
        found = _query(client, list="categorymembers", cmtitle=category, cmtype="file", cmlimit=200)
        titles.update(hit["title"] for hit in found.get("categorymembers", []))
    return sorted(titles)


def wikipedia_titles(config: Config, client) -> list[str]:
    titles: set[str] = set()
    for entry in config.wikipedia:
        language, title = entry.split(":", 1)
        data = client.json(f"https://{language}.wikipedia.org/w/api.php",
                           params={"action": "query", "format": "json", "prop": "images", "titles": title, "imlimit": 100})
        for page in data.get("query", {}).get("pages", {}).values():
            # The local file namespace has a translated name; Commons wants "File:".
            titles.update("File:" + i["title"].split(":", 1)[1] for i in page.get("images", [])
                          if i["title"].lower().endswith((".jpg", ".jpeg", ".png")))
    return sorted(titles)


def commons_records(config: Config, client, titles: list[str], source: str = "commons"):
    for start in range(0, len(titles), 40):
        pages = _query(client, prop="imageinfo|categories", iiprop="url|extmetadata|size|mime",
                       iiurlwidth=THUMB_WIDTH, cllimit=500, clshow="!hidden",
                       titles="|".join(titles[start:start + 40])).get("pages", {})
        for page in pages.values():
            if "imageinfo" not in page:
                continue
            info = page["imageinfo"][0]
            meta = info.get("extmetadata", {})
            get = lambda key: _plain(meta.get(key, {}).get("value", ""))
            title = page["title"].split(":", 1)[1]
            cats = [c["title"].split(":", 1)[1] for c in page.get("categories", [])]
            if not relevant(config, title, *cats):
                continue
            if not info.get("mime", "").startswith("image/"):
                continue
            yield _with_status(source=source, title=title, url=info.get("thumburl") or info["url"],
                               page=info["descriptionurl"], author=get("Artist"), licence=get("LicenseShortName"),
                               taken=get("DateTimeOriginal")[:10], description=get("ImageDescription")[:200], categories=cats)


def openverse(config: Config, client):
    for words in config.searches[:4]:
        data = client.json("https://api.openverse.org/v1/images/", params={"q": words, "page_size": 20})
        for hit in data.get("results", []):
            if hit.get("source") == "wikimedia":  # already searched directly
                continue
            title = hit.get("title") or hit["id"]
            tags = " ".join(t["name"] for t in hit.get("tags") or [])
            if not relevant(config, title, tags):
                continue
            licence = hit.get("license", "")
            if licence not in ("cc0", "pdm"):
                licence = f"CC {licence.upper()} {hit.get('license_version') or ''}".strip()
            yield _with_status(source="openverse", title=title, url=hit["url"],
                               page=hit.get("foreign_landing_url") or hit["url"],
                               author=hit.get("creator") or "", licence=licence)


def archive(config: Config, client):
    if not config.archive_query:
        return
    data = client.json("https://archive.org/advancedsearch.php", params={
        "q": config.archive_query, "fl[]": ["identifier", "title", "licenseurl", "creator"], "rows": 50, "output": "json"})
    for doc in data.get("response", {}).get("docs", []):
        identifier, title = doc["identifier"], _plain(str(doc.get("title", "")))
        if not relevant(config, title, identifier):
            continue
        licence = cc_from_url(str(doc.get("licenseurl", "")))
        page = f"https://archive.org/details/{identifier}"
        common = dict(source="archive", author=_plain(str(doc.get("creator", ""))), licence=licence)
        if not licence_allows_use(licence):
            yield _with_status(title=title, url=page, page=page, **common)
            continue
        files = client.json(f"https://archive.org/metadata/{identifier}").get("files", [])
        # Originals only: the archive's own thumbnails and derivatives are skipped.
        for entry in files:
            if entry.get("source") == "original" and str(entry.get("name", "")).lower().endswith((".jpg", ".jpeg", ".png")):
                url = f"https://archive.org/download/{identifier}/{quote(entry['name'])}"
                yield _with_status(title=f"{title}: {entry['name']}", url=url, page=f"{page}#{quote(entry['name'])}", **common)


def cc_from_url(url: str) -> str:
    found = re.search(r"creativecommons\.org/(licenses|publicdomain)/([a-z-]+)/?(\d\.\d)?", url)
    if not found:
        return ""
    kind, code, version = found.groups()
    if kind == "publicdomain":
        return "CC0" if code == "zero" else "Public domain"
    return f"CC {code.upper()} {version or ''}".strip()


def direct_urls(config: Config, client):
    for entry in config.urls:
        yield _with_status(source="url", title=entry.get("title") or entry["url"].rsplit("/", 1)[-1],
                           url=entry["url"], page=entry.get("page") or entry["url"],
                           author=entry.get("author", ""), licence=entry.get("licence", ""))


def local(config: Config, client):
    for folder in config.local_folders:
        root = Path(folder).expanduser()
        if not root.is_dir():
            logger.warning("no such folder: {}", root)
            continue
        for path in sorted(root.rglob("*")):
            if path.suffix.lower() in (".jpg", ".jpeg", ".png", ".webp"):
                yield Record(source="local", title=path.name, url=str(path), page=str(path), author="owner", licence="own")
            elif path.suffix.lower() in video.SUFFIXES:
                yield from frames(path, author="owner", licence="own")


def frames(path: Path, **rights):
    for seconds in video.pick_times(path):
        address = f"{path}#t={seconds}"
        yield _with_status(source="video", title=f"{path.stem} at {seconds}s.jpg", url=address, page=address,
                           timestamp_seconds=seconds, **rights)


def permitted_videos(config: Config, client):
    """Other people's recordings: only with a usable licence or a recorded permission."""
    for entry in config.videos:
        path = Path(entry["path"]).expanduser()
        rights = {k: entry.get(k, "") for k in ("author", "licence", "permission")}
        if not (licence_allows_use(rights["licence"]) or rights["permission"]):
            logger.warning("skipped, no licence or permission: {}", path.name)
            continue
        yield from frames(path, **rights)


def wikidata(config: Config, client) -> list[dict]:
    """The items the configured Wikipedia articles are linked to."""
    found = {}
    for entry in config.wikipedia:
        language, title = entry.split(":", 1)
        data = client.json(f"https://{language}.wikipedia.org/w/api.php", params={
            "action": "query", "format": "json", "prop": "pageprops|description", "titles": title, "redirects": 1})
        for page in data.get("query", {}).get("pages", {}).values():
            item = page.get("pageprops", {}).get("wikibase_item")
            if item:
                found[item] = {"id": item, "label": page.get("title", ""), "description": page.get("description", ""),
                               "url": f"https://www.wikidata.org/wiki/{item}"}
    return list(found.values())


def gather(config: Config, client, wanted: list[str]):
    """All candidates from the named sources; a source that fails is reported and skipped."""
    steps = {
        "commons": lambda: commons_records(config, client, commons_titles(config, client)),
        "wikipedia": lambda: commons_records(config, client, wikipedia_titles(config, client), "wikipedia"),
        "openverse": lambda: openverse(config, client),
        "archive": lambda: archive(config, client),
        "url": lambda: direct_urls(config, client),
        "local": lambda: local(config, client),
        "video": lambda: permitted_videos(config, client),
    }
    for name in wanted:
        try:
            yield from steps[name]()
        except Exception as error:  # one broken source must not stop the rest
            logger.warning("{} failed: {}", name, error)
