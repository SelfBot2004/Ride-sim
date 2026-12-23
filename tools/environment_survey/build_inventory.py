import argparse, json, pathlib, xml.etree.ElementTree as ET
p=argparse.ArgumentParser();p.add_argument('--osm',type=pathlib.Path,required=True);p.add_argument('--output',type=pathlib.Path,default=pathlib.Path('attraction_inventory.json'));a=p.parse_args();src=a.osm
base='https://www.flamingoland.co.uk/'
rows=[]
cats={
'thrill-rides': [('Sik','Metropolis','coaster'),('Mumbo Jumbo','The Lost Kingdom','coaster'),('Cliff Hanger','Riverside One','flat'),('Pterodactyl','Dino-Stone Park','flat'),('Hero','Flamingo 1','coaster'),('Velocity','Flamingo 1','coaster'),('Navigator','Flamingo 1','flat'),('Kumali','The Lost Kingdom','coaster')],
'family-rides':[('Muddy Duck Tractor Ride','Muddy Duck Farm','flat'),('Little Monsters Wacky Races','Muddy Duck Farm','flat'),('Mischief Mansion','Muddy Duck Farm','dark ride'),('Twistosaurus','Dino-Stone Park','coaster'),('Cyclosoar','Dino-Stone Park','flat'),('Zooom','Swoosh!','coaster'),('Voodoo','The Lost Kingdom','flat'),('Balloon Race','Riverside One','flat'),('Splash Battle','Splosh!','water'),('Gallopers','Metropolis','flat'),('Flamingo 1','Flamingo 1','race')],
'kids-rides':[('Jungle Carousel','Children’s Planet','flat'),('Helitoys','Muddy Duck Farm','flat'),('Vortex','Flamingo 1','flat'),('Frog Hopper','Flamingo 1','flat'),('Runaway Train','Muddy Duck Farm','coaster'),('HMS Bouncy','Flamingo 1','play')],
'other-attractions':[('Children’s Planet','Children’s Planet','play'),('Peter Rabbit Adventure','Mansion House Area','play'),('Dino-Stone Park','Dino-Stone Park','district attraction'),('Pirates of Zanzibar','Mansion House Area','show'),('Splish Splosh','Splosh!','water')],
'getting-around':[('Daktari Express','The Lost Kingdom','transport'),('Zoo Monorail','Zoo','transport'),('People Mover','Flamingo 1','transport')]}
aliases={'Muddy Duck Tractor Ride':['Tractor Ride'],'Little Monsters Wacky Races':['Wacky Races'],'Cyclosoar':['Cyclosaur'],'Zooom':['Zooom!'],'Runaway Train':['Runaway Mine Train'],'People Mover':['People Moover'],'Peter Rabbit Adventure':['Peter Rabbit™ Adventure'],'Pirates of Zanzibar':['Pirates of Zanzibar Show and Farewell Show']}
osm={}
if src.exists():
 for e in ET.parse(src).getroot():
  tags={a.attrib['k']:a.attrib['v'] for a in e.findall('tag')}
  if tags.get('name'): osm.setdefault(tags['name'],[]).append({'id':e.attrib.get('id'),'type':e.tag,'version':e.attrib.get('version'),'url':f"https://www.openstreetmap.org/{e.tag}/{e.attrib.get('id')}"})
def add(name, district, kind, urls, status='officially_listed',note=None):
 rows.append({'name':name,'district':district,'kind':kind,'roster_evidence':status,'source_urls':urls,'mapped_objects':[el for n in [name]+aliases.get(name,[]) for el in osm.get(n,[])],'operating_status':'unknown','installation_date':None,'exact_dimensions':'unknown','notes':note})
for c, v in cats.items():
 for n,d,k in v: add(n,d,k,[base+'theme-park/'+c+'/'])
add('Lost River Ride','The Lost Kingdom','water',[base+'plan-your-visit/ride-restrictions/'],'officially_listed','Restriction list and mapped relation; absent from family category listing; verify onsite season status.')
for n in ['Dino Roller','Rotataur','Dino Dig']: add(n,'Dino-Stone Park','coaster' if n=='Dino Roller' else 'flat' if n=='Rotataur' else 'play',[base+'theme-park/other-attractions/dino-stone-park/'],'officially_described','Individual ride status unclear; Dino-Stone area page says temporarily closed.')
for n,d,k in [('Go Gator','Muddy Duck Farm','coaster'),('Swoosh Air','Swoosh!','flat'),('Teacups','unknown','flat'),('Pink Elephants','unknown','flat')]: add(n,d,k,[],'mapped_only','Local OSM mapping, not authoritative current roster.')
for n,d,k in [('Cable cars','unknown','transport'),('Cycle Monorail','unknown','transport')]: add(n,d,k,[],'requested_unresolved','Do not conflate Cyclosoar or Zoo Monorail without matching identity.')
for row in rows:
 if row['name']=='Velocity':
  row['operating_status']='official page states temporarily closed for maintenance'; row['source_urls']+=[base+'theme-park/thrill-rides/velocity/']
 if row['name']=='Sik': row['installation_date']='opened summer 2022';row['source_urls']+=[base+'theme-park/thrill-rides/sik/']
 if row['name']=='Jungle Carousel': row['notes']='Official category and ride restrictions disagree on district: latter Muddy Duck Farm; verify against geographic data.'
historic=[]
for n in ['Flip Flop','Corkscrew','The Bullet','Magnum Force']:
 historic.append({'name':n,'layer':'historical_candidate','enabled_in_modern':False,'installation_date':None,'removal_date':None,'mapped_objects':osm.get(n,[]),'evidence':'Flip Flop is present in local OSM and prior K-series project historical 2024–25 context; omitted from modern official thrill roster. Dates need primary verification.' if n=='Flip Flop' else 'User requested legacy coaster; dates and footprints need source verification.'})
# Archived sightings and independent reports indicate conflicting listed/map entries.
# Their dates are secondary reports, not a verified installation/removal survey.
secondary={'Flip Flop':('2026-02','https://www.themeparks-uk.com/uk-theme-park-news/flamingo-land-resort-removes-three-classic-attractions-from-theme-park'),'Rotataur':('2026-02','https://www.themeparks-uk.com/uk-theme-park-news/flamingo-land-resort-removes-three-classic-attractions-from-theme-park'),'Teacups':('2026-02','https://www.themeparks-uk.com/uk-theme-park-news/flamingo-land-resort-removes-three-classic-attractions-from-theme-park'),'Cycle Monorail':('2018','https://themeparkarchive.com/parks/flamingo-land/cycle-monorail')}
for n,(date,url) in secondary.items():
 existing=next((h for h in historic if h['name']==n),None)
 if existing is None:
  existing={'name':n,'layer':'historical_candidate','enabled_in_modern':False,'installation_date':None,'removal_date':None,'mapped_objects':osm.get(n,[])}
  historic.append(existing)
 existing.update({'reported_removed':date,'secondary_source_url':url,'evidence':'Independent removal report; modern official/map conflict must not activate geometry. Verify dates and footprint against historic sources.'})
rows=[r for r in rows if r['name'] not in secondary]
out={'schema_version':1,'baseline':'modern official published 2026 season roster, not a same-day operating schedule; exact layout epoch and as-built siting pending','checked_date':'2026-12-23','park_status':{'source_url':base,'claim':'Park reports theme park closed for 2026 season, Christmas event open; listed does not mean currently operating.'},'mapping_source':{'path':'park-main/k05-osm-map.xml','licence':'ODbL 1.0','attribution':'© OpenStreetMap contributors','url':'https://www.openstreetmap.org/copyright','use':'geographic cross-check only, not live status'},'inventory':rows,'historical_candidates':historic}
a.output.write_text(json.dumps(out,indent=2,ensure_ascii=False)+'\n')
print(len(rows),sum(x['roster_evidence'].startswith('official') for x in rows),sum(bool(x['mapped_objects']) for x in rows),len(historic))
