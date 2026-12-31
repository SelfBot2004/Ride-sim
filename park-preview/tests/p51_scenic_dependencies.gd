extends SceneTree
# Native source-relative visual overlays stream only with exact actual parent residency.
class ActualStub extends Node3D:
 var model_nodes:Dictionary={}
 var _pending:Dictionary={}
func _initialize()->void:call_deferred("run")
func pump(s:Node,pred:Callable)->bool:
 for i:int in range(600):
  s._process(.36)
  if pred.call():return true
  await create_timer(.01).timeout
 return false
func run()->void:
 var w:=Node3D.new();root.add_child(w);var p:=Node3D.new();p.name="Player";w.add_child(p)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 var keep:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if row.id in ["velocity_service_panel","helitoys_timber_cover","muddy_duck_picnic_tables"]:keep.append(row)
 s.rows=keep
 assert(s.rows.size()==3 and s.rows[0].requires_actual=="velocity_station" and s.rows[1].requires_actual=="fences" and s.rows[2].requires_actual=="paving")
 p.position=Vector3(4.746,2,2.1);assert(not s.dependency_ready("velocity_station"))
 for i:int in range(6):
  s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty(),"no floating overlay while parent unavailable")
 var station:=Node3D.new();actual.add_child(station);actual.model_nodes.velocity_station=station
 assert(s.dependency_ready("velocity_station"));s._process(.36);assert(not s.pending.is_empty());actual.model_nodes.erase("velocity_station");station.queue_free()
 assert(await pump(s,func():return s.pending.is_empty()))
 assert(s.loaded.is_empty(),"stale source-relative request discarded after parent unload")
 station=Node3D.new();actual.add_child(station);actual.model_nodes.velocity_station=station
 assert(await pump(s,func():return s.loaded.has("velocity_service_panel")))
 var old:Node3D=s.loaded.velocity_service_panel;assert(old.visible and s.residency_report().triangles==72)
 station.queue_free();s._process(.0);assert(not s.loaded.has("velocity_service_panel") and not old.visible and s.residency_report().triangles==0)
 actual.model_nodes.erase("velocity_station");await process_frame
 assert(not is_instance_valid(old),"old overlay freed immediately after parent leaves")
 p.position=Vector3(62.5,6,342.0)
 for i:int in range(6):s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty())
 var fence:=Node3D.new();actual.add_child(fence);actual.model_nodes.fences=fence
 assert(await pump(s,func():return s.loaded.has("helitoys_timber_cover")))
 assert(s.residency_report().triangles==5348 and s.residency_report().mesh_instances==1)
 actual.model_nodes.clear();fence.queue_free();s._process(.0);await process_frame
 p.position=Vector3(82,6,322);assert(not s.dependency_ready("paving"));s._process(.36);assert(s.pending.is_empty())
 var paving:=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has("muddy_duck_picnic_tables")))
 assert(s.residency_report().triangles==11704 and s.residency_report().mesh_instances==1)
 actual.model_nodes.clear();paving.queue_free();s._process(.0);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty() and s.resident_dependencies.is_empty() and s.resident_counts.is_empty() and s.get_child_count()==0)
 print("P51_SCENIC_DEPENDENCIES_PASS exact parent-only residency, stale request and parent removal, no lingering visual mesh or counters")
 quit()
