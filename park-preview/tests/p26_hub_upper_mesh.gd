extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pinned=row.asset_sha256=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf" and row.metrics.triangles==283884
 assert(pinned)
 var ps=load("res://actual_assets/hub_f1.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var screen=0;var wire=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="R13 thin dark wire appearance":wire+=count
   if mat.resource_name=="P26 Hub observed fine dark upper-deck visual screen":
    screen+=count
    assert(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR and absf(mat.alpha_scissor_threshold-.5)<.001)
    assert(mat.albedo_texture!=null and mat.albedo_texture.get_width()==512 and mat.albedo_texture.get_height()==256)
    assert(mat.cull_mode==BaseMaterial3D.CULL_DISABLED)
 assert(meshes==12 and surfaces==151 and triangles==283884 and screen==34 and wire==26208)
 print("P26_HUB_UPPER_MESH_PASS ",meshes," meshes ",triangles," tris; 34 alpha-scissor visual screen tris, ",wire," other original wire tris")
 n.free()
 quit()
