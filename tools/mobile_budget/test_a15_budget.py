import copy, json, unittest, subprocess, sys
from pathlib import Path
from a15_budget import analyze
D=Path(__file__).parent
class TestBudget(unittest.TestCase):
    def setUp(self):
        self.p=json.loads((D/"a15-policy.json").read_text())
        self.m=json.loads((D/"fixture.json").read_text())
    def test_cli(self):
        r=subprocess.run([sys.executable,str(D/"a15_budget.py"),str(D/"fixture.json")],capture_output=True,text=True)
        self.assertEqual(r.returncode,0,r.stderr)
        self.assertEqual(json.loads(r.stdout)["samples"][0]["totals"]["texture_bytes"],5242880)
    def test_instance_counts_not_deduped(self):
        s=self.m["samples"][0]
        s["active"][1]["variant"]="near"
        t=analyze(self.p,self.m)["samples"][0]["totals"]
        self.assertEqual(t["triangles"],24000)
        self.assertEqual(t["mesh_bytes"],1048576)
    def test_duplicate_variant(self):
        self.m["samples"][0]["active"].append({"zone":"tile-a","variant":"far"})
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_unknown_metric(self):
        del self.m["zones"][0]["variants"]["near"]["draw_calls"]
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_unknown_resource(self):
        self.m["samples"][0]["resident_resources"]=["missing"]
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_unreviewed_far(self):
        self.m["zones"][0]["variants"]["far"]["reviewed"]=False
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_far_collision(self):
        self.m["zones"][0]["variants"]["far"]["collision_shapes"]=1
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_budget_failure(self):
        self.p["steady"]["triangles"]=1
        self.assertFalse(analyze(self.p,self.m)["ok"])
    def test_resident_preload(self):
        self.m["samples"][0]["active"].pop()
        self.m["samples"][0]["resident_resources"]=["far_mesh"]
        t=analyze(self.p,self.m)["samples"][0]["totals"]
        self.assertEqual(t["mesh_bytes"],1310720)
    def test_bad_hysteresis(self):
        self.p["streaming"]["near_exit_m"]=40
        self.assertFalse(analyze(self.p,self.m)["ok"])
if __name__=="__main__":unittest.main()
