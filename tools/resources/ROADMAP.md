# Roadmap

Built: search, download, duplicate and quality checks, WebP copies, labels, OCR, blurring, report with coverage heatmap,
licence table, coverage by source, transcription of recordings with part keywords, capture-year timeline, frames from local recordings, location map, Tamil and English part names, Wikidata link, full-text search.

## Not built yet

| Item | Waiting for |
|---|---|
| Duplicate scenes between videos, chapters and scene detection | Real recordings to tune on |
| YouTube as a source | A way to get videos that its terms allow |
| Mapillary source | A token from the owner |
| Flickr source | A key from the owner |
| Deity, history and ritual tags | A cited source for each tag |

## yokesh's list of additions, recorded and not built

| Area | Next (after the core) | Later (large effort) |
|---|---|---|
| Sources | Flickr, ASI, HR&CE and temple trust sites, historical collections (British Library, Rijksmuseum), Mapillary, satellite views (Bhuvan) | Community forums (not publishable unless licensed), drone footage with permission |
| Sound | Bells, chanting and music detection | Speaker separation |
| Time | Same view across years, change detection, festival tags | Before and after views |
| Temple knowledge | Deity form, architecture style, Divya Desam, festivals, legend: each only with a cited source | Inscription reading with an expert |
| Places | Facing direction per photo, map overlay | Route through the temple from video |
| Knowledge graph | Wikidata items for deity, saint and festival, spelling aliases | Graph database |
| Language | Better Tamil OCR, translation, alt text reviewed by a person | Audio descriptions |
| Search | Similar-picture search, filters | Public API |
| Standards | IIIF manifests, Dublin Core | LIDO, OAI-PMH, long-term preservation |
| People | Expert review screen | Crowd tagging with moderation |
| Records | Audit log, takedown process, periodic hash check | Off-site backup and recovery plan |
| Quality | Sharpness histogram, source freshness, manual OCR checks | |
| Publishing | Static gallery, contributing back to Wikimedia | Deep-zoom server, offline app |
| Safety | Sandboxed downloads, malware scan | Access control |
| Other formats | Plans, manuscripts, maps, panoramas, sound recordings | 3D models from photos |

Not planned unless needed: fine-tuned vision models, real-time ingestion, a mobile app, blockchain provenance, live-stream
analysis, full inscription OCR. Google Street View and Maps are on the list but are not collected.

## Suggested resources, checked 2026-12-26

| Resource | Checked | Licence | Note |
|---|---|---|---|
| [Inheritage API](https://github.com/Inheritage-Foundation/Inheritage-SDK-v1) | Exists | Code Apache 2.0, data stated CC BY 4.0 | Its list returned 612 sites; this temple is not among them |
| [IndicPhotoOCR](https://github.com/Bhashini-IITJ/IndicPhotoOCR) | Exists | MIT | Best candidate for Tamil signs. Pins its own torch and needs a 470 MB model and more, so over 1 GB. yokesh: wait for sign photos, then ask again |
| [Whisper](https://github.com/openai/whisper) | Exists | MIT | For videos |
| [indic-voice-pipeline](https://github.com/humancto/indic-voice-pipeline) | Exists, very small project | MIT | For videos |
| [video2images](https://pypi.org/project/video2images/) | Exists | MIT | For videos |
| [quickframe](https://pypi.org/project/quickframe/) | Exists | MIT | For videos |
| [viddup on PyPI](https://github.com/Pengfei-Kou/viddup) | Exists | MIT | Another project of the same name is GPL 2.0; use only this one |
| South India Temples GPS Directory | Not found under that name | Unknown | [A Tamil Nadu temple list](https://github.com/rajanand/tamilnadu-temples) exists with no licence seen; not used |

## The rest of yokesh's list (unverified)

Recorded as suggested. Existence, licence and coverage of this temple have **not** been checked.

| Area | Resources | Licence limit, as suggested |
|---|---|---|
| Heritage images and models | Met Museum, Cleveland Museum, a museum aggregator, Finna | Mostly CC0 or open |
| 3D heritage | Tirtha (NISER) | **Non-commercial** |
| Temple maps | GRID, Nityaradhya, Cultural Places of India (HDX), Overpass | CC0 or OpenStreetMap; Overpass is already used |
| Tamil text in pictures | Chitrapathak, Agaram | Check each model |
| Tamil text in pictures | Qwen-SEA-LION-OCR | **Non-commercial, research use** |
| Tamil speech | WhisTam, ADA-STT, Praxy-STT, Solai | Check each model |
| Video frames | simple-video-utils, video-helper, a scene extractor | Check each |
| Duplicates | imagededup, difPy, imgsim-py, dedup-image, imgDedup | Check each |
| Labelling | VisioFirm, auto_labeler, LabelLens, MagicLabel | Check each |

Images from any of these may be published only as their own licence allows.

## Known limits

- EasyOCR's Tamil model did not load here, so only English is read, and it found very little on these photos.
- Wikimedia limits downloads from a client with no contact address. Run `download` again later for the rest.
