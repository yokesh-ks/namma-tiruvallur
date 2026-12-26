"""One polite HTTP client: rate limit, retries, size and type guards, refused hosts."""
import time
from urllib.parse import urlsplit

import requests
from loguru import logger
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

# No personal or repository details until the owner approves a contact.
USER_AGENT = "landmark-resource-tool/1.0"
# Google Maps terms forbid collecting its imagery; photos there belong to their uploaders.
REFUSED = ("google.com", "google.co.in", "googleapis.com", "googleusercontent.com", "gstatic.com",
           "ggpht.com", "goo.gl", "maps.app.goo.gl")
MAX_BYTES = 40_000_000
IMAGE_TYPES = ("image/jpeg", "image/png", "image/webp", "image/tiff")


class Refused(Exception):
    pass


class Throttled(Exception):
    """The site asked us to slow down; stop and run again later."""


def check_url(url: str) -> str:
    parts = urlsplit(url)
    host = (parts.hostname or "").lower()
    if parts.scheme not in ("http", "https") or not host:
        raise Refused(f"not a web address: {url}")
    if any(host == h or host.endswith("." + h) for h in REFUSED) or host.startswith("google."):
        raise Refused(f"refused host (Google imagery is not collected): {host}")
    return url


def _check_throttle(response) -> None:
    if getattr(response, "status_code", 200) == 429:
        wait = response.headers.get("Retry-After", "a while")
        raise Throttled(f"rate limited by {urlsplit(response.url).hostname}; try again after {wait} seconds")


class Client:
    def __init__(self, gap_seconds: float = 1.5):
        self.gap = gap_seconds
        self._last: dict[str, float] = {}
        self.session = requests.Session()
        self.session.headers["User-Agent"] = USER_AGENT
        retry = Retry(total=4, backoff_factor=4, status_forcelist=(500, 502, 503, 504),
                      respect_retry_after_header=True, allowed_methods=("GET", "POST"))
        self.session.mount("https://", HTTPAdapter(max_retries=retry))
        self.session.hooks["response"].append(lambda r, **_: check_url(r.url) and None)

    def _wait(self, url: str) -> None:
        host = urlsplit(url).hostname
        pause = self._last.get(host, 0) + self.gap - time.monotonic()
        if pause > 0:
            time.sleep(pause)
        self._last[host] = time.monotonic()

    def json(self, url: str, **kwargs) -> dict:
        check_url(url)
        self._wait(url)
        method = self.session.post if "data" in kwargs else self.session.get
        response = method(url, timeout=120, **kwargs)
        _check_throttle(response)
        response.raise_for_status()
        return response.json()

    def image(self, url: str) -> bytes:
        check_url(url)
        self._wait(url)
        with self.session.get(url, timeout=120, stream=True) as response:
            _check_throttle(response)
            response.raise_for_status()
            kind = response.headers.get("Content-Type", "").split(";")[0].strip().lower()
            if kind not in IMAGE_TYPES:
                raise Refused(f"not an image: {kind or 'no content type'}")
            if int(response.headers.get("Content-Length", 0) or 0) > MAX_BYTES:
                raise Refused("file is too large")
            body = bytearray()
            for chunk in response.iter_content(65536):
                body += chunk
                if len(body) > MAX_BYTES:
                    raise Refused("file is too large")
        logger.debug("fetched {} bytes from {}", len(body), url)
        return bytes(body)
