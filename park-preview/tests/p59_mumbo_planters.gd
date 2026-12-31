extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var row:Dictionary={}
 for item:Dictionary in m.models:
  if item.id=="mumbo_f1_raised_planters":assert(row.is_empty());row=item
 assert(not row.is_empty() and row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
 assert(row.sha256=="f0856ac2066aee82aefb0aac4831c2b768ef5549dffcbfcefe0f77e2db69e0cf" and FileAccess.get_sha256(row.path)==row.sha256)
 var n:Node=load(row.path).instantiate();root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var meshes:=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==1)
 var mesh:Mesh=meshes[0].mesh;assert(mesh.get_surface_count()==4)
 var tris:Array[int]=[]
 for i:int in mesh.get_surface_count():tris.append(int(mesh.surface_get_array_index_len(i)/3))
 assert(tris==[2828,8,288,2252])
 assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 print("P59_MUMBO_F1_PLANTERS_PASS four source-relative static planters, 5376 tris, original collision unchanged")
 quit()
