extends SceneTree
const UNDER=preload("res://scripts/velocity_underpass_guide.gd")
var player:CharacterBody3D
func _initialize()->void:call_deferred("run")
func step(t:Vector2)->bool:
 for tick in range(200):
  await physics_frame
  var delta:=t-Vector2(player.position.x,player.position.z)
  if delta.length()<.04:return true
  var u:=delta.normalized()*minf(2.5,delta.length()*60)
  player.velocity.x=u.x;player.velocity.z=u.y;player.velocity.y=-.1 if player.is_on_floor() else player.velocity.y-19./60.
  player.move_and_slide()
 return false
func run():
 var w=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(w);current_scene=w
 player=w.player;player.set_physics_process(false);w.visit_session.set_physics_process(false)
 var loader=w.layers["ActualModels"]
 var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/inner_underpass_link.json"))
 var seq:Array[Vector2]=[]
 for q in route.points:seq.append(Vector2(q[0],q[1]))
 player.position=w.ground_spawn(seq[0])
 # No force-loaded source or test-disabled model streaming. Allow all nearby imports to settle.
 var deadline=Time.get_ticks_msec()+50000
 while Time.get_ticks_msec()<deadline:
  var other_ok:=true
  for id in UNDER.WALK_MODELS:
   if id!="hub_context" and not loader.loaded_model_ids.has(id):other_ok=false
  if other_ok and loader._pending.is_empty() and loader.loaded_model_ids.has("hub_context"):
   await create_timer(1.0).timeout
   if loader._pending.is_empty():break
  await create_timer(.1).timeout
 for i in range(45):
  await physics_frame;player.velocity=Vector3(0,-.4,0);player.move_and_slide()
 print("P35_STREAM_START ",JSON.stringify({"loaded":loader.loaded_model_ids,"pending":loader._pending.get("id",""),"missing":loader.missing_model_ids,"position":player.position,"resident":UNDER.resident(w)}))
 var first=loader.loaded_model_ids.has("hub_context")
 for p in seq:assert(await step(p))
 print("P35_STREAM_SOUTH ",JSON.stringify({"loaded":loader.loaded_model_ids,"pending":loader._pending.get("id",""),"missing":loader.missing_model_ids,"position":player.position,"grounded":player.is_on_floor(),"resident":UNDER.resident(w),"underpass_available":w.underpass_walk_available()}))
 if true:
  assert(first and w.underpass_walk_available() and loader._link_prefetched.has("hub_context"))
  # Exiting just the local radius while inside ordinary 165m unload hysteresis must release an extra-only model.
  player.position=w.ground_spawn(Vector2(-32.4447,77.14));player.velocity=Vector3.ZERO
  await create_timer(1.5).timeout
  assert(not loader.loaded_model_ids.has("hub_context") and not loader._link_prefetched.has("hub_context"))
  print("P35_LOCAL_PREFETCH_RELEASE_PASS")
  # Cold local re-entry requests exactly one existing model. Leave before completion to catch stale request.
  # P85 shared lane: remain outside the link radius until any existing scenic/actual
  # request drains, rather than assuming actual can preempt a live scenic request.
  var scenery=w.get_node("ApproximateScenery")
  var lane_deadline=Time.get_ticks_msec()+40000
  while (not scenery.pending.is_empty() or not loader._pending.is_empty()) and Time.get_ticks_msec()<lane_deadline:
   await create_timer(.1).timeout
  assert(scenery.pending.is_empty() and loader._pending.is_empty())
  assert(not loader.loaded_model_ids.has("hub_context") and not loader._link_prefetched.has("hub_context"))
  print("P35_SHARED_LANE_DRAIN_BEFORE_COLD_REENTRY_PASS")
  # Set reentry and issue actual tick synchronously, before any other loader processing.
  player.position=w.ground_spawn(seq[0])
  loader._process(.25)
  assert(loader._pending.get("id","")=="hub_context" and loader._pending_link_prefetch)
  player.position=w.ground_spawn(Vector2(-32.4447,77.14))
  var stale_deadline:=Time.get_ticks_msec()+40000
  while not loader._pending.is_empty() and Time.get_ticks_msec()<stale_deadline:await create_timer(.1).timeout
  assert(not loader.loaded_model_ids.has("hub_context") and loader._pending.is_empty())
  print("P35_STALE_PREFETCH_SKIPPED_PASS")
  # Re-enter and approach north into ordinary load radius; tracking no longer extra-only.
  player.position=w.ground_spawn(seq[0])
  var until:=Time.get_ticks_msec()+40000
  while not loader.loaded_model_ids.has("hub_context") and Time.get_ticks_msec()<until:await create_timer(.1).timeout
  assert(loader.loaded_model_ids.has("hub_context") and loader._link_prefetched.has("hub_context"))
  player.position=w.ground_spawn(Vector2(-35.5,48.0))
  await create_timer(1.0).timeout
  assert(loader.loaded_model_ids.has("hub_context") and not loader._link_prefetched.has("hub_context"))
  print("P35_PREFETCH_NORMAL_RADIUS_HANDOFF_PASS")
 # Far test-only position at surveyed terrain (out of all underpass bounds), no new in-game checkpoint.
 player.position=w.ground_spawn(Vector2(190,380));player.velocity=Vector3.ZERO
 await create_timer(2.0).timeout
 assert(not loader.loaded_model_ids.has("hub_context"))
 print("P35_UNDERPASS_STREAM_PASS far_loaded=",loader.loaded_model_ids)
 quit()
