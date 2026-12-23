"""Visual reconstruction evidence comparison, not engineering design or safety validation."""
import json, hashlib, math
from pathlib import Path
from osgeo import gdal,ogr,osr
import numpy as np
gdal.UseExceptions()
BASE=Path.cwd()
P=Path(__file__).parent
DATA=BASE/'velocity-recovery/Prior/E'
ORIGIN=np.array([477811.6840217991,480005.8051896143,23.])
L=np.load(P/'l_centers.npy');R=np.load(P/'r_centers.npy');c=(L+R)/2
bng=c+ORIGIN
def dig(p):
 h=hashlib.sha256()
 with open(p,'rb') as f:
  for b in iter(lambda:f.read(1024*1024),b''):h.update(b)
 return h.hexdigest()
def stats(a):
 a=np.asarray(a);return {k:float(v) for k,v in zip(['min','median','p95','max'],[a.min(),np.median(a),np.percentile(a,95),a.max()])}
def extract(name):
 p=DATA/f'{name}.tif';ds=gdal.Open(str(p));x0,dx,_,y0,_,dy=ds.GetGeoTransform(); a=ds.ReadAsArray()
 jj=np.floor((bng[:,1]-y0)/dy).astype(int);ii=np.floor((bng[:,0]-x0)/dx).astype(int)
 assert ((ii>=1)&(ii<a.shape[1]-1)&(jj>=1)&(jj<a.shape[0]-1)).all()
 vals=a[jj,ii]
 maxnear=np.max(np.stack([a[jj+y,ii+x] for y in [-1,0,1] for x in [-1,0,1]]),axis=0)
 return vals,maxnear,{'file':p.name,'sha256':dig(p),'pixel_m':dx,'projection':'EPSG:27700'}
ground,_,dtm=extract('Terrain_ODN');first,first3,dsm=extract('First_return_ODN')
# Public mapped outline; mapping revision date unknown, not survey-grade.
p=DATA/'Flamingo-Land-Measurements-E.geojson';d=json.load(open(p));f=next(f for f in d['features'] if f['properties'].get('osm_way')==875702547)
src=osr.SpatialReference();src.ImportFromEPSG(4326);src.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
dst=osr.SpatialReference();dst.ImportFromEPSG(27700);dst.SetAxisMappingStrategy(osr.OAMS_TRADITIONAL_GIS_ORDER)
g=ogr.CreateGeometryFromJson(json.dumps(f['geometry']));g.Transform(osr.CoordinateTransformation(src,dst))
outline_dist=[]
for x,y,z in bng:
 pt=ogr.Geometry(ogr.wkbPoint);pt.AddPoint_2D(x,y);outline_dist.append(g.Distance(pt))
outline_dist=np.array(outline_dist)
crest=int(np.argmax(bng[:,2]));nadir=int(np.argmin(bng[:,2]))
length=float(np.linalg.norm(np.roll(c,-1,axis=0)-c,axis=1).sum())
s=bng[:,2]-ground
official={'length_m':643.04,'height_m':17.37,'manufacturer':'Vekoma','primary_url':'https://www.flamingoland.co.uk/theme-park/thrill-rides/velocity/','manufacturer_confirmation':'https://www.vekoma.com/references/motorbike-coaster-1','note':'Published totals; height reference datum and length measurement convention not explicitly defined.'}
ring=g.GetGeometryRef(0)
boundary=np.array([ring.GetPoint(i)[:2] for i in range(ring.GetPointCount())])-ORIGIN[:2]
# Compact orthographic diagnostic sheet. Geometry is the frozen game mesh, not blueprint evidence.
xmin,ymin=boundary.min(axis=0)-4;xmax,ymax=boundary.max(axis=0)+4
scale=min(1000/(xmax-xmin),250/(ymax-ymin))
def point(x,y): return f'{95+(x-xmin)*scale:.2f},{95+(ymax-y)*scale:.2f}'
outline=' '.join(point(x,y) for x,y in boundary)
lines=' '.join(point(x,y) for x,y,z in np.vstack([c,c[0]]))
red=''.join(f'<circle cx="{point(x,y).split(",")[0]}" cy="{point(x,y).split(",")[1]}" r="2" fill="#df493e"/>' for (x,y,z),dis in zip(c,outline_dist) if dis>.5)
cum=np.r_[0,np.cumsum(np.linalg.norm(np.diff(c,axis=0),axis=1))]
def graph(y):return ' '.join(f'{95+1000*a/length:.2f},{590-8*b:.2f}' for a,b in zip(cum,y))
height_track=graph(bng[:,2]-23);height_dtm=graph(ground-23)
svg=f'''<svg xmlns="http://www.w3.org/2000/svg" width="1200" height="780" viewBox="0 0 1200 780"><rect width="1200" height="780" fill="#111c2b"/><g fill="#f4f4f0" font-family="sans-serif">
<text x="50" y="35" font-size="22" font-weight="bold">VELOCITY / PHASE ZERO — MODEL CROSS-CHECK</text>
<text x="50" y="60" font-size="14">K33 existing visual geometry • EPSG:27700 local metre coordinates • not a surveyed engineering drawing</text>
<polygon points="{outline}" fill="#354b56" stroke="#f3ca68" stroke-width="1.5"/>
<polyline points="{lines}" fill="none" stroke="#7ecaf2" stroke-width="1.7"/>{red}
<rect x="95" y="325" width="12" height="12" fill="#354b56" stroke="#f3ca68"/><text x="115" y="337" font-size="14">OSM mapped outline (not rail centerline)</text>
<path d="M450 331h20" stroke="#7ecaf2" stroke-width="2"/><text x="478" y="337" font-size="14">K33 rail-pair centerline</text>
<circle cx="770" cy="331" r="3" fill="#df493e"/><text x="784" y="337" font-size="14">Samples &gt;0.5 m outside perimeter</text>
<text x="95" y="380" font-size="16" font-weight="bold">Elevation profile: chainage of frozen K33 mesh</text>
<line x1="95" y1="590" x2="1095" y2="590" stroke="#728094"/>
<polyline points="{height_track}" fill="none" stroke="#7ecaf2" stroke-width="2"/>
<polyline points="{height_dtm}" fill="none" stroke="#a9bd88" stroke-width="1.5"/>
<text x="95" y="615" font-size="13">0m</text><text x="1010" y="615" font-size="13">{length:.1f}m</text><text x="95" y="640" font-size="14">Blue: model rail center; green: EA 1m DTM. Height axis relative to 23m ODN, 8px/m.</text>
<text x="95" y="678" font-weight="bold" font-size="17" fill="#f3ca68">HOLD: official length 643.04m; K33 {length:.2f}m (+{length-643.04:.2f}m).</text>
<text x="95" y="704" font-size="15">Measured model clearance max {s.max():.2f}m vs official 17.37m ride height; measurement convention unresolved.</text>
<text x="95" y="729" font-size="14">Source: Flamingo Land official ride page; Vekoma reference; EA 1m DTM; OSM way 875702547.</text>
<text x="95" y="752" font-size="14">No visual or dimensional correction authorised by this comparison. Unverified banking, support placement and gauge remain held.</text>
</g></svg>'''
(P/'velocity-phase-zero-diagnostic.svg').write_text(svg)
report={
 'scope':'Game art only; frozen K33 geometry, no changes; published dimensions and mapped outline cross-checks, no engineering approval.',
 'model':{'source':'Flamingo-Park-K33.blend','centerline_length_m':length,'bbox_local_m':[c.min(axis=0).tolist(),c.max(axis=0).tolist()],'rail_centerline_height_range_m':float(np.ptp(c[:,2])),'rail_centerline_above_underlying_DTM_m':stats(s),'highest_rail_sample':{'ODN_m':float(bng[crest,2]),'ground_ODN_m':float(ground[crest]),'rail_height_m':float(s[crest]),'BNG_EN':bng[crest,:2].tolist(),'first_return_ODN_m':float(first[crest]),'first_return_neighbourhood_max_ODN_m':float(first3[crest])},'lowest_rail_ODN_m':float(bng[nadir,2])},
 'sources':{'official':official,'DTM':dtm,'first_return':dsm,'outline':{'file':p.name,'sha256':dig(p),'osm_way':875702547,'bbox_osm_reported_m':[203.3,41.2],'note':'Mapped perimeter, not precise centerline. WGS84 to BNG via installed GDAL/PROJ; transform uncertainty not independently calibrated.'},'photo_fit':{'file':'k21-model-photo-fit.json','heldout_median_px':120.10402243909569,'pass':False,'scope':'Historic 2006 bike relative model camera fit, not track. Rejects exact train dimensions claim.'},'terrain_source':'park-main/survey-qa/verified-terrain-sources.json verifies 2021 EA DTM 1m; nominal source vertical RMSE 0.15m. Vegetation/structures confound first returns.'},
 'comparison':{'length_difference_m':length-official['length_m'],'length_difference_pct':100*(length/official['length_m']-1),'maximum_model_ground_clearance_m':float(s.max()),'max_ground_clearance_minus_published_height_m':float(s.max()-official['height_m']),'outline_samples':len(c),'outline_outside_fraction':float((outline_dist>1e-5).mean()),'outline_outside_gt_2m_fraction':float((outline_dist>2).mean()),'outline_outside_distance_m':stats(outline_dist),'rail_minus_first_return_ODN_m':stats(bng[:,2]-first),'rail_minus_local_max_first_return_ODN_m':stats(bng[:,2]-first3),'first_return_limit':'1m grid includes other structure/buildings/vegetation; highest rail may not coincide with return; comparison flags uncertain rather than passing or failing exact rail elevation.'},
 'gate':{'overall':'HOLD','mapped_plan_outline':'MAPPED_CONSTRAINT_NOT_CENTERLINE','published_total_length':'MISMATCH_REQUIRES_EXPLANATION','height':'DATUM_AND_REFERENCE_CONVENTION_UNRESOLVED','banking':'MODEL_INTERNAL_CONTINUITY_ONLY_NO_CALIBRATED_MULTI_VIEW_PROOF','rail_section_and_ties':'MODELED_CONSISTENCY_ONLY','supports':'NOT_CONFIRMED','train':'HISTORIC_PHOTO_CAMERA_FIT_REJECTED','notes':['No scale normalization permitted without independent reference evidence.','No public source has been identified for complete as-built rail centerline and twist.','Obtain camera-calibrated independent multi-view landmarks and verified elevation constraints; compare held-out viewpoints before modifying geometry.']}
}
(P/'velocity-phase-zero-evidence.json').write_text(json.dumps(report,indent=2));print(json.dumps(report['comparison'],indent=2))
