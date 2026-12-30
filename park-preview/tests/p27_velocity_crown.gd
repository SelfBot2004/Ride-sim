extends SceneTree
func _initialize()->void: call_deferred("run")
func run()->void:
 var pack:PackedScene=load("res://actual_assets/velocity_station.glb");assert(pack!=null)
 var n:=pack.instantiate();assert(n!=null);root.add_child(n)
 var items=n.find_children("*","MeshInstance3D",true,false)
 var total:int=0;var surfaces:int=0;var crown:int=0
 for mi:MeshInstance3D in items:
  for k in mi.mesh.get_surface_count():
   var a=mi.mesh.surface_get_arrays(k);var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX];total+=ids.size()/3;surfaces+=1
   if mi.name.begins_with("P27 Velocity booth open leaf crown visual estimate"):
    crown+=ids.size()/3
    assert(mi.mesh.surface_get_material(k).resource_name=="Grey painted structural steel")
 assert(items.size()==21 and surfaces==84 and total==486277 and crown==2952)
 print("P27_VELOCITY_CROWN_PASS ",total," triangles ",surfaces," surfaces ",crown," decorative open leaf crown triangles")
 quit()
