extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned:=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pinned=row.asset_sha256=="a6c8b343dd8be847ff1c523ebd0e0a812c69a8fb8fc86efcaf0c1f188bb156e5" and row.metrics.triangles==283520
 assert(pinned)
 var ps=load("res://actual_assets/hub_f1.glb") as PackedScene
 assert(ps!=null)
 var node=ps.instantiate()
 var mesh_count=0
 var triangles=0
 var meshtris=0
 var coarse_tris=0
 var painted_floor_tris=0
 var surface_count=0
 for m in node.find_children("*","MeshInstance3D",true,false):
  mesh_count+=1
  for s in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   surface_count+=1
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="R14 pit charcoal concrete":coarse_tris+=count
   if mat.resource_name=="P34 F1 observed burgundy pit apron paint visual 2K":painted_floor_tris+=count
   if mat.resource_name.begins_with("P21 F1 observed galvanised"):
    meshtris=count
    assert(mat.metallic>0.5 and mat.roughness>0.5)
    for p in a[Mesh.ARRAY_VERTEX]:assert(p.is_finite())
 assert(mesh_count==12 and triangles==283520 and surface_count==148 and meshtris==7492 and coarse_tris==60 and painted_floor_tris==4 and coarse_tris+painted_floor_tris==64)
 print("P21_F1_QUEUE_MESH_PASS",mesh_count," meshes ",triangles," tris ",meshtris," new wire-panel tris")
 node.free()
 quit()
