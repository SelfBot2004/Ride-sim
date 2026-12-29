extends SceneTree
func _initialize() -> void:
 var ps=load("res://actual_assets/velocity_train.glb")
 assert(ps is PackedScene)
 var scene=ps.instantiate()
 root.add_child(scene)
 var found=0
 var mesh_count=0
 for node in scene.find_children("*","MeshInstance3D",true,false):
  mesh_count+=1
  for i in range(node.mesh.get_surface_count()):
   var mat=node.mesh.surface_get_material(i)
   if mat and "transparent tinted" in mat.resource_name:
    assert(mat is BaseMaterial3D)
    assert(is_equal_approx(mat.albedo_color.a,.24))
    assert(is_equal_approx(mat.roughness,.13))
    print("TRANSPARENCY ",mat.transparency); assert(mat.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED)
    assert(mat.cull_mode==BaseMaterial3D.CULL_DISABLED)
    print("SCREEN_MATERIAL ",node.name," ",mat.albedo_color," roughness=",mat.roughness)
    found+=1
 assert(found==8)
 print("P19_VELOCITY_SCREEN_PASS meshes=",mesh_count," screen_instances=",found)
 quit(0)
