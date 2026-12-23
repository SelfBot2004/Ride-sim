"""Build terrain-conforming walkable meshes from surveyed GeoJSON polygons.
Input coordinates MUST be British National Grid metres, not longitude/latitude.
Requires shapely>=2.1, rasterio, numpy. DTM must be EPSG:27700.
"""
import argparse,json,math
from pathlib import Path
import numpy as np
import rasterio
from shapely.geometry import shape,box
from shapely import constrained_delaunay_triangles
from shapely.ops import unary_union

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("polygons",type=Path)
    p.add_argument("dtm",type=Path)
    p.add_argument("output",type=Path)
    p.add_argument("--origin",nargs=3,type=float,required=True)
    a=p.parse_args()
    doc=json.loads(a.polygons.read_text())
    if doc.get("coordinate_system")!="EPSG:27700": raise ValueError("Explicit projected CRS required")
    e0,n0,h0=a.origin
    vertices=[]; faces=[]; groups=[]; report=[]
    with rasterio.open(a.dtm) as d:
        if d.crs.to_epsg()!=27700: raise ValueError("Incorrect DTM CRS")
        z=d.read(1,masked=True)
        def height(x,y):
            c,r=(~d.transform)*(x,y)
            c-=.5; r-=.5
            i,j=math.floor(r),math.floor(c)
            if i<0 or j<0 or i+1>=d.height or j+1>=d.width: raise ValueError("Outside DTM coverage")
            q=z[i:i+2,j:j+2]
            if np.ma.getmaskarray(q).any() or not np.isfinite(q).all(): raise ValueError("Missing survey elevations")
            u,v=c-j,r-i
            return float(q[0,0]*(1-u)*(1-v)+q[0,1]*u*(1-v)+q[1,0]*(1-u)*v+q[1,1]*u*v)
        seen=set(); occupied=[]
        for f in doc["features"]:
            props=f["properties"]; ident=props["id"]
            if ident in seen or not ident.replace("_","").replace("-","").isalnum(): raise ValueError("Invalid or duplicate ID")
            seen.add(ident)
            if not props.get("source") or not props.get("survey_date"): raise ValueError("Missing provenance")
            g=shape(f["geometry"])
            if g.is_empty or not g.is_valid or g.geom_type not in ("Polygon","MultiPolygon"): raise ValueError("Invalid surface "+ident)
            if any(g.intersection(other).area>0.001 for other in occupied): raise ValueError("Overlapping surface "+ident)
            occupied.append(g)
            start=len(faces)
            x0,y0,x1,y1=g.bounds
            for x in range(math.floor(x0),math.ceil(x1)):
                for y in range(math.floor(y0),math.ceil(y1)):
                    cell=g.intersection(box(x,y,x+1,y+1))
                    parts=[cell] if cell.geom_type=="Polygon" else getattr(cell,"geoms",[])
                    for part in parts:
                        if part.geom_type!="Polygon" or part.area<1e-9: continue
                        for tri in constrained_delaunay_triangles(part).geoms:
                            pts=list(tri.exterior.coords)[:3]
                            idx=[]
                            for ex,ny in pts:
                                vertices.append((ex-e0,height(ex,ny)-h0+0.015,n0-ny))
                                idx.append(len(vertices))
                            if (pts[1][0]-pts[0][0])*(pts[2][1]-pts[0][1])-(pts[1][1]-pts[0][1])*(pts[2][0]-pts[0][0])<0: idx.reverse()
                            faces.append(idx)
            groups.append((ident,start,len(faces)))
            report.append({"id":ident,"area_m2":g.area,"triangles":len(faces)-start,"source":props["source"],"survey_date":props["survey_date"],"material":props.get("material","unclassified")})
    if not faces: raise ValueError("No walkable geometry generated")
    a.output.parent.mkdir(parents=True,exist_ok=True)
    with a.output.open("w") as out:
        for v in vertices: out.write("v %.5f %.5f %.5f\n"%v)
        for ident,start,end in groups:
            out.write("g "+ident+"\n")
            for face in faces[start:end]: out.write("f %d %d %d\n"%tuple(face))
    a.output.with_suffix(".json").write_text(json.dumps({"origin":a.origin,"surfaces":report},indent=2))
if __name__=="__main__": main()

