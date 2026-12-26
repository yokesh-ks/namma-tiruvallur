# Use this for another town

The code has no town built in. Replace the data.

1. Fork the repository. Delete `game/data/*.json`, `research/dossiers/` and the rows about Tiruvallur in `provenance.md`.
2. Edit `research/town.config.json` (`schemas/town.schema.json`): name, the latitude and longitude to centre on, half the side of the area in metres, and a point on a road to start at. `start_yaw_deg`: 0 faces north, 90 west.
3. Fetch the map and build the town data. Keep the download in `reference_only/`, which git ignores.

   ```sh
   mkdir -p reference_only
   python3 tools/build_town.py --query > reference_only/query.ql
   curl --data-urlencode data@reference_only/query.ql -o reference_only/osm.json https://overpass-api.de/api/interpreter
   python3 tools/build_town.py
   ```

   For buildings OpenStreetMap lacks, see the README on Overture footprints.

4. Write `game/data/landmarks.json` (`schemas/landmark.schema.json`). `osm` is the `way/…` id of a building or water body found in `town.json`. Only write history you have read in a source, and cite it. Give every temple or religious structure `"model": "awaiting_reference"` until you have a reference for it: see [accuracy rules](accuracy-rules.md).
5. Write `game/data/people.json` (`schemas/person.schema.json`). Start with a clearly labelled sample. Add a real person only with recorded consent: see [consent form](consent-form.md) and [removal process](removal-process.md).
6. Change the name in `game/project.godot` and the text in `docs/privacy-notice.md`.
7. Run the checks and export, as in the [README](../README.md).

Keep the OpenStreetMap credit: the map data is under [ODbL](https://www.openstreetmap.org/copyright).

Limits: areas are square and flat, roads have default widths, and unmapped buildings simply do not appear. How full your town looks depends on how well OpenStreetMap covers it.
