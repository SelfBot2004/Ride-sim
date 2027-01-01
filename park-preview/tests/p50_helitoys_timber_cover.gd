extends SceneTree
## Decorative white cover is independent of the exact old fence mesh/collision.
const SHA="88885b09dfab5e00a95774c3af61ddc059858365ab8267e3f8a0041c5180b97a"
const FENCE="98683c9402f496b7a1467587b3c4462b2637c509db29d5bbfb9eaff0c66834e6"
const PATH="res://scenic_previews/helitoys_timber_cover.glb"
func _initialize()->void:call_deferred("run")
func run()->void:
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var fence:Dictionary={}
 for r:Dictionary in mf.models:
  if r.id=="fences":fence=r
 assert(fence.asset_sha256==FENCE and fence.metrics.sha256==FENCE)
 if FileAccess.file_exists("res://actual_assets/fences.glb"):assert(FileAccess.get_sha256("res://actual_assets/fences.glb")==FENCE)
 assert(FileAccess.get_sha256("res://actual_assets/fence_collision.bin")=="45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056")
 var sm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"));var row:Dictionary={}
 for r:Dictionary in sm.models:
  if r.id=="helitoys_timber_cover":row=r
 assert(row.sha256==SHA and row.path==PATH and row.collision==false and row.ride_admitted==false and row.status=="approximate_visual_only")
 if FileAccess.file_exists(PATH):assert(FileAccess.get_sha256(PATH)==SHA)
 var s:PackedScene=load(PATH);assert(s!=null);var n:Node=s.instantiate();root.add_child(n);var ms=n.find_children("*","MeshInstance3D",true,false);assert(ms.size()==1)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var mesh:ArrayMesh=ms[0].mesh;assert(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)==5348*3)
 var mat:StandardMaterial3D=mesh.surface_get_material(0);assert(mat!=null and mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
 assert(mat.transparency==BaseMaterial3D.TRANSPARENCY_DISABLED and absf(mat.roughness-.86)<.001 and absf(mat.metallic)<.001)
 print("P50_HELITOYS_TIMBER_COVER_PASS 5348 static tris 1 mesh/material 2K atlas; current scoped fence material derivative and original collision exact")
 quit()
