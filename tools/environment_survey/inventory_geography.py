#!/usr/bin/env python3
"""Read-only inventory and terrain coverage audit. /usr/bin/python3; GDAL >=3.
Outputs project-local XY in metres (not GeoJSON). OSM paths are mapped centre-lines,
not widths, access guarantees, current operation, or playable connections.
"""
import argparse, collections, hashlib, json, math, pathlib, xml.etree.ElementTree as ET
from osgeo import gdal, ogr, osr
import numpy as np

ORIGIN=(477811.6840217991,480005.8051896143,23.0)
PARK_ID='131497532'
PEDESTRIAN={'footway','path','pedestrian','steps','living_street'}
ROAD={'service','track','tertiary','unclassified','residential','raceway'}
ACCESS_RESTRICTED={'private','no','customers','permit','destination'}
def tags(e): return {x.get('k'):x.get('v') for x in e.findall('tag')}
def digest(p):
    with open(p,'rb') as f: return hashlib.file_digest(f,'sha256').hexdigest()
def geom(coords, polygon=False):
    if len(coords)==1:
        g=ogr.Geometry(ogr.wkbPoint);g.AddPoint_2D(*coords[0]);return g
    g=ogr.Geometry(ogr.wkbLinearRing if polygon else ogr.wkbLineString)
    for p in coords:g.AddPoint_2D(*p)
    if polygon:
        p=ogr.Geometry(ogr.wkbPolygon);p.AddGeometry(g);return p
    return g
def classify(t,closed=False,node=False):
    if t.get('tourism')=='theme_park':return None
    if t.get('highway') in PEDESTRIAN|ROAD and not node:
        return 'pedestrian_area' if closed and t.get('area')=='yes' else ('pedestrian_route' if t['highway'] in PEDESTRIAN else 'road_or_service')
    if t.get('attraction') and t.get('attraction')!='animal' or t.get('tourism')=='attraction' and t.get('attraction')!='animal':return 'attraction'
    if t.get('building') and closed:return 'building'
    if t.get('natural')=='water' or t.get('water'):return 'water'
    if t.get('zoo')=='enclosure' or t.get('attraction')=='animal':return 'animal_area'
    if t.get('natural') in {'grassland','wood','scrub','bare_rock','grass','wetland'} or t.get('landuse')=='grass' or t.get('leisure') in {'garden','playground','outdoor_seating'}:return 'landscape'
    if t.get('amenity') or t.get('shop'):return 'facility'
    if t.get('area:highway') and closed:return 'pedestrian_area' if t['area:highway'] in PEDESTRIAN else 'road_area'
    return None
def sample_line(coords,step=2):
    for a,b in zip(coords,coords[1:]):
        n=max(1,math.ceil(math.dist(a,b)/step))
        for i in range(n):
            yield tuple(a[k]+(b[k]-a[k])*i/n for k in range(2))
    yield coords[-1]
def run(root,output):
    gdal.UseExceptions()
    s=root/'k05-osm-map.xml'; grid=root/'uk_os_OSTN15_NTv2_OSGBtoETRS.tif'; dtm=root/'survey-qa/verified-2021-ground-1m.tif'
    src=root.parent/'velocity-recovery/Routes_G.geojson'
    existing={str(f['properties']['way']) for f in json.loads(src.read_text())['features']} if src.exists() else set()
    osr.SetPROJSearchPaths([str(root),'/usr/share/proj'])
    a=osr.SpatialReference();a.ImportFromEPSG(4326);a.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    b=osr.SpatialReference();b.ImportFromEPSG(27700);b.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
    tr=osr.CoordinateTransformation(a,b)
    r=ET.parse(s).getroot();nodes={n.get('id'):n for n in r.findall('node')};ways={w.get('id'):w for w in r.findall('way')}
    xy={}
    for ref,n in nodes.items():
        q=tr.TransformPoint(float(n.get('lon')),float(n.get('lat'))); xy[ref]=(q[0]-ORIGIN[0],q[1]-ORIGIN[1])
    refs=lambda w:[n.get('ref') for n in w.findall('nd')]
    pr=refs(ways[PARK_ID]);park=geom([xy[i] for i in pr],True)
    assert park.IsValid() and park.GetArea()>0
    d=gdal.Open(str(dtm)); band=d.GetRasterBand(1); v=band.ReadAsArray();g=d.GetGeoTransform();nd=band.GetNoDataValue()
    assert g[2]==g[4]==0 and g[1]==1 and g[5]==-1
    def height(p):
        x,y=p[0]+ORIGIN[0],p[1]+ORIGIN[1]
        i,j=math.floor((x-g[0])/g[1]),math.floor((y-g[3])/g[5])
        if 0<=j<v.shape[0] and 0<=i<v.shape[1] and np.isfinite(v[j,i]) and v[j,i]!=nd:return float(v[j,i])
    paving_path=root.parent/'velocity-recovery/Paving_G.geojson'
    paving=[]
    if paving_path.exists():
        for f in json.loads(paving_path.read_text())['features']:
            prop=f['properties'];poly=ogr.Geometry(ogr.wkbPolygon)
            for ring in f['geometry']['coordinates']:
                rg=ogr.Geometry(ogr.wkbLinearRing)
                for lon,lat,*_ in ring:
                    e,n,_=tr.TransformPoint(lon,lat);rg.AddPoint_2D(e-ORIGIN[0],n-ORIGIN[1])
                poly.AddGeometry(rg)
            center=poly.PointOnSurface() if poly.IsValid() else poly.Centroid()
            paving.append({'code':prop['code'],'sector':prop['sector'],'kind':prop['kind'],'material':prop.get('material'),'source_area_m2':prop['area_m2'],'project_xy_m':[round(center.GetX(),3),round(center.GetY(),3)],'valid_geometry':bool(poly.IsValid()),'inside_park_area_m2':round(poly.Intersection(park).GetArea(),3) if poly.IsValid() else None,'deck_ODN':prop.get('deck_ODN'),'source_relief_m':prop.get('relief_m')})
    rows=[];holds=[];graph=collections.defaultdict(set);node_routes=collections.defaultdict(set)
    for typ,objects in [('way',ways),('node',nodes)]:
        for ref,obj in sorted(objects.items(),key=lambda z:int(z[0])):
            t=tags(obj);rfs=refs(obj) if typ=='way' else [ref]
            closed=len(rfs)>3 and rfs[0]==rfs[-1]
            c=classify(t,closed,typ=='node')
            if c is None or ref==PARK_ID:continue
            if any(n not in xy for n in rfs):
                holds.append({'type':typ,'id':ref,'reason':'missing node'});continue
            coords=[xy[n] for n in rfs]
            if not coords:continue
            poly=closed and c not in {'pedestrian_route','road_or_service'} and (t.get('area')!='no')
            q=geom(coords,poly)
            if not q.IsValid():holds.append({'type':typ,'id':ref,'reason':'invalid geometry'});continue
            if not q.Intersects(park):continue
            cut=q.Intersection(park)
            if cut.IsEmpty():continue
            # For area features sample mapped boundary + surface representative point, not claim interior survey.
            points=[p for p in sample_line(coords) if park.Intersects(geom([p]))]
            if poly:
                p=q.PointOnSurface();points.append((p.GetX(),p.GetY())) if park.Intersects(p) else None
            h=[height(p) for p in points];values=[z for z in h if z is not None]
            row={'id':typ+'/'+ref,'category':c,'tags':t,'geometry':'Polygon' if poly else ('Point' if typ=='node' else 'LineString'),'xy_m':[[round(x,3),round(y,3)] for x,y in coords],
                 'terrain_boundary_samples':len(h),'terrain_valid_samples':len(values),
                 'terrain_sample_odn_min_max_m':[round(min(values),3),round(max(values),3)] if values else None,
                 'crosses_boundary':not park.Covers(q) if hasattr(park,'Covers') else not park.Contains(q)}
            if not poly and typ=='way':row['inside_length_m']=round(cut.Length(),3) if cut.GetDimension()==1 else 0
            if poly:row['inside_area_m2']=round(cut.GetArea(),3)
            if c in {'pedestrian_route','road_or_service'}:
                row['present_in_reference_routes_G']=ref in existing
                row['access_evidence']='restricted_tag' if t.get('access') in ACCESS_RESTRICTED or t.get('foot') in {'private','no'} else ('explicit_foot_designation' if t.get('foot') in {'yes','designated','permissive'} else 'unverified')
                if c=='pedestrian_route':
                    # Only exact shared mapped nodes connect; never infer access or junction from XY proximity.
                    for n,m in zip(rfs,rfs[1:]):
                        if all(park.Intersects(geom([xy[i]])) for i in (n,m)):
                            graph[n].add(m);graph[m].add(n);node_routes[n].add(ref);node_routes[m].add(ref)
            rows.append(row)
    comps=[];seen=set()
    for n in sorted(graph,key=int):
        if n in seen:continue
        todo=[n];seen.add(n);component=[]
        while todo:
            v0=todo.pop();component.append(v0)
            for v1 in graph[v0]:
                if v1 not in seen:seen.add(v1);todo.append(v1)
        ids=sorted({i for n in component for i in node_routes[n]},key=int)
        comps.append({'nodes':len(component),'way_ids':ids})
    comps.sort(key=lambda z:-z['nodes'])
    paving_summary={}
    for pi in paving:
        d0=paving_summary.setdefault(pi['kind'],{'count':0,'source_area_m2_sum':0,'invalid':0})
        d0['count']+=1;d0['source_area_m2_sum']+=pi['source_area_m2'];d0['invalid']+=not pi['valid_geometry']
    for d0 in paving_summary.values():d0['source_area_m2_sum']=round(d0['source_area_m2_sum'],3)
    counts=collections.Counter(r['category'] for r in rows)
    summary={'features':len(rows),'categories':dict(sorted(counts.items())),'mapped_pedestrian_length_m':round(sum(r['inside_length_m'] for r in rows if r['category']=='pedestrian_route'),3),
      'mapped_pedestrian_area_m2':round(sum(r.get('inside_area_m2',0) for r in rows if r['category']=='pedestrian_area'),3),
      'pedestrian_components_exact_node':len(comps),'largest_component_nodes':comps[0]['nodes'] if comps else 0,
      'missing_ea_samples':sum(r['terrain_boundary_samples']-r['terrain_valid_samples'] for r in rows),
      'pedestrian_routes_absent_from_reference_routes_G':[r['id'] for r in rows if r['category']=='pedestrian_route' and not r['present_in_reference_routes_G']],
      'holds':len(holds),'existing_paving_candidate_summary':paving_summary}
    out={'coordinate_frame':{'epsg':27700,'origin_BNG_ODN_m':ORIGIN,'axes':'east,north; ODN minus origin Z for world z'},'sources':{'osm':{'url':'https://api.openstreetmap.org/api/0.6/map?bbox=-0.815,54.204,-0.799,54.214','sha256':digest(s),'attribution':'© OpenStreetMap contributors, ODbL https://www.openstreetmap.org/copyright'},'ea_ground':{'url':'https://environment.data.gov.uk/dataset/13787b9a-26a4-4775-8523-806d13af58fc','date':'2021-04-18','sha256':digest(dtm),'attribution':'Contains Environment Agency information © Environment Agency and/or database right. Open Government Licence v3.0.'},'ostn15':{'sha256':digest(grid),'url':'https://cdn.proj.org/uk_os_OSTN15_NTv2_OSGBtoETRS.tif'},'reference_routes_G':{'sha256':digest(src)} if src.exists() else None,'reference_paving_G':{'sha256':digest(paving_path),'scope':'catalogued source candidates; areas may overlap; unverified materials'} if paving_path.exists() else None},'summary':summary,'pedestrian_components':comps,'holds':holds,'features':rows,'existing_paving_candidates':paving,
    'limitations':['Park boundary is mapped way 131497532; not surveyed legal limits.','Only tagged OSM nodes/ways; multipolygon relations and unmapped plaza surfaces held for further research.','Coordinates are mapped, not survey measurements. EA terrain uses cell samples, not bridge decks/steps.','Presence in Routes_G is a source-ID comparison, not proof of game integration. Exact-node connectivity is not operational or playable connectivity. No geometry changes.']}
    output.write_text(json.dumps(out,separators=(',',':'))+'\n')
    print(json.dumps(summary,indent=2))
if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('park_main',type=pathlib.Path);p.add_argument('output',type=pathlib.Path);a=p.parse_args();run(a.park_main.resolve(),a.output)
