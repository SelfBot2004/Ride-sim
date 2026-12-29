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
 var model:Node3D=loader.model_nodes["cliff"]
 var c:=model.get_node_or_null("CliffAuthoredStaticCollision") as StaticBody3D
 assert(c!=null)
 var shape:ConcavePolygonShape3D=(c.get_child(0) as CollisionShape3D).shape
 assert(shape.get_faces().size()==73404)
 assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
 var pins:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pin:Dictionary={}
 for row:Dictionary in pins.models:
  if row.id=="cliff":pin=row
 assert(pin.asset_sha256=="ce6623c2a6d0b5187bb2e01c0e960d3f9d243309b7cab4b8760d65d5d2d0e9fc")
 if FileAccess.file_exists("res://actual_assets/cliff.glb"):
  assert(FileAccess.get_sha256("res://actual_assets/cliff.glb")==pin.asset_sha256)
 var meshes=model.find_children("*","MeshInstance3D",true,false)
 assert(meshes.size()==1)
 var m:ArrayMesh=meshes[0].mesh
 var tris=0
 var counts={}
 for i in range(m.get_surface_count()):
  var a=m.surface_get_arrays(i)
  var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var indices:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  tris+=indices.size()/3
  var label=m.surface_get_material(i).resource_name
  for p in range(0,indices.size(),3):
   var hit=true
   for k in range(3):
    var q=v[indices[p+k]]
    hit=hit and q.x>=-21.298 and q.x<=-21.129 and q.y>=4.470 and q.y<=4.606 and q.z>=-183.374 and q.z<=-183.126
   if hit:counts[label]=counts.get(label,0)+1
 assert(tris==231952 and m.get_surface_count()==33)
 print("P18_ARCH_LIGHT_COUNTS ",counts)
 assert(counts.get("K28 Cliff white",0)==24 and counts.get("K28 Cliff dark",0)==12 and counts.get("K28 Cliff silver",0)==12)
 print("P18_CLIFF_ARCH_LIGHT_PASS 48 actual source-relative fixture triangles; 33 surfaces")
 quit()
