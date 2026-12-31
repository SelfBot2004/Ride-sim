extends SceneTree
## Actual native historical roof triangles verified host-side; whole shell explicitly static approximation.
const PATH="res://scenic_previews/kumali_station.glb"
const SHA="932393a375433dcf60ae46c6d5847c5deb8b81ada5c131f9dc325f733284a117"
func _initialize()->void:call_deferred("run")
func run()->void:
 var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(mf is Dictionary and mf.models is Array)
 var row:Dictionary={}
 for item:Dictionary in mf.models:
  if item.id=="kumali_station":
   assert(row.is_empty())
   row=item
 assert(not row.is_empty() and row.path==PATH and row.sha256==SHA and row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
 if FileAccess.file_exists(PATH):assert(FileAccess.get_sha256(PATH)==SHA)
 var source:PackedScene=load(PATH);assert(source!=null)
 var n:Node=source.instantiate();root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty())
 assert(n.find_children("*","AnimationPlayer",true,false).is_empty())
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==1)
 var mi:MeshInstance3D=meshes[0];assert(mi.mesh.get_surface_count()==8)
 var tris:int=0;var textures:int=0
 for k:int in mi.mesh.get_surface_count():
  var a:Array=mi.mesh.surface_get_arrays(k);var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX];var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  assert(ids.size()%3==0 and not ids.is_empty())
  for i:int in ids:assert(i>=0 and i<vs.size())
  tris+=ids.size()/3
  var mat:Material=mi.mesh.surface_get_material(k);assert(mat is StandardMaterial3D)
  if mat.albedo_texture!=null:
   assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048);textures+=1
 assert(tris==9724 and textures==3)
 var ab:AABB=mi.global_transform*mi.mesh.get_aabb()
 assert(absf(ab.position.x-78.73375)<.02 and absf(ab.position.z+253.50803)<.02 and absf(ab.end.x-94.99757)<.02 and absf(ab.end.z+233.96892)<.02)
 print("P53_KUMALI_STATION_STATIC_PASS ",tris," visual triangles,8 surfaces,3 original 2K textures; collision/animation/access not admitted")
 quit()
