"""Verify source mosaic coverage. Research only; no Blender geometry or fabricated fill."""
import pathlib, json, hashlib, numpy as np, xml.etree.ElementTree as ET, datetime
from osgeo import gdal,ogr,osr
P=pathlib.Path(__file__).resolve().parent;root=P.parent.parent;prev=root.parent/'velocity-recovery/Prior/E'
gdal.UseExceptions();ogr.UseExceptions();osr.SetPROJSearchPaths([str(root),'/usr/share/proj'])
s=osr.SpatialReference();s.ImportFromEPSG(4326);s.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER);t=osr.SpatialReference();t.ImportFromEPSG(27700);t.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER);tr=osr.CoordinateTransformation(s,t)
def poly(a):
 r=ogr.Geometry(ogr.wkbLinearRing)
 for x,y in a:r.AddPoint_2D(x,y)
 g=ogr.Geometry(ogr.wkbPolygon);g.AddGeometry(r);return g
r=ET.parse(root/'k05-osm-map.xml').getroot();nodes={n.get('id'):(float(n.get('lon')),float(n.get('lat')))for n in r.findall('node')};w=next(w for w in r.findall('way')if w.get('id')=='131497532');g=poly([nodes[n.get('ref')]for n in w.findall('nd')]);g.Transform(tr)
a=poly([(477350,479400),(478450,479400),(478450,480400),(477350,480400),(477350,479400)]);b=poly([(477740,480395),(477900,480395),(477900,480510),(477740,480510),(477740,480395)])
missing=g.Difference(a);remain=missing.Difference(b);assert remain.GetArea()<.00001
# Native 1m rasterize mapped park boundary at cell centers and measure all three raster masks.
west,south,east,north=477350,479400,478450,480510
width,height=east-west,north-south;mem=gdal.GetDriverByName('MEM').Create('',width,height,1,gdal.GDT_Byte);mem.SetGeoTransform((west,1,0,north,0,-1));mem.SetProjection(t.ExportToWkt());ds=ogr.GetDriverByName('Memory').CreateDataSource('');ly=ds.CreateLayer('park',t,ogr.wkbPolygon);ft=ogr.Feature(ly.GetLayerDefn());ft.SetGeometry(g);ly.CreateFeature(ft);gdal.RasterizeLayer(mem,[1],ly,burn_values=[1]);mask=mem.ReadAsArray().astype(bool)
results={}
for kind,old,idx in [('dtm',root/'survey-qa/verified-2021-ground-1m.tif',2),('first-dsm',prev/'First_return_ODN.tif',0),('last-dsm',prev/'Last_return_ODN.tif',1)]:
 p=P/f'north-{kind}.tif';nd=gdal.Open(str(p));ar=nd.ReadAsArray();band=nd.GetRasterBand(1);valid=np.isfinite(ar)&(ar!=band.GetNoDataValue());assert valid.all()
 f=json.loads((P/f'index-{idx}.geojson').read_text())['features'][0];geom=ogr.CreateGeometryFromJson(json.dumps(f['geometry']));prop=f['properties'];assert prop['polygon_id']=='P_10747';assert prop['year']==2021
 date=datetime.datetime.fromtimestamp(prop['sd_flown']/1000,datetime.timezone.utc).strftime('%Y-%m-%d')
 coverage=g.Intersection(geom).GetArea()/g.GetArea()
 # ArcGIS outSR returned actual EPSG27700 coordinates, verify source index contains mapped park.
 assert coverage>.999999
 oldd=gdal.Open(str(old));ov=oldd.ReadAsArray(390,0,160,5).astype(float);nv=ar[110:,:].astype(float);delta=ov-nv
 vrt=P/f'{kind}-park-research.vrt';v=gdal.BuildVRT(str(vrt),[str(old),str(p)],options=gdal.BuildVRTOptions(outputBounds=[west,south,east,north],xRes=1,yRes=1,VRTNodata=-9999.0))
 z=v.ReadAsArray();present=np.isfinite(z)&(z!=-9999.0);valid_park=int((present&mask).sum());assert valid_park==int(mask.sum()),(kind,valid_park,int(mask.sum()))
 results[kind]={'sha256':hashlib.sha256(p.read_bytes()).hexdigest(),'download_url':p.with_suffix('.url.txt').read_text(),'north_shape':list(ar.shape),'north_valid_cells':int(valid.sum()),'north_odn_range':[float(ar.min()),float(ar.max())],'index_survey_date':date,'index_polygon_id':prop['polygon_id'],'index_park_overlap_pct':coverage*100,'index_source':f'https://environment.data.gov.uk/KB6uNVj5ZcJr7jUP/ArcGIS/rest/services/LIDAR_Composite_Catalogues/FeatureServer/{idx}','overlap_max_abs_m':float(np.max(abs(delta))),'overlap_rmse_m':float(np.sqrt(np.mean(delta*delta))),'mapped_park_cell_centres':int(mask.sum()),'valid_mapped_park_cell_centres':valid_park,'coverage_percent':valid_park/int(mask.sum())*100,'vrt':vrt.name}
 v=None
out={'scope':'Research survey coverage only: mapped OSM boundary, not certified legal or gameplay boundary. No modelling, no interpolation. Composite raster source index independently checked.','source':'Contains Environment Agency information © Environment Agency copyright and/or database right 2022, Open Government Licence v3.0. © OpenStreetMap contributors, ODbL.','previous_missing_area_m2':missing.GetArea(),'remaining_missing_area_m2':remain.GetArea(),'mapped_boundary_area_m2':g.GetArea(),'results':results,'status':'PASS raster coverage for mapped park; park master pre-design remains HOLD pending geographic boundary/configuration, dated aerial imagery, paths, materials, and attractions dimensional gates.'};json.dump(out,open(P/'north-coverage.json','w'),indent=2);print(json.dumps({k:v for k,v in out.items()if k!='results'},indent=2));print({k:(v['index_survey_date'],v['coverage_percent'],v['overlap_max_abs_m']) for k,v in results.items()})
