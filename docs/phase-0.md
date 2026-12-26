# Phase 0 status (26 December 2026)

## Done
- Godot 4.8 project in `game/`, Compatibility renderer, single-threaded web export (no COOP/COEP headers needed).
- Graybox walkable scene (invented layout, not to scale) with one sample profile.
- Keyboard, mouse, tap-to-walk and touch joystick controls; meet prompt, profile card, "Met" list, return to start.
- `.github/workflows/web.yml` builds the web export on every push and uploads it as an artifact.
- Person and Place Dossier JSON schemas, Overpass query, provenance ledger, `reference_only/` ignored by git and outside the Godot project.

## Baseline
| Measure | Result | Budget |
|---|---|---|
| Download, gzip -9, all files | about 9.7 MB, of which the engine `.wasm` is 9.55 MB | 10 MB |
| Draw calls in the graybox | about 100 | none set |
| Frame rate, desktop Chrome | **not measured** (needs a real GPU) | 60 fps |
| Frame rate, low-end Android | **not measured** (needs the device) | 30 fps |

The stock engine leaves about 0.3 MB for all town content. Before Phase 2 either raise the 10 MB budget, build a smaller custom export template (disable unused engine modules), or both. A host must serve the files compressed for these numbers to hold.

To read the frame rate, add `?stats` to the URL or press F3.

## Not done
- Hosting: no host chosen.
- Places API key: needs a Google Cloud account with billing.
- Overpass query: written but not run.
- Directory fallback page and WebGL failure link (FR-5, FR-12): planned with the directory in Phase 2.
- Tamil text: needs a Tamil font in the build, which adds to the download.
- No pathfinding: tap-to-walk goes in a straight line and stops at walls.

## Needs a decision
PRD section 15 is still open: MVP boundary, hero landmarks, consent owner, backend, hosting and domain, reference Android device, UI language, video permission strategy, history depth.

## PRD fact-check
A spot check, not a full review.

| PRD says | Finding |
|---|---|
| Town population (2011) about 130,000 | [Wikipedia](https://en.wikipedia.org/wiki/Tiruvallur) gives 54,416 (also quotes 56,074). |
| Town area about 10.75 km² | Wikipedia gives 10.65 km². |
| Tiruttani Subramaniya temple as a candidate landmark | It is in Tiruttani, a different town, far outside a 1–2 km² Tiruvallur core. |
| Gazetteer: Chingleput District, Hemingway, 1906 | Not confirmed. The Chingleput district manual found is by C. S. Crole. The linked Archive.org volume is Tanjore. |
| Five-tier rajagopuram | [Wikipedia](https://en.wikipedia.org/wiki/Veeraraghava_Swamy_Temple) says both five and seven tiers. Count from a photo. |
| GlobalBuildingAtlas ESSD link | Contains `xxxx`; it is a placeholder. |
| TRELLIS 2 link | Points at the first TRELLIS. |
