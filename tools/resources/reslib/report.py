"""The HTML report (kept with the images, locally) and the Markdown source list (committed)."""
from collections import Counter

from jinja2 import Environment
from PIL import Image

from .models import Config, Status

USABLE = (Status.ACCEPTED, Status.LOW_QUALITY)

PAGE = """<!doctype html><meta charset="utf-8"><title>{{ config.name }}: resources</title>
<style>body{font:15px system-ui;margin:2em;max-width:70em}table{border-collapse:collapse}td,th{border:1px solid #ccc;padding:4px 8px;vertical-align:top}
.grid{display:flex;flex-wrap:wrap;gap:8px}figure{margin:0;width:240px}img{width:240px;height:180px;object-fit:contain;background:#eee}figcaption{font-size:12px}</style>
<h1>{{ config.name }}</h1>
<p>{% for status, n in counts.items() %}{{ status }}: {{ n }}{% if not loop.last %}, {% endif %}{% endfor %}</p>
<h2>Coverage by part</h2>
<table><tr><th>Part</th><th>பகுதி</th><th>Photos</th></tr>{% for part, files in coverage %}<tr style="background:hsl({{ [files|length, 4]|min * 30 }},70%,85%)"><td>{{ part.name }}</td><td>{{ part.name_ta }}</td><td>{{ files|length or "MISSING" }}</td></tr>{% endfor %}</table>
<h2>Coverage by source</h2><table><tr><th>Part</th>{% for s in source_names %}<th>{{ s }}</th>{% endfor %}</tr>{% for part, files in coverage %}<tr><td>{{ part.name }}</td>{% for s in source_names %}{% set n = files|selectattr("source", "equalto", s)|list|length %}<td style="background:hsl({{ [n, 4]|min * 30 }},70%,85%)">{{ n }}</td>{% endfor %}</tr>{% endfor %}</table>
<h2>Licences</h2><table><tr><th>Licence</th><th>Entries</th><th>Publishable</th></tr>{% for licence, n, ok in licences %}<tr><td>{{ licence }}</td><td>{{ n }}</td><td>{{ ok }}</td></tr>{% endfor %}</table>
<h2>Timeline</h2><table><tr><th>Year taken</th><th>Photos</th></tr>{% for year, rows in timeline %}<tr><td>{{ year }}</td><td>{% for r in rows %}{{ r.title }}{% if not loop.last %}; {% endif %}{% endfor %}</td></tr>{% endfor %}</table>
<h2>Where taken</h2>{% if dots %}<svg width="400" height="400" style="border:1px solid #ccc"><circle cx="200" cy="200" r="6" fill="red"/>{% for x, y, title in dots %}<circle cx="{{ x }}" cy="{{ y }}" r="4"><title>{{ title }}</title></circle>{% endfor %}</svg><p>Red: the landmark. 400 m to each edge, north up.</p>{% else %}<p>No photo carries a location.</p>{% endif %}
{% if wikidata %}<h2>Wikidata</h2><ul>{% for w in wikidata %}<li><a href="{{ w.url }}">{{ w.id }}</a> {{ w.label }}: {{ w.description }}</li>{% endfor %}</ul>{% endif %}
<h2>Contact sheet</h2><div class="grid">{% for r in usable %}<figure><img src="../webp/{{ stem(r) }}.webp" loading="lazy">
<figcaption><b>{{ r.title }}</b><br>{{ r.author }}, {{ r.licence }}<br>{{ r.width }}x{{ r.height }}, {{ r.parts|join(", ") or "unlabelled" }}{% if r.note %}<br>{{ r.note }}{% endif %}
{% if r.ocr %}<br>Text: {{ r.ocr|join(" | ") }}{% endif %}{% if r.transcript %}<br>Heard: {{ r.transcript }}{% endif %}</figcaption></figure>{% endfor %}</div>
<h2>Links only and failures</h2><ul>{% for r in others %}<li>{{ r.status.value }}: <a href="{{ r.page }}">{{ r.title }}</a> ({{ r.licence or "no licence stated" }}) {{ r.note }}</li>{% endfor %}</ul>
"""


def coverage(config: Config, records) -> list:
    usable = [r for r in records if r.status in USABLE]
    return [(part, [r for r in usable if part.id in r.parts]) for part in config.parts]


def licences(records) -> list:
    groups: dict[str, list] = {}
    for r in records:
        groups.setdefault(r.licence or "none stated", []).append(r)
    return [(name, len(rows), sum(r.publishable for r in rows)) for name, rows in sorted(groups.items())]


def timeline(records) -> list:
    years: dict[str, list] = {}
    for r in records:
        if r.status in USABLE:
            year = r.taken[:4] if r.taken[:4].isdigit() else "unknown"
            years.setdefault(year, []).append(r)
    return sorted(years.items())


def dots(config: Config, records, size: int = 400, reach_m: float = 400) -> list:
    scale = size / 2 / reach_m
    out = []
    for r in records:
        if r.gps and r.status in USABLE:
            east = (r.gps[1] - config.lon) * 108_400
            north = (r.gps[0] - config.lat) * 110_900
            if abs(east) <= reach_m and abs(north) <= reach_m:
                out.append((round(size / 2 + east * scale), round(size / 2 - north * scale), r.title))
    return out


def html(store, config: Config):
    records = store.manifest.records
    env = Environment(autoescape=True)
    env.globals["stem"] = lambda r: r.file.rsplit("/", 1)[-1].rsplit(".", 1)[0]
    page = env.from_string(PAGE).render(
        config=config, licences=licences(records), timeline=timeline(records), dots=dots(config, records),
        source_names=sorted({r.source for r in records}), wikidata=store.manifest.wikidata, counts=Counter(r.status.value for r in records), coverage=coverage(config, records),
        usable=[r for r in records if r.status in USABLE], others=[r for r in records if r.status not in USABLE])
    path = store.reports / "report.html"
    path.write_text(page)
    return path


def contact_sheet(store, columns: int = 5, cell: int = 320):
    files = [store.root / r.file for r in store.manifest.records if r.status in USABLE]
    if not files:
        return None
    rows = (len(files) + columns - 1) // columns
    sheet = Image.new("RGB", (columns * cell, rows * cell), "white")
    for i, path in enumerate(files):
        with Image.open(path) as image:
            thumb = image.convert("RGB")
        thumb.thumbnail((cell - 8, cell - 8))
        sheet.paste(thumb, (i % columns * cell + 4, i // columns * cell + 4))
    target = store.reports / "contact_sheet.jpg"
    sheet.save(target, quality=85)
    return target


def _cell(text: str) -> str:
    return " ".join(str(text).split()).replace("|", "/")


def markdown(store, config: Config) -> str:
    """Links, authors and licences only: nothing here is a copy of anyone's work."""
    lines = ["| Title | Author | Licence | Publishable | Taken | Parts | State |", "|---|---|---|---|---|---|---|"]
    for r in sorted(store.manifest.records, key=lambda r: (r.status.value, r.title)):
        page = r.page if r.source != "local" else ""
        title = f"[{_cell(r.title)}]({page.replace(' ', '%20')})" if page else _cell(r.title)
        lines.append(f"| {title} | {_cell(r.author)[:40]} | {_cell(r.licence) or 'none stated'} | "
                     f"{'yes' if r.publishable else 'no'} | {_cell(r.taken)} | "
                     f"{', '.join(r.parts)} | {r.status.value} |")
    missing = [part.name for part, files in coverage(config, store.manifest.records) if not files]
    lines += ["", "Parts with no usable photo: " + (", ".join(missing) if missing else "none") + "."]
    return "\n".join(lines) + "\n"
