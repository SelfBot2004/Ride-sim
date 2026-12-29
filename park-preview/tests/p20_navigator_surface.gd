extends SceneTree
func _initialize()->void:
 var ps:=load("res://actual_assets/navigator.glb") as PackedScene
 assert(ps!=null)
 var n:=ps.instantiate()
 var meshes:=n.find_children("*","MeshInstance3D",true,false)
 assert(meshes.size()==3)
 var tris:=0
 var surfaces:=0
 var wear:Dictionary={}
 for mi:MeshInstance3D in meshes:
  for i:int in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var count:int=a[Mesh.ARRAY_INDEX].size()/3
   tris+=count
   surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat!=null and mat.resource_name.begins_with("P20 Navigator"):
    assert(mat is BaseMaterial3D)
    wear[count]=[mat.resource_name,mat.albedo_texture!=null,mat.normal_texture!=null]
 assert(tris==850963 and surfaces==75 and wear.size()==2)
 assert(wear.has(1444) and wear[1444][1] and wear[1444][2])
 assert(wear.has(4404) and not wear[4404][1] and not wear[4404][2])
 assert(FileAccess.get_sha256("res://actual_assets/navigator_collision.bin")=="fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d")
 print("P20_NAVIGATOR_SURFACE_PASS ",tris," exact source triangles; ",surfaces," surfaces; ",wear)
 n.free()
 quit()
