extends SceneTree
class ActualStub extends Node3D:
 var model_nodes:Dictionary={}
 var _pending:Dictionary={}
func _initialize()->void:call_deferred("run")
func clean_count(n:Node)->Vector2i:
 assert(n.get_script()==null and n.get_class() in ["Node3D","MeshInstance3D"])
 var ct:=Vector2i.ZERO
 if n is MeshInstance3D:
  ct.x+=1
  for i:int in range(n.mesh.get_surface_count()):
   var sz:int=n.mesh.surface_get_array_index_len(i)
   ct.y+=int((sz if sz>0 else n.mesh.surface_get_array_len(i))/3)
 for c:Node in n.get_children():ct+=clean_count(c)
 return ct
func pump(s:Node,pred:Callable)->bool:
 for i:int in range(600):
  s._process(.36)
  if pred.call():return true
  await create_timer(.01).timeout
 return false
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var expected={"velocity_bend_fence":4308}
 var picked:Array[Dictionary]=[]
 assert(not m.models.any(func(row):return row.id=="velocity_partial_exit_side_visual"),"disconnected partial exit art held, not loaded")
 for row:Dictionary in m.models:
  if not expected.has(row.id):continue
  assert(row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false and row.requires_actual=="velocity_station")
  assert(FileAccess.get_sha256(row.path)==row.sha256)
  var scene:=load(row.path) as PackedScene;assert(scene!=null)
  var obj:=scene.instantiate()
  assert(clean_count(obj)==Vector2i(1,expected[row.id]))
  obj.free()
  picked.append(row)
 assert(picked.size()==1)
 assert(FileAccess.get_sha256("res://actual_assets/velocity_station.glb")=="67842a16c0cb6463f81f1b08b0ff69508ce84f4fa8f40f5b12866585a8485907")
 assert(FileAccess.get_sha256("res://actual_assets/velocity_track.glb")=="056a80b99282893891b18439012acb83d3d7c2cfb8af7e3d664c1e86024967bc")
 assert(FileAccess.get_sha256("res://data/terrain_heights.bin")=="b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76")
 var w:=Node3D.new();root.add_child(w);var p:=Node3D.new();p.name="Player";w.add_child(p);p.position=Vector3(5,1,-6)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 var native_rows:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if expected.has(row.id):native_rows.append(row)
 assert(native_rows.size()==1)
 s.rows=native_rows
 for i:int in range(5):s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty())
 var station:=Node3D.new();actual.add_child(station);actual.model_nodes.velocity_station=station
 assert(await pump(s,func():return s.loaded.size()==1))
 assert(s.residency_report().triangles==4308 and s.residency_report().mesh_instances==1)
 for id:String in expected:
  assert(clean_count(s.loaded[id])==Vector2i(1,expected[id]))
 station.queue_free();actual.model_nodes.clear();s._process(.0);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty() and s.get_child_count()==0 and s.residency_report().triangles==0)
 print("P52_VELOCITY_QUEUE_EXIT_PASS 4308 native visual triangles, exact parent-conditioned fence, source-pinned station and track, terrain unchanged, no real route/collision admission.")
 quit()
