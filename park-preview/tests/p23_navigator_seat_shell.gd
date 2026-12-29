extends SceneTree
func _initialize()->void:
 var ps:PackedScene=load("res://actual_assets/navigator.glb")
 assert(ps!=null)
 var scene=ps.instantiate()
 var nodes=scene.find_children("*","MeshInstance3D",true,false)
 var tris:=0
 var surfaces:=0
 var seats:=0
 var preserved:=0
 for mi:MeshInstance3D in nodes:
  for i in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var t:int=a[Mesh.ARRAY_INDEX].size()/3
   tris+=t;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat!=null and mat.resource_name.begins_with("P23 Navigator"):
    assert(mi.name.contains("DISC_ROTATION_ROOT") and t==136480 and mat is BaseMaterial3D)
    assert(is_zero_approx(mat.metallic) and is_equal_approx(mat.roughness,.29) and mat.albedo_texture!=null and mat.normal_texture!=null)
    seats+=1
   elif mat!=null and (mat.resource_name.begins_with("P20 Navigator") or mat.resource_name.begins_with("P21 Navigator") or mat.resource_name.begins_with("P22 Navigator")):preserved+=1
 assert(nodes.size()==3 and tris==850963 and surfaces==75 and seats==1 and preserved==5)
 assert(FileAccess.get_sha256("res://actual_assets/navigator_collision.bin")=="fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var found:=false
 for row:Dictionary in manifest.models:
  if row.id=="navigator":
   assert(row.asset_sha256=="c7ac93c772f8fb0bf0fba94a1a6a92dc370149651ee616538c018ee9f7570f65")
   found=true
 assert(found)
 print("P23_NAVIGATOR_SEAT_SHELL_PASS ",tris," tris, ",surfaces," surfaces, 136480 exact moulded-shell triangles")
 scene.free()
 quit()
