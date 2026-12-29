"""Relational validation in addition to JSON Schema. Output is not admission."""
import json, math, sys
from pathlib import Path
import jsonschema
HERE=Path(__file__).resolve().parent
def validate(data,schema_path=HERE/'schema.json'):
 schema=json.loads(Path(schema_path).read_text())
 problems=[f'schema:{"/".join(map(str,e.absolute_path))}: {e.message}' for e in jsonschema.Draft202012Validator(schema,format_checker=jsonschema.FormatChecker()).iter_errors(data)]
 if problems:return problems
 def err(loc,msg):problems.append(f'{loc}: {msg}')
 def index(key):
  q={}
  for x in data[key]:
   if x['id'] in q:err(key,'duplicate ID '+x['id'])
   q[x['id']]=x
  return q
 sources,components,cameras,landmarks,measurements=[index(k)for k in ('sources','components','cameras','landmarks','measurements')]
 def valid_refs(loc,ids,indexed):
  if len(set(ids))!=len(ids):err(loc,'duplicate referenced IDs')
  miss=[v for v in ids if v not in indexed]
  if miss:err(loc,'unknown referenced IDs: '+','.join(miss))
  return not miss
 epoch=data['epoch']
 if epoch['start_date'] and epoch['end_date'] and epoch['start_date']>epoch['end_date']:err('epoch','dates out of order')
 if epoch['status']=='verified' and not (epoch['start_date'] and epoch['end_date']):err('epoch','verified epoch requires both date endpoints')
 for s in sources.values():
  if s['capture_date'] is None and s['date_basis']!='unknown':err(s['id'],'capture date missing for stated date basis')
  if s['capture_date'] is not None and s['date_basis']=='unknown':err(s['id'],'date basis missing')
 # Duplicates must share one independence group; URLs/hash cannot create artificial independent evidence.
 for fld in ('url','content_sha256'):
  k={}
  for s in sources.values():
   x=s[fld]
   if x and x in k and k[x]!=s['independence_group']:err(s['id'],f'same {fld} in two independence groups')
   if x:k[x]=s['independence_group']
 for c in cameras.values():
  valid_refs(c['id'],[c['source_id']],sources)
  if c['status']=='calibrated':
   if None in (c['image_size_px'],c['intrinsics_px'],c['camera_center_local_m'],c['camera_to_world_quaternion_xyzw'],c['distortion_coefficients']):err(c['id'],'incomplete calibrated camera')
   else:
    i=c['intrinsics_px'];w,h=c['image_size_px']
    if not(i['fx']>0 and i['fy']>0 and 0<=i['cx']<=w and 0<=i['cy']<=h):err(c['id'],'invalid intrinsic parameters')
    if abs(math.sqrt(sum(q*q for q in c['camera_to_world_quaternion_xyzw']))-1)>1e-4:err(c['id'],'quaternion not unit length')
    coeff=c['distortion_coefficients'];dm=c['distortion_model']
    if dm=='unknown' or (dm=='opencv_fisheye' and len(coeff)!=4) or (dm=='opencv_brown' and len(coeff) not in (4,5,8,12,14)) or (dm=='none_documented' and len(coeff)!=0):err(c['id'],'distortion model/coefficients inconsistent')
 for l in landmarks.values():
  valid_refs(l['id'],[l['component_id']],components)
  valid_refs(l['id'],l['source_ids'],sources)
  if (l['world_local_xyz_m'] is None)!=(l['uncertainty_m_95'] is None):err(l['id'],'coordinates and uncertainty must be jointly supplied')
 obs={};pairs=set()
 for o in data['observations']:
  key=(o['landmark_id'],o['camera_id'])
  if key in pairs:err('observations','duplicate landmark-camera pair '+str(key))
  pairs.add(key);obs[key]=o
  valid_refs('observation',[o['landmark_id']],landmarks);valid_refs('observation',[o['camera_id']],cameras)
  c=cameras.get(o['camera_id'])
  if c and c['image_size_px']:
   u,v=o['pixel_xy'];w,h=c['image_size_px']
   if not(0<=u<w and 0<=v<h):err('observation','pixel outside image')
 def finite(x):
  if isinstance(x,float):return math.isfinite(x)
  if isinstance(x,list):return all(finite(z)for z in x)
  if isinstance(x,dict):return all(finite(z)for z in x.values())
  return True
 if not finite(data):err('report','NaN or infinity')
 for m in measurements.values():
  loc=m['id'];kind=m['kind'];value=m['value']
  ok=valid_refs(loc,[m['component_id']],components)&valid_refs(loc,m['source_ids'],sources)&valid_refs(loc,m['camera_ids'],cameras)&valid_refs(loc,m['landmark_ids'],landmarks)
  ok=valid_refs(loc,m['metric_scale_evidence_ids'],sources)&valid_refs(loc,m['georegistration_evidence_ids'],sources)&ok
  if not set(m['metric_scale_evidence_ids']+m['georegistration_evidence_ids']).issubset(m['source_ids']):err(loc,'scale/registration references must appear in source_ids')
  if m['anchor_id'] is not None:ok=valid_refs(loc,[m['anchor_id']],components)&ok
  if m['frame']=='COMPONENT_LOCAL' and m['anchor_id'] is None:err(loc,'component-local frame needs anchor ID')
  if kind in ('dimension','angle') and value is not None and not isinstance(value,(int,float)):err(loc,'scalar measurement requires number')
  if kind=='dimension' and isinstance(value,(int,float)) and value<=0:err(loc,'dimension must be positive')
  if kind in ('point','orientation') and value is not None and not(isinstance(value,list)and len(value)==3 and all(isinstance(z,(int,float))for z in value)):err(loc,'three numeric components required')
  if kind=='polyline' and value is not None and not(isinstance(value,list)and len(value)>=2 and all(isinstance(z,list)and len(z)==3 for z in value)):err(loc,'polyline needs >=2 XYZ vectors')
  if kind=='track_profile' and value is not None:
   if not(isinstance(value,list)and len(value)>=2 and all(isinstance(z,dict)for z in value)):err(loc,'track profile requires ordered samples')
   else:
    if any(b['s_m']<=a['s_m'] for a,b in zip(value,value[1:])):err(loc,'track stations must strictly increase')
    if any((z['roll_deg'] is None)!=(z['roll_uncertainty_deg_95'] is None) for z in value):err(loc,'roll and roll uncertainty must be jointly supplied')
  expected={'dimension':'m','angle':'deg','point':'m','polyline':'m','track_profile':'mixed_m_deg','orientation':'deg'}[kind]
  if m['unit']!=expected:err(loc,'wrong units for kind')
  if kind in ('point','polyline','track_profile','orientation') and value is not None and m['frame']=='NONE':err(loc,'spatial value requires coordinates/frame')
  if m['status']=='HOLD':
   if value is not None or m['uncertainty_95'] is not None:err(loc,'HOLD: use null values; put unverified hypothesis in basis instead')
   if not m['unresolved']:err(loc,'HOLD must state missing evidence')
   continue
  if value is None:err(loc,'non-HOLD measurement missing value')
  if m['uncertainty_95'] is None or m['uncertainty_95']<=0:err(loc,'non-HOLD requires positive uncertainty')
  if m['uncertainty_unit']!=expected:err(loc,'uncertainty unit mismatch')
  if not m['source_ids'] or m['method']=='unknown':err(loc,'non-HOLD needs source and method')
  if m['status']!='CONFIRMED' or not ok:continue
  if data['dataset_kind']=='synthetic_test':err(loc,'synthetic records cannot be CONFIRMED')
  if epoch['status']!='verified':err(loc,'CONFIRMED requires verified epoch')
  if m['method'] not in ('multi_view','survey','official_dimension'):err(loc,'circular/insufficient method for CONFIRMED')
  if m['max_accepted_uncertainty_95'] is None or m['uncertainty_95'] is None or m['uncertainty_95']>m['max_accepted_uncertainty_95']:err(loc,'uncertainty exceeds or lacks preregistered tolerance')
  ss=[sources[i]for i in m['source_ids']]
  if len({s['independence_group']for s in ss})<2:err(loc,'at least two independent evidence groups required')
  if any(s['origin']!='independent_real_reference' or s['epoch_compatibility']!='matches_subject_epoch' or not s['content_sha256'] for s in ss):err(loc,'CONFIRMED needs hashed independent real references applicable to epoch')
  if not any(s['capture_date'] and s['date_basis'] in ('capture_metadata','dated_document') and epoch['start_date']<=s['capture_date']<=epoch['end_date'] for s in ss if epoch['start_date'] and epoch['end_date']):err(loc,'no dated source within verified epoch')
  if not m['metric_scale_verified'] or not m['metric_scale_evidence_ids']:err(loc,'metric scale evidence not verified')
  if kind in ('point','polyline','track_profile','orientation') and (not m['georegistered'] or not m['georegistration_evidence_ids']):err(loc,'spatial measurement not georegistered with evidence')
  if kind=='track_profile' and isinstance(value,list) and all(isinstance(z,dict)for z in value):
   for z in value:
    if z['position_uncertainty_m_95']>z['max_accepted_position_uncertainty_m_95']:err(loc,'track sample position uncertainty exceeds tolerance')
    if z['roll_deg'] is None or z['roll_uncertainty_deg_95'] is None or z['max_accepted_roll_uncertainty_deg_95'] is None or z['roll_uncertainty_deg_95']>z['max_accepted_roll_uncertainty_deg_95']:err(loc,'track sample lacks verified roll')
  if m['method']=='multi_view':
   cc=[cameras[i]for i in m['camera_ids']];fit=[c for c in cc if c['role']=='fit'];hold=[c for c in cc if c['role']=='holdout']
   if any(c['status']!='calibrated' or c['source_id'] not in m['source_ids'] for c in fit+hold):err(loc,'all fitted/held-out cameras need calibrated source')
   fgroups={c['viewpoint_group']for c in fit};hgroups={c['viewpoint_group']for c in hold}
   if len(fgroups)<3 or not hgroups or fgroups&hgroups:err(loc,'need three fit viewpoint groups and separate held-out group')
   srcfit={sources[c['source_id']]['independence_group'] for c in fit if c['source_id'] in sources};srchold={sources[c['source_id']]['independence_group']for c in hold if c['source_id'] in sources}
   if srcfit&srchold:err(loc,'held-out evidence shares fitting source group')
   centers=[c['camera_center_local_m'] for c in fit if c['camera_center_local_m'] is not None]
   independent=[]
   for v in centers:
    if all(math.dist(v,w)>.1 for w in independent):independent.append(v)
   if len(independent)<3:err(loc,'fewer than three distinct fitted camera centres')
   if any(math.dist(h['camera_center_local_m'],v)<=.1 for h in hold if h['camera_center_local_m'] is not None for v in centers):err(loc,'heldout camera overlaps fitting centre')
   lm=[landmarks[i]for i in m['landmark_ids'] if landmarks[i]['stable'] and landmarks[i]['world_local_xyz_m'] is not None]
   qualifying=[]
   for l in lm:
    fs={c['viewpoint_group']for c in fit if (l['id'],c['id']) in obs and obs[l['id'],c['id']]['is_inlier']}
    if len(fs)>=2:qualifying.append(l['id'])
   if len(qualifying)<8:err(loc,'need eight stable triangulated landmarks with >=2 fit viewpoints each')
   if sum(landmarks[l]['component_id']==m['component_id'] for l in qualifying)<4:err(loc,'need four stable landmarks on target component')
   hv=[obs[l,c['id']]for l in qualifying for c in hold if (l,c['id']) in obs]
   if len({o['landmark_id']for o in hv})<4 or m['max_holdout_reprojection_px'] is None or any(o['reprojection_error_px'] is None or not o['is_inlier'] or o['reprojection_error_px']>m['max_holdout_reprojection_px'] for o in hv):err(loc,'held-out validation insufficient or over threshold')
 return problems
if __name__=='__main__':
 if len(sys.argv)!=2:raise SystemExit('usage: python validate.py report.json')
 try:
  data=json.loads(Path(sys.argv[1]).read_text(),parse_constant=lambda x:(_ for _ in ()).throw(ValueError(x)))
  problems=validate(data)
 except (ValueError,TypeError,KeyError,FileNotFoundError) as e:raise SystemExit(f'Invalid input: {e}')
 if problems:
  print('\n'.join(problems));raise SystemExit(1)
 print('PASS: handoff format and relational checks only; Phase Zero admission still requires independent verification.')
