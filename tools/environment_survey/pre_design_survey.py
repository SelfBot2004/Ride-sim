#!/usr/bin/python3
"""Read-only pre-design coverage gate. No geometry construction or raster writes."""
import json, hashlib, pathlib, sys, xml.etree.ElementTree as ET, collections
from osgeo import gdal, ogr, osr
import numpy as np
import inventory_geography as inv
P=pathlib.Path(sys.argv[1]).resolve()
O=pathlib.Path(sys.argv[2]);R=P.parent/'velocity-recovery';D=P/'survey-qa'
gdal.UseExceptions()
# established datum grid, not a generic datum fallback
osr.SetPROJSearchPaths([str(P),'/usr/share/proj'])
s=osr.SpatialReference();s.ImportFromEPSG(4326);s.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
t=osr.SpatialReference();t.ImportFromEPSG(27700);t.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
tr=osr.CoordinateTransformation(s,t)
back=osr.CoordinateTransformation(t,s)
def convert(g):
    q=g.Clone();q.Transform(tr);return q
def polygon(points):return inv.geom(points,True)
tree=ET.parse(P/'k05-osm-map.xml').getroot()
nd={n.get('id'):(float(n.get('lon')),float(n.get('lat'))) for n in tree.findall('node')}
boundary=next(w for w in tree.findall('way') if w.get('id')==inv.PARK_ID)
park=convert(polygon([nd[n.get('ref')] for n in boundary.findall('nd')]))
planning=json.loads((R/'Prior/E/Flamingo-Land-Measurements-E.geojson').read_text())
plan_features=[f for f in planning['features'] if f['properties'].get('kind')=='planning_outline' and f['properties'].get('name')=='Proposed game boundary']
assert len(plan_features)==1
plan=convert(ogr.CreateGeometryFromJson(json.dumps(plan_features[0]['geometry'])))
assert park.IsValid() and plan.IsValid()
def area(q):return round(q.GetArea(),3)
def envelope(q):
    a,b,c,d=q.GetEnvelope();return [round(x,3) for x in [a,c,b,d]]
def raster(path):
    d=gdal.Open(str(path));a=d.GetGeoTransform();v=d.ReadAsArray();nd=d.GetRasterBand(1).GetNoDataValue();valid=np.isfinite(v)&(v!=nd)
    ss=osr.SpatialReference(wkt=d.GetProjection()); matches=ss.FindMatches(); authority=ss.GetAuthorityCode(None); assert authority=='27700' or (path.name=='historic-dtm-2014-half-metre.tif' and matches and matches[0][0].GetAuthorityCode(None)=='27700' and matches[0][1]>=90)
    xmin,ymax=a[0],a[3]; xmax=xmin+d.RasterXSize*a[1]; ymin=ymax+d.RasterYSize*a[5]
    rect=polygon([(xmin,ymin),(xmax,ymin),(xmax,ymax),(xmin,ymax),(xmin,ymin)])
    return {'file':str(path.relative_to(P.parent)),'sha256':inv.digest(path),'epsg':27700,'crs_evidence':'explicit EPSG authority' if authority=='27700' else 'legacy WKT matched EPSG27700 at 90 confidence; historical datum differences retained','shape':list(v.shape),'cell_size_m':a[1],'bbox_BNG':envelope(rect),'valid_cells':int(valid.sum()),'range_m':list(map(float,[v[valid].min(),v[valid].max()])) if valid.any() else None,'park_bbox_overlap_m2':area(park.Intersection(rect)),'proposed_playfield_bbox_overlap_m2':area(plan.Intersection(rect))},v,rect
files=[D/'verified-2021-ground-1m.tif',D/'historic-dtm-2014-half-metre.tif',R/'Prior/E/Terrain_ODN.tif',R/'Prior/E/First_return_ODN.tif',R/'Prior/E/Last_return_ODN.tif',R/'Prior/E/Surface_above_ground.tif',D/'dtm-2022-park-north.tif']
rr={};arr={};bounds={}
for f in files:rr[f.name],arr[f.name],bounds[f.name]=raster(f)
now=arr[files[0].name];prior=arr['Terrain_ODN.tif'];delta=now-prior
assert rr[files[0].name]['valid_cells']==now.size
assert rr[files[1].name]['valid_cells']==arr[files[1].name].size
assert rr['dtm-2022-park-north.tif']['valid_cells']==0
for n in ('First_return_ODN.tif','Last_return_ODN.tif','Terrain_ODN.tif','Surface_above_ground.tif'):
    assert rr[n]['bbox_BNG']==rr[files[0].name]['bbox_BNG'] and arr[n].shape==now.shape
surface_first_resid=arr['First_return_ODN.tif']-prior-arr['Surface_above_ground.tif']
surface_resid=arr['Last_return_ODN.tif']-prior-arr['Surface_above_ground.tif']
assert float(np.max(np.abs(surface_resid))) < .001
# roundtrip reference map nodes, test origin arithmetic (not source accuracy)
errors=[]
for lon,lat in list(nd.values())[::100]:
    e,n,_=tr.TransformPoint(lon,lat);lo,la,_=back.TransformPoint(e,n);e2,n2,_=tr.TransformPoint(lo,la)
    errors.append(float(np.hypot(e-e2,n-n2)))
assert max(errors)<.01
pointcloud=D/'2021-park-ground-pointcloud.npz'
manifest=json.loads((D/'2021-pointcloud-manifest.json').read_text())
assert inv.digest(pointcloud)==manifest['sha256']
pc=np.load(pointcloud)
pc_info={k:{'shape':list(pc[k].shape),'dtype':str(pc[k].dtype)} for k in pc.files}
old_geo=json.loads((O.parent/'geographic-inventory.json').read_text())
mapping=old_geo['summary'];affected=[]
for f in old_geo['features']:
    if f['terrain_valid_samples']!=f['terrain_boundary_samples']:
        affected.append({'id':f['id'],'category':f['category'],'missing_samples':f['terrain_boundary_samples']-f['terrain_valid_samples'],'tags':f['tags']})
# Prior footprint candidate breakdown, not integrated game coverage
kinds=collections.Counter(f['properties'].get('kind','unknown') for f in planning['features'])
metadata=json.loads((D/'verified-terrain-sources.json').read_text())
report={'gate':'HOLD','coordinate_frame':{'origin_BNG_ODN_m':inv.ORIGIN,'horizontal':'EPSG27700 OSGB36 British National Grid via exact local OSTN15 grid','vertical':'ODN m; local up = ODN - 23','local_east_north_up':'x east, y north, z up for Blender source; game adapter may remap axes','coordinate_roundtrip_max_m':max(errors)},
'boundaries':{'osm_way_131497532':{'status':'mapped resort boundary not legal boundary','bbox_BNG':envelope(park),'area_m2':area(park)},
'proposal_E':{'status':'proposed scope only, not approved survey boundary','bbox_BNG':envelope(plan),'area_m2':area(plan),'reported_area_m2':plan_features[0]['properties']['area_m2'],'intersection_osm_m2':area(plan.Intersection(park))}},
'current_survey':{'effective_date':'2021-04-18','verified_source':metadata['sources']['ground'],'rasters':rr,'prior_vs_retrieved_dtm_max_abs_m':float(np.max(np.abs(delta))),'prior_vs_retrieved_dtm_rmse_m':float(np.sqrt(np.mean(delta*delta))),'surface_last_return_subtraction_max_residual_m':float(np.max(np.abs(surface_resid))),'surface_first_return_subtraction_max_residual_m':float(np.max(np.abs(surface_first_resid))),'derived_surface_definition':'Exactly last return minus prior DTM; NOT first return minus DTM.',
'osm_park_ground_coverage_pct':round(100*park.Intersection(bounds[files[0].name]).GetArea()/park.GetArea(),4),
'proposal_ground_coverage_pct':round(100*plan.Intersection(bounds[files[0].name]).GetArea()/plan.GetArea(),4),'osm_park_missing_ground_area_m2':area(park.Difference(bounds[files[0].name])),'osm_park_missing_ground_bbox_BNG':envelope(park.Difference(bounds[files[0].name])),
'limitations':['DSM return rasters are not exact rails or undersides and metadata date for each return surface must be corroborated before cross-era use.','2014 historic datum OSTN02/OSGM02 differs. 2022 north crop has zero valid cells and is rejected.','Raw class 2 observations are measured but cannot resolve elevated decks.']},
'raw_ground':{'manifest':manifest,'npz_arrays':pc_info},'mapped_coverage':mapping,'dtm_edge_affected_features':affected,'previous_blueprint_feature_kinds':dict(kinds),
'visual_mapping_evidence':{'satellite':json.loads((P/'k05-satellite-report.json').read_text()),'terrain_model':json.loads((P/'k04-terrain-report.json').read_text()),'prior_path_placement':json.loads((P/'k12-validation.json').read_text())['scope']},
'candidate_acquisition_sources':[
{'source':'EA 1m DSM last return','url':'https://environment.data.gov.uk/dataset/9ba4d5ac-d596-445a-9056-dae3ddec0178','use':'Acquire missing northern crop and exact matching index; OGL; no acquisition yet.'},
{'source':'EA survey index layers','url':'https://environment.data.gov.uk/KB6uNVj5ZcJr7jUP/ArcGIS/rest/services/LIDAR_Composite_Catalogues/FeatureServer/layers','use':'Check dates/footprints per raster using area intersection, then verify downloaded actual cells.'},
{'source':'EA time stamped DSM','url':'https://environment.data.gov.uk/dataset/1021ecff-6549-4dbe-b8a0-48ae72a3c698','use':'Investigate historic DSM 25cm–2m resolution, survey-specific; do not assume park coverage.'},
{'source':'EA vertical aerial photography','url':'https://environment.data.gov.uk/dataset/dae203a8-ba24-4c54-bab0-866b9faadb58','use':'Georeferenced orthophotos, nominal 10–50cm, project-specific since 2006; check actual Flamingo Land date/coverage/licence before acquisition.'},
{'source':'OS OpenMap Local','url':'https://www.ordnancesurvey.co.uk/products/os-open-map-local','use':'Independent building and road outline crosscheck; nominal viewing scale 1:10,000, not full engineering survey.'},
{'source':'EA National LIDAR Programme','url':'https://dsp.environment.data.gov.uk/dataset/2e8d0733-4f43-48b4-9e51-631c25d1b0a9','use':'Intensity rasters, lidar cloud and paired DSM; check actual park dates first.'}],
'pre_design_holds':[{'id':'GEO-01','severity':'blocker','next':'Choose authoritative snapshot date, boundary and district polygons; compare mapped resort with proposed Revision E and intended exclusions. No legal/operational boundary claim.'},
{'id':'GEO-02','severity':'blocker','next':'Acquire adjacent EA ground/DSM tiles covering uncovered OSM resort edge, or explicitly approve boundary exclusion. Verify actual sampled cell coverage rather than coverage index extents.'},
{'id':'GEO-03','severity':'blocker','next':'Confirm per-layer DSM survey dates, source metadata and acquisition epochs; separately survey elevated pedestrian decks, stairs, bridges, and structures where ground lidar cannot measure deck surface.'},
{'id':'GEO-04','severity':'blocker','next':'Acquire georeferenced aerial imagery with recorded date, pixel size and licence (e.g. available EA historical imagery, planning drawings). Live Esri mosaic acquisition date is unknown; reference only.'},
{'id':'GEO-05','severity':'blocker','next':'Catalogue candidate plaza/road/path full polygons (existing Paving_G includes 149 review zones, 18 decks) against independently dated aerial, ground/360 imagery and evidence for access/width, ramps, steps, material, level changes. Preserve restricted paths and laser-tag omission.'},
{'id':'GEO-06','severity':'blocker','next':'Confirm complete named attraction/building and facility inventory against chosen configuration and park plan; mapping includes only tagged OSM features and cannot prove all extant sites. Map untagged buildings, interiors, queues, scenic polygons and service access from public references.'},
{'id':'GEO-07','severity':'hold','next':'Review the two exact-node mapped pedestrian components and gaps manually; do not connect nearest paths automatically, particularly access=no bridge and customers-only segments.'},
{'id':'GEO-08','severity':'hold','next':'Survey/planning review of footpath visual ground adjustments and slope; existing terrain path intersection checks sampled top-face centres only. Source EA elevations remain authoritative; never invent heights.'}]}
O.write_text(json.dumps(report,indent=2)+'\n')
print('OSM area',report['boundaries']['osm_way_131497532'],'proposal',report['boundaries']['proposal_E'])
print('DTM overlap coverage',report['current_survey']['osm_park_ground_coverage_pct'],report['current_survey']['proposal_ground_coverage_pct'],'roundtrip',max(errors),'surface residual',float(np.max(np.abs(surface_resid))))
print('PASS: source coverage, nodata, BNG projection, 2022 rejection, exact grid alignment, prior DTM and last-return derived surface, origin roundtrip, raw data SHA')
