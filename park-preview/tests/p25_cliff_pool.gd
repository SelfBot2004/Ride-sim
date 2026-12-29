extends SceneTree
func _initialize()->void:
 var row:Dictionary={}
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 for record:Dictionary in manifest.models:
  if record.id=="cliff":row=record
 assert(row.asset_sha256=="41f3a893bfbbf576e36cc5f80bab361ba2036c9b0a58089666e62bccc7269c7e")
 assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
 var n:Node=(load("res://actual_assets/cliff.glb") as PackedScene).instantiate();assert(n!=null);root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 assert(meshes.size()==1)
 var mesh:ArrayMesh=meshes[0].mesh
 assert(mesh.get_surface_count()==34)
 var total:int=0;var count:int=0
 for i in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(i);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];total+=idx.size()/3
  var mat=mesh.surface_get_material(i)
  if not mat.resource_name.begins_with("K28 Cliff water P06"):continue
  assert(mat.albedo_texture!=null and mat.normal_texture!=null and mat.normal_enabled)
  assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
  assert(abs(mat.roughness-.2)<.001 and abs(mat.metallic-.08)<.001)
  assert(mat.albedo_color.is_equal_approx(Color.WHITE))
  count=idx.size()/3
 assert(total==232300 and count==220)
 print("P25_CLIFF_POOL_PASS ",total," triangles; ",count," original pool triangles; 2K olive visual + source normals")
 quit()
