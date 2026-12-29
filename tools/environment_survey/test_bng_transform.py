#!/usr/bin/python3
"""Verify against the official Ordnance Survey NTv2 test archive, no fallback.
Run: /usr/bin/python3 test_bng_transform.py /path/grid.tif /path/OSTN15-NTv2.zip
"""
import csv
import io
import json
import math
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile
from osgeo import gdal, ogr, osr
from bng_transform import coordinate_transforms, GRID_NAME
from world_frame import origin, bng_to_blender, bng_to_runtime

GRID, OS_ARCHIVE = map(Path, sys.argv[1:3])
del sys.argv[1:3]
ORIGIN = (477811.6840217991, 480005.8051896143, 23.0)
SOURCE_URL = 'https://www.ordnancesurvey.co.uk/documents/resources/OSTN15-NTv2.zip'


class Controls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s, cls.t, cls.forward, cls.reverse = coordinate_transforms(GRID, geographic_epsg=4258)
        cls.archive = zipfile.ZipFile(OS_ARCHIVE)

    @classmethod
    def tearDownClass(cls):
        cls.archive.close()

    def records(self, name):
        rows = csv.reader(io.StringIO(self.archive.read(name).decode('ascii')))
        next(rows)
        return {x[0]: tuple(map(float, x[1:])) for x in rows}

    def test_40_independent_os_forward_controls(self):
        a = self.records('OSTN15_TestInput_ETRStoOSGB.txt')
        b = self.records('OSTN15_TestOutput_ETRStoOSGB.txt')
        self.assertEqual(set(a), set(b)); self.assertEqual(len(a), 40)
        errors = [math.dist(self.forward.TransformPoint(lon, lat)[:2], b[k])
                  for k, (lat, lon) in a.items()]
        print(f'40 official forward controls max={max(errors):.6f}m mean={sum(errors)/len(errors):.6f}m')
        self.assertLess(max(errors), 0.010)

    def test_40_independent_os_reverse_controls(self):
        a = self.records('OSTN15_TestInput_OSGBtoETRS.txt')
        b = self.records('OSTN15_TestOutput_OSGBtoETRS.txt')
        self.assertEqual(set(a), set(b)); self.assertEqual(len(a), 40)
        errors = []
        for k, (e, n) in a.items():
            lon, lat  = self.reverse.TransformPoint(e, n)[:2]
            expected_lat, expected_lon = b[k]
            # Convert angular residual using local approximate metres; independent reverse
            # reference, not an inverse-through-forward self-check.
            errors.append(math.hypot((lon-expected_lon)*111320*math.cos(math.radians(lat)),
                                     (lat-expected_lat)*111320))
        print(f'40 official reverse controls max={max(errors):.6f}m mean={sum(errors)/len(errors):.6f}m')
        self.assertLess(max(errors), 0.010)

    def test_missing_corrupt_and_wrong_crs_refused(self):
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp)/GRID_NAME
            with self.assertRaises(FileNotFoundError):
                coordinate_transforms(p, geographic_epsg=4258)
            p.write_bytes(b'corrupt')
            with self.assertRaises(ValueError):
                coordinate_transforms(p, geographic_epsg=4258)
            with self.assertRaises(ValueError):
                coordinate_transforms(GRID, geographic_epsg=3857)

    def test_outside_grid_refused(self):
        with self.assertRaises(RuntimeError):
            self.forward.TransformPoint(140.0, -40.0)

    def test_mapping_and_axis_contract(self):
        _, _, tr, back = coordinate_transforms(GRID, geographic_epsg=4326)
        e,n = tr.TransformPoint(-0.807,54.21)[:2]
        self.assertEqual((e,n), self.forward.TransformPoint(-0.807,54.21)[:2])
        self.assertEqual(origin(),ORIGIN)
        self.assertEqual(bng_to_blender(*ORIGIN),(0.,0.,0.))
        self.assertEqual(bng_to_runtime(ORIGIN[0]+1,ORIGIN[1]+2,ORIGIN[2]+3),(1.,3.,-2.))
        self.assertLess(math.dist(back.TransformPoint(e,n)[:2],(-0.807,54.21)),1e-10)

    def test_original_inventory_cli_smoke(self):
        # Synthetic, near-origin square with real OSTN15 conversion. Not park survey evidence.
        with tempfile.TemporaryDirectory() as tmp:
            p=Path(tmp); (p/'survey-qa').mkdir(); shutil.copy2(GRID,p/GRID_NAME)
            points=[(-10.,-10.),(10.,-10.),(10.,10.),(-10.,10.),(-2.,0.),(2.,0.)]
            nodes=[]
            for i,(x,y) in enumerate(points,1):
                lon,lat=self.reverse.TransformPoint(ORIGIN[0]+x,ORIGIN[1]+y)[:2]
                nodes.append(f'<node id="{i}" lon="{lon:.12f}" lat="{lat:.12f}"/>')
            xml='<osm>'+''.join(nodes)+'<way id="131497532"><nd ref="1"/><nd ref="2"/><nd ref="3"/><nd ref="4"/><nd ref="1"/><tag k="tourism" v="theme_park"/></way><way id="99"><nd ref="5"/><nd ref="6"/><tag k="highway" v="footway"/></way></osm>'
            (p/'k05-osm-map.xml').write_text(xml)
            import numpy as np
            ds=gdal.GetDriverByName('GTiff').Create(str(p/'survey-qa/verified-2021-ground-1m.tif'),50,50,1,gdal.GDT_Float32)
            ds.SetGeoTransform((ORIGIN[0]-25,1,0,ORIGIN[1]+25,0,-1)); ds.SetProjection(self.t.ExportToWkt())
            ds.GetRasterBand(1).WriteArray(np.full((50,50),23.,dtype=np.float32)); ds=None
            out=p/'inventory.json'
            cmd=[sys.executable, str(Path(__file__).with_name('inventory_geography.py')), str(p),str(out)]
            subprocess.run(cmd, check=True, capture_output=True,text=True)
            data=json.loads(out.read_text())
            row=next(r for r in data['features'] if r['id']=='way/99')
            self.assertEqual(row['xy_m'],[[-2.,0.],[2.,0.]])
            self.assertEqual(row['inside_length_m'],4.0)
            self.assertEqual(data['coordinate_frame']['origin_BNG_ODN_m'],list(ORIGIN))
            (p/GRID_NAME).unlink();out.unlink()
            fail=subprocess.run(cmd,text=True,capture_output=True)
            self.assertNotEqual(fail.returncode,0)
            self.assertIn('Required pinned OSTN15 grid missing',fail.stderr)
            self.assertFalse(out.exists())


if __name__=='__main__':
    unittest.main()
