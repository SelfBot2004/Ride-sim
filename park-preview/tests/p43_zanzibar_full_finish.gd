extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var args:=OS.get_cmdline_user_args()
 var scene:Node
 if not args.is_empty():
  var s:=GLTFState.new()
  var d:=GLTFDocument.new()
  assert(d.append_from_file(args[0],s)==OK)
  scene=d.generate_scene(s)
 else:
  scene=(load("res://actual_assets/scenic.glb") as PackedScene).instantiate()
 root.add_child(scene)
 var meshes:=scene.find_children("*","MeshInstance3D",true,false)
 if scene is MeshInstance3D:meshes.push_front(scene)
 assert(meshes.size()==1 and scene.find_children("*","CollisionObject3D",true,false).is_empty())
 var m:Mesh=(meshes[0] as MeshInstance3D).mesh
 var tris:=0;var rocks:=0;var mast:=0;var hull:=0;var rail:=0;var net:=0;var tan:=0;var boundary_rope:=0;var boundary_posts:=0
 var oldbounds:=AABB(Vector3(-35.972576,-.372583,-116.1),Vector3(95.972576,12.092583,221.008196))
 assert(m.get_aabb().position.distance_to(oldbounds.position)<.001 and m.get_aabb().end.distance_to(oldbounds.end)<.001)
 for i:int in range(m.get_surface_count()):
  var ar=m.surface_get_arrays(i);var idx:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var n:=idx.size()/3
  tris+=n
  var mat:StandardMaterial3D=m.surface_get_material(i)
  assert(mat!=null)
  var name:=mat.resource_name
  if "P43 Zanzibar observed striated scenic rock" in name:
   rocks+=n
   assert(mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
   assert(mat.normal_enabled and mat.normal_texture!=null and mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
  if "P39 Zanzibar audience-left mast" in name:
   mast+=n
   assert(mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048 and mat.normal_enabled)
  if "P28 Zanzibar evidenced weathered longitudinal hull timber" in name:hull+=n
  if "P36 Zanzibar evidenced worn curved timber rail" in name:rail+=n
  if "P29 Zanzibar observed dark rigging net" in name:net+=n
  if "K10 brown-tan rope" in name:tan+=n
  if "P43 Zanzibar observed dark front boundary rope" in name:boundary_rope+=n
  if "P43 Zanzibar observed weathered front boundary timber posts" in name:boundary_posts+=n
 assert(m.get_surface_count()==18 and tris==16631 and rocks==1080 and mast==44 and hull==152 and rail==560 and net==1808 and tan==560 and boundary_rope==440 and boundary_posts==336)
 print("P43_ZANZIBAR_FULL_FINISH_PASS ",tris," original triangles, ",m.get_surface_count()," surfaces, ",rocks," textured rock faces, ",mast," mast faces, prior hull/rail/net exact, 440 front rope and 336 posts, no collision")
 quit()
