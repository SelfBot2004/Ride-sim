import unittest
import numpy as np
from track_visual_audit import diagnose, ring_topology, crossmember_audit
from types import SimpleNamespace as NS
def normalize_test(v): return v/np.linalg.norm(v,axis=1)[:,None]
class TestAudit(unittest.TestCase):
 def test_loop(self):
  a=np.linspace(0,2*np.pi,101)
  c=np.c_[10*np.cos(a),10*np.sin(a),a*0]; lateral=np.c_[np.cos(a),np.sin(a),a*0]
  d=diagnose(c+lateral*.5,c-lateral*.5,c-np.array([0,0,.4]))
  self.assertTrue(d['duplicate_closing_sample'])
  self.assertAlmostEqual(d['rail_pair_spacing_m']['median'],1.0)
  self.assertLess(d['local_transported_roll_step_deg']['max'],1e-5)
  self.assertAlmostEqual(d['spine_center_offset_m']['median'],.4)
 def test_roll_discontinuity(self):
  c=np.c_[np.arange(10),np.zeros(10),np.zeros(10)]; lateral=np.tile([0.,1.,0.],(10,1));lateral[5]=[0,0,1]
  d=diagnose(c+lateral*.5,c-lateral*.5,closed=False)
  self.assertAlmostEqual(d['local_transported_roll_step_deg']['max'],90)
 def test_ring_topology(self):
  edges=[(0,1),(0,3),(3,6),(6,9),(0,9),(0,6)]
  obj=NS(data=NS(vertices=list(range(12)),edges=[NS(vertices=e)for e in edges]))
  d=ring_topology(obj,3)
  self.assertEqual(d['closing_ring_edges'],1)
  self.assertEqual(d['nonadjacent_nonclosing_ring_edges'],1)
 def test_crossmember_component_groups(self):
  class Identity:
   def __matmul__(self,x): return x
  c=np.array([[0,0,0],[1,0,0],[1,1,0],[0,1,0]],float);s=normalize_test(c-.5*np.array([1,1,0]))
  a=c+s*.5;b=c-s*.5
  pts=np.array([x for pair in zip(a,b) for x in pair])
  obj=NS(matrix_world=Identity(),data=NS(vertices=[NS(co=p)for p in pts],edges=[NS(vertices=(i,i+1))for i in range(0,len(pts),2)]))
  d=crossmember_audit(obj,a,b)
  self.assertEqual(d['mesh_components'],4)
  self.assertAlmostEqual(d['component_lateral_span_m']['median'],1)
  self.assertAlmostEqual(d['spacing_along_centerline_m']['median'],1)
 def test_degenerate(self):
  with self.assertRaises(ValueError): diagnose(np.zeros((10,3)),np.zeros((10,3)))
if __name__=='__main__': unittest.main()
