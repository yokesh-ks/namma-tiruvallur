# Landmark resource tool

Finds openly licensed photos of a landmark, downloads them, checks them and reports what is still missing.
Everything it saves goes under `reference_only/`, which git ignores. Only code and lists of links are committed.

## Set up

```bash
python3 -m venv reference_only/.venv
```
```bash
reference_only/.venv/bin/pip install -r tools/resources/requirements.txt
```

`requirements-ocr.txt` (Tamil and English signs) and `requirements-clip.txt` (suggested labels) are optional and large.

## Use

```bash
reference_only/.venv/bin/python tools/resources/cli.py all tools/resources/landmarks/veeraraghava-temple.toml
```

`search`, `download`, `analyse` and `report` run the steps one at a time. `--ocr` reads signs, `--clip` suggests labels,
`find --words "tank"` searches what was collected. The report also shows coverage, licences, a timeline, a map of
located photos and Wikidata candidates.
`--transcribe` writes down what is said near each video frame and labels the frame from it
(`requirements-speech.txt`).
`blur` writes copies with faces and number plates blurred, and `places` writes `docs/landmarks/index.md`.
Open `reference_only/landmarks/<id>/reports/report.html` to see the result.

For another landmark, copy the `.toml` file and change the name, position, search words, parts and labels.

## Rules

- Usable licences: CC0, CC BY, CC BY-SA, public domain, GODL-India and your own photos. Anything else is kept as a link only.
- Each entry has `publishable`: true only for a usable licence or recorded permission. Nothing else may reach the game or git.
- Video is not downloaded; YouTube's terms do not allow it. Recordings in your own folder, or listed under `videos` in the
  config with a licence or permission, give one sharp frame for each changed view. Put only your own recordings in the folder.
- Google Maps, Street View and other Google hosts are refused.
- The user agent carries no personal details.
- Originals are kept. WebP copies carry no EXIF, so no location travels with them.
- Blurring uses OpenCV's built-in detectors and misses things. Check by eye before publishing anything.

## Limits of the checks

- Near-duplicate: perceptual hashes 6 bits apart or fewer.
- Low quality: long side under 640 pixels, or Laplacian variance under 60.
- Labels come from the file's own title and categories, or from the `labels` table in the config.

## Test

```bash
reference_only/.venv/bin/python -m pytest tools/resources/tests -q
```
