import unittest,tempfile,pathlib,hashlib
from admission import evaluate,GATES
class Tests(unittest.TestCase):
 def setUp(self):
  self.temp=tempfile.TemporaryDirectory();self.path=pathlib.Path(self.temp.name);(self.path/'evidence').write_bytes(b'fixture')
  self.e={'path':'evidence','sha256':hashlib.sha256(b'fixture').hexdigest(),'method':'synthetic'}
 def tearDown(self):self.temp.cleanup()
 def fixture(self):
  return {'gates':{k:{'status':'PASS','evidence':[self.e.copy()]} for k in GATES},'metric_multiview':{'independent_camera_centres':3,'held_out_camera_centres':1,'metric_scale_verified':True,'georegistered':True,'distinct_physical_landmarks':8},'dimensions':[{'component':'fictional fixture','independent_evidence_ids':['a','b'],'estimate_m':2,'uncertainty_m':.1,'max_accepted_uncertainty_m':.2}]}
 def check(self,value):return evaluate(value,self.path)['admission']
 def test_valid(self):self.assertEqual(self.check(self.fixture()),'PASS')
 def test_missing(self):self.assertEqual(self.check({}),'HOLD')
 def test_tool_fail(self):
  d=self.fixture();d['gates']['tool_smoke']['status']='HOLD';self.assertEqual(self.check(d),'HOLD')
 def test_two_views(self):
  d=self.fixture();d['metric_multiview']['independent_camera_centres']=2;self.assertEqual(self.check(d),'HOLD')
 def test_no_independent_dimension(self):
  d=self.fixture();d['dimensions'][0]['independent_evidence_ids']=['a','a'];self.assertEqual(self.check(d),'HOLD')
 def test_uncertainty(self):
  d=self.fixture();d['dimensions'][0]['uncertainty_m']=.3;self.assertEqual(self.check(d),'HOLD')
 def test_bad_hash(self):
  d=self.fixture();(self.path/'evidence').write_bytes(b'corrupt');self.assertEqual(self.check(d),'HOLD')
if __name__=='__main__':unittest.main()
