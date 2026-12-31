extends SceneTree
## Decorative visual finish only; no actual tread geometry, rolling or ride-state claims.
const SHA="1479ea2c3c47da0cc4c59bc791b86c2b53ae7eb89c646bd26b3439f2e188f5ee"
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var row:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_train":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA)
 assert(row.metrics.triangles==611420 and row.metrics.primitives==278 and row.metrics.mesh_instances==15 and row.metrics.materials==33 and row.metrics.images==8)
 if FileAccess.file_exists("res://actual_assets/velocity_train.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==SHA)
 var source:PackedScene=load("res://actual_assets/velocity_train.glb");assert(source!=null)
 var n:Node=source.instantiate();root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==15)
 var surfaces:int=0;var tris:int=0;var coaches:int=0;var marked:int=0
 for mi:MeshInstance3D in meshes:
  for i:int in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=ids.size()/3;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat==null or not mat.resource_name.begins_with("P48 Velocity observed decorative front tyre center seam visual"):continue
   assert(mat is StandardMaterial3D and mat.albedo_texture!=null and absf(mat.metallic)<.001 and absf(mat.roughness-.77)<.001)
   # Godot stores imported material albedo in sRGB; GLTF source factors are linear.
   var linear:Color=mat.albedo_color.srgb_to_linear()
   assert(absf(linear.r-.018)<.001 and absf(linear.g-.019)<.001 and absf(linear.b-.021)<.001 and absf(linear.a-1.0)<.001)
   var im:Image=mat.albedo_texture.get_image();assert(im!=null and im.get_width()==2048 and im.get_height()==1024)
   if im.is_compressed():assert(im.decompress()==OK)
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var olduv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
   assert(ids.size()==480 and uv.size()==vs.size() and olduv.size()==vs.size())
   var rings:Dictionary={}
   var tiles:Dictionary={}
   for id:int in ids:
    var p:Vector3=vs[id];var q:Vector2=uv[id]
    var zc:float=.47 if p.z>0 else -.47
    assert(absf(Vector2(p.x-.63,p.y-.46).length()-.231)<.001)
    assert(absf(absf(p.z-zc)-.045)<.001)
    assert(absf(q.x-(48.0/2048.0 if p.z-zc<0 else 2000.0/2048.0))<.003)
    assert(q.y>.01 and q.y<.99)
    var tile:int=clampi(int(q.y*2),0,1)
    assert((tile==0 and zc>0) or (tile==1 and zc<0))
    var ring:int=roundi(p.z*1000);rings[ring]=rings.get(ring,0)+1
    tiles[tile]=tiles.get(tile,0)+1
   assert(rings.size()==4 and tiles.size()==2)
   for count:int in rings.values():assert(count==120)
   for count:int in tiles.values():assert(count==240)
   # Both original artist tiles must carry a narrow, continuous dark marking amid pale multipliers.
   for tile:int in range(2):
    for y:int in range(tile*512+45,tile*512+467,17):
     assert(im.get_pixel(1024,y).r<.75)
     assert(im.get_pixel(900,y).r>.94 and im.get_pixel(1150,y).r>.94)
   coaches+=1;marked+=ids.size()/3
 assert(tris==611420 and surfaces==278 and coaches==8 and marked==1280)
 print("P48_VELOCITY_FRONT_TYRE_SEAM_PASS ",tris," tris ",surfaces," surfaces ",coaches," coaches ",marked," exact decorative front crown faces; original 2K visual seam atlas")
 quit()
