import unittest, tempfile, pathlib, hashlib
import validate_quality as validator
from validate_quality import SPEC,evaluate
E={'path':'fixture.png','sha256':'a'*64,'method':'synthetic test only','artifact_version':'fixture'}
def passing():
 return {'checks':{k:{'status':'pass','evidence':E.copy()} for c in SPEC['categories'].values() for k in c['checks']},'gates':{k:{'status':'pass','evidence':E.copy()} for k in SPEC['critical_gates']}}
class GateTests(unittest.TestCase):
 def test_full(self):
  t=passing();r=evaluate(t,evaluate(t))
  self.assertTrue(r['completion']);self.assertEqual(r['weighted_points_lower_bound'],100)
 def test_unknown_no_credit(self):
  t=passing();del t['checks']['pbr_materials'];r=evaluate(t,evaluate(passing()))
  self.assertFalse(r['completion']);self.assertEqual(r['weighted_points_lower_bound'],96.25)
 def test_unverified_pass_no_credit(self):
  t=passing();t['checks']['pbr_materials']={'status':'pass'};r=evaluate(t,evaluate(passing()))
  self.assertFalse(r['completion']);self.assertEqual(r['weighted_points_lower_bound'],96.25)
 def test_critical_blocker_even_at_100(self):
  t=passing();t['gates']['safe_gameplay_collision']={'status':'fail'}
  r=evaluate(t,evaluate(passing()));self.assertFalse(r['completion']);self.assertEqual(r['weighted_points_lower_bound'],100)
 def test_blank_baseline_blocks(self):
  r=evaluate(passing(),evaluate({}));self.assertFalse(r['completion'])
 def test_real_hash_validation(self):
  with tempfile.TemporaryDirectory() as tmp:
   validator.ARTIFACT_ROOT=pathlib.Path(tmp).resolve()
   try:
    p=pathlib.Path(tmp)/'fixture.png';p.write_bytes(b'example')
    evidence=E|{'sha256':hashlib.sha256(b'example').hexdigest()}
    self.assertTrue(validator.evidence_ok(evidence))
    p.write_bytes(b'changed')
    self.assertFalse(validator.evidence_ok(evidence))
    self.assertFalse(validator.evidence_ok(evidence|{'path':'../fixture.png'}))
   finally: validator.ARTIFACT_ROOT=None
 def test_partial_na_cannot_bypass(self):
  t=passing();t['gates']['district_access']={'status':'not_applicable','reason':'unsupported'}
  self.assertFalse(evaluate(t,evaluate(passing()))['completion'])
if __name__=='__main__':unittest.main()
