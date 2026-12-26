#!/usr/bin/env python3
"""Write the no-3D directory (FR-12, FR-32, FR-33) from the same data the game reads.

Usage: python3 tools/build_site.py  ->  build/web/directory/index.html
"""
import json
import re
from html import escape
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "game/data"
OUT = ROOT / "build/web/directory"

STYLE = """
body{margin:0 auto;max-width:46rem;padding:1rem;font:1rem/1.5 system-ui,sans-serif;color:#1d1a17;background:#fdfbf7}
a{color:#7a2e12}
:focus-visible{outline:3px solid #1457b8;outline-offset:2px}
.skip{position:absolute;left:-999px}.skip:focus{left:1rem;top:1rem;background:#fff;padding:.5rem}
input,select{font:inherit;padding:.5rem;border:1px solid #6b635b;border-radius:4px}
ul{list-style:none;padding:0}
li{border-top:1px solid #d8d0c4;padding:.75rem 0}
h3{margin:0;font-size:1.05rem}
p{margin:.25rem 0}
.badge{display:inline-block;border:1px solid #1d1a17;border-radius:3px;padding:0 .4rem;font-size:.8rem;font-weight:600}
footer{margin-top:2rem;font-size:.9rem}
"""

SCRIPT = """
const q=document.getElementById('q'),k=document.getElementById('kind'),n=document.getElementById('count');
function apply(){let shown=0;const term=q.value.trim().toLowerCase();
for(const li of document.querySelectorAll('li[data-kind]')){
const ok=(!k.value||li.dataset.kind===k.value)&&li.textContent.toLowerCase().includes(term);
li.hidden=!ok;if(ok)shown++;}
n.textContent=shown+' shown';}
document.getElementById('search').hidden=false;
q.addEventListener('input',apply);k.addEventListener('change',apply);apply();
"""


def publishable(person):
    """Same rule as people_layer.gd (FR-26, FR-27)."""
    if person.get("status") == "sample":
        return True
    consent = person.get("consent")
    return (person.get("status") == "verified" and isinstance(consent, dict)
            and all(k in consent for k in ("date", "scope", "expiry", "verifier")))


def see_in_3d(item_id, name, prefix="../"):
    return f'<p><a href="{prefix}index.html?at={escape(item_id)}">See {escape(name)} in 3D</a></p>'


def person_item(person):
    badge = "SAMPLE PROFILE, not a real person" if person["status"] == "sample" else "Verified, published with consent"
    where = " · ".join(filter(None, [person["role"], person.get("affiliation", "")]))
    return (f'<li data-kind="person" id="{escape(person["id"])}"><h3>{escape(person["name"])}</h3>'
            f'<p>{escape(where)}</p><p class="badge">{badge}</p><p>{escape(person["bio"])}</p>'
            f'{see_in_3d(person["id"], person["name"])}</li>')


def place_item(place):
    tamil = f' · <span lang="ta">{escape(place["name_ta"])}</span>' if place.get("name_ta") else ""
    osm = place["id"].replace("-", "/", 1)
    return (f'<li data-kind="place" id="{escape(place["id"])}"><h3>{escape(place["name"])}{tamil}</h3>'
            f'<p>{escape(place["category"])} · <a href="https://www.openstreetmap.org/{escape(osm)}">map entry</a></p>'
            f'{see_in_3d(place["id"], place["name"])}</li>')


def page(title, body, extra_head=""):
    return (f'<!doctype html>\n<html lang="en"><head><meta charset="utf-8">'
            f'<meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<title>{escape(title)}</title><style>{STYLE}</style>{extra_head}</head><body>{body}</body></html>\n')


def source_list(sources):
    return "".join(f'<li><a href="{escape(s["url"])}">{escape(s["title"])}</a> ({escape(s["licence"])}, read {escape(s["accessed"])})</li>'
                   for s in sources)


def landmark_item(mark):
    tamil = f' · <span lang="ta">{escape(mark["name_ta"])}</span>' if mark.get("name_ta") else ""
    return (f'<li data-kind="landmark" id="{escape(mark["id"])}"><h3><a href="landmark-{escape(mark["id"])}.html">'
            f'{escape(mark["name"])}</a>{tamil}</h3><p>{escape(mark["description"])}</p>'
            f'{see_in_3d(mark["id"], mark["name"])}</li>')


def landmark_page(mark, title):
    tamil = f'<p lang="ta">{escape(mark["name_ta"])}</p>' if mark.get("name_ta") else ""
    check = "" if mark["verified"] else '<p class="badge">UNVERIFIED: not yet checked by a local historian</p>'
    photos = "".join(f'<li>{escape(p["attribution"])}, {escape(p["licence"])}</li>' for p in mark["photos"])
    notes = f'<h2>Notes</h2><p>{escape(mark["notes"])}</p>' if mark.get("notes") else ""
    body = (f'<p><a href="index.html">Back to the {escape(title)}</a></p><main><h1>{escape(mark["name"])}</h1>{tamil}{check}'
            f'<p>{escape(mark["description"])}</p><h2>History</h2><p>{escape(mark["history"])}</p>{notes}'
            f'<h2>Sources</h2><ul>{source_list(mark["sources"])}</ul><h2>Photos</h2>'
            + (f"<ul>{photos}</ul>" if photos else "<p>No photos yet.</p>")
            + f'{see_in_3d(mark["id"], mark["name"])}</main>')
    return page(f'{mark["name"]} · {title}', body)


def privacy_page(title):
    """The draft notice in docs/privacy-notice.md, published with the directory (FR-31)."""
    lines, items = [], []
    for line in (ROOT / "docs/privacy-notice.md").read_text().splitlines():
        if line.startswith("- "):
            items.append(f"<li>{escape(plain(line[2:]))}</li>")
            continue
        if items:
            lines.append(f'<ul>{"".join(items)}</ul>')
            items = []
        if line.startswith("# "):
            lines.append(f"<h1>{escape(line[2:])}</h1>")
        elif line:
            lines.append(f"<p>{escape(plain(line))}</p>")
    return page(f"Privacy · {title}", f'<p><a href="index.html">Back to the {escape(title)}</a></p><main>{"".join(lines)}</main>')


def plain(text):
    """Drop Markdown links and their "see ..." asides, which point at repository files."""
    return re.sub(r" \(see [^()]*\([^()]*\)\)", "", text)


def section(title, items, empty):
    listing = f'<ul>{"".join(items)}</ul>' if items else f"<p>{escape(empty)}</p>"
    return f"<h2>{escape(title)}</h2>{listing}"


def build():
    town = json.loads((DATA / "town.json").read_text())
    people = [p for p in json.loads((DATA / "people.json").read_text())["people"] if publishable(p)]
    places = sorted(town["places"], key=lambda p: p["name"].lower())
    title = f'{town["title"]} directory'
    landmarks = json.loads((DATA / "landmarks.json").read_text())["landmarks"]
    body = (
        '<a class="skip" href="#main">Skip to the list</a>'
        f'<header><h1>{escape(title)}</h1><p>Everything in the 3D town, without 3D.</p>'
        '<p><a href="../index.html">Open the 3D town</a> (about 10 MB)</p></header>'
        f'<p>{escape(town["area_status"])}</p>'
        '<form id="search" role="search" onsubmit="return false" hidden>'
        '<label for="q">Search</label> <input id="q" type="search"> '
        '<label for="kind">Show</label> <select id="kind"><option value="">Everything</option>'
        '<option value="person">People</option><option value="landmark">Landmarks</option><option value="place">Places</option></select> '
        '<span id="count" role="status"></span></form>'
        '<main id="main">'
        + section("People", [person_item(p) for p in people], "No profiles yet.")
        + section("Landmarks", [landmark_item(m) for m in landmarks], "No landmarks yet.")
        + section("Places", [place_item(p) for p in places], "No places yet.")
        + '</main><footer><p>Map data © <a href="https://www.openstreetmap.org/copyright">OpenStreetMap contributors</a>, '
        f'ODbL 1.0. Extracted {escape(town["extracted"][:10])}. 3D building outlines also from <a href="https://sites.research.google/open-buildings/">Google Open Buildings</a> (CC BY 4.0) via <a href="https://docs.overturemaps.org/attribution/">Overture Maps</a>.</p><p><a href="privacy.html">Privacy notice (draft)</a></p></footer>'
        f"<script>{SCRIPT}</script>"
    )
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "index.html").write_text(page(title, body))
    (OUT / "privacy.html").write_text(privacy_page(title))
    for mark in landmarks:
        (OUT / f'landmark-{mark["id"]}.html').write_text(landmark_page(mark, title))
    size = sum(f.stat().st_size for f in OUT.rglob("*.html"))
    if size > 200_000:  # PRD section 11.5
        raise SystemExit(f"directory is {size} bytes, over the 200 KB budget")
    print(f"directory: {len(people)} people, {len(landmarks)} landmarks, {len(places)} places, {size} bytes")


if __name__ == "__main__":
    build()
