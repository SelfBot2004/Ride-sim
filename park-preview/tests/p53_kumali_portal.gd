extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var row:Dictionary={}
 for item:Dictionary in manifest.models:
  if item.id=="kumali_entrance_portal":row=item
 assert(row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
 assert(FileAccess.get_sha256(row.path)=="79f3d05523bc0be40b399b37488f39826e52af4bde0a8caa76f9864ab57377eb")
 var n:=load(row.path).instantiate() as Node3D;root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var mesh_nodes:=n.find_children("*","MeshInstance3D",true,false);assert(mesh_nodes.size()==1)
 var m:Mesh=mesh_nodes[0].mesh;assert(m.get_surface_count()==3)
 assert(m.surface_get_array_index_len(0)==19080*3 and m.surface_get_array_index_len(1)==1584*3 and m.surface_get_array_index_len(2)==3816*3)
 var mat:StandardMaterial3D=m.surface_get_material(0);assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==1024 and mat.normal_texture==null)
 var letters:StandardMaterial3D=m.surface_get_material(2);assert(letters.albedo_texture.get_width()==2048 and letters.albedo_texture.get_height()==1024 and letters.normal_enabled and letters.normal_texture!=null and letters.normal_texture.get_width()==2048 and letters.normal_texture.get_height()==1024)
 assert(row.bounds_xz==[79.27020263671875,-184.4749755859375,92.70712280273438,-171.90084838867188])
 print("P53_KUMALI_PORTAL_PASS 24480 exact static visual triangles, 3 surfaces, unchanged rock/baskets plus optional original 6-letter PBR atlas; no ride or collision admission")
 quit()
