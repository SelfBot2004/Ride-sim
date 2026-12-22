# Stealth playable preview

Thorpe Park, unofficial. This is deliberately a one-train operator game, not the real control system. Practice, Peak and manual Operator Shift support departure, restraints, return and unloading; the brakes and maintenance sidings are presented visually, with sidings inactive. Nothing here is an operating procedure for the real ride.

The offline canvas reuses sampled positions and frames from the 398 m planning-derived Blender centerline, with a four-chord lattice where visible, shallow turnback, documented support families, station, kiosk, stairs, and a single-rider approach. The site plan is planning-quality, not an as-built survey. The fence, rail cross-section dimensions, degree-by-degree roll, some station finishes and brake spacing are approximate. The source images are not distributed in the app.

- Revised 472/148 F and supporting elevations: https://www.attractionsource.com/archives/plans/stealth-plans/
- Build photographs: https://www.attractionsource.com/archives/construction-archive/stealth-construction/
- Park front-row POV: https://www.youtube.com/watch?v=zL3ouDsYR3c
- Park ride specifications: https://www.thorpepark.com/explore/theme-park/rides/stealth/

Run `node test.js` for old rides and all three new Stealth modes, circuit boundaries, seat checks, reseating, emergency hold, unload gating and save/restore. Browser review does not establish Android hardware performance.

## 0.4.1 launch detail pass

The optimized drawing shapes are exported from the Blender launch and summit detail collections (not raw photos). The hooded booth, twin catwalks, guide channel, yellow platform edges and grated summit deck are shown in game. Launch View is a separate perspective camera. Dispatch triggers a short stationary race-light sequence, then advances the train; Stop Ride holds it. This is a presentation effect within the existing game timing, not a real dispatch sequence.

Launch photo references: [Thorpe Park education pack, page 13](https://www.thorpepark.com/media/felnkbq2/science-ks5-2025.pdf#page=13) and [2018 off-ride video](https://www.youtube.com/watch?v=NjMJjyUoDYs&t=38s). Exact component dimensions and speed profiles remain unverified.

## 0.5.0 3D preview

The Enhanced 3D view is an optional offline WebGL2 renderer. The compatibility canvas remains available and is used automatically on unsupported devices or context loss. Orbit, Station and Launch viewpoints share the same game state and planning-derived circuit. The detailed train uses the consolidated LOD1 art; the station, rails, summit deck and visible launch fittings are baked into a material-batched scene. Assets carry no third-party reference photography. The surrounding landscaping, finishes and exact dimensions are not a surveyed 1:1 reconstruction.

Reconstruction references: [revised plans](https://www.attractionsource.com/archives/plans/stealth-plans/), [Thorpe Park's plaza notes](https://www.thorpepark.com/blog/the-instagrammer-s-guide-to-thorpe-park/), and [the launch photograph](https://www.thorpepark.com/media/felnkbq2/science-ks5-2025.pdf#page=13). Three.js release 0.180.0, MIT; its license is bundled. Test actual Galaxy A15 thermal behaviour, frame time and WebView support before labelling this as mobile-verified.

## 0.5.1 front-seat preview

**Front seat** is an opt-in Enhanced 3D camera. Switch between left/right seats, then use **Exit front seat** to return to the operator overview. The camera follows the same train samples as the model, with a short forward look and no extra shake. Pause, resume and dispatch do not change when switching cameras. Front seat is unavailable in the compatibility renderer, which otherwise stays fully playable. This is a simulation camera, not a new survey or an exact reconstruction of the official footage.

The CI debug APK uses package `com.olly.ridesim.stealthpreview` and launcher label **Ride Sim 3D Preview**. It can coexist with the original `com.olly.ridesim` app; each sandbox has its own saves. Future debug-signed replacements of this preview package may still require matching signing keys. No stable release-signing claim is made.

## 0.5.2 Lakeside skyline

Enhanced 3D now renders the surrounding lake, the island and nearby lagoons in the same world coordinates as Stealth. The local shoreline uses public map polygons; distant woodland, simple buildings and lightweight silhouettes of The Swarm, Tidal Wave and Detonator provide context. The neighbouring attractions are scenery only: their profiles, façades and exact elevations are not surveyed or intended for play. Stealth's circuit, vehicle motion, ride controls and saves are unchanged.

* Basemap geometry: [© OpenStreetMap contributors](https://www.openstreetmap.org/copyright), [ODbL 1.0](https://opendatacommons.org/licenses/odbl/1-0/). The projected geometry is distributed as `tools/stealth-skyline-map.mjs`; source features include [lake relation 17439700](https://www.openstreetmap.org/relation/17439700), plus lagoon ways [619417402](https://www.openstreetmap.org/way/619417402) and [623080345](https://www.openstreetmap.org/way/623080345).
* Visual context: [Thorpe Park resort map](https://www.thorpepark.com/plan-your-visit/resort-information/map/) and [official Stealth POV](https://www.youtube.com/watch?v=zL3ouDsYR3c). No reference photos or videos ship in the preview.

## 0.5.3 Aerial reference pass

**Queue view** in Enhanced 3D shows the rail-lined queue layout. Its looping footprint is a visual interpretation of the sharper historic aerial, not a reconstruction of the park's current routing or a change to boarding logic. The 2025 satellite was used for the heavier wooded edge, open tower footing, paved forecourt, connecting public paths and Tidal Wave splashdown setting. The oblique drone view was used for building masses and relationships; small dimensions, finishes and heights are approximate. Stealth track samples, train movement and operator rules remain untouched. No photography ships in the build.

* Historical reference: [Surrey Air Survey](https://wiki.openstreetmap.org/wiki/Surrey_Air_Survey), c. 2007–08. Cartographic Engineering Ltd Surrey County Air Survey, [ODbL 1.0 / DBCL 1.0](https://grant.dev.openstreetmap.org/surrey-aerial/README_IMPORTANT_LICENSE_INFO.txt). The model coordinates are simplified scenery approximations rather than survey precision.
* Present-day visual context: [ArcGIS World Imagery](https://www.arcgis.com/home/item.html?id=10df2279f9684e4a9f6a7f08febac2a9), Vantor GeoEye-1 capture dated 17 August 2025.
* Vertical/context check: [2021 oblique aerial photographs](https://shrewdies.com/blog/bombaycrypto/aerial-shots-of-thorpe-park-uk). The [2024 park update](https://www.thorpepark.com/blog/glowing-transformation-thorpe-park-s-winter-glow-up/) supersedes old paint and theming details.

## 0.5.4 Queue approach and eye-level views

**Queue view → Next viewpoint** compares the overview, tyre entrance, launch-side brick corridor, wooded turns and station approach. The display route connects these sections with distinct tall mesh and low timber rails, changes in grade, an illustrative stair and small plaza landmarks. This is visual scenery, not a walking mode or a map of current operating routes. The previous historical aerial establishes broad switchback placement; path widths, elevation and the exact connection at the stair are approximated. The model does not change the ride or any boarding logic.

Ground-level references: [2022 queue walk](https://www.youtube.com/watch?v=QsgXfaFMSIk&t=12s), [2025 side-by-side fence view](https://www.youtube.com/watch?v=YuzilmjRKLE&t=960s), [2026 occupied queue and booth](https://www.youtube.com/watch?v=TTg9QQBWjHA&t=340s), [2024 station frontage and stairs](https://www.youtube.com/watch?v=0-9RINWgw50&t=1350s), [2026 plaza paving](https://www.youtube.com/watch?v=MIpHx3Yqjv8&t=1220s), [2026 head-on tyre arch](https://www.youtube.com/watch?v=ROeDDYSqOqM&t=900s), [2025 red kiosk](https://www.youtube.com/watch?v=a1NoSqWfBLk&t=1100s), and [2026 booth seen from the queue](https://www.youtube.com/watch?v=dcgCjY1h4VU&t=670s). No source photos or footage ship in the game.

## 0.5.5 Compact queue banks

Two closely spaced fenced switchback banks replace the looser approach and return. The location and grouping are interpretations of the [2022 walk](https://www.youtube.com/watch?v=QsgXfaFMSIk&t=34s), [2026 occupied queue](https://www.youtube.com/watch?v=TTg9QQBWjHA&t=350s) and historic overhead. The number of model lanes and exact modern gates are not surveyed. Both banks are on one continuous display route, with individual Queue views. Brick relief, timber grain, irregular tree crowns, shrubs and benches improve the eye-level scene. No change to the track, shift logic or boarding rules.
