#!/usr/bin/env python3
"""Fail-closed, read-only host audit of private Godot source (not rendering or survey proof).
Checks source GLB integrity/metrics, exact extracted embedded image bytes, and static
collision payload identity, cardinality and visual binding before Godot export.
"""
import argparse, hashlib, json, math, pathlib, struct, sys, zlib, array, zipfile, re
P=argparse.ArgumentParser()
P.add_argument("project",type=pathlib.Path)
P.add_argument("--json",type=pathlib.Path)
P.add_argument("--baseline",type=pathlib.Path,help="previous source project for one or more material-only derivative proofs")
P.add_argument("--materials-only",nargs="*",default=[],help="IDs whose GLB non-material JSON and binary payload must remain identical")
P.add_argument("--imported",action="store_true",help="require generated scene/ETC2 payloads from a fresh Godot import")
P.add_argument("--apk",type=pathlib.Path,help="require exact packaged .scn, ETC2 and raw source metadata payloads")
args=P.parse_args(); root=args.project.resolve(); a=root/"actual_assets"
errors=[]; checks=[]
def ck(cond,label):
    if not cond: errors.append(label)
    else: checks.append(label)
    return cond
def sha(b): return hashlib.sha256(b).hexdigest()
def readj(p): return json.loads(p.read_text())
def finite(b):
    f=array.array('f'); f.frombytes(b)
    if sys.byteorder!='little':f.byteswap()
    return all(map(math.isfinite,f))
def parse_glb(b):
    magic,version,size=struct.unpack_from('<4sII',b)
    if magic!=b'glTF' or version!=2 or size!=len(b): raise ValueError("bad header")
    pos=12; chunks={}
    while pos<len(b):
        ln,typ=struct.unpack_from('<II',b,pos);pos+=8
        if ln%4 or pos+ln>len(b) or typ in chunks: raise ValueError("bad chunk length/type")
        chunks[typ]=b[pos:pos+ln];pos+=ln
    return json.loads(chunks[0x4e4f534a]),chunks.get(0x004e4942,b'')
manifest=readj(a/'manifest.json'); models=manifest["models"]
ck(manifest['schema']==1 and manifest['origin']==[477811.6840217991,480005.8051896143,23.0],"park manifest/origin")
ids={}; raw_images={}; embedded=set(); total_tris=0
for f in a.iterdir():
    if f.suffix.lower() in ('.png','.jpg','.jpeg','.webp'):
        raw_images.setdefault(sha(f.read_bytes()),[]).append(f.name)
for r in models:
    id=r['id']; uri=r['path'];m=r['metrics']
    try:
        assert id not in ids and r['kind']=='authored_actual_recreation'
        assert uri.startswith('res://actual_assets/') and uri.endswith('.glb') and '..' not in uri
        f=(root/uri[6:]).resolve();assert f.is_relative_to(a)
        ids[id]=r; b=f.read_bytes()
        ck(len(b)==r['bytes']==m['bytes'] and sha(b)==r['asset_sha256']==m['sha256'],id+' exact bytes/hash')
        doc,payload=parse_glb(b)
        meshes=doc.get('meshes',[]);acc=doc.get('accessors',[]);views=doc.get('bufferViews',[])
        for v in views:
            assert v['buffer']==0 and v.get('byteOffset',0)>=0 and v['byteLength']>=0
            assert v.get('byteOffset',0)+v['byteLength']<=len(payload)
        inst=[n['mesh'] for n in doc.get('nodes',[]) if 'mesh' in n]
        tri=0;prim=0
        for mi in inst:
            for pr in meshes[mi]['primitives']:
                assert pr.get('mode',4)==4
                count=acc[pr.get('indices',pr['attributes']['POSITION'])]['count']
                assert count%3==0
                tri+=count//3;prim+=1
        total_tris+=tri
        ck(tri==m['triangles'] and len(inst)==m['mesh_instances'],id+' instanced triangles/meshes')
        for k in ['images','animations']:
            ck(len(doc.get(k,[]))==m[k],id+' '+k)
        used={pr["material"] for mesh in meshes for pr in mesh["primitives"] if "material" in pr}
        table=len(doc.get("materials",[]))
        ck(table==m["materials"],f"{id} material table metadata: manifest={m['materials']} table={table} used={len(used)}")
        for im in doc.get('images',[]):
            v=views[im['bufferView']]; lo=v.get('byteOffset',0)
            h=sha(payload[lo:lo+v['byteLength']]);embedded.add(h)
            ck(h in raw_images,id+' extracted image '+im.get('name',str(im['bufferView'])))
        ck(all(math.isfinite(x) for x in r['bounds_xz']) and len(r['bounds_xz'])==4,id+' finite bounds')
    except Exception as exc:
        errors.append(f'{id} structural error: {exc!r}')
# Material-only derivative check: do not update any visual-collision SHA binding
# unless both the BIN payload and non-material JSON are byte-structure identical.
if args.materials_only:
    if not args.baseline: raise ValueError("--materials-only requires --baseline")
    prev_root=args.baseline.resolve()
    prev={r['id']:r for r in readj(prev_root/'actual_assets/manifest.json')['models']}
    for id in args.materials_only:
        old,pold=parse_glb((prev_root/prev[id]['path'][6:]).read_bytes())
        new,pnew=parse_glb((root/ids[id]['path'][6:]).read_bytes())
        old_mat=old.pop('materials',[])
        new_mat=new.pop('materials',[])
        ck(old==new and pold==pnew,id+' material-only invariant (all nonmaterial JSON and BIN)')
# Ensure image files still have matching import metadata; do not force all texture roles to ETC2.
for names in raw_images.values():
    for n in names:
        ck((a/(n+'.import')).exists(),'source import '+n)
ck(not (embedded-set(raw_images)), 'all unique embedded image payloads represented')
ground=readj(root/'data/terrain_meta.json')
def binding(id,src,visual):
    if id not in ids:return False
    r=ids[id];h=r['asset_sha256']; remap=r.get('spatial_remap',{})
    return h==src or (h==visual and remap.get('source_sha256')==src and remap.get('verified_exact_topology_and_nonposition_attributes') is True and remap.get('world_roundtrip_max_m',1)<=.000031)
def fences_binding(md):
    if 'fences' not in ids:return False
    row=ids['fences']; visual=row.get('asset_sha256'); derivative=row.get('p68_scoped_kumali_fence_material_derivative')
    if md.get('source_sha256')!='44328b0b185c29c9d4821bfcedeed80d386e263646c1c1463d18e9ac69909d89' or md.get('sha256')!='45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056':return False
    raw=root/row['path'][6:]
    if not raw.exists() or sha(raw.read_bytes())!=visual:return False
    if not binding('fences',md['source_sha256'],md.get('visual_sha256')):return False
    if visual=='5626fcf402d8a783dc2f6526d2e97c13a90958626d22300f2c4cf435d0c5f7fc':return derivative is None
    if visual!='98683c9402f496b7a1467587b3c4462b2637c509db29d5bbfb9eaff0c66834e6' or not isinstance(derivative,dict):return False
    return (derivative.get('source_visual_sha256')=='5626fcf402d8a783dc2f6526d2e97c13a90958626d22300f2c4cf435d0c5f7fc' and derivative.get('spatial_remap_certifies_source_visual_sha256')=='5626fcf402d8a783dc2f6526d2e97c13a90958626d22300f2c4cf435d0c5f7fc' and derivative.get('derivative_visual_sha256')==visual and derivative.get('source_collision_sha256')==md['sha256'] and derivative.get('source_triangle_count')==70644 and derivative.get('material_partition_triangles')==1236 and derivative.get('source_geometry_exact') is True and derivative.get('original_position_normal_accessor_and_binary_prefix_exact') is True and derivative.get('new_uv_attribute_only_on_material_partition') is True and derivative.get('default_native_position_quantization_max_m',1.0)<.001)
def hash_and_len(path,h,size):
    b=path.read_bytes()
    ck(sha(b)==h and len(b)==size,path.name+' hash/length')
    return b
# Collision binaries, mirror the runtime's fail-closed identity and admission checks.
f=readj(a/'paving_collision.json'); b=hash_and_len(a/'paving_collision.bin',f['sha256'],f['byte_count'])
ck(f['terrain_sha256']==ground['data_sha256'] and f['origin_bng_odn_m']==manifest['origin'],'paving terrain/origin')
for id,src in f['source_hashes'].items(): ck(binding(id,src,f['visual_hashes'].get(id)),id+' collision visual binding')
cursor=0;keys=set()
for r in f['chunks']:
    k=(r['model'],r['cx'],r['cz']);count=r['triangles'];off=r['float_offset']*4
    ck(k not in keys and off==cursor and count>0 and r['float_count']==count*9,'paving chunk '+str(k))
    cursor+=count*36;keys.add(k)
ck(cursor==len(b)==f['triangles']*36 and finite(b),'paving full finite triangle payload')
f=readj(a/'fence_collision.json'); b=hash_and_len(a/'fence_collision.bin',f['sha256'],f['bytes'])
ck(fences_binding(f),'fences collision exact source/material derivative visual binding')
cursor=0;keys=set()
for r in f['tiles']:
    k=tuple(r['tile']);count=r['triangles']
    ck(k not in keys and r['offset']==cursor and count>0,'fence tile '+str(k));keys.add(k);cursor+=count*36
ck(cursor==len(b)==f['triangle_count']*36 and finite(b),'fence full finite triangle payload')
f=readj(a/'hub_collision_default.json'); b=hash_and_len(a/f['binary_path'],f['sha256'],f['bytes'])
ck(f['coordinate_frame']['origin_bng_odn_m']==manifest['origin'] and f['source_blend_sha256']==ids['hub_f1']['source_master_hash'],'Hub source/origin')
cursor=0;keys=set(); default=0
for r in f['batches']:
    k=r['id'];count=r['vertex_count']
    ck(k not in keys and r['offset_bytes']==cursor and count>0 and count==r['triangle_count']*3,'Hub batch '+k)
    keys.add(k);cursor+=count*12
    if r['enabled_default']:default+=r['triangle_count']
ck(cursor==len(b) and default==f['default_collision_triangles'] and finite(b),'Hub default collision payload')
f=readj(a/'navigator_collision.json'); b=(a/'navigator_collision.bin').read_bytes()
magic,size,groups=struct.unpack_from('<4sII',b)
ck(magic==b'NAVC' and groups==len(f['blocks'])==8 and sha(b)==f['binary_sha256'],'Navigator collision header/hash')
payload=zlib.decompress(b[12:]); cursor=0;keys=set()
for r in f['blocks']:
    k=r['id'];count=r['vertex_count']
    ck(k not in keys and r['offset_bytes']==cursor and count>0 and count==r['triangle_count']*3 and bool(r['enabled_default'])!=(k=='plaza_floor_held'),'Navigator block '+k)
    keys.add(k);cursor+=count*12
ck(cursor==size==len(payload) and finite(payload),'Navigator complete finite payload')
b=(a/'cliff_collision.bin').read_bytes()
magic,count,size=struct.unpack_from('<4sII',b)
payload=zlib.decompress(b[12:])
ck(magic==b'CFCL' and size==len(payload)==count*12 and count==73404 and finite(payload),'Cliff complete finite 24468 triangles')
# Optional post-import/export source evidence. This check is deterministic and
# independent of rendering; the Godot scene execution suites remain necessary.
etc_paths=[]; scene_paths=[]
if args.imported or args.apk:
    for r in models:
        source=r['path'][6:]
        imp=(root/(source+".import")).read_text()
        m=re.search(r'^path="res://([^"]+)"',imp,re.M)
        if ck(m is not None,r['id']+' imported scene remap'):
            scene_paths.append(m[1])
            ck((root/m[1]).is_file(),r['id']+' imported scene present')
    for folder in [a,root/"data"/"terrain_surface"]:
        for imp in folder.glob("*.import"):
            m=re.search(r'^path\.etc2="res://([^"]+)"',imp.read_text(),re.M)
            if m:
                etc_paths.append(m[1])
                f=root/m[1]
                ck(f.is_file() and f.stat().st_size>24,"actual ETC2 payload "+m[1])
    ck(len(etc_paths)>=32 and len(etc_paths)==len(set(etc_paths)),'P09 minimum 32 original-resolution mobile texture payloads')
if args.apk:
    with zipfile.ZipFile(args.apk) as z:
        names=set(z.namelist())
        ck(z.testzip() is None,'APK ZIP integrity')
        ck(len(names)==len(z.namelist()),'APK unique entry names')
        for rel in scene_paths+etc_paths:
            path="assets/"+rel
            ck(path in names and sha(z.read(path))==sha((root/rel).read_bytes()),'exact packaged imported bytes '+rel)
        # Source manifests/runtime raw binaries retain exact bytes; excluded
        # generic synthetic keys are forbidden in actual-only build.
        held={"data/paths.json","data/buildings.json","data/rides.json","data/environment_props.json"}
        for folder in [a,root/"data",root/"data"/"terrain_surface"]:
            for f in folder.iterdir():
                if f.suffix not in (".json",".bin"):continue
                rel=str(f.relative_to(root)); path="assets/"+rel
                if rel in held:ck(path not in names,'generic payload absent '+rel);continue
                ck(path in names and sha(z.read(path))==sha(f.read_bytes()),'exact packaged raw '+rel)
        for rel in ["scripts/paths.gd","scripts/buildings.gd","scripts/environment_props.gd","scripts/rides.gd"]:
            ck("assets/"+rel not in names and "assets/"+rel+'c' not in names and "assets/"+rel+'.remap' not in names,'generic script absent '+rel)
report={'project':str(root),'models':len(models),'instanced_triangles':total_tris,'unique_embedded_image_payloads':len(embedded),'unique_raw_image_payloads':len(raw_images),'imported_scenes_checked':len(scene_paths),'etc2_payloads_checked':len(etc_paths),'checks_passed':len(checks),'errors':errors,'scope':'Private source consistency; no claim of real-world survey, visuals or Android execution'}
if args.json:args.json.write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2));sys.exit(bool(errors))
