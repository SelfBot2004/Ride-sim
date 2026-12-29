# Ride Sim: Flamingo Land

An unofficial offline Android ride-operation game and a separate, research-led 3D Flamingo Land recreation.

**Current development branch: `flamingo-land-production-review`.** Start with the [production baseline](docs/park-production/PRODUCTION_BASELINE.md), not the older prototype description below. This branch's existing game contains **Sik, Mumbo Jumbo, Stealth (Thorpe Park) and Navigator**; its Node runtime tests cover these four attractions. These are game prototypes, not approved as-built ride geometry, and the current park model is not a finished playable Android park. The station UI, artwork, section boundaries and ride timing are game abstractions, not instructions for a real ride.

### Shared modelling and research workflow
- K33 is the recovered Blender candidate master; K35 is a separate, reproducible terrain patch applied to K33. K34 remains held, and is not assumed to be included in K35. Master binaries and private footage are kept outside this public repository.
- Use the [Grok measurement handoff](tools/pre_design/grok_handoff/README.md) and the exact shared BNG/ODN origin. Do not independently translate or rescale imported geometry.
- Keep measurements and visual candidates separate until the Phase Zero evidence gate is passed. See the [Phase Zero checkpoint](docs/park-production/STATUS.md) for the dated historical evidence record; the production baseline supersedes its older branch/asset status.
- Preserve high-detail source assets. See the [Galaxy A15 performance contract](tools/mobile_budget/A15_PERFORMANCE_PLAN.md) for proposed LOD and zone streaming; these are not physical-device performance results.

## Existing operator-game prototype

Sik features a cable lift, 10 inversions, a 33 m height, 875 m of track, and a top speed of 87 km/h. The park describes the loop, cobra roll, corkscrew and heartline rolls. The park operations executive describes the cable lift and 24-rider train in a public interview.

- [Sik, official Flamingo Land page](https://www.flamingoland.co.uk/theme-park/thrill-rides/sik/)
- [Interview with Flamingo Land's operations executive](https://interpark.co.uk/news/exclusive-interview-flamingo-land-takes-flight-with-sik/)

Choose Practice to learn the controls or the 150-second Peak Shift. Board, dispatch, and unload riders to reach the shift goal. Trains wait for the next section. Progress and the best rider count stay on the phone.

### Operator shift
At Mumbo Jumbo select **New shift → Operator shift**. The timed game gives the player separate entry and exit gates, restraint controls, four individual seat checks, occasional reseating, and an explicit dispatch command with reasons when it is held. The station camera and fixed bottom desk let you keep watching the model while on shift. Practice and the original timed mode remain available.

These controls and simulated faults are fictional abstractions, not training for a real ride. No historical rides, additional walkable park, or as-built geometry claimed.

## Mumbo Jumbo
- [Flamingo Land ride page](https://www.flamingoland.co.uk/theme-park/thrill-rides/mumbojumbo/): 112° beyond vertical and two inversions. The page also contains a conflicting ride spec block; do not use that block to calibrate this ride.
- [S&S El Loco product](https://www.s-s.com/coaster-pages/el-loco-coaster): four-seat format and track family. Standard drawings are not the as-built Flamingo Land plan.
- [Visitor queue and shelter photographs](https://www.themeparkarchive.com/parks/flamingo-land/mumbo-jumbo) and [park car photographs](https://www.flamingoland.co.uk/theme-park/thrill-rides/mumbojumbo/) informed the timber, shelter and four-seat car at the operator camera.
- [On-ride reference footage](https://www.youtube.com/watch?v=O0brgAXwi5k), used as reference only.
- The horizontal track is based on [OpenStreetMap](https://www.openstreetmap.org/way/1524985445), © OpenStreetMap contributors, [ODbL](https://www.openstreetmap.org/copyright). The complete source trace, versions and IDs are in [mumbo-osm-plan.json](docs/mumbo-osm-plan.json). Elevation, banking, scenery, section boundaries and game pacing are authored estimates.
- Reusable orange support tubes use a simplified flange profile from Jorge Camacho’s [Modular Industrial Pipes 01](https://polyhaven.com/a/modular_industrial_pipes_01), CC0. Reduced to six radial faces with no imported textures. The remaining rails, forms and cars are original to the game.

The broader roster, including Little Monsters and the historical coasters, is tracked in [ride references](docs/ride-references.md). The current review-branch game also contains Stealth and Navigator; additional real park attractions are research candidates, not released playable assets.

## Build and tests

- `node test.js` (existing operator-game runtime).
- Grok handoff, mobile budget and water-ride variant checks: see [production baseline](docs/park-production/PRODUCTION_BASELINE.md#tests-from-repository-root).
- Coordinate transformation and world-frame checks: see [survey test commands](tools/environment_survey/README.md#horizontal-geographic-conversion). Full real-source survey replay requires the original local datasets.
- Android: JDK 17, Android SDK 35, Gradle 8.9; `gradle :app:assembleDebug`.
- GitHub Actions packages the debug-signed APK. No private signing keys are used. For an existing Android installation, only install an update with a compatible signing identity. This is not a Play Store release.

## Current Flamingo Land development
The [production baseline](docs/park-production/PRODUCTION_BASELINE.md) records the active development branch, current survey and authoring status, Grok measurement handoff, mobile quality budgets and historical ride variant gates. The full visual park and Android streaming are not yet released.
