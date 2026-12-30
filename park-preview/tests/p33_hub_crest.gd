extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var match_row=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":match_row=row.asset_sha256=="a6c8b343dd8be847ff1c523ebd0e0a812c69a8fb8fc86efcaf0c1f188bb156e5" and row.metrics.triangles==283520 and row.metrics.primitives==148 and row.metrics.materials==135
 assert(match_row)
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")=="a6c8b343dd8be847ff1c523ebd0e0a812c69a8fb8fc86efcaf0c1f188bb156e5")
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
 assert(meshes==12 and surfaces==148 and triangles==283520 and silver==96 and casing==288)
 print("P33_HUB_CREST_PASS ",meshes," meshes ",triangles," tris; 384 above-shell estimated visual triangles")
 n.free();quit()
