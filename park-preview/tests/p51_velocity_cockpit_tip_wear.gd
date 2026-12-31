extends SceneTree
## Only artist-relative pale irregular border on the existing red circular tip faces.
const SHA="1479ea2c3c47da0cc4c59bc791b86c2b53ae7eb89c646bd26b3439f2e188f5ee"
const IMG="res://actual_assets/velocity_train_P51 Velocity original cockpit red tip edge wear 2K.png"
func _initialize()->void:call_deferred("run")
func run()->void:
 var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var row:Dictionary={}
 for item:Dictionary in mf.models:
  if item.id=="velocity_train":row=item
 assert(not row.is_empty() and row.asset_sha256==SHA and row.metrics.sha256==SHA)
 assert(row.metrics.triangles==611420 and row.metrics.primitives==278 and row.metrics.mesh_instances==15 and row.metrics.materials==33 and row.metrics.images==8)
 if FileAccess.file_exists("res://actual_assets/velocity_train.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==SHA)
 if FileAccess.file_exists(IMG):assert(FileAccess.get_sha256(IMG)=="2506915b58fcea1e37698077965d2ec6d49ab6d1d334862bb3cb73485df70e25")
 var scene:PackedScene=load("res://actual_assets/velocity_train.glb");assert(scene!=null)
 var n:Node=scene.instantiate();root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==15)
 var tris:int=0;var surfaces:int=0;var coaches:int=0;var marked:int=0;var samples:int=0
 for mi:MeshInstance3D in meshes:
  for k:int in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(k);var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   tris+=ids.size()/3;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(k)
   if mat==null or not mat.resource_name.begins_with("K24 photo-visible red round decorative tip insert | P51 original rendered tip edge wear"):continue
   assert(mat is StandardMaterial3D and mat.albedo_texture!=null and absf(mat.metallic)<.001 and absf(mat.roughness-.24)<.001)
   assert(mat.albedo_color.srgb_to_linear().is_equal_approx(Color.WHITE))
   var im:Image=mat.albedo_texture.get_image();assert(im!=null and im.get_width()==2048 and im.get_height()==2048)
   if im.is_compressed():assert(im.decompress()==OK)
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var olduv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
   assert(ids.size()==360 and uv.size()==vs.size() and olduv.size()==vs.size())
   var groups:Dictionary={}
   for i:int in ids:
    var p:Vector3=vs[i];var q:Vector2=uv[i]
    assert(p.x>.885 and p.x<.905 and p.y>1.365 and p.y<1.405)
    assert(q.x>.02 and q.x<.98 and q.y>.02 and q.y<.98)
    assert(olduv[i].distance_to(Vector2(0,1))<.002)
    var tile:int=int(q.x*2)+2*int(q.y*2)
    var z_centers:Array[float]=[.79635,.14577,-.14470,-.79642]
    assert(absf(p.z-z_centers[tile])<.02)
    groups[tile]=groups.get(tile,0)+1
   assert(groups.size()==4 and groups[0]==84 and groups[1]==96 and groups[2]==90 and groups[3]==90)
   for p in [Vector2i(512,512),Vector2i(1536,512),Vector2i(512,1536),Vector2i(1536,1536)]:
    var c:Color=im.get_pixelv(p)
    assert(absf(c.r-197.0/255)<.035 and absf(c.g-36.0/255)<.035 and absf(c.b-42.0/255)<.035)
    samples+=1
   for p in [Vector2i(278,143),Vector2i(1551,67),Vector2i(399,1115),Vector2i(1452,1107)]:
    var c:Color=im.get_pixelv(p)
    assert(c.r>.6 and c.g>.55 and c.b>.50 and absf(c.r-c.g)<.20)
    samples+=1
   coaches+=1;marked+=ids.size()/3
 assert(tris==611420 and surfaces==278 and coaches==8 and marked==960 and samples==64)
 print("P51_VELOCITY_COCKPIT_TIP_WEAR_PASS ",tris," tris ",surfaces," surfaces ",coaches," coaches ",marked," existing tip triangles ",samples," original-red and pale edge texture samples; original UV0 preserved")
 quit()
