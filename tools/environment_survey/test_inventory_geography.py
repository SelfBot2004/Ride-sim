#!/usr/bin/python3
"""Real-source reproducibility and sanity tests; no write into source tree."""
import hashlib,json,sys,unittest,pathlib,tempfile,subprocess
import inventory_geography as ig
P=pathlib.Path(sys.argv.pop(1)) if len(sys.argv)>1 else pathlib.Path('park-main')
S=pathlib.Path(__file__).parent
class GeographyTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp=tempfile.TemporaryDirectory()
        cls.out=pathlib.Path(cls.tmp.name)/'inventory.json'
        ig.run(P.resolve(),cls.out)
        cls.doc=json.loads(cls.out.read_text())
    @classmethod
    def tearDownClass(cls):cls.tmp.cleanup()
    def test_source_integrity(self):
        for key,path in [('osm','k05-osm-map.xml'),('ea_ground','survey-qa/verified-2021-ground-1m.tif'),('ostn15','uk_os_OSTN15_NTv2_OSGBtoETRS.tif')]:
            self.assertEqual(self.doc['sources'][key]['sha256'],ig.digest(P/path))
        self.assertEqual(self.doc['coordinate_frame']['origin_BNG_ODN_m'],list(ig.ORIGIN))
    def test_ids_geometry_and_terrain_samples(self):
        rows=self.doc['features'];self.assertEqual(len(rows),len({r['id'] for r in rows}))
        self.assertTrue(all(r['terrain_boundary_samples']>=r['terrain_valid_samples']>=0 for r in rows))
        for r in rows:
            self.assertTrue(all(abs(k)<1800 for p in r['xy_m'] for k in p))
            if r['geometry']=='Polygon':self.assertEqual(r['xy_m'][0],r['xy_m'][-1])
            if r.get('inside_area_m2',0):self.assertGreater(r['inside_area_m2'],0)
            if r.get('inside_length_m',0):self.assertGreater(r['inside_length_m'],0)
            if r['terrain_valid_samples']:self.assertLessEqual(*r['terrain_sample_odn_min_max_m'])
        self.assertEqual(sum(self.doc['summary']['categories'].values()),len(rows))
    def test_existing_paving_candidates(self):
        r=self.doc['existing_paving_candidates']
        self.assertEqual(len(r),301)
        self.assertTrue(all(x['valid_geometry'] for x in r))
        self.assertEqual(len(set(x['code'] for x in r)),len(r))
        self.assertEqual(sum(k['count'] for k in self.doc['summary']['existing_paving_candidate_summary'].values()),len(r))
    def test_restrictions_survive_source_comparison(self):
        ids=self.doc['summary']['pedestrian_routes_absent_from_reference_routes_G']
        self.assertTrue(ids)
        rows={r['id']:r for r in self.doc['features']}
        self.assertTrue(all(rows[i]['access_evidence']=='restricted_tag' for i in ids))
        self.assertEqual(set(ids),{'way/489165567','way/1444845250'})
    def test_no_false_connectivity_claim(self):
        ids={x['id'].split('/')[1] for x in self.doc['features'] if x['category']=='pedestrian_route'}
        for c in self.doc['pedestrian_components']:self.assertTrue(set(c['way_ids'])<=ids)
        self.assertGreater(len(self.doc['pedestrian_components']),1)
        self.assertTrue(any('not operational' in x for x in self.doc['limitations']))
    def test_repeatability(self):
        repeat=self.out.with_name('repeat.json')
        ig.run(P.resolve(),repeat);self.assertEqual(self.out.read_bytes(),repeat.read_bytes())
if __name__=='__main__':unittest.main()
