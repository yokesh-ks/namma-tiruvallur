# Provenance ledger

Every shipped asset and every local research pull gets a row (PRD sections 9.4 and 10.5).

| Date | Item | Source URL | Author | Licence / permission | Used for |
|---|---|---|---|---|---|
| 2026-12-26 | Godot Engine 4.8 runtime and default font | https://godotengine.org/license | Godot contributors and third parties | MIT and bundled third-party licences | Web build |

| 2026-12-26 | Streets, building footprints, water body and place names within 800 m of the temple (`game/data/town.json`) | https://www.openstreetmap.org/ via https://overpass-api.de/ (`research/overpass/core.overpassql`) | OpenStreetMap contributors | [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/), credit required | Town layout |
| 2026-12-26 | Landmark history notes, summarised in our own words (`game/data/landmarks.json`) | https://en.wikipedia.org/wiki/Veeraraghava_Swamy_Temple | Wikipedia contributors | CC BY-SA 4.0, credit and link on each landmark | Landmark cards and pages |
| 2026-12-26 | Building footprints missing from OpenStreetMap, simplified and filtered (`game/data/footprints.json`) | https://docs.overturemaps.org/attribution/ (`overturemaps download -t building`) | Google Open Buildings, distributed by Overture Maps Foundation | CC BY 4.0 (Google); Overture buildings theme ODbL; credit required | Town buildings |

Geometry is generated in code from the map data. No third-party models, textures or audio are included yet.
| 2026-12-26 | Shape of the temple, entrance hall, tower and tank (`game/scripts/temple.gd`), modelled by looking at photos; no image is included | Wikimedia Commons, listed in `docs/temple-reference.md` | Ssriram mt, Rajeev Nair, VasuVR, Saravanandarling | CC BY-SA 3.0 / 4.0, CC BY 2.0 / 4.0, credit required | Temple and tank model |
| 2026-12-26 | Photo textures of the arch and east entrance (`game/data/photos/`) | https://commons.wikimedia.org/wiki/File:Tiruvallur_temple1.jpg and File:Tiruvallur7.jpg | Ssriram mt | CC BY-SA 4.0, credit and share alike | Temple and arch faces |
