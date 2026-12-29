"""Spatially partition stationary authored GLBs; preserve all faces, UVs, normals,
materials and image streams. Nothing added. Explicit per-tile origin fixes
distance culling on a park-sized merged mesh. Runtime derivative only."""
import argparse,copy,hashlib,json,struct
from pathlib import Path
import numpy as np

def sha(b):return hashlib.sha256(b).hexdigest()
def read_file(p):
 b=p.read_bytes(); magic,ver,length=struct.unpack_from('<4sII',b);assert magic==b'glTF' and ver==2 and length==len(b)
 n,tag=struct.unpack_from('<II',b,12);assert tag==0x4e4f534a
 doc=json.loads(b[20:20+n]); bl,tag=struct.unpack_from('<II',b,20+n);assert tag==0x004e4942
 return b,doc,memoryview(b)[28+n:28+n+bl]
def access(doc,payload,i):
 a=doc['accessors'][i];v=doc['bufferViews'][a['bufferView']]
 assert not a.get('sparse') and v.get('buffer',0)==0
 n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]
 dt=np.dtype({5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}[a['componentType']])
 return np.ndarray((a['count'],n),dtype=dt,buffer=payload,offset=v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',n*dt.itemsize),dt.itemsize))
def face_signature(a,inds,translation=None):
 # Exact float32 face attributes in original winding, by source material.
 cols=[]
 for semantic,v in sorted(a.items()):
  pts=v[inds]
  if semantic=='POSITION' and translation is not None:
   pts=(pts.astype(np.float64)+np.asarray(translation,dtype=np.float64)).astype('<f4')
  cols.append(pts.astype('<f4').reshape(len(inds),-1))
 joined=np.concatenate(cols,axis=1)
 return sorted(hashlib.sha256(row.tobytes()).digest() for row in joined)
def tile(src,dest,cell):
 original,doc,payload=read_file(src)
 assert doc['nodes']==[{'mesh':0}] and len(doc['meshes'])==1 and not doc.get('animations') and not doc.get('skins')
 new=copy.deepcopy(doc);new['bufferViews']=[];new['accessors']=[];new['meshes']=[];new['nodes']=[];new['scenes']=[{'nodes':[]}];new['scene']=0
 buf=bytearray()
 def append_view(data,target=None):
  buf.extend(bytes((-len(buf))%4));offset=len(buf);buf.extend(data)
  row={'buffer':0,'byteOffset':offset,'byteLength':len(data)}
  if target is not None:row['target']=target
  idx=len(new['bufferViews']);new['bufferViews'].append(row);return idx
 image_hashes=[]
 for img in new.get('images',[]):
  assert 'bufferView'in img and 'uri' not in img
  v=doc['bufferViews'][img['bufferView']]
  bb=bytes(payload[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']])
  img['bufferView']=append_view(bb);image_hashes.append(sha(bb))
 def append_accessor(a,target,semantic):
  a=np.ascontiguousarray(a)
  component={np.dtype('<f4'):5126,np.dtype('<u4'):5125,np.dtype('<u2'):5123}[a.dtype]
  idx=len(new['accessors'])
  row={'bufferView':append_view(a.tobytes(),target),'byteOffset':0,'componentType':component,'count':a.shape[0],'type':{1:'SCALAR',2:'VEC2',3:'VEC3',4:'VEC4'}[a.shape[1]]}
  if semantic=='POSITION':row.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
  new['accessors'].append(row);return idx
 tiles={};counts={};source_sigs={};dest_sigs={};max_error=0.0;triangles=0
 for i,p in enumerate(doc['meshes'][0]['primitives']):
  assert p.get('mode',4)==4 and 'indices' in p and not p.get('targets') and not p.get('extensions')
  attrs={k:access(doc,payload,v) for k,v in p['attributes'].items()}
  assert all(v.dtype==np.dtype('<f4') for v in attrs.values())
  ind=access(doc,payload,p['indices']).reshape(-1,3)
  triangles+=len(ind)
  source_sigs[i]=face_signature(attrs,ind)
  dest_sigs[i]=[]
  xy=attrs['POSITION'][ind].mean(axis=1)[:,[0,2]]
  keys=np.floor(xy/cell).astype(int)
  for key in sorted(set(map(tuple,keys.tolist()))):
   selected=ind[(keys[:,0]==key[0])&(keys[:,1]==key[1])]
   ids,inverse=np.unique(selected,return_inverse=True)
   a={k:v[ids].copy() for k,v in attrs.items()}
   centre=np.array([key[0]*cell+cell/2,0,key[1]*cell+cell/2],dtype=np.float64)
   original_pos=a['POSITION'].copy()
   a['POSITION']=(a['POSITION'].astype(np.float64)-centre).astype('<f4')
   reconstructed=(a['POSITION'].astype(np.float64)+centre).astype('<f4')
   max_error=max(max_error,float(np.max(np.abs(original_pos.astype(np.float64)-reconstructed.astype(np.float64)))))
   assert np.max(np.abs(original_pos.astype(np.float64)-reconstructed.astype(np.float64)))<=0.000031, 'world position round trip exceeded 31 micrometres'
   new_idx=inverse.reshape(-1,3)
   assert np.array_equal(ids[new_idx],selected)
   # Original per-face position used solely in exact signature; actual derivative position separately bounded above.
   # All normal and UV bytes in derivative must still match the exact original.
   original_space=dict(a);original_space['POSITION']=original_pos
   dest_sigs[i]+=face_signature(original_space,new_idx)
   q={'attributes':{k:append_accessor(v,34962,k) for k,v in a.items()},'indices':append_accessor(new_idx.reshape(-1,1).astype('<u2' if len(ids)<65536 else '<u4'),34963,'INDEX'),'material':p['material']}
   tiles.setdefault(key,{'centre':centre.tolist(),'list':[],'triangles':0})['list'].append(q)
   tiles[key]['triangles']+=len(selected)
  assert source_sigs[i]==sorted(dest_sigs[i]),f'per-face attribute signatures differ primitive {i}'
 for (x,z),t in sorted(tiles.items()):
  name=f'AuthoredTile_{x}_{z}'
  idx=len(new['meshes']);new['meshes'].append({'name':name,'primitives':t['list']})
  new['nodes'].append({'name':name,'mesh':idx,'translation':t['centre']})
  new['scenes'][0]['nodes'].append(idx);counts[name]=t['triangles']
 new['buffers']=[{'byteLength':len(buf)}]
 js=json.dumps(new,separators=(',',':')).encode();js+=b' '*((-len(js))%4);buf.extend(bytes((-len(buf))%4))
 out=struct.pack('<4sII',b'glTF',2,12+8+len(js)+8+len(buf))+struct.pack('<II',len(js),0x4e4f534a)+js+struct.pack('<II',len(buf),0x004e4942)+buf
 dest.write_bytes(out)
 assert sum(counts.values())==triangles
 return dict(asset=src.name,source_sha256=sha(original),derived_sha256=sha(out),bytes_before=len(original),bytes_after=len(out),triangles=triangles,tiles=len(tiles),surfaces=sum(len(t['list']) for t in tiles.values()),image_sha256=image_hashes,source_face_topology_and_nonposition_attributes_exact=True,world_position_roundtrip_max_m=max_error,cell_size_m=cell,largest_tile_triangles=max(counts.values()))
if __name__=='__main__':
 ap=argparse.ArgumentParser();ap.add_argument('src',type=Path);ap.add_argument('dest',type=Path);ap.add_argument('--cell',type=int,default=64);a=ap.parse_args();print(json.dumps(tile(a.src,a.dest,a.cell),indent=2))
