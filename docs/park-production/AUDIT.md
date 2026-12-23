# Repository audit – 2026-12-23

Private repository SelfBot2004/Ride-sim; no root AGENTS.md or STATUS.md on any listed branch. README blob 7bb0413d6a37130ba773e6d8efb21fdc757b734b shared across all three branches, still describes 0.3.0 Sik and Mumbo Jumbo. README explicitly labels track height, banking and scenery as estimates; OSM horizontal trace and original procedural art with provenance.

* main: af70a21517730f56c6c74562824e8ec75437cb98 (Mumbo Jumbo manual operator shift).
* flamingo-land-environment-survey: 5f068d003279df8ed346169cb7e2bbc494260b2f, 3 ahead of main and 0 behind; only three files: tools/environment_survey/{README.md,terrain_import.py,walkable_import.py}; readme blob cd996c16aea2362b0cd33f936742abffe8861ca2. Specifies EPSG:27700 origin/ODN, X east Y up Z south, metres, source dates/licence/checksums, separate access classes, topology and slopes. No generated park assets claimed by this branch.
* stealth-playable: 9443f14819fc9a5c7a04fa1cf627870d629ec66d, 11 ahead of main and 0 behind. Includes Navigator browser app, not simply Stealth. docs/navigator.md blob f66961d9140271670ddfb985fadf9a752d4dff9f documents 40 outward-facing seats, provisional queue and illustrative gameplay timings. Site geometry, actual envelope, queue routing, controller and Android device runtime not verified. Tests described there were not run by this agent.

Do not treat the local high-quality Blender asset as already present in the small GitHub app. Preserve both branch heads; integration should stage a worktree from the appropriate gameplay branch and review the survey tools separately. No push made.

Inventory groups official listings and descriptions separately from map-only or unresolved candidates. All known historical alternatives are disabled; Rotataur and Tea Cups are intentionally excluded despite conflicting old map/official copy because independent sources report removal in 2026. Do not pick a mixed-era footprint. Dimensions and dates remain unknown unless explicitly sourced. Current operation differs from the roster: park official homepage reports 2026 season closed; Velocity ride page reports maintenance. No assets downloaded.

Quality validator requires category evidence, weighted lower-bound score and explicit critical gates. Test fixtures are synthetic and not park evidence. The Navigator benchmark remains unmeasured until real source-model inspection and render/game results are submitted.
