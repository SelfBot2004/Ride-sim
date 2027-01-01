extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var match_row=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":match_row=row.asset_sha256=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf" and row.metrics.triangles==283884 and row.metrics.primitives==151 and row.metrics.materials==138
 assert(match_row)
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf")
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var n=(load("res://actual_assets/hub_f1.glb") as PackedScene).instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var silver=0;var casing=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name.begins_with("P33 Hub cafe totem estimated"):
    for pt in a[Mesh.ARRAY_VERTEX]:
     var world=pt+m.position
     assert(world.x>7.713 and world.x<8.404 and world.y>=2.987 and world.y<3.409 and world.z>-23.912 and world.z<-23.8)
    if mat.resource_name.ends_with("silver crest backing"):silver+=count
    elif mat.resource_name.ends_with("dark crest casing"):casing+=count
    else:assert(false)
 assert(meshes==12 and surfaces==151 and triangles==283884 and silver==96 and casing==288)
 print("P33_HUB_CREST_PASS ",meshes," meshes ",triangles," tris; 384 above-shell estimated visual triangles")
 n.free();quit()
