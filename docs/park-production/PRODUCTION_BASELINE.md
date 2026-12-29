# Ride Sim — production baseline and Grok collaboration (29 December 2026)

**Active development reference:** flamingo-land-production-review, from commit f6ca77c90f2f7882cb3a4bb0bd5d92c690042f3e (existing park survey, Navigator-capable runtime and Phase Zero gates). Keep main, stealth-playable and flamingo-land-environment-survey intact. This selects the integration baseline, not a merge, release, or repository default-branch change. The repository is public at the owner's direction.

## Current separate art and runtime state

K33 is a recovered Blender visual candidate, not approved dimensional geometry or a complete playable Android park. Navigator is the reference quality benchmark. K34 remains held. K35 adds verified geographic ground extension only: 213,253 m², 82 independent high terrain tiles with 71 optional alternate far meshes, 426,506 high triangles versus 118,730 alternative triangles; no existing ride, building or path mesh modified. Native geographic sample coverage is not playable access. Runtime zone streaming and A15 profiling are still outstanding. Master Blender binary assets and user-supplied footage are intentionally not published to the public Git repository.

## K36 — verified survey extension and research intake (29 December 2026)

K36 is a separate, successfully built Blender checkpoint on top of K35; the compact replay patch, research packet and coverage diagram are retained privately. No private Grok archive, user media, Blender binary or source-only reference imagery has been added to this public repository.

- 22 normalized reports passed the shared structural/relational validator: 2,549 measurement records (70 estimated, 2,479 held; zero confirmed as-built dimensional admissions). These counts are normalized records, not a count of all original handoff rows. Research/source agreement is not an engineering survey.
- Independent arrival verification reproduced 252 current OSM features, 1,389 source vertices and 252 historical DTM sample values. Zoo 139 unique source-matched map geometries; north ride positions had a real approximately 2m datum discrepancy, corrected from the source rather than translating existing models. Hub and central centroid differences were separately identified. F1 official 380m nominal circuit is consistent with split mapped linework around 381.24m, not verified engineered centreline length.
- Added 135,681m² of native 1m EA 2021 DTM terrain (70 high tiles; 44 optional far variants). No overlapping K33/K35 faces, 1,655 exact native seam matches; 5,527 existing scene object transforms and 3,977 unique mesh vertex hashes preserved. New terrain only; surface appearance remains contextual and no collisions or playable paths were added. K36 terrain candidate LOD triangle counts: 271,362 high versus 49,576 with approved alternate terrain meshes selected where available. Not a whole-park/device benchmark.
- Integrated 446 optional colour-coded, source-checked map guides in Blender, disabled by default. They are mapping context, not as-built outlines, track profiles, surveyed path widths or permission to access. Existing ride geometry, K34 hold and historic variant holds remain unchanged. Further independent capture, calibrated views, uncertainty and epoch evidence needed before physical ride admission.
- References are based on the existing verified original EA 2021 ground raster (OGL v3.0) and independently fetched OpenStreetMap mapping (ODbL). The incoming Grok package did not contain its claimed composite raster, raw photo/video or calibrated camera observations; the original EA raster is a separate source check. No private data links published.

## Collaborative workstreams

- [Measurement handoff schema and validator](../../tools/pre_design/grok_handoff/README.md): use the same fields across all research bots; check structure, independent reference IDs, calibration records and holdout requirements before human/reference verification. A passing structural report is NOT Phase Zero admission.
- [Mobile budget and streaming contract](../../tools/mobile_budget/A15_PERFORMANCE_PLAN.md): 64m zones, distance hysteresis, memory/draw-call budgets, collision and scene ownership, high-resolution source preservation and Android Compatibility target; metrics are provisional until measured on the physical A15.
- [Coordinate transform verification](BNG_VERIFICATION.md): the reported 210 m east/110 m north discrepancy could not be reproduced. Strict OSTN15 grid avoids a genuine ~2 m silent fallback. Independent official forward and reverse controls matched within 8 mm; no whole-park registration claim.
- [Lost Kingdom water-ride variant slot](../../tools/park_config/README.md): historical Lost River Ride and reported MAJI refurbishment candidate are mutually exclusive, both fail closed until independent epoch, footprint, geometry and quality reviews. No ride geometry or operating system is supplied yet.

## Tests from repository root

- Existing runtime: node test.js
- Measurement handoff: cd tools/pre_design/grok_handoff && python -m unittest test_validate.py
- Mobile budget: cd tools/mobile_budget && python -m unittest test_a15_budget.py
- Water site: node --test tools/park_config/tests/water-slot.test.js

Python measurement validator requires jsonschema. Existing survey coordinate frame is EPSG:27700 / ODN, one metre, origin E477811.6840217991 N480005.8051896143 ODN23. Do not apply arbitrary shifts or rebase the authoring scene from an unverified report.
