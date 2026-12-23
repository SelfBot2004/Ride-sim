import json, math, tempfile, unittest
from pathlib import Path
from world_frame import *
class FrameTests(unittest.TestCase):
    def test_origin(self):
        self.assertEqual(bng_to_blender(*origin()),(0.,0.,0.));self.assertEqual(bng_to_runtime(*origin()),(0.,0.,0.))
    def test_axes(self):
        e,n,h=origin()
        self.assertEqual(bng_to_runtime(e+1,n+2,h+3),(1.,3.,-2.))
        self.assertEqual(blender_to_runtime(1,2,3),(1,3,-2))
    def test_round_trip(self):
        for p in [(477787.84,480189.25,82.71),(477350.5,480399.5,19.11),(478449.5,479400.5,44.1)]:
            q=runtime_to_bng(*bng_to_runtime(*p));self.assertTrue(all(abs(x-y)<1e-8 for x,y in zip(p,q)))
    def test_wrong_origin_rejected(self):
        with self.assertRaises(ValueError):require_origin((477811,480005,23))
    def test_wrong_datum_rejected(self):
        with tempfile.TemporaryDirectory() as d:
            f=load_frame();f['vertical_datum']='unknown';p=Path(d)/'frame.json';p.write_text(json.dumps(f))
            with self.assertRaises(ValueError):load_frame(p)
if __name__=="__main__":unittest.main()
