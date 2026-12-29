extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(w);current_scene=w
 assert(w.boot_complete)
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 for row:Dictionary in loader.records:
  if row.id=="cliff":loader._instantiate(row,load(row.path))
 assert(loader.model_nodes.has("cliff"))
 var n:Node3D=loader.model_nodes["cliff"]
 var c:=n.get_node_or_null("CliffAuthoredStaticCollision") as StaticBody3D
 assert(c!=null)
 assert(((c.get_child(0) as CollisionShape3D).shape as ConcavePolygonShape3D).get_faces().size()==73404)
 # Packaged Android projects retain the source manifest and imported scene,
 # not the raw GLB. Enforce the source pin on both and raw hash when present.
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pin:Dictionary={}
 for row:Dictionary in manifest.models:
  if row.id=="cliff":pin=row
 assert(pin.asset_sha256=="98e2940a0f67660db84e5bd689b60bcedf3ff8870b90847e978204a269e71099")
 if FileAccess.file_exists("res://actual_assets/cliff.glb"):
  assert(FileAccess.get_sha256("res://actual_assets/cliff.glb")==pin.asset_sha256)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==1)
 var mesh:ArrayMesh=meshes[0].mesh
 var posts:Array[Vector3]=[Vector3(-28.4317875,0,-183.9425659),Vector3(-28.5,0,-183.25),Vector3(-28.4317875,0,-182.5574341)]
 var counts:Array[Dictionary]=[{},{},{}];var total:int=0
 for s in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(s);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];total+=idx.size()/3
  var label=mesh.surface_get_material(s).resource_name
  if label not in ["K28 Cliff white","K28 Cliff dark","K28 Cliff silver"]:continue
  for k in range(posts.size()):
   var p:Vector3=posts[k];var r:Vector3=(p-Vector3(-24.95,0,-183.25)).normalized();var t:Vector3=Vector3(-r.z,0,r.x);var hits:int=0
   for i in range(0,idx.size(),3):
    var ok:bool=true
    for h in range(3):
     var q:Vector3=v[idx[i+h]]-p;var rad=q.dot(r)
     ok=ok and rad<-.06 and rad>-.17 and abs(q.dot(t))<.12 and q.y>7.68 and q.y<8.15
    if ok:hits+=1
   counts[k][label]=hits
 assert(total==232300 and mesh.get_surface_count()==34)
 assert(counts[0]=={"K28 Cliff silver":30,"K28 Cliff white":34,"K28 Cliff dark":40})
 assert(counts[1]=={"K28 Cliff silver":0,"K28 Cliff white":6,"K28 Cliff dark":12})
 assert(counts[2]==counts[0])
 assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
 print("P20_CLIFF_CROWN_FIXTURES_PASS ",total," tris; observed lamp-box/lone-box/lamp-box motif ",counts," collision unchanged")
 quit()
