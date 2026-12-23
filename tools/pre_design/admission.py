"""Conservative predesign admission. Input records are never inferred from preview models."""
import hashlib,json,pathlib,sys,math
GATES=('reference_integrity','coordinate_datum','reference_epoch','component_coverage','tool_smoke','metric_multiview','independent_dimensions','heldout_verification','licence_and_attribution')
def verify_file(e,root):
 if not isinstance(e,dict) or not all(e.get(k) for k in ('path','sha256','method')): return False
 try:
  p=(root/e['path']).resolve()
  if not p.is_relative_to(root) or not p.is_file():return False
  with p.open('rb') as f:actual=hashlib.file_digest(f,'sha256').hexdigest()
  return actual==e['sha256']
 except (OSError,ValueError,TypeError):return False
def evaluate(rec,root):
 root=pathlib.Path(root).resolve()
 gate=rec.get('gates',{})
 issues=[]
 for g in GATES:
  x=gate.get(g,{})
  if x.get('status')!='PASS':issues.append(g+': '+str(x.get('reason','missing status')))
  elif not x.get('evidence') or not all(verify_file(v,root) for v in x['evidence']):issues.append(g+': missing/corrupt evidence')
 tri=rec.get('metric_multiview',{})
 # Minimum policy for admitting a candidate to a modelling pass, not a claim of engineering precision.
 if not (tri.get('independent_camera_centres',0)>=3 and tri.get('held_out_camera_centres',0)>=1 and tri.get('metric_scale_verified') is True and tri.get('georegistered') is True and tri.get('distinct_physical_landmarks',0)>=8):issues.append('metric_multiview: requires >=3 fitting and >=1 reserved camera, >=8 matched static landmarks, independent scale and georegistration')
 d=rec.get('dimensions',[])
 if not d:issues.append('independent_dimensions: no component dimension records')
 for m in d:
  try:
   valid=bool(m['component'] and m['independent_evidence_ids'] and len(set(m['independent_evidence_ids']))>=2 and m['estimate_m']>0 and 0<m['uncertainty_m']<=m['max_accepted_uncertainty_m'] and all(math.isfinite(m[k]) for k in ('estimate_m','uncertainty_m','max_accepted_uncertainty_m')))
  except (KeyError,TypeError):valid=False
  if not valid:issues.append('independent_dimensions: invalid component record '+str(m.get('component','unknown')))
 return {'subject':rec.get('subject'),'admission':'PASS' if not issues else 'HOLD','blockers':issues,'note':'PASS permits controlled visual modelling only; not completion or engineering certification.'}
if __name__=='__main__':
 result=evaluate(json.load(open(sys.argv[1])),sys.argv[2]);print(json.dumps(result,indent=2));sys.exit(0 if result['admission']=='PASS' else 1)
