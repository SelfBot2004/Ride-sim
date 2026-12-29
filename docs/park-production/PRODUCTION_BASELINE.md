# Ride Sim — production baseline and Grok collaboration (29 December 2026)

**Active development reference:** flamingo-land-production-review, from commit f6ca77c90f2f7882cb3a4bb0bd5d92c690042f3e (existing park survey, Navigator-capable runtime and Phase Zero gates). Keep main, stealth-playable and flamingo-land-environment-survey intact. This selects the integration baseline, not a merge, release, or repository default-branch change. The repository is public at the owner's direction.

## Current separate art and runtime state

K33 is a recovered Blender visual candidate, not approved dimensional geometry or a complete playable Android park. Navigator is the reference quality benchmark. K34 remains held. K35 adds verified geographic ground extension only: 213,253 m², 82 independent high terrain tiles with 71 optional alternate far meshes, 426,506 high triangles versus 118,730 alternative triangles; no existing ride, building or path mesh modified. Native geographic sample coverage is not playable access. Runtime zone streaming and A15 profiling are still outstanding. Master Blender binary assets and user-supplied footage are intentionally not published to the public Git repository.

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
