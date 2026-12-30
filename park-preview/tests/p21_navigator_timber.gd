extends SceneTree
func _initialize()->void:
 var scene:PackedScene=load("res://actual_assets/navigator.glb")
 assert(scene!=null)
 var n=scene.instantiate()
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 var tris:=0
 var surfaces:=0
 var details={}
 for mi:MeshInstance3D in meshes:
  for i in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var count:int=a[Mesh.ARRAY_INDEX].size()/3
   tris+=count
   surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat and mat.resource_name.begins_with("P21 Navigator"):
    details[mat.resource_name]=count
    if count==96:
     assert(mat is BaseMaterial3D and mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null)
     assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==1024)
     assert(mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==1024)
 assert(meshes.size()==3 and tris==850963 and surfaces==76 and details.size()==2)
 assert(details.values().has(96) and details.values().has(144))
 assert(FileAccess.get_sha256("res://actual_assets/navigator_collision.bin")=="fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var found:=false
 for row:Dictionary in manifest.models:
  if row.id=="navigator":
   assert(row.asset_sha256=="33ffa72d1f5322681082c81c02b323713de52c6b7146b2358845aef76ba187ec")
   found=true
 assert(found)
 print("P21_NAVIGATOR_TIMBER_PASS ",tris," tris, ",surfaces," surfaces; ",details)
 n.free()
 quit()
