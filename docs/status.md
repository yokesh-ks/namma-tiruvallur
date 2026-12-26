# Status (26 December 2026)

Earlier baseline and fact-check: [phase-0.md](phase-0.md).

## Built
| PRD phase | Done |
|---|---|
| 1 Research | Map data and candidate place list (`game/data/town.json`); partial dossiers for three landmarks |
| 2 MVP | Real streets and footprints, three landmarks with cards and pages, directory with search and deep links, WebGL fallback, touch controls, Met list |
| 3 Enrichment | Walk, idle and wave motion; afternoon, evening and night; generated ambience and footsteps with a toggle |
| 4 Template | Town config and landmark schemas, [fork guide](fork-guide.md) |

Download: about 9.7 MB gzipped, of a 10 MB budget.

## Not done, and why
| Item | Needs |
|---|---|
| Confirmed MVP boundary and hero landmarks | Your decision. Today: a draft 800 m around the temple |
| 8–15 real profiles | A consent owner, then participants. Only one labelled sample exists |
| Photoreal (T3) landmarks, photos, textures, signage | Permissioned video or your own photos. Shapes and colours are placeholders; religious structures stay plain blocks ([accuracy rules](accuracy-rules.md)) |
| Verified history | A local historian. Sources so far are Wikipedia and OpenStreetMap |
| Ratings and review signals | Google Places API key with billing |
| Real building heights and looks | Photos or survey data; heights are assumed where the map has none |
| Public site | Choice of host and domain; nothing has been deployed |
| Frame rate and load time on a phone | The Android test device |
| Tamil in the 3D view | A Tamil font, which may exceed the download budget (Tamil appears in the directory) |
| Smaller engine build | A custom export template; only about 0.3 MB of budget is left |
| Privacy notice, consent form, removal process | Drafts only: review and a named contact |
| Analytics, optional backend | Deferred; none is included |
| Parked vehicles, signage text, area expansion | Not started. Trees and lamps are decorative and generated in code |

Tap-to-walk routes around buildings and water; trees and lamp posts are not obstacles.

## Open questions
PRD section 15 is still open.
