"""Strict companion to terrain_import.py on environments with GDAL instead of rasterio.
Exports native 1 m sample centres only. Do not interpolate absent terrain or silently shift the park origin.
"""
import argparse, hashlib, json, math
from pathlib import Path
import numpy as np
from osgeo import gdal,osr
from world_frame import load_frame, require_origin, bng_to_runtime
def import_tile(tile,bounds,out,frame_path=None):
    frame=load_frame(frame_path);gdal.UseExceptions()
    ds=gdal.Open(str(tile),gdal.GA_ReadOnly)
    gt=ds.GetGeoTransform();srs=osr.SpatialReference(wkt=ds.GetProjection())
    if srs.GetAuthorityCode(None)!="27700" or ds.RasterCount!=1 or not (gt[1]==1 and gt[5]==-1 and gt[2]==gt[4]==0):
        raise ValueError("Expected native north-up 1m EPSG:27700 DTM")
    west,south,east,north=map(float,bounds)
    if not (west<east and south<north):raise ValueError("Invalid bounds")
    cols=[west-gt[0],east-gt[0]];rows=[gt[3]-north,gt[3]-south]
    if any(abs(a-round(a))>1e-7 for a in cols+rows):raise ValueError("Bounds must align to native 1 m cells")
    c0,c1=map(round,cols);r0,r1=map(round,rows)
    if c0<0 or r0<0 or c1>ds.RasterXSize or r1>ds.RasterYSize:raise ValueError("Insufficient survey coverage")
    b=ds.GetRasterBand(1);z=b.ReadAsArray(c0,r0,c1-c0,r1-r0).astype(float);nod=b.GetNoDataValue()
    if not np.isfinite(z).all() or (nod is not None and np.any(z==nod)):raise ValueError("No fabricated ground fills; nodata present")
    nr,nc=z.shape
    if min(nr,nc)<2:raise ValueError("Need at least 2x2 native samples")
    out=Path(out);out.parent.mkdir(parents=True,exist_ok=True)
    with out.open("w") as f:
        f.write("# EPSG:27700 ODN; runtime X east Y up Z south; native 1m centres\n")
        for i in range(nr):
            for j in range(nc):
                f.write("v %.8f %.8f %.8f\n"%bng_to_runtime(west+j+.5,north-i-.5,z[i,j],frame))
        for i in range(nr-1):
            for j in range(nc-1):
                k=i*nc+j+1;f.write(f"f {k} {k+nc} {k+1}\nf {k+1} {k+nc} {k+nc+1}\n")
    meta={"world_frame":frame["origin_bng_odn"],"crs":"EPSG:27700","datum":"ODN as verified by source manifest","source_file":Path(tile).name,"source_sha256":hashlib.sha256(Path(tile).read_bytes()).hexdigest(),"bounds_bng":list(bounds),"resolution_m":1,"vertices":nr*nc,"triangles":2*(nr-1)*(nc-1),"shape":[nr,nc],"odn_range":[float(z.min()),float(z.max())],"scope":"Export of native measured DTM samples, no fabricated values or physical collision claims."}
    out.with_suffix(".json").write_text(json.dumps(meta,indent=2));return meta
def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("tile",type=Path);p.add_argument("--bounds",nargs=4,type=float,required=True);p.add_argument("--output",type=Path,required=True);p.add_argument("--frame",type=Path);a=p.parse_args();print(json.dumps(import_tile(a.tile,a.bounds,a.output,a.frame),indent=2))
if __name__=="__main__":main()
