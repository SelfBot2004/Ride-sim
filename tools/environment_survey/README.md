# Flamingo Land environment survey pipeline

Install Python 3.12+ and dependencies: `pip install numpy rasterio "shapely>=2.1"`.

Use one verified EPSG:27700 origin (E,N,ODN height) shared with the ride scene. Do not choose a separate origin per district. Game axes: X east, Y up, Z south, metres.

1. Acquire original EA DTM and DSM tiles; record survey date, licence, vertical datum and checksum.
2. Verify bounds cover the complete park and relevant skyline, excluding unrelated leisure development.
3. Run terrain_import.py with verified bounds and origin.
4. Digitise public paths, plazas, queue access, service surfaces and landscaped exclusions from licensed georeferenced imagery. Keep holes and disjoint polygons. Do not mark private service areas as public.
5. Run walkable_import.py with the same origin and a covering DTM raster.
6. Import OBJ meshes in Godot, assign materials, generate static collision, and validate seam heights and ride entrances. The 15 mm surface offset is a rendering convention, not surveyed height.
7. Add kerbs, walls, steps and drainage only from measured or explicitly labelled inferred references.

Input polygon format (empty example; no fabricated park features):
```json
{"type":"FeatureCollection","coordinate_system":"EPSG:27700","features":[]}
```
Each feature needs properties id, source, survey_date and material. Geometry is Polygon or MultiPolygon in projected metres. Maintain separate layers for access class, material, vertical structures, vegetation, water and historical layouts.

Acceptance gates: no missing DTM samples, no unintended overlaps, no disconnected public paths, no building intersections, no unsupported claims of survey accuracy. Inspect slopes and stairs separately; raster draping alone cannot reconstruct vertical structures or bridges. Compare against Coda's actual ride coordinate system before merging. No generated park geometry exists until actual survey inputs are acquired.


## Shared production frame
Use world_frame.json and world_frame.py as the controlling exact park origin, rather than choose a separate per-ride origin. The GDAL companion terrain_import_gdal.py is supported for native 1m EA raster grids where rasterio is unavailable. Run test_world_frame.py. terrain-smoke.json records a real 40 m crop export; not a whole-park gameplay pass.
