extends SceneTree
## Photo-relative decorative fairing line only; no actual groove, geometry or ride function.
const SHA="1479ea2c3c47da0cc4c59bc791b86c2b53ae7eb89c646bd26b3439f2e188f5ee"
const OLD_IMAGE="res://actual_assets/velocity_train_P35_Velocity_Fairing_Fastener_2K.png"
const NEW_IMAGE="res://actual_assets/velocity_train_P49_Velocity_Yellow_Fairing_Panel_Seam_2K.png"
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var row:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_train":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA)
 assert(row.metrics.triangles==611420 and row.metrics.primitives==278 and row.metrics.mesh_instances==15 and row.metrics.materials==33 and row.metrics.images==8)
 if FileAccess.file_exists("res://actual_assets/velocity_train.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==SHA)
 if FileAccess.file_exists(OLD_IMAGE):assert(FileAccess.get_sha256(OLD_IMAGE)=="862e432563b390e0e2a3d196ec867d9e92329691626074c2001606e3146bbca5")
 if FileAccess.file_exists(NEW_IMAGE):assert(FileAccess.get_sha256(NEW_IMAGE)=="1f037cc8da27da8b78f1489102b0b8024d09c7ea32e4289cbe5ec2f1f92d0a8f")
 var oldtex:Texture2D=load(OLD_IMAGE);assert(oldtex!=null)
 var old:Image=oldtex.get_image();assert(old!=null and old.get_width()==2048 and old.get_height()==2048)
 if old.is_compressed():assert(old.decompress()==OK)
 var scene:PackedScene=load("res://actual_assets/velocity_train.glb");assert(scene!=null)
 var n:Node=scene.instantiate();root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==15)
 var tris:int=0;var surfaces:int=0;var found:int=0
 var screws:int=0;var sample_count:int=0
 for mi:MeshInstance3D in meshes:
  for k:int in mi.mesh.get_surface_count():
   var arr:Array=mi.mesh.surface_get_arrays(k);var indices:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
   tris+=indices.size()/3;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(k)
   if mat==null or not mat.resource_name.begins_with("P35 Velocity yellow fairing visual fastener details | P49 photo-relative panel seam"):continue
   assert(mat is StandardMaterial3D and mat.albedo_texture!=null and mat.roughness_texture!=null and mat.roughness_texture.get_width()==2048)
   assert(indices.size()==1710*3 and arr[Mesh.ARRAY_TEX_UV].size()==arr[Mesh.ARRAY_VERTEX].size() and arr[Mesh.ARRAY_TEX_UV2].size()==arr[Mesh.ARRAY_VERTEX].size())
   var new:Image=mat.albedo_texture.get_image();assert(new!=null and new.get_width()==2048 and new.get_height()==2048)
   if new.is_compressed():assert(new.decompress()==OK)
   # Compare exact imported texel neighborhoods of all 4 old P35 fasteners to archived unchanged original image.
   for p in [Vector2i(482,1273),Vector2i(445,1248),Vector2i(479,1714),Vector2i(517,1691)]:
    for y in range(p.y-4,p.y+5):
     for x in range(p.x-4,p.x+5):
      var a:Color=old.get_pixel(x,y);var b:Color=new.get_pixel(x,y)
      assert(absf(a.r-b.r)<.005 and absf(a.g-b.g)<.005 and absf(a.b-b.b)<.005)
    screws+=1
   # Actual new line atlas locations must be darker than original white panel; distributed across multiple charts.
   for p in [Vector2i(469,1364),Vector2i(482,1894),Vector2i(472,1443),Vector2i(499,1685),Vector2i(1012,1330),Vector2i(489,1821),Vector2i(493,1745),Vector2i(1049,1010),Vector2i(467,1302),Vector2i(1510,671),Vector2i(495,833),Vector2i(840,805)]:
    assert(old.get_pixelv(p).r>.94 and new.get_pixelv(p).r<old.get_pixelv(p).r-.07)
    sample_count+=1
   found+=1
 assert(tris==611420 and surfaces==278 and found==8 and screws==32 and sample_count==96)
 print("P49_VELOCITY_FAIRING_PANEL_SEAM_PASS ",tris," tris ",surfaces," surfaces ",found," coaches ",screws," original fastener neighborhoods exact ",sample_count," new line samples")
 quit()
