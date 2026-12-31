extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var row:Dictionary={}
 for item:Dictionary in m.models:
  if item.id=="lost_kingdom_planting_island":assert(row.is_empty());row=item
 assert(not row.is_empty() and row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false and row.group=="scenery")
 assert(row.sha256=="560ebc3aca8322c65d6d352eebd8767c3b4967113e21bb36f927a619868450a8")
 assert(FileAccess.get_sha256(row.path)==row.sha256)
 assert(row.bounds_xz==[73.20468697,-175.30984193,80.33501852,-169.08620820])
 var n:Node=load(row.path).instantiate();root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var meshes:=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==1)
 var mesh:Mesh=meshes[0].mesh;assert(mesh.get_surface_count()==4)
 var count:=0
 for i:int in mesh.get_surface_count():count+=int(mesh.surface_get_array_index_len(i)/3)
 assert(count==12534)
 assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 print("P58_LOST_KINGDOM_PLANTER_PASS 12534 visual triangles, no collision or access admission; original collider preserved")
 quit()
