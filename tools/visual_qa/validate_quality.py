import hashlib, json, pathlib, re, sys
SPEC=json.loads(pathlib.Path(__file__).with_name('quality_gates.json').read_text())
ARTIFACT_ROOT=None
def evidence_ok(e):
 valid=isinstance(e,dict) and all(isinstance(e.get(k),str) and e[k].strip() for k in ('path','method','artifact_version')) and bool(re.fullmatch(r'[0-9a-f]{64}',e.get('sha256','')))
 if not valid: return False
 if ARTIFACT_ROOT is None: return True # in-memory tests only; CLI verifies real artifact files
 try:
  p=(ARTIFACT_ROOT/e['path']).resolve()
  if not p.is_relative_to(ARTIFACT_ROOT) or not p.is_file(): return False
  with p.open('rb') as f: digest=hashlib.file_digest(f,'sha256').hexdigest()
  return digest==e['sha256']
 except (OSError,ValueError): return False
def state(record):
 if not isinstance(record,dict): return 'unknown'
 s=record.get('status')
 if s=='pass': return 'pass' if evidence_ok(record.get('evidence')) else 'unknown'
 if s=='not_applicable':
  return s if record.get('reason') and evidence_ok(record.get('review_evidence')) else 'unknown'
 return s if s in ('fail','unknown') else 'unknown'
def evaluate(doc, baseline=None):
 reasons=[]; categories={}; uncertain=False
 checks=doc.get('checks',{}); gates=doc.get('gates',{})
 for key,c in SPEC['categories'].items():
  states=[state(checks.get(k)) for k in c['checks']]
  n=len(states)-states.count('not_applicable')
  score=(states.count('pass')/n*100) if n else None
  unknown=states.count('unknown')>0
  uncertain |= unknown
  categories[key]={'percent':score,'complete_evidence':not unknown,'applicable_checks':n}
  if unknown:reasons.append(key+': missing evidence')
  if baseline is not None:
   b=baseline.get('categories',{}).get(key,{})
   if not b.get('complete_evidence') or b.get('percent') is None:
    if n:reasons.append(key+': Navigator baseline unavailable')
   elif n and score < b['percent']:reasons.append(key+': below Navigator baseline')
 total=sum(c['weight']*categories[k]['percent']/100 for k,c in SPEC['categories'].items() if categories[k]['percent'] is not None)
 applicable_weight=sum(c['weight'] for k,c in SPEC['categories'].items() if categories[k]['percent'] is not None)
 for k in SPEC['critical_gates']:
  s=state(gates.get(k))
  if s!='pass' and not (k=='simulated_operation_if_applicable' and s=='not_applicable'): reasons.append('critical gate: '+k)
 if baseline is None: reasons.append('Navigator baseline comparison not supplied')
 if not applicable_weight: reasons.append('No applicable categories')
 return {'subject':doc.get('subject'),'categories':categories,'weighted_points_lower_bound':round(total,3),'applicable_weight':applicable_weight,'completion':not reasons,'blockers':reasons}
if __name__=='__main__':
 if len(sys.argv)!=4: raise SystemExit('usage: validate_quality.py ASSESSMENT.json NAVIGATOR.json ARTIFACT_ROOT')
 ARTIFACT_ROOT=pathlib.Path(sys.argv[3]).resolve()
 subject=json.load(open(sys.argv[1])); nav=evaluate(json.load(open(sys.argv[2])))
 result=evaluate(subject,nav);print(json.dumps(result,indent=2));raise SystemExit(0 if result['completion'] else 1)
