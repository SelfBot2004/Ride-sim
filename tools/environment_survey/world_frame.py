"""One park coordinate frame, shared by Blender and runtime exports."""
import json, math
from pathlib import Path
def load_frame(path=None):
    p=Path(path) if path else Path(__file__).with_name("world_frame.json")
    d=json.loads(p.read_text())
    if d["crs"]!="EPSG:27700" or d["vertical_datum"]!="Ordnance Datum Newlyn" or d["unit"]!="metre":
        raise ValueError("Wrong coordinate system or datum")
    o=tuple(d["origin_bng_odn"])
    if len(o)!=3 or not all(math.isfinite(x) for x in o):
        raise ValueError("Invalid origin")
    return d
def origin(frame=None):
    return tuple((frame or load_frame())["origin_bng_odn"])
def require_origin(candidate,frame=None):
    o=origin(frame)
    if candidate is not None and (len(candidate)!=3 or any(not math.isfinite(x) or abs(x-y)>1e-7 for x,y in zip(candidate,o))):
        raise ValueError("Origin differs from shared park registration")
    return o
def bng_to_blender(e,n,h,frame=None):
    e0,n0,h0=origin(frame);return e-e0,n-n0,h-h0
def blender_to_bng(x,y,z,frame=None):
    e0,n0,h0=origin(frame);return x+e0,y+n0,z+h0
def blender_to_runtime(x,y,z): return x,z,-y
def runtime_to_blender(x,y,z): return x,-z,y
def bng_to_runtime(e,n,h,frame=None): return blender_to_runtime(*bng_to_blender(e,n,h,frame))
def runtime_to_bng(x,y,z,frame=None): return blender_to_bng(*runtime_to_blender(x,y,z),frame)
