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


def simplify(ring, tolerance=0.7):
    """Drop corners that barely change the outline, to keep the download small."""
    ring = list(ring)
    while len(ring) > 4:
        def offset(i):
            a, p, c = ring[i - 1], ring[i], ring[(i + 1) % len(ring)]
            length = math.dist(a, c) or 1e-9
            return abs((c[0] - a[0]) * (a[1] - p[1]) - (a[0] - p[0]) * (c[1] - a[1])) / length
        flattest = min(range(len(ring)), key=offset)
        if offset(flattest) > tolerance:
            break
        del ring[flattest]
    return ring


def contains(ring, p):
    hit = False
    for a, b in zip(ring, ring[1:] + ring[:1]):
        if (a[1] > p[1]) != (b[1] > p[1]) and p[0] < a[0] + (p[1] - a[1]) / (b[1] - a[1]) * (b[0] - a[0]):
            hit = not hit
    return hit


def crosses_road(ring, segments):
    """True if a road centre line runs through or into the outline."""
    def turn(a, b, c):
        return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    low_x, high_x = min(p[0] for p in ring), max(p[0] for p in ring)
    low_z, high_z = min(p[1] for p in ring), max(p[1] for p in ring)
    for a, b in segments:
        if max(a[0], b[0]) < low_x or min(a[0], b[0]) > high_x or max(a[1], b[1]) < low_z or min(a[1], b[1]) > high_z:
            continue
        if contains(ring, a) or contains(ring, b):
            return True
        if any(turn(a, b, c) * turn(a, b, d) < 0 and turn(c, d, a) * turn(c, d, b) < 0
               for c, d in zip(ring, ring[1:] + ring[:1])):
            return True
    return False


def footprints(source, town):
    """Buildings that OpenStreetMap lacks, from an Overture GeoJSON download.

    Each row is [height, x0, z0, dx1, dz1, ...] in half metres. Heights are not in the
    source: they are assumed, one or two storeys, and fixed per building.
    """
    segments = [s for road in town["roads"] for s in zip(road["points"], road["points"][1:])]
    keep_out = [w["points"] for w in town["water"]] + [b["points"] for b in town["buildings"]] + CONFIG.get("keep_clear", [])
    rows = []
    for feature in json.loads(source.read_text())["features"]:
        properties = feature["properties"]
        if properties["sources"][0]["dataset"] == "OpenStreetMap" or feature["geometry"]["type"] != "Polygon":
            continue
        ring = [project(lat, lon) for lon, lat in feature["geometry"]["coordinates"][0][:-1]]
        if len(ring) < 3 or not all(inside(p) for p in ring):
            continue
        ring = simplify(ring)
        centre = [sum(p[i] for p in ring) / len(ring) for i in (0, 1)]
        area = abs(sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1]))) / 2
        if area < 12 or any(contains(shape, centre) for shape in keep_out) or crosses_road(ring, segments):
            continue
        seed = int(abs(centre[0] * 7 + centre[1] * 13))
        height = 6.5 if area > 60 and seed % 5 < 2 else 3.5
        row, last = [round(height * 2)], (0, 0)
        for p in ring:
            point = (round(p[0] * 2), round(p[1] * 2))
            row += [point[0] - last[0], point[1] - last[1]]
            last = point
        rows.append(row)
    return sorted(rows)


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
    extra = ROOT / "reference_only/overture_buildings.geojson"
    if extra.exists():
        rows = footprints(extra, town)
        out = ROOT / "game/data/footprints.json"
        out.write_text(json.dumps({"attribution": "Google Open Buildings (CC BY 4.0) via Overture Maps (ODbL)",
                                   "rows": rows}, separators=(",", ":")) + "\n")
        print(len(rows), "extra buildings,", out.stat().st_size, "bytes")


if __name__ == "__main__":
    main()
