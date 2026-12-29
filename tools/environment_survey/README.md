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

### Horizontal geographic conversion

Use the shared `bng_transform.coordinate_transforms` adapter for geographic
coordinates. It requires the exact OSTN15 PROJ grid
`uk_os_OSTN15_NTv2_OSGBtoETRS.tif` (SHA-256
`5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa`).
Acquire that grid from https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif
and place it in the survey input root. Missing or changed bytes are a hard
error rather than silently falling back to a Helmert or ballpark operation.
The source must explicitly be ETRS89 (EPSG:4258), or WGS84 (EPSG:4326) for
ordinary mapping with the ETRS89 approximation acknowledged. Do not treat
WGS84 map or GPS data as independently verified centimetre survey points.
Existing ODN height, origin, metre scale, and Blender/runtime axis conversion
remain in `world_frame`. No ellipsoid-to-ODN height conversion is implied.

To run the independently published Ordnance Survey sample controls, download
https://www.ordnancesurvey.co.uk/documents/resources/OSTN15-NTv2.zip from
the [OS coordinate resources page](https://www.ordnancesurvey.co.uk/geodesy-positioning/coordinate-transformations/resources)
and run:

```sh
/usr/bin/python3 tools/environment_survey/test_bng_transform.py /path/to/uk_os_OSTN15_NTv2_OSGBtoETRS.tif /path/to/OSTN15-NTv2.zip
/usr/bin/python3 tools/environment_survey/test_world_frame.py
```

These are transformation and synthetic CLI tests, not proof of actual ride
placements, source imagery accuracy or gameplay readiness.
