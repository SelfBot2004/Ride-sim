"""Convert surveyed EA DTM GeoTIFFs to a georeferenced OBJ terrain.
Usage: python terrain_import.py --bounds EMIN NMIN EMAX NMAX --origin E N H --output terrain.obj tile1.tif ...
Dependencies: numpy, rasterio. No synthetic elevation fallback.
"""
import argparse, json, hashlib
from pathlib import Path
import numpy as np
import rasterio
from rasterio.merge import merge
from rasterio.crs import CRS

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("tiles", nargs="+", type=Path)
    p.add_argument("--bounds", nargs=4, type=float, required=True)
    p.add_argument("--origin", nargs=3, type=float, required=True)
    p.add_argument("--output", type=Path, required=True)
    a=p.parse_args()
    west,south,east,north=a.bounds
    if not (west<east and south<north): p.error("Invalid bounds")
    datasets=[rasterio.open(t) for t in a.tiles]
    try:
        for d in datasets:
            if d.crs != CRS.from_epsg(27700): raise ValueError("Expected EPSG:27700")
            if d.count != 1: raise ValueError("Expected single-band DTM")
        data, transform=merge(datasets,bounds=a.bounds,res=1,nodata=np.nan,dtype="float32")
        z=data[0]
        if not np.isfinite(z).all(): raise ValueError("Incomplete survey coverage; no invented heights")
        rows,cols=z.shape
        if min(rows,cols)<2: raise ValueError("Insufficient terrain samples")
        e0,n0,h0=a.origin
        a.output.parent.mkdir(parents=True,exist_ok=True)
        with a.output.open("w") as f:
            f.write("# EPSG:27700; Y up; north negative Z; metres\\n".replace("\\n","\n"))
            for r in range(rows):
                for c in range(cols):
                    e,n=transform*(c+.5,r+.5)
                    f.write(f"v {e-e0:.4f} {z[r,c]-h0:.4f} {n0-n:.4f}\n")
            for r in range(rows-1):
                for c in range(cols-1):
                    i=r*cols+c+1
                    f.write(f"f {i} {i+cols} {i+1}\nf {i+1} {i+cols} {i+cols+1}\n")
        metadata={"crs":"EPSG:27700","vertical_datum":"ODN (input must be verified)","origin":a.origin,"bounds":list(rasterio.transform.array_bounds(rows,cols,transform)),"resolution_m":1,"shape":[rows,cols],"elevation_range_m":[float(z.min()),float(z.max())],"sources":[{"file":str(t),"sha256":hashlib.file_digest(t.open("rb"),"sha256").hexdigest()} for t in a.tiles]}
        a.output.with_suffix(".json").write_text(json.dumps(metadata,indent=2))
    finally:
        for d in datasets: d.close()

if __name__=="__main__": main()

