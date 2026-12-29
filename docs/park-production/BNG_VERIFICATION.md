# Ride Sim geographic conversion audit

Base: production-review f6ca77c90f2f7882cb3a4bb0bd5d92c690042f3e. All four
live branch refs returned 404 for tools/bng.py. The production tree confirms
the actual survey tools are in tools/environment_survey.

The reported +210m E/+110m N bug was not reproduced. Fresh GDAL process
with the pinned grid produced exactly identical E,N to the new explicit
OSTN15 adapter at five points across the survey bounds. A separate fresh
process with only system grids (OSTN15 absent) produced silent fallback
errors of 1.994–2.021 m; centre delta -0.7966m E/+1.8403m N. This actual
failure mode is eliminated by pinned SHA-256 and explicit mandatory pipeline.

Official grid from PROJ CDN verified SHA-256
5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa.
Official Ordnance Survey NTv2 test archive SHA-256
e2f53239edc399f79b256b198818aada0d268ebb509a37b3e6024a5ec292dc2e.
Sources:
- https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif
- https://www.ordnancesurvey.co.uk/documents/resources/OSTN15-NTv2.zip
- https://www.ordnancesurvey.co.uk/geodesy-positioning/coordinate-transformations/resources

GDAL/PROJ 9.6.0; 6/6 adapter tests, 5/5 existing world_frame tests.
40 independent official forward controls: max residual 0.007793m,
mean 0.001897m. Independent reverse controls: max 0.007794m, mean 0.001846m.
Missing/corrupt grids and coordinates outside grid coverage are refused.
Actual inventory_geography CLI processed a synthetic BNG-aligned fixture
and reported exact 4m footpath length. Missing-grid retry refused at CLI with
no output created. Original real park data absent from checkout, so no full
real-source survey rerun or production geometry/visual accuracy claim.
Fixed existing origin/axis mapping preserved. No ad hoc translation applied.
No production asset edited. No commit or push performed.
