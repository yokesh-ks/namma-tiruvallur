#!/usr/bin/env python3
"""Turn an Overpass result into the compact town data the game and directory read.

Usage: python3 tools/build_town.py [reference_only/osm.json]
       python3 tools/build_town.py --query   (print the Overpass query to run)
Settings come from research/town.config.json. Data is (c) OpenStreetMap contributors, ODbL.
"""
import json
import math
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = json.loads((ROOT / "research/town.config.json").read_text())
ORIGIN = CONFIG["origin"]
HALF = CONFIG["half_size_m"]

# Road widths in metres by OSM highway class. OSM rarely records widths here.
WIDTHS = {"primary": 11, "trunk_link": 8, "unclassified": 7, "residential": 5.5,
          "living_street": 4, "service": 3.5, "pedestrian": 4, "footway": 2,
          "path": 2, "track": 3}
RELIGIOUS = ("temple", "church", "mosque", "chapel", "shrine", "cathedral", "gurdwara", "synagogue", "monastery")
CATEGORY_KEYS = ("amenity", "shop", "office", "tourism", "historic", "leisure")


def project(lat, lon):
    """Local metres: x is east, z is south (Godot's -z is north)."""
    x = (lon - ORIGIN["lon"]) * 111320 * math.cos(math.radians(ORIGIN["lat"]))
    z = -(lat - ORIGIN["lat"]) * 110574
    return [round(x, 1), round(z, 1)]


def inside(p, margin=0):
    return abs(p[0]) <= HALF + margin and abs(p[1]) <= HALF + margin


def clip_line(points):
    """Split a polyline where it leaves the area, clamping the crossing points."""
    runs, run = [], []
    for a, b in zip(points, points[1:]):
        if inside(a) or inside(b):
            a2, b2 = ([max(-HALF, min(HALF, v)) for v in p] for p in (a, b))
            if not run:
                run = [a2]
            run.append(b2)
        elif run:
            runs.append(run)
            run = []
    if run:
        runs.append(run)
    return runs


def height_of(tags):
    for key, scale in (("height", 1.0), ("building:levels", 3.1)):
        try:
            return round(float(str(tags[key]).split()[0]) * scale, 1)
        except (KeyError, ValueError):
            pass
    return 4.0  # assumed single storey when unmapped


def category_of(tags):
    for key in CATEGORY_KEYS:
        if key in tags:
            return tags[key]
    return None


def build(elements):
    town = {"roads": [], "buildings": [], "water": [], "places": []}
    for e in sorted(elements, key=lambda e: (e["type"], e["id"])):
        tags = e.get("tags", {})
        geometry = [project(g["lat"], g["lon"]) for g in e.get("geometry", []) if g]
        ring = geometry[:-1] if len(geometry) > 2 and geometry[0] == geometry[-1] else geometry
        if tags.get("highway") in WIDTHS and e["type"] == "way":
            for run in clip_line(geometry):
                town["roads"].append({"class": tags["highway"], "name": tags.get("name", ""),
                                      "width": WIDTHS[tags["highway"]], "points": run})
        elif (tags.get("natural") == "water" or tags.get("landuse") in ("reservoir", "basin")):
            if len(ring) > 2 and all(inside(p) for p in ring):
                town["water"].append({"osm": f"way/{e['id']}", "points": ring})
        elif "building" in tags and len(ring) > 2 and all(inside(p) for p in ring):
            building = {"osm": f"way/{e['id']}", "height": height_of(tags), "points": ring}
            if tags.get("amenity") == "place_of_worship" or tags.get("building") in RELIGIOUS:
                building["worship"] = True  # never decorated: docs/accuracy-rules.md
            town["buildings"].append(building)

        category = category_of(tags)
        if "name" in tags and category and category not in CONFIG["skip_categories"]:
            if "lat" in e:
                lat, lon = e["lat"], e["lon"]
            else:
                b = e["bounds"]
                lat, lon = (b["minlat"] + b["maxlat"]) / 2, (b["minlon"] + b["maxlon"]) / 2
            x, z = project(lat, lon)
            if inside([x, z]):
                town["places"].append({
                    "id": f"{e['type']}-{e['id']}", "name": tags["name"], "name_ta": tags.get("name:ta", ""),
                    "category": category.replace("_", " "), "lat": round(lat, 6), "lon": round(lon, 6),
                    "x": x, "z": z})
    return town


def nearest_on_road(roads, target):
    best = None
    for road in roads:
        for a, b in zip(road["points"], road["points"][1:]):
            dx, dz = b[0] - a[0], b[1] - a[1]
            length = dx * dx + dz * dz
            t = 0 if not length else max(0, min(1, ((target[0] - a[0]) * dx + (target[1] - a[1]) * dz) / length))
            p = [a[0] + dx * t, a[1] + dz * t]
            d = math.dist(p, target)
            if best is None or d < best[0]:
                best = (d, [round(p[0], 1), round(p[1], 1)])
    return best[1]


def query():
    """The Overpass query for the configured origin and radius."""
    around = f'(around:{HALF},{ORIGIN["lat"]},{ORIGIN["lon"]})'
    selectors = [f'nwr{around}["name"]', f'way{around}["building"]', f'way{around}["highway"]',
                 f'way{around}["natural"="water"]', f'way{around}["landuse"~"reservoir|basin"]']
    return "[out:json][timeout:60];\n(\n" + "".join(f"  {s};\n" for s in selectors) + ");\nout body geom;\n"


def main():
    if sys.argv[1:] == ["--query"]:
        print(query(), end="")
        return
    source = Path(sys.argv[1] if len(sys.argv) > 1 else ROOT / "reference_only/osm.json")
    raw = json.loads(source.read_text())
    town = build(raw["elements"])
    start = nearest_on_road(town["roads"], project(**CONFIG["start_near"]))
    head = {"version": 1, "town": CONFIG["town"], "title": CONFIG["title"], "area_status": CONFIG["area_status"],
            "attribution": "Map data (c) OpenStreetMap contributors, ODbL 1.0",
            "extracted": raw.get("osm3s", {}).get("timestamp_osm_base", ""), "half_size": HALF,
            "start": {"x": start[0], "z": start[1], "yaw_deg": CONFIG["start_yaw_deg"]}}
    out = ROOT / "game/data/town.json"
    out.write_text(json.dumps(head | town, ensure_ascii=False, separators=(",", ":")) + "\n")
    print({k: len(v) for k, v in town.items()}, "start", start, out.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
