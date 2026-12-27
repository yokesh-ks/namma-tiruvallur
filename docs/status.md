# Status (27 December 2026)

Earlier baseline and fact-check: [phase-0.md](phase-0.md).

## Built
| PRD phase | Done |
|---|---|
| 1 Research | Map data and candidate place list (`game/data/town.json`); partial dossiers for three landmarks |
| 2 MVP | Real streets and ground outlines, three landmarks with cards and pages, directory with search and deep links, WebGL fallback, touch controls, Met list |
| 3 Enrichment | Walk, idle and wave motion; afternoon, evening and night; generated ambience and footsteps with a toggle |
| 4 Template | Town config and landmark schemas, [fork guide](fork-guide.md) |

Download: about 9.7 MB gzipped, of a 10 MB budget.

## Not done, and why
| Item | Needs |
|---|---|
| Confirmed MVP boundary and hero landmarks | Your decision. Today: a draft 800 m around the temple |
| 8–15 real profiles | A consent owner, then participants. Only one labelled sample exists |
| Full temple model | Your own photos or video, and measurements ([survey checklist](survey-checklist.md)). Today: photographed front faces and plain walls ([accuracy rules](accuracy-rules.md)) |
| Verified history | A local historian. Sources so far are Wikipedia and OpenStreetMap |
| Ratings and review signals | Not pursued; the Places API is skipped ([decision 006](decisions/006-no-places-api.md)) |
| Buildings and shops | Flat outlines until someone measures or photographs them (`game/data/verified.json`) |
| Public site | Choice of host and domain; nothing has been deployed |
| Frame rate and load time on a phone | The Android test device |
| Tamil in the 3D view | A Tamil font, which may exceed the download budget (Tamil appears in the directory) |
| Smaller engine build | A custom export template; only about 0.3 MB of budget is left |
| Privacy notice, consent form, removal process | Drafts only: review and a named contact |
| Analytics, optional backend | Deferred; none is included |
| Signage text, area expansion | Not started. No cars, trees or lamps, by decision ([007](decisions/007-verified-only.md), [008](decisions/008-no-objects.md)) |

Tap-to-walk routes around water and solid structures.

## Open questions
PRD section 15 is still open.
