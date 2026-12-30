extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="water":pinned=row.asset_sha256=="32a0f2032eb9a59819183c758a1d4faf01422392af312afa68e776efc6ba52d6" and row.metrics.triangles==14584
 assert(pinned)
 var ps=load("res://actual_assets/water.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var pad=0;var pond=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name.begins_with("K07 splash pad"):
    pad+=count
    assert(mat.albedo_texture!=null and mat.roughness_texture!=null)
    assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048 and mat.roughness_texture.get_width()==2048 and mat.roughness_texture.get_height()==2048)
    assert(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
   if mat.resource_name.begins_with("K05"):
    pond+=count
    assert(mat.albedo_texture==null and mat.roughness_texture==null)
 assert(meshes==13 and triangles==14584 and pad==2629 and pond==11955)
 print("P30_SPLOSH_WET_SURFACE_PASS ",meshes," meshes ",triangles," tris; 2629 exact pad triangles with 2K wetness finish, original pond preserved")
 n.free()
 quit()
