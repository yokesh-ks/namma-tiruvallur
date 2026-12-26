# Product Requirements Document
## Namma Tiruvallur — A Realistic Walkable 3D Town of People and Stories

> Saved as written. Some figures and claims are unverified or wrong. See [phase-0.md](phase-0.md#prd-fact-check).

| Field | Value |
|---|---|
| **Document version** | 0.2 (supersedes v0.1) |
| **Date** | 26 December 2026 |
| **Status** | Draft for review |
| **Product name** | Namma Tiruvallur (alternates: Tiruvallur Nadakkalam, Tiruvallur People & Places) |
| **Platform** | Browser — desktop Chrome and mobile Chrome; Godot 4 web export |
| **Engine** | Godot 4.x, GDScript, Compatibility renderer |
| **Reference projects** | People of Bengaluru, People of Chennai, People of City, Chennai 3D, Chennai Open Source |
| **Realism target** | T2 hybrid with T3 hero landmarks |

---

## 1. Executive summary

Namma Tiruvallur is a free, browser-based, walkable 3D representation of Tiruvallur town where visitors can explore a recognisable reconstruction of the town core, discover landmarks, and meet real local people through consented profile cards. A searchable non-3D directory provides a fallback for low-end devices and WebGL failures.

The concept is validated by **People of Bengaluru** (the original) and **People of Chennai** (an open-source reimplementation with a reusable data schema and asset pipeline). Neither covers Tiruvallur, and both are stylised rather than realistic. This project differentiates through **local specificity**, **believable realism**, **consent-first profiles**, and a **Godot 4 web build** chosen for web export and future extensibility.

**The one-line test:** if a Tiruvallur resident opens the site and says *"that's my town, and that's my street"*, the goal is met.

---

## 2. Problem & opportunity

**Problem.** Tiruvallur's local identity — its streets, temples, shops, craftspeople, and institutions — is not represented in any interactive digital form. Existing 3D city projects are either metropolitan (Bengaluru, Chennai, Hong Kong), stylised toy worlds, or tourism/heritage-focused (CyArk, virtual walking tours). There is no walkable, people-first, realistic 3D town experience for a Tier-3 Tamil Nadu town.

**Opportunity.** The format is proven but not saturated. A compact, locally authentic Tiruvallur experience can:

- Give residents a sense of ownership and pride ("namma oor").
- Give visitors and diaspora a way to explore the town.
- Give local businesses and makers a discoverable profile.
- Serve as a reusable template for other small towns.

---

## 3. Goals & non-goals

### 3.1 Goals (v1)

1. Ship a **walkable 3D Tiruvallur** covering **1–2 km² of the town core**, with realistic proportions and recognisable landmarks.
2. Feature a **small, verified set of consented profiles** (target 8–15 people) discoverable by walking or via directory.
3. Model **3–5 recognisable Tiruvallur landmarks** at T3 quality, reconstructed from video/photogrammetry.
4. Deliver a **usable mobile experience** via a non-3D directory fallback.
5. Build a **per-place research dossier** combining current activity, visual evidence, and documented history for every hero landmark.
6. Establish a **reusable content pipeline** (profile schema, place dossier, consent flow, asset provenance) extensible to other towns.

### 3.2 Non-goals (v1)

- Full-town coverage or a 1:1 geographic replica.
- Survey-grade digital twin (T3 across the whole town is not viable for mobile web).
- Real-time multiplayer, chat, or user-generated content.
- A native mobile app.
- E-commerce, bookings, or payments for businesses.
- Driving/transit/weather systems (present in People of Chennai's production build).
- Support for C# or engines other than Godot 4.
- Publishing raw scraped reviews, images, or contact data.

---

## 4. Target users & personas

| Persona | Description | Primary need |
|---|---|---|
| **Local resident** | Lives in or near Tiruvallur; knows the town | See the town represented; find neighbours, shops, services |
| **Diaspora / visitor** | From Tiruvallur or visiting; desktop or phone | Explore and reconnect; discover people and landmarks |
| **Local business / maker** | Shopkeeper, artisan, professional | A discoverable profile and a link to their presence |
| **Curious outsider** | No prior connection | Understand what makes Tiruvallur distinct |
| **Low-end mobile user** | Mid/low-tier Android, limited data | Fast, usable access without 3D |
| **Researcher / contributor** | Local historian, student, volunteer | Reliable sources and a way to contribute verified information |

---

## 5. Success metrics

| Metric | v1 target | Measurement |
|---|---|---|
| Profiles published (consented, verified) | ≥ 8 | Content tracker |
| Landmarks at T3 quality | ≥ 3 | Content tracker |
| Hero landmarks with complete dossier (activity + visual + history) | 100% | Dossier audit |
| Web build initial download (3D route) | ≤ 10 MB gzipped | Build report |
| Directory fallback download | ≤ 200 KB, ≤ 2 s | Build report |
| Time to interactive (4G, mid Android) | ≤ 8 s | Lighthouse / manual |
| Frame rate, desktop Chrome | 60 fps at 1080p | Profiler |
| Frame rate, low-end Android | ≥ 30 fps | Manual device test |
| Session: profile opened | ≥ 40% of 3D sessions | Analytics event |
| Consent completeness | 100% of live profiles | Content audit |
| Crash / WebGL failure rate | < 5% of sessions | Error reporting + fallback trigger rate |
| Provenance completeness | 100% of shipped assets | Provenance ledger audit |

---

## 6. Scope & release phases

### Phase 0 — Foundation (weeks 1–3)

- Godot 4 project scaffold, Compatibility renderer, web export pipeline proven end-to-end.
- Minimal graybox walkable scene + one placeholder profile.
- Performance baseline on desktop Chrome and one low-end Android.
- Hosting with correct MIME types and headers.
- **Research tooling set up:** local `reference_only/` workspace, Places API key, Overpass query, dossier schema.

### Phase 1 — Research & content (weeks 2–6, overlapping)

- Candidate place list for the MVP bounding box.
- Per-place dossiers for hero candidates (activity, visual evidence, history with citations).
- Asset acquisition: CC0 packs, permissioned video, photogrammetry captures.
- Profile recruitment and consent collection.

### Phase 2 — MVP build (weeks 4–10)

- One compact Tiruvallur area with roads, blocks, and 3 T3 landmarks.
- 8–15 consented profiles with cards and directory.
- Touch controls, proximity interaction, "Met" list.
- Searchable directory fallback shipped as a separate route/page.
- Consent and provenance documentation complete.

### Phase 3 — Enrichment (post-MVP)

- Additional landmarks, street props, day/night lighting.
- Footstep audio and ambience; ambient sound toggle.
- Landmark detail pages with history and photo attribution.
- Optional backend for profile updates (static JSON first).
- Additional area expansion.

### Phase 4 — Template (future)

- Extract a town-agnostic content schema and build guide so other towns can fork.

---

## 7. Realism specification

### 7.1 Target tiers

| Tier | Definition | Method | Applies to |
|---|---|---|---|
| **T1 — Stylised** | Low-poly blocks, flat colours, People of Bengaluru/Chennai look | Extruded footprints + procedural facades | Rejected as the overall target |
| **T2 — Believable/realistic** | Correct building heights, real shopfront textures, realistic materials, good lighting | GIS footprints + PBR materials + baked lighting | **Town fabric (default)** |
| **T3 — Photoreal/hero** | Measured geometry, clean topology, photo-sourced PBR, high detail | Video reconstruction / photogrammetry / phone scan → retopo | **3–5 hero landmarks** |

**Decision:** ship a **T2 hybrid with T3 hero landmarks**. T3 across the whole town is not viable for mobile web (see Chennai 3D size envelope: a 3×3 km Kathipara area is 5,796 buildings; LOD0 alone is 22 MB).

### 7.2 Realism levers (in priority order)

1. **Correct proportions and heights** — wrong building heights break believability more than missing detail.
2. **Accurate hero landmarks** — the Veeraraghava rajagopuram, temple tank, market street, transit gateway.
3. **PBR materials and real colour palette** — plaster, tile, granite, painted concrete, not flat pastels.
4. **Lighting and atmosphere** — warm afternoon sun, soft shadows, distance haze.
5. **Signage and local text** — Tamil/English shop boards and street signs as decals.
6. **Street furniture and vegetation** — palms, coconut trees, kerbs, streetlights, parked two-wheelers.

### 7.3 Explicitly out of scope for realism

- Per-window interior detail.
- Realistic water simulation (the temple tank is modelled as a reflective plane, not simulated).
- Crowd simulation.
- Weather systems.

---

## 8. Functional requirements

### 8.1 3D exploration

| ID | Requirement | Priority |
|---|---|---|
| FR-1 | Render a walkable 3D scene of one compact Tiruvallur area in desktop and mobile Chrome via Godot web export. | P0 |
| FR-2 | Support WASD/arrow movement, Shift to run, mouse-drag look, wheel zoom; click/tap ground to walk. | P0 |
| FR-3 | Support touch: on-screen joystick, tap-to-move, tap-to-select. | P0 |
| FR-4 | Camera constrained to avoid clipping through buildings and leaving the playable area. | P0 |
| FR-5 | Loading screen with progress; WebGL2/WebAssembly failure shows a clear message and a link to the directory. | P0 |
| FR-6 | "Return to start" / respawn control. | P1 |
| FR-7 | Daytime lighting and fog tuned to a realistic warm palette. | P1 |
| FR-8 | Player character height 1.72 m, matching the Chennai Open Source reference. | P1 |

### 8.2 People & discovery

| ID | Requirement | Priority |
|---|---|---|
| FR-9 | Profile characters placed at defined locations; proximity prompt ("Press E / Tap to meet"). | P0 |
| FR-10 | Profile card shows name, role, affiliation, short bio, optional links, consent/verification badge. | P0 |
| FR-11 | Track "Met" state per session and show a visited-people list. | P1 |
| FR-12 | Searchable, filterable directory of all published profiles, accessible without 3D. | P0 |
| FR-13 | Directory entries deep-link to the profile in 3D where possible. | P2 |
| FR-14 | Character animations (idle/walk/wave) matched to movement state; animation speed synced to movement speed. | P1 |

### 8.3 Landmarks & content

| ID | Requirement | Priority |
|---|---|---|
| FR-15 | Model 3–5 Tiruvallur landmarks at T3, including at least one temple/gopuram element. | P0 |
| FR-16 | Each landmark has a name (EN/TA), short description, history note with citations, and photo attribution. | P0 |
| FR-17 | Landmark detail view accessible from the 3D scene and the directory. | P1 |
| FR-18 | Signage and shop fronts use locally appropriate names and Tamil/English text where legible. | P1 |
| FR-19 | Content is versioned in a manifest with provenance and licence fields per asset. | P0 |

### 8.4 Research & content acquisition

| ID | Requirement | Priority |
|---|---|---|
| FR-20 | Every candidate place has a **Place Dossier** before modelling decisions are made. | P0 |
| FR-21 | Dossiers combine current activity, visual evidence, and documented history with citations. | P0 |
| FR-22 | Hero landmarks are reconstructed from **permissioned or CC-licensed** video, or from in-house capture. | P0 |
| FR-23 | Scraped data is stored in a **gitignored `reference_only/`** folder and never shipped. | P0 |
| FR-24 | Only aggregate signals (rating, review count, themes) and shippable fields enter the dossier. | P0 |
| FR-25 | Every source is logged in the provenance ledger with URL, author, licence/permission, and date. | P0 |

### 8.5 Consent, privacy & moderation

| ID | Requirement | Priority |
|---|---|---|
| FR-26 | No real person is published without a recorded consent form (scope, duration, revocation). | P0 |
| FR-27 | Every profile displays a "verified / sample" indicator; sample data is clearly marked. | P0 |
| FR-28 | A documented removal process exists; removal takes effect within 48 hours. | P0 |
| FR-29 | No personal contact details are published without explicit opt-in. | P0 |
| FR-30 | Faces and number plates are masked in reference frames before they influence published assets. | P0 |
| FR-31 | Analytics are privacy-respecting and disclosed in a short privacy notice. | P1 |

### 8.6 Accessibility & fallbacks

| ID | Requirement | Priority |
|---|---|---|
| FR-32 | All profiles and landmarks are reachable through the non-3D directory. | P0 |
| FR-33 | Directory is keyboard-navigable and meets WCAG 2.1 AA for text contrast and focus states. | P1 |
| FR-34 | A reduced-motion / no-3D toggle is available on the landing page. | P1 |
| FR-35 | Pages degrade gracefully on slow connections (text-first, lazy 3D). | P1 |

---

## 9. Content & data model

### 9.1 Person schema

| Field | Type | Required | Notes |
|---|---|---|---|
| `id` | string | Yes | Stable slug |
| `name` | string | Yes | Public display name |
| `role` | string | Yes | e.g., "Artisan", "Shopkeeper", "Teacher" |
| `affiliation` | string | No | Business, institution, or area |
| `bio` | string | Yes | ≤ 280 characters |
| `spot` | object | Yes | Sidewalk ID or `{x, z}` coordinates |
| `look` | object | Yes | Character model/outfit selection |
| `links` | array | No | User-supplied URLs only |
| `consent` | object | Yes | Consent date, scope, expiry, verifier |
| `status` | enum | Yes | `sample` \| `verified` \| `archived` |
| `photo` | object | No | Attribution + licence if present |

### 9.2 Place Dossier schema

| Layer | Fields |
|---|---|
| **Identity** | `place_id`, `name_en`, `name_ta`, `aliases`, `category`, `coordinates` (lat/lon + UTM 44N) |
| **Current activity** | `rating`, `review_count`, `themes[]`, `photo_count` |
| **Visual evidence** | `places_photos`, `wikimedia_files[]`, `video_sources[]` (with permission status) |
| **History** | `summary`, `citations[]` (Gazetteer page, inscription, ASI list, news archive) |
| **Scoring** | `importance_score`, `cross_source_count`, `route_centrality`, `cultural_role`, `tier` (T2/T3) |
| **Provenance** | `source_ledger_ref` |

### 9.3 Landmark schema

Parallel to Person: `id`, `name`, `description`, `history_note`, `position`, `model_ref`, `photos[]` (with attribution), `provenance`.

### 9.4 Asset provenance ledger

Every imported asset records: source URL, licence, author, date, and what it was used for — even for CC0 packs.

---

## 10. Research & content acquisition pipeline

### 10.1 Source strategy

| Source | Signal | Access | Rights handling |
|---|---|---|---|
| **Google Places API** | Rating, review count, up to **5 reviews per place**, photo references | Official API; photos ~$7/1,000 | Legitimate; credit photographers where required |
| **OSM Overpass** | Named POIs, coordinates, footprints | Free API | ODbL; attribution |
| **Wikimedia Commons** | High-res geotagged photos | Free API | Check per-file licence (CC-BY attribution) |
| **YouTube** | Continuous spatial sequence, route order | `yt-dlp` for reference; permission/CC for published use | Permission log per video |
| **District tourism page** | Editorial landmark shortlist | Public web | Citation only |
| **Madras District Gazetteer (Chingleput, 1906)** | Historical backbone | Archive.org | Public domain |
| **ASI / State Archaeology** | Protected monument status | Public lists | Citation only |
| **Divya Prabandham / inscriptions** | Temple history, patronage | Published texts | Citation only |
| **News archives** | Renovations, festivals, infrastructure | Public archives | Citation only |
| **Commercial review APIs** | All reviews (local reference only) | Paid, scraping-based | `reference_only/` only; never shipped |

### 10.2 Important-place analysis workflow

1. **Candidate list** — Places API + Overpass for the MVP bounding box.
2. **Current-activity pull** — rating, review count, up to 5 reviews, photo references; optional local theme mining (aggregate only).
3. **Visual pull** — Places photos, Wikimedia, permissioned YouTube frames; frame extraction at 1–2 fps with blur filtering.
4. **Machine-assisted analysis** — CLIP captioning and clustering, zero-shot landmark classification, OCR for signage (Tamil + English).
5. **History pull** — for each hero candidate, write a short history note with citations.
6. **Score and tier** — importance score decides T3 hero vs T2 fabric.
7. **Dossier JSON** — shippable fields only.

### 10.3 Importance scoring rubric

| Signal | Weight | Measurement |
|---|---|---|
| Cross-source appearance | 0.25 | Distinct uploaders/authors mentioning the place |
| Photo / review volume | 0.25 | `user_ratings_total` and photo count |
| Uniqueness | 0.20 | Locally distinctive vs generic |
| Route centrality | 0.15 | Sequence position in tour videos |
| Cultural / event role | 0.15 | Editorial, festival, market-day mentions |

Score ≥ 3.5 → **hero (T3)**; 2–3.5 → **fabric (T2)**; < 2 → background or omitted.

### 10.4 Known candidate landmarks

- **Sri Veeraraghava Perumal Temple, Tiruvallur** — one of the 108 Divya Desams; five-tier east-facing rajagopuram; temple tank.
- **Tiruttani Arulmigu Subramaniya Swami Temple** — district tourism highlight; hilltop temple.
- **Market street / shopfront corridor** — to be confirmed from the candidate analysis.
- **Bus stand / railway station gateway** — transit identity anchor.

### 10.5 Local-only ground rules

- `reference_only/` is gitignored and excluded from export.
- Scraped contact fields (emails, phones, social profiles) are never copied into the manifest.
- Raw scraped reviews and images are never shipped.
- Every local pull is logged in `provenance.md`.

---

## 11. Technical architecture

### 11.1 Stack

| Layer | Choice |
|---|---|
| Engine | Godot 4.x |
| Language | GDScript only (C# cannot export to web) |
| Renderer | Compatibility (required for Godot 4 web export; WebAssembly + WebGL 2.0) |
| Export | Web static files (`.html`, `.wasm`, `.pck`, `.js`) |
| Hosting | Static host with correct MIME types for `.wasm` and `.pck` |
| Threading | Single-threaded by default; COOP/COEP headers only if threaded export is enabled |
| Data | Static JSON generated from the manifest; optional backend deferred to Phase 3 |
| Directory fallback | Static HTML/JS generated from the same manifest |

### 11.2 Scene structure (proposed)

- `Main.tscn` — bootstrap, loading, error handling, platform detection.
- `Town.tscn` — terrain, roads, blocks, landmarks, props.
- `Player.tscn` — character controller, camera rig, input map (keyboard + touch).
- `PeopleLayer.tscn` — instanced profile characters with proximity triggers.
- `UILayer.tscn` — HUD, profile cards, "Met" list, settings.
- `Data/` — `Person`, `Landmark`, and `PlaceDossier` resources, manifest loader.

### 11.3 Asset pipeline

| Need | Source | Licence | Action |
|---|---|---|---|
| Generic blocks | Quaternius Simple Buildings Pack | CC0 | Import FBX/OBJ; verify dependency edges; recolour to local palette |
| Characters | Quaternius rigged low-poly humans | CC0 | GLB import; animation retarget; outfit approach from People of Chennai |
| Palms / coconut | Palms and Coconut Trees Stylized | CC0 | FBX import; place along roads and landmark grounds |
| Trees | Low Poly Trees | CC0 | Convert BLEND → GLB |
| Town fabric | GlobalBuildingAtlas LoD1 + Google Open Buildings + Overture footprints | Open | Extrude, classify, assign materials |
| Height gap-fill | Sentinel-based height estimation (e.g. GeoFormer) | Open | Fill missing heights; ~3–5 m RMSE |
| Base mesh | `osm-to-godot` Godot 4 addon | Open | Native Godot 4 importer, LODs and colliders |
| Facade realism | Mapillary panoramas | Open | Ortho-rectify for shopfront textures |
| Hero landmarks | Video reconstruction (COLMAP/ODM/Meshroom) + phone scan | Permissioned | Retopo, re-texture, LOD |
| Hero props | TRELLIS 2 / Hunyuan3D single-image | Open | Statues, tea stalls, signage objects |
| Plot alignment | DILRMP cadastral DWG | Open | Street alignment and plot boundaries |

Curate, do not ship whole packs. Record provenance for every asset.

### 11.4 Video reconstruction workflow

1. Source permissioned/CC videos; record provenance.
2. Extract frames at 1–2 fps; filter blur and near-duplicates; mask sky, people, vehicles.
3. Run COLMAP sparse → dense → mesh → texture, or ODM/Meshroom.
4. Scale using known dimensions or OSM footprint; align to UTM 44N (EPSG:32644).
5. Clean up in Blender: decimate, retopo, UV, bake AO/normal/roughness, rebuild PBR materials.
6. Export GLB with meshopt/Draco; generate 3 LODs.
7. Integrate into Godot; test web export early.

### 11.5 Performance budgets

| Budget | Target |
|---|---|
| Initial download, 3D route | ≤ 10 MB gzipped |
| Directory fallback | ≤ 200 KB |
| Desktop frame rate | 60 fps at 1080p |
| Low-end Android frame rate | ≥ 30 fps |
| Mobile memory | ≤ 250 MB |
| Buildings per scene sector | Follow Chennai 3D LOD envelope (LOD0 22 MB / LOD1 7.6 MB / LOD2 2.8 MB for a 5,796-building area) |

Techniques: `MultiMeshInstance3D` for repeated props, texture atlases, LODs, occlusion/culling, meshopt/Draco compression.

### 11.6 Risk fallbacks

- If frame rate < 30 fps on mobile, auto-suggest the directory fallback.
- If WebGL2 fails, show a clear message and link to the directory.
- If a landmark reconstruction fails, fall back to an OSM-extruded T2 massing.

---

## 12. Consent, privacy & legal

### 12.1 Consent

- Written/recorded consent per person: scope, duration, revocation, verifier.
- Sample data is clearly labelled until real people opt in (following the People of Chennai approach).
- Removal takes effect within 48 hours.

### 12.2 Copyright and licences

- CC0 packs: no attribution required, but logged anyway.
- CC-BY: attribution in the ledger and on the landmark detail page.
- YouTube: permissioned or CC-licensed only for published derivations; `yt-dlp` for local reference only.
- Google Maps: no bulk downloading or dataset-building for published products; Places API is the legitimate route.
- Google Earth 3D imagery: reference only, never shipped.
- Faces and number plates masked in reference frames.

### 12.3 Privacy

- No personal contact details published without explicit opt-in.
- Privacy-respecting analytics with a short public notice.
- Scraped contact fields quarantined in `reference_only/` and never shipped.

---

## 13. Dependencies & assumptions

- Godot 4 web export toolchain (export templates) installed and stable for the chosen version.
- At least 8 local participants consent within the MVP window; otherwise launch with labelled sample profiles.
- Local reference photos and permissioned videos of Tiruvallur landmarks are obtainable.
- Hosting can set custom headers if threaded builds are used.
- A low-end Android test device is available for performance validation.
- Mapillary coverage in Tiruvallur is audited before planning around it.
- TNGIS access may be restricted; OSM + Open Buildings + GlobalBuildingAtlas are the primary fallback.

---

## 14. Risks & mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| WebGL2/WebAssembly fails on some devices | Medium | High | Detect early; clear fallback to directory; error telemetry |
| Low-end mobile performance below target | Medium | High | Budgets, LODs, instancing; auto-suggest directory |
| OSM coverage sparse in Tiruvallur | High | Medium | GlobalBuildingAtlas + Google Open Buildings as primary; manual trace for core |
| No suitable Dravidian temple model | High | Medium | Video/photogrammetry reconstruction; budget for custom modelling |
| Insufficient consented profiles | Medium | Medium | Labelled sample data; extend consent window |
| Video reconstruction quality poor (motion blur, occlusion) | Medium | Medium | Prefer drone/slow footage; mask moving objects; fallback to T2 massing |
| Permission not granted for key videos | Medium | Medium | CC-licensed search; own-capture fallback |
| Scraped data leaks into shipped build | Low | High | `reference_only/` gitignored and export-excluded; manifest audit |
| Asset licence or provenance gaps | Low | Medium | Provenance ledger; legal review before launch |
| Scope creep toward full-town or T3-everywhere | Medium | Medium | Explicit tiers and non-goals; Phase gates |
| Privacy/consent lapse for a published person | Low | High | Documented revocation process; 48-hour removal SLA |

---

## 15. Open questions

1. **MVP boundary** — confirm the proposed **temple tank → NH junction corridor** (~1–2 km²).
2. **Hero landmark list** — confirm the top 3–5 from the Place Dossier analysis.
3. **Consent owner** — who runs the consent and verification process, and on what legal basis?
4. **Backend at MVP** — static JSON acceptable until Phase 3?
5. **Hosting and domain** — which host, which domain?
6. **Reference low-end device** — which Android model is the performance target?
7. **Language** — Tamil primary, English, or bilingual UI?
8. **Video permission strategy** — outreach first, or own-capture first?
9. **History depth** — how long should each landmark history note be, and who verifies it?

---

## 16. Acceptance criteria (MVP)

- [ ] Walkable 3D scene loads in desktop Chrome and a low-end Android within budget.
- [ ] 3+ landmarks at T3 and 8+ profiles are discoverable in 3D and in the directory.
- [ ] Every hero landmark has a complete Place Dossier (activity + visual + history with citations).
- [ ] Every live profile has recorded consent and verification status.
- [ ] Directory fallback works with 3D disabled and on WebGL failure.
- [ ] Touch, keyboard, and mouse controls all function.
- [ ] Asset provenance ledger is complete and reviewed.
- [ ] No scraped data or raw reviews exist in the shipped build.
- [ ] Privacy notice, removal process, and analytics disclosure are published.
- [ ] Performance metrics meet or explain deviations from targets.

---

## 17. Appendices

### A. Quick reference — key facts

| Fact | Value |
|---|---|
| Tiruvallur town area | ~10.75 km² |
| Population (2011) | ~130,000 |
| MVP core | 1–2 km² |
| Hero temple | Sri Veeraraghava Perumal Temple (108 Divya Desams), 5-tier rajagopuram |
| District history source | Madras District Gazetteers: Chingleput District (Hemingway, 1906) |
| Coordinate system | UTM zone 44N (EPSG:32644) |
| Places API review limit | 5 per place |
| Places photo price | ~$7 per 1,000 |
| OSM sparsity example | Manavalanagar: 41 buildings over 2.42 km² |

### B. Reference projects

- People of Bengaluru — stylised 3D city, archetype characters, Supabase profiles.
- People of Chennai — Three.js + TypeScript + Vite; `Person` schema; Quaternius characters; landmarks incl. gopuram and temple tank.
- People of City — open engine foundation (React/Three.js; architectural reference only).
- Chennai 3D — OSM → glTF → 3D Tiles, 3 LODs, 5,796 buildings at Kathipara.
- Chennai Open Source — UTM 44N, 246 sectors, 1.72 m character, touch controls, local save.

### C. Glossary

- **T2 / T3** — realism tiers defined in §7.
- **Place Dossier** — per-place research file (identity, activity, visual, history, score).
- **Provenance ledger** — source/licence log for all assets.
- **Directory fallback** — non-3D searchable profile/landmark list.

---

**Next step:** confirm the MVP boundary, hero landmark list, and consent owner to lock Phase 0 scope.
