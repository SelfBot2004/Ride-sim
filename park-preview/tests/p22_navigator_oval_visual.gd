extends SceneTree
func _initialize()->void:
 var ps:PackedScene=load("res://actual_assets/navigator.glb")
 assert(ps!=null)
 var scene=ps.instantiate()
 var nodes=scene.find_children("*","MeshInstance3D",true,false)
 var tris:=0
 var surfaces:=0
 var count:=0
 var old_booth:=0
 var old_track:=0
 for mi:MeshInstance3D in nodes:
  for i in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var t:int=a[Mesh.ARRAY_INDEX].size()/3
   tris+=t;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat!=null and mat.resource_name.begins_with("P22 Navigator"):
    assert(mi.name.contains("DISC_ROTATION_ROOT"))
    assert(t==4560 and mat is BaseMaterial3D)
    assert(mat.albedo_color.r>mat.albedo_color.g and mat.albedo_color.g>mat.albedo_color.b)
    count+=1
   elif mat!=null and mat.resource_name.begins_with("P21 Navigator"):old_booth+=1
   elif mat!=null and mat.resource_name.begins_with("P20 Navigator"):old_track+=1
 assert(nodes.size()==3 and tris==850963 and surfaces==75 and count==1 and old_booth==2 and old_track==2)
 assert(FileAccess.get_sha256("res://actual_assets/navigator_collision.bin")=="fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var found:=false
 for row:Dictionary in manifest.models:
  if row.id=="navigator":
   assert(row.asset_sha256=="c7ac93c772f8fb0bf0fba94a1a6a92dc370149651ee616538c018ee9f7570f65")
   found=true
 assert(found)
 print("P22_NAVIGATOR_OVAL_VISUAL_PASS ",tris," tris, ",surfaces," surfaces, 4560 exact motif triangles")
 scene.free()
 quit()
