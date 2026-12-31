extends SceneTree
const RING=preload("res://scripts/p59_planter_collision_runtime.gd")
const CENTER:=Vector2(76.60,-172.08)
var w:Node3D
var p:CharacterBody3D
var guard:Node
var failures:=0
var checks:=0
func ck(ok:bool,name0:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",name0)
func at()->Vector2:return Vector2(p.position.x,p.position.z)
func tick(v:Vector2)->void:
 await physics_frame
 guard.update_live()
 p.velocity.x=v.x;p.velocity.z=v.y
 p.velocity.y=p.velocity.y-19.0/60.0 if not p.is_on_floor() else -.2
 p.move_and_slide()
func _initialize()->void:call_deferred("run")
func run()->void:
 w=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(w);current_scene=w
 var actual:Node=w.layers["ActualModels"];actual._test_mode=true
 var pc:Node=w.layers["PavingCollision"];var scenery:Node=w.get_node("ApproximateScenery");scenery.set_process(false)
 guard=w.get_node("LostKingdomPlanterCollision");p=w.player;p.set_physics_process(false);w.visit_session.set_physics_process(false);w.visit_session.awaiting_continue=false
 ck(guard.available,"verified source guard")
 if not guard.available:quit(1);return
 for r:Dictionary in actual.records:
  if r.id=="paving":actual._instantiate(r,load(r.path))
 await physics_frame
 var q:=Vector2(-INF,0)
 for v:Vector2 in guard.outline:
  if v.x>q.x:q=v
 var outdir:Vector2=(q-CENTER).normalized()
 var start:Vector2=q+outdir*.15
 ck(not guard.sample_inside(start) and guard.boundary_distance(start)<.37,"test point outside contour but inside activation clearance")
 pc.update_near(start)
 await physics_frame
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(start.x,10,start.y),Vector3(start.x,-10,start.y),1,[p.get_rid()])
 var hit:=w.get_world_3d().direct_space_state.intersect_ray(ray)
 ck(not hit.is_empty(),"source floor present at former near-rim save")
 if hit.is_empty():quit(1);return
 p.position=Vector3(start.x,hit.position.y+.2,start.y);p.velocity=Vector3.ZERO
 for i:int in range(35):await tick(Vector2.ZERO)
 var prewarm:=load(RING.PLANTER) as PackedScene
 ck(prewarm!=null,"actual native P58 visual packed scene")
 for i:int in range(1600):
  scenery._process(.36)
  if scenery.loaded.has(RING.VISUAL_ID):break
  OS.delay_msec(6);await process_frame
 ck(scenery.loaded.has(RING.VISUAL_ID),"production scenic streamer loaded")
 if not scenery.loaded.has(RING.VISUAL_ID):quit(1);return
 guard.update_live()
 ck(not guard.active and guard.reason=="RECOVERY_NEAR_RIM_WALK_OUT","near-rim old-save guard waits instead of trapping capsule")
 var prev:=at();var maxstep:=0.0;var enabled:=false;var early:=false
 for i:int in range(80):
  await tick(outdir*3.4)
  maxstep=maxf(maxstep,prev.distance_to(at()));prev=at()
  if guard.active:
   enabled=true
   if not guard.player_clear(at()):early=true
   break
 ck(enabled and not early and maxstep<.12,"normal outward recovery activates only when clear, no warp")
 var entered:=false;var min_d:=INF
 for i:int in range(120):
  await tick((CENTER-at()).normalized()*3.4)
  if guard.sample_inside(at()):entered=true
  min_d=minf(min_d,guard.boundary_distance(at()))
 ck(not entered and guard.active and min_d>.25,"recovered capsule cannot reenter")
 var visual:Node3D=scenery.loaded[RING.VISUAL_ID]
 visual.hide();ck(not guard.active,"hide at contact disables")
 visual.show();guard.update_live()
 ck(not guard.active and guard.reason=="RECOVERY_NEAR_RIM_WALK_OUT","reload at resting contact waits until safely outside")
 print("P59_PLANTER_NEAR_SAVE_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," largest_normal_exit_step_m=",maxstep," minimum_reentry_center_to_ring_m=",min_d)
 quit(0 if failures==0 else 1)
