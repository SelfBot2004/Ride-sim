#!/usr/bin/env python3
"""Compile exact mapped public-place inventory from pinned OSM and OSTN15.
No added geometry in 3D, no access/current-operation claim."""
import argparse,hashlib,json,xml.etree.ElementTree as ET
from pathlib import Path
from osgeo import ogr
from pyproj import Transformer
ORIGIN=[477811.6840217991,480005.8051896143,23.0]
def sha(p):return hashlib.file_digest(p.open('rb'),'sha256').hexdigest()
def poly(pts):
 r=ogr.Geometry(ogr.wkbLinearRing)
 for x,y in pts:r.AddPoint_2D(x,y)
 p=ogr.Geometry(ogr.wkbPolygon);p.AddGeometry(r)
 return p
def point(x,y):
 p=ogr.Geometry(ogr.wkbPoint);p.AddPoint_2D(x,y);return p
def main():
 ap=argparse.ArgumentParser();ap.add_argument('osm',type=Path);ap.add_argument('grid',type=Path);ap.add_argument('map',type=Path);ap.add_argument('output',type=Path);a=ap.parse_args()
 assert sha(a.osm)=='7153350520eb7981aa54de3ae4e0427512a38c2421078583a8e0ca85d5b4cacd'
 assert sha(a.grid)=='5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa'
 mapping=json.loads(a.map.read_text());assert mapping['origin']==ORIGIN
 tr=Transformer.from_pipeline(f'+proj=pipeline +step +proj=unitconvert +xy_in=deg +xy_out=rad +step +inv +proj=hgridshift +grids={a.grid.resolve()} +step +proj=tmerc +lat_0=49 +lon_0=-2 +k=0.9996012717 +x_0=400000 +y_0=-100000 +ellps=airy')
 root=ET.parse(a.osm).getroot()
 nodes={n.attrib['id']:tr.transform(float(n.attrib['lon']),float(n.attrib['lat'])) for n in root.findall('node')}
 ways={n.attrib['id']:n for n in root.findall('way')}
 def points(e):return [nodes[n.attrib['ref']] for n in e.findall('nd') if n.attrib['ref'] in nodes]
 boundary=poly(points(ways['131497532']));assert boundary.IsValid()
 known_ids={x for r in mapping['rides'] for x in r.get('source_ids',[])}
 known_names={r['name'].casefold().replace(' ','') for r in mapping['rides']}
 def local(q):return [round(q[0]-ORIGIN[0],6),round(ORIGIN[1]-q[1],6)]
 rows=[]
 for e in root:
  if e.tag not in ('node','way'):continue
  t={x.attrib['k']:x.attrib['v'] for x in e.findall('tag')}
  sid=e.tag+'/'+e.attrib['id']; name=t.get('name','').strip()
  typ=None;cat=None
  amen=t.get('amenity','')
  if t.get('zoo')=='enclosure' and name:cat='zoo';typ='Mapped animal enclosure'
  elif amen in {'restaurant','fast_food','cafe','pub','ice_cream','bar'} and name:cat='food';typ=amen.replace('_',' ').title()
  elif t.get('shop') and name:cat='shops';typ='Mapped '+t['shop'].replace('_',' ')+' shop'
  elif amen in {'toilets','drinking_water','first_aid','information','baby_change'}:cat='facilities';typ=amen.replace('_',' ').title();name=name or typ
  elif name and (t.get('tourism') in ('attraction','aquarium') or t.get('leisure') in ('playground','amusement_arcade','outdoor_seating')):
   if sid in known_ids or name.casefold().replace(' ','') in known_names or 'laser' in name.lower() or name.lower()=='cyclosaur':continue
   cat='other';typ='Mapped attraction / leisure'
  if not cat:continue
  outline=[];geometry=None
  if e.tag=='node':
   geometry=point(*nodes[e.attrib['id']]);location=nodes[e.attrib['id']]
   if not boundary.Intersects(geometry):continue
  else:
   pts=points(e)
   if len(pts)<4 or pts[0]!=pts[-1] or len(pts)!=len(e.findall('nd')):continue
   geometry=poly(pts)
   if not geometry.IsValid() or geometry.GetArea()<=0 or not boundary.Contains(geometry):continue
   location=geometry.PointOnSurface().GetPoint()[:2]
   outline=[local(q) for q in pts[:-1]]
  xy=local(location)
  b=mapping['bounds_xz']
  if not (b[0]<=xy[0]<b[2] and b[1]<=xy[1]<b[3]):continue
  rows.append({'id':sid,'name':name,'category':cat,'type':typ,'point_xz':xy,'outline_xz':outline,'source_version':e.attrib.get('version'),'source_timestamp':e.attrib.get('timestamp'),'source_tags':{k:t[k] for k in ('name','tourism','zoo','amenity','shop','leisure') if k in t}})
 rows.sort(key=lambda r:(r['category'],r['name'].casefold(),r['id']))
 # Distinct source points (even repeated venue names) deliberately retained.
 assert len({r['id'] for r in rows})==len(rows)
 out={'schema':1,'origin':ORIGIN,'osm_source_sha256':sha(a.osm),'ostn15_sha256':sha(a.grid),'original_map_sha256':sha(a.map),'park_boundary':'way/131497532','source_url':'https://api.openstreetmap.org/api/0.6/map?bbox=-0.815,54.204,-0.804,54.214','attribution':'© OpenStreetMap contributors (ODbL 1.0)','scope':'Mapped source names and coordinates, no verified current operations or real access; map only, no invented 3D building/ride or gameplay destination. OSM snapshot retrieved 29 Dec 2026. Laser tag intentionally excluded.','places':rows}
 a.output.write_text(json.dumps(out,ensure_ascii=False,indent=2)+'\n')
 print('Mapped categories:',{c:sum(r['category']==c for r in rows) for c in sorted({r['category'] for r in rows})})
 print('rows',len(rows),'polygon outlines',sum(bool(r['outline_xz']) for r in rows),'sha256',sha(a.output))
if __name__=='__main__':main()
