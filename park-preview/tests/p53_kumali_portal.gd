extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var row:Dictionary={}
 for item:Dictionary in manifest.models:
  if item.id=="kumali_entrance_portal":row=item
 assert(row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
 assert(FileAccess.get_sha256(row.path)=="a0948b67f828f89d660e404b5e08f09a994c2e77d240187027f38c8182d65790")
 var n:=load(row.path).instantiate() as Node3D;root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var mesh_nodes:=n.find_children("*","MeshInstance3D",true,false);assert(mesh_nodes.size()==1)
 var m:Mesh=mesh_nodes[0].mesh;assert(m.get_surface_count()==2)
 assert(m.surface_get_array_index_len(0)==22896*3 and m.surface_get_array_index_len(1)==1584*3)
 var mat:StandardMaterial3D=m.surface_get_material(0);assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==1024)
 print("P53_KUMALI_PORTAL_PASS 24480 static visual triangles, 2 surfaces, original 2K atlas, no ride or collision admission")
 quit()
