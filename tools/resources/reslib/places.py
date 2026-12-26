"""Important places around a point, from OpenStreetMap (ODbL), as a Markdown list."""
import math

OVERPASS = "https://overpass-api.de/api/interpreter"
SELECTORS = [
    '["amenity"~"^(post_office|townhall|courthouse|police|fire_station|bus_station|library|public_building|place_of_worship|hospital|college|school)$"]',
    '["office"="government"]',
    '["building"~"^(government|public|civic|temple|train_station)$"]',
    '["railway"~"^(station|halt)$"]',
]
GROUPS = ["Government offices and courts", "Post offices", "Railway and bus stations", "Police and fire",
          "Temples and other places of worship", "Hospitals", "Schools, colleges and libraries", "Other public buildings"]


def group_of(tags: dict) -> str:
    amenity = tags.get("amenity", "")
    if tags.get("railway") in ("station", "halt") or amenity == "bus_station" or tags.get("building") == "train_station":
        return GROUPS[2]
    if amenity == "post_office":
        return GROUPS[1]
    if tags.get("office") == "government" or amenity in ("townhall", "courthouse") or tags.get("building") == "government":
        return GROUPS[0]
    if amenity in ("police", "fire_station"):
        return GROUPS[3]
    if amenity == "place_of_worship" or tags.get("building") == "temple":
        return GROUPS[4]
    if amenity == "hospital":
        return GROUPS[5]
    if amenity in ("school", "college", "library"):
        return GROUPS[6]
    return GROUPS[7]


def fetch(client, lat: float, lon: float, radius_m: int) -> list[dict]:
    around = f"(around:{radius_m},{lat},{lon})"
    query = "[out:json][timeout:120];(" + "".join(f"nwr{around}{s};" for s in SELECTORS) + ");out tags center;"
    return client.json(OVERPASS, data={"data": query})["elements"]


def markdown(elements: list[dict], lat: float, lon: float, radius_m: int) -> str:
    groups: dict[str, list] = {name: [] for name in GROUPS}
    for element in elements:
        tags = element.get("tags", {})
        at = element.get("center", element)
        metres = math.hypot((at["lat"] - lat) * 110_900, (at["lon"] - lon) * 108_400)
        name = tags.get("name:en") or tags.get("name") or "(no name in the map)"
        groups[group_of(tags)].append((round(metres), name, f"{element['type']}/{element['id']}"))
    lines = ["# Important places", "",
             f"From OpenStreetMap (© OpenStreetMap contributors, ODbL), within {radius_m / 1000:g} km of the temple. "
             "Listed, not researched or verified. The map may be incomplete.", ""]
    for title in GROUPS:
        rows = sorted(groups[title])
        lines += [f"## {title} ({len(rows)})", ""]
        if not rows:
            lines += ["None in the map.", ""]
            continue
        lines += ["| Name | Metres from temple | Map entry | Researched |", "|---|---|---|---|"]
        lines += [f"| {n.replace('|', '/')} | {m} | [{i}](https://www.openstreetmap.org/{i}) | no |" for m, n, i in rows]
        lines.append("")
    return "\n".join(lines)
