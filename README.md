# Namma Tiruvallur

A browser-based, walkable 3D Tiruvallur with consented local profiles. Streets and building outlines come from OpenStreetMap. Buildings stay as ground outlines until verified; the main temple, its arch and the tank pavilion use openly licensed photos; and the only profile is a sample.

- [Product requirements](docs/PRD.md)
- [What is built and what is left](docs/status.md)
- [Accuracy rules for temples and religious structures](docs/accuracy-rules.md)
- [Use it for another town](docs/fork-guide.md)
- [Reference links](docs/reference-links.md)
- [Phase 0 status, baseline and open questions](docs/phase-0.md)

## Run it
Install [Godot 4.8](https://godotengine.org/download) with its web export templates, then either open `game/` in the editor and press Play, or:

```sh
mkdir -p build/web
godot --headless --path game --import
godot --headless --path game --export-release Web ../build/web/index.html
python3 tools/build_site.py            # no-3D directory at /directory/
python3 -m http.server -d build/web 8060   # open http://localhost:8060/?stats
```

## Refresh the map
The area is set in `research/town.config.json`. Run the query from `python3 tools/build_town.py --query`, save the result as `reference_only/osm.json`, then `python3 tools/build_town.py`. To fill in unmapped buildings, first save Overture footprints as `reference_only/overture_buildings.geojson` (`pip install overturemaps`, then `overturemaps download --bbox=west,south,east,north -f geojson -t building`). Map data © OpenStreetMap contributors, [ODbL](https://www.openstreetmap.org/copyright).

## Check it
```sh
godot --headless --path game --import
godot --headless --path game -s ../tools/check_game.gd
```

## Controls
WASD or arrows walk, Shift runs, drag looks, wheel zooms, click or tap the ground to walk there, E meets or reads about a landmark, R returns to start, F3 shows stats. Touch screens get a joystick.

## Layout
| Path | Contents |
|---|---|
| `game/` | Godot project |
| `schemas/` | Person and Place Dossier JSON schemas |
| `research/` | Queries used to gather data |
| `reference_only/` | Local research material. Ignored by git, never shipped |
| `provenance.md` | Source and licence ledger |

Research: [temple resources and gaps](docs/landmarks/veeraraghava-temple.md), [important places](docs/landmarks/index.md), [decisions](docs/decisions/README.md).
