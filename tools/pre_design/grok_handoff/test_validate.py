import copy,json,unittest
from pathlib import Path
from validate import validate
BASE=json.loads(Path(__file__).with_name('example-hold.json').read_text())
class Handoff(unittest.TestCase):
 def t(self,fn,needle=None):
  x=copy.deepcopy(BASE);fn(x);e=validate(x);self.assertTrue(e)
  if needle:self.assertTrue(any(needle in z for z in e),e)
 def test_hold(self):self.assertEqual(validate(BASE),[])
 def test_origin(self):self.t(lambda x:x['frame'].update(origin_bng_odn_m=[0,0,0]))
 def test_duplicate(self):self.t(lambda x:x['measurements'].append(copy.deepcopy(x['measurements'][0])),'duplicate')
 def test_bad_component(self):self.t(lambda x:x['measurements'][0].update(component_id='nope'),'unknown')
 def test_unknown_source(self):self.t(lambda x:x['measurements'][0].update(source_ids=['absent']),'unknown')
 def test_bad_hold_value(self):self.t(lambda x:x['measurements'][0].update(value=1.0),'HOLD')
 def test_confirmed_null(self):self.t(lambda x:x['measurements'][0].update(status='CONFIRMED'),'missing value')
 def test_vector_dimension(self):self.t(lambda x:x['measurements'][0].update(value=[1,2,3]),'scalar')
 def test_nan(self):self.t(lambda x:x['measurements'][0].update(value=float('nan')),'NaN')
 def test_invalid_unit(self):self.t(lambda x:x['measurements'][0].update(unit='ft'))
 def test_scale_no_ref(self):self.t(lambda x:x['measurements'][0].update(metric_scale_evidence_ids=['missing']),'unknown')
 def test_invalid_epoch(self):self.t(lambda x:x['epoch'].update(status='verified'),'both date endpoints')
 def test_negative_dimension(self):self.t(lambda x:x['measurements'][0].update(value=-3),'positive')

 def estimate(self):
  x=copy.deepcopy(BASE)
  x['sources']=[{'id':'source.one','url':'https://example.invalid/photo','title':'Synthetic example','publisher':'Tests','capture_date':'2025-01-01','date_basis':'capture_metadata','kind':'photo','independence_group':'same.group','license_or_access':'synthetic fixture','locator':'test only','notes':'not factual','content_sha256':'a'*64,'origin':'independent_real_reference','epoch_compatibility':'matches_subject_epoch'}]
  x['measurements'][0].update(value=2.0,uncertainty_95=.25,uncertainty_unit='m',status='ESTIMATED',method='single_view',source_ids=['source.one'],unresolved=[])
  return x
 def test_valid_estimated(self):self.assertEqual(validate(self.estimate()),[])
 def test_confirmed_single_source(self):
  x=self.estimate();x['epoch'].update(status='verified',start_date='2025-01-01',end_date='2025-01-01');x['dataset_kind']='real_reference'
  x['measurements'][0].update(status='CONFIRMED',method='survey',metric_scale_verified=True,metric_scale_evidence_ids=['source.one'],max_accepted_uncertainty_95=.5)
  self.assertTrue(any('two independent' in e for e in validate(x)))
 def test_duplicate_source_hash(self):
  x=self.estimate();other=copy.deepcopy(x['sources'][0]);other.update(id='source.two',url='https://example.invalid/other',independence_group='different.group');x['sources'].append(other)
  self.assertTrue(any('same content_sha256' in e for e in validate(x)))
 def test_model_derived_confirmed(self):
  x=self.estimate();x['sources'][0]['origin']='model_derived';x['measurements'][0].update(status='CONFIRMED',method='model_only')
  self.assertTrue(any('circular/insufficient' in e for e in validate(x)))

if __name__=='__main__':unittest.main(verbosity=2)
