# Namma Tiruvallur

A browser-based, walkable 3D Tiruvallur with consented local profiles. Currently a Phase 0 graybox: the layout is invented and the only profile is a sample.

- [Product requirements](docs/PRD.md)
- [Reference links](docs/reference-links.md)
- [Phase 0 status, baseline and open questions](docs/phase-0.md)

## Run it
Install [Godot 4.8](https://godotengine.org/download) with its web export templates, then either open `game/` in the editor and press Play, or:

```sh
mkdir -p build/web
godot --headless --path game --import
godot --headless --path game --export-release Web ../build/web/index.html
python3 -m http.server -d build/web 8060   # open http://localhost:8060/?stats
```

## Check it
```sh
godot --headless --path game --import
godot --headless --path game -s ../tools/check_game.gd
```

## Controls
WASD or arrows walk, Shift runs, drag looks, wheel zooms, click or tap the ground to walk there, E meets, R returns to start, F3 shows stats. Touch screens get a joystick.

## Layout
| Path | Contents |
|---|---|
| `game/` | Godot project |
| `schemas/` | Person and Place Dossier JSON schemas |
| `research/` | Queries used to gather data |
| `reference_only/` | Local research material. Ignored by git, never shipped |
| `provenance.md` | Source and licence ledger |
