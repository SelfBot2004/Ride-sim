"""Extract exact authored fence faces from unquantized, identity-baked GLB.
No generated proxy geometry. Partition by triangle centroid with actual AABB per tile.
Godot concave faces use clockwise front winding, but collision is double-sided.
"""
import argparse, hashlib, json, pathlib, struct
import numpy as np

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--project',type=pathlib.Path,default=pathlib.Path(__file__).resolve().parents[1])
    args=ap.parse_args()
    root=args.project
    source=root/'actual_assets/fences.glb'
    blob=source.read_bytes()
    magic,version,length=struct.unpack_from('<4sII',blob)
    assert magic==b'glTF' and version==2 and length==len(blob)
    n,k=struct.unpack_from('<II',blob,12)
    assert k==0x4e4f534a
    doc=json.loads(blob[20:20+n]); nbin,kbin=struct.unpack_from('<II',blob,20+n)
    assert kbin==0x004e4942
    payload=memoryview(blob)[28+n:28+n+nbin]
    assert doc['nodes']==[{'mesh':0}] and len(doc['meshes'])==1
    row=next(r for r in json.loads((root/'actual_assets/manifest.json').read_text())['models'] if r['id']=='fences')
    assert hashlib.sha256(blob).hexdigest()==row['asset_sha256']
    def accessor(i):
        a=doc['accessors'][i]; v=doc['bufferViews'][a['bufferView']]
        assert not a.get('sparse') and v.get('buffer',0)==0
        dt={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']]
        size={'SCALAR':1,'VEC3':3}[a['type']]
        return np.ndarray((a['count'],size), dtype=dt, buffer=payload, offset=v.get('byteOffset',0)+a.get('byteOffset',0), strides=(v.get('byteStride',size*np.dtype(dt).itemsize),np.dtype(dt).itemsize))
    fs=[]
    for p in doc['meshes'][0]['primitives']:
        assert p.get('mode',4)==4
        vertices=accessor(p['attributes']['POSITION']); inds=accessor(p['indices']).reshape(-1,3)
        fs.append(vertices[inds])
    faces=np.concatenate(fs)
    assert len(faces)==row['metrics']['triangles'] and np.isfinite(faces).all()
    cross=np.cross(faces[:,1]-faces[:,0],faces[:,2]-faces[:,0]); nondeg=np.linalg.norm(cross,axis=1)>1e-9
    dropped=int((~nondeg).sum()); faces=faces[nondeg]
    centres=faces.mean(axis=1)
    tiles=np.floor(centres[:,[0,2]]/32).astype(int)
    data=bytearray(); records=[]
    for x,z in sorted(set(map(tuple,tiles.tolist()))):
        f=faces[(tiles[:,0]==x)&(tiles[:,1]==z)]
        mn=f.min(axis=(0,1)); mx=f.max(axis=(0,1))
        records.append(dict(tile=[x,z],offset=len(data),triangles=len(f),bounds_xz=[float(mn[0]),float(mn[2]),float(mx[0]),float(mx[2])]))
        data+=f.astype('<f4').tobytes()
    meta=dict(schema=1,model_id='fences',source_sha256=row['asset_sha256'],format='float32-le-world-triangle-xyz',triangle_count=len(faces),degenerate_excluded=dropped,bytes=len(data),sha256=hashlib.sha256(data).hexdigest(),tiles=records)
    (root/'actual_assets/fence_collision.bin').write_bytes(data)
    (root/'actual_assets/fence_collision.json').write_text(json.dumps(meta,indent=2)+'\n')
    # Deterministic independent sample of actual tall vertical faces. Not fabricated ray targets.
    norm=cross[nondeg]; norm/=np.linalg.norm(norm,axis=1)[:,None]
    candidate=np.where((abs(norm[:,1])<.15)&(np.linalg.norm(faces[:,1]-faces[:,0],axis=1)>.08)&(np.linalg.norm(faces[:,2]-faces[:,0],axis=1)>.08))[0]
    samples=[]
    for idx in np.linspace(0,len(candidate)-1,num=40,dtype=int):
        i=candidate[idx]
        samples.append(dict(centre=faces[i].mean(axis=0).tolist(),normal=norm[i].tolist()))
    (root/'tests/fence_collision_samples.json').write_text(json.dumps(samples,indent=2)+'\n')
    print(json.dumps({k:v for k,v in meta.items() if k!='tiles'}|{'tiles':len(records),'largest_tile':max(r['triangles'] for r in records),'test_samples':len(samples)}))
if __name__=='__main__': main()
