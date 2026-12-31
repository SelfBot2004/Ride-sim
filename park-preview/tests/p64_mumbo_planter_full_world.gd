extends SceneTree
const RING=preload("res://scripts/mumbo_f1_planter_blockers_runtime.gd")
var world:Node3D
var player:CharacterBody3D
var guard:Node3D
var pc:Node3D
var actual:Node3D
var scenery:Node3D
var visual:Node3D
var hub_row:Dictionary={}
var checks:=0
var failures:=0
var frames:=0
var grounded:=0
var contacts:=0
var bed_contacts:Array[int]=[0,0,0,0]
var radial:Array=[]
var gap_tests:Array=[]
var rim_tests:Array=[]
var route_tests:Array=[]
var recovery:Dictionary={}
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func at()->Vector2:return Vector2(player.position.x,player.position.z)
func top_at(p:Vector2)->float:
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(p.x,10,p.y),Vector3(p.x,-10,p.y),1,[player.get_rid()])
 var hit:=world.get_world_3d().direct_space_state.intersect_ray(ray)
 return float(hit.get("position",Vector3(0,-999,0)).y)
func tick(v:Vector2)->void:
 await physics_frame
 guard.update_live()
 player.velocity.x=v.x;player.velocity.z=v.y
 player.velocity.y=player.velocity.y-19.0/60.0 if not player.is_on_floor() else -.2
 player.move_and_slide()
 frames+=1
 if player.is_on_floor():grounded+=1
 for i:int in range(player.get_slide_collision_count()):
  var n:Node=player.get_slide_collision(i).get_collider()
  if is_instance_valid(n) and str(n.name).begins_with("MumboF1PlanterCore_"):
   var bed:=int(str(n.name).get_slice("_",1))
   if bed>=0 and bed<4:bed_contacts[bed]+=1;contacts+=1
func place(p:Vector2)->void:
 await physics_frame
 var y:=top_at(p);ck(y> -100,"exact source ground at "+str(p))
 guard.deactivate_all("TEST_RELOCATION")
 player.position=Vector3(p.x,y+.22,p.y);player.velocity=Vector3.ZERO
 pc.update_near(p)
 for i:int in range(35):await tick(Vector2.ZERO)
 ck(player.is_on_floor(),"grounded exact capsule at "+str(p))
func move_to(p:Vector2,speed:float=2.6)->bool:
 for i:int in range(150):
  var v:=p-at()
  if v.length()<.04:return true
  await tick(v.normalized()*minf(speed,v.length()*60.0))
 return false
func any_inside(q:Vector2)->bool:
 for bed:int in range(4):
  if guard.inside(bed,q):return true
 return false
func line_points(a:Vector2,b:Vector2,spacing:float=.19)->Array[Vector2]:
 var out:Array[Vector2]=[];var n:=int(ceil(a.distance_to(b)/spacing))
 for i:int in range(n+1):out.append(a.lerp(b,float(i)/n))
 return out
func load_visual()->bool:
 # Fixed-FPS tests must allow asynchronous resource worker wall clock.
 var prewarm:=load(RING.PLANTERS) as PackedScene
 if prewarm==null:return false
 for i:int in range(1600):
  scenery._process(.36)
  if scenery.loaded.has(RING.VISUAL_ID):
   await physics_frame
   guard.update_live()
   return true
  OS.delay_msec(6);await process_frame
 return false

func _initialize()->void:call_deferred("run")
func run()->void:
 var m:=RING.verified_sources()
 ck(not m.is_empty() and m.triangles==2936 and m.beds.size()==4,"sealed source and native imported-scene P63/P59 production pins")
 if m.is_empty():quit(1);return
 world=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(world);current_scene=world
 ck(world.boot_complete and world.layers.size()==4,"world boot and four existing loaders unchanged")
 ck(world.has_method("request_entrance_walk_guide") and world.has_method("request_cliff_facilities_walk_guide"),"existing genuine guide methods remain callable")
 actual=world.layers["ActualModels"];actual._test_mode=true
 scenery=world.get_node("ApproximateScenery");scenery.set_process(false)
 pc=world.layers["PavingCollision"];guard=world.get_node("MumboF1PlanterCoreBlockers")
 player=world.player;player.set_physics_process(false);world.visit_session.set_physics_process(false);world.visit_session.awaiting_continue=false
 var old_guard=world.get_node_or_null("LostKingdomPlanterCollision")
 ck(is_instance_valid(old_guard) and old_guard.available,"prior Lost Kingdom guard preserved")
 ck(guard.available and guard.startup_reason=="PRODUCTION_SOURCE_READY" and not guard.source_direct_test_only and guard.bodies.size()==4 and guard.active==[false,false,false,false],"production imported-source guard ready, four separate bodies initially disabled")
 if not guard.available:quit(1);return
 for row:Dictionary in actual.records:
  if row.id=="hub_context":hub_row=row
  if row.id in ["hub_context","paving","fences"]:actual._instantiate(row,load(row.path))
 ck(actual.model_nodes.has("hub_context") and actual.model_nodes.has("paving") and actual.model_nodes.has("fences") and pc.available,"actual corresponding native source models and collision streamer ready")
 await physics_frame
 await place(Vector2(-2.8,-201.0))
 ck(not guard.active.has(true),"no invisible blockers before planter scenic source loads")
 ck(await load_visual(),"actual scenic streamer loaded sealed source visual")
 if not scenery.loaded.has(RING.VISUAL_ID):quit(1);return
 visual=scenery.loaded[RING.VISUAL_ID]
 var meshes=visual.find_children("*","MeshInstance3D",true,false);var tris:=0
 for mesh:MeshInstance3D in meshes:
  for s:int in range(mesh.mesh.get_surface_count()):tris+=mesh.mesh.surface_get_array_index_len(s)/3
 ck(tris==5376 and visual.find_children("*","CollisionObject3D",true,false).is_empty(),"actual source imported 5376 triangles visual-only subtree; collision siblings separate")
 ck(guard.active[0] and guard._chunks_ready(0),"matching actual source chunks and visual activate nearby core")
 # Actual source PavingCollision chunks near relevant plaza.
 for bed:int in range(4):
  var center:Vector2=guard.centers[bed]
  var rr:=0.0
  for q:Vector2 in guard.outlines[bed]:rr=maxf(rr,center.distance_to(q))
  for speed:float in [3.4,5.6]:
   for heading:int in range(8):
    var ang:=TAU*heading/8.0;var d:=Vector2(cos(ang),sin(ang));var start:=center+d*(rr+.85)
    ck(not any_inside(start),"radial approach starts outside all cores")
    await place(start)
    ck(guard.active[bed],"bed "+str(bed)+" guard active, relevant source chunk(s) resident")
    var bc:=bed_contacts[bed];var bf:=frames;var bg:=grounded;var inside_any:=false;var md:=INF;var maxlift:=0.0
    for i:int in range(100):
     await tick((center-at()).normalized()*speed)
     if any_inside(at()):inside_any=true
     md=minf(md,guard.boundary_distance(bed,at()));maxlift=maxf(maxlift,player.position.y-top_at(at()))
    var hits:=bed_contacts[bed]-bc;var ok:bool=not inside_any and hits>0 and md>.25 and maxlift<.18 and guard.active[bed]
    ck(ok,"radial bed "+str(bed)+" heading "+str(heading)+" speed "+str(speed)+" hits "+str(hits)+" clearance "+str(md)+" lift "+str(maxlift))
    radial.append({"bed":bed,"heading":heading,"speed":speed,"frames":frames-bf,"grounded":grounded-bg,"contacts":hits,"entered_any":inside_any,"min_center_boundary_m":md,"max_foot_lift_m":maxlift,"pass":ok})
 # Explicit source-relative gap traversals between 4 discrete beds; no guide added.
 for spec:Dictionary in m.test_only_between_bed_corridors:
  var a:=Vector2(spec.start_xz[0],spec.start_xz[1]);var b:=Vector2(spec.end_xz[0],spec.end_xz[1])
  for side:int in [1,-1]:
   var seq:=line_points(a,b);if side==-1:seq.reverse()
   await place(seq[0]);var bc:=contacts;var bf:=frames;var bg:=grounded;var ok:=true
   for q:Vector2 in seq:
    if not await move_to(q) or any_inside(at()):ok=false;break
   ck(ok and contacts==bc,"between-bed corridor "+str(spec.between_beds)+" direction "+str(side))
   gap_tests.append({"between_beds":spec.between_beds,"direction":side,"sections":seq.size(),"frames":frames-bf,"grounded":grounded-bg,"contacts":contacts-bc,"pass":ok and contacts==bc})
 # Walk around each finite core (bed3 extra outward margin for source-observed visual bench).
 for bed:int in range(4):
  var center:Vector2=guard.centers[bed]
  var factor:=1.75 if bed==3 else 1.50
  var seq0:Array[Vector2]=[]
  for k:int in range(guard.outlines[bed].size()):
   var a:Vector2=center+(guard.outlines[bed][k]-center)*factor
   var b:Vector2=center+(guard.outlines[bed][(k+1)%guard.outlines[bed].size()]-center)*factor
   var pts:=line_points(a,b)
   pts.pop_back();seq0.append_array(pts)
  seq0.append(seq0[0])
  for side:int in [1,-1]:
   var seq:=seq0.duplicate();if side==-1:seq.reverse()
   await place(seq[0]);var bc:=contacts;var bf:=frames;var bg:=grounded;var ok:=true
   for q:Vector2 in seq:
    if not await move_to(q) or any_inside(at()):ok=false;break
   ck(ok and contacts==bc,"around individual bed "+str(bed)+" direction "+str(side))
   rim_tests.append({"bed":bed,"direction":side,"sections":seq.size(),"frames":frames-bf,"grounded":grounded-bg,"contacts":contacts-bc,"pass":ok and contacts==bc})
 # All exact mapped route points analytically clear; additionally walk the contiguous
 # local in-source-ROI portion in both directions (no invented route, not whole park admission).
 var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/cliff_facilities_walk.json"))
 var points:Array[Vector2]=[];var all_min:=INF;var all_bad:=0;var first_index:=-1;var last_index:=-1
 for i:int in range(route.points.size()):
  var q:=Vector2(route.points[i][0],route.points[i][1])
  for bed:int in range(4):
   all_min=minf(all_min,guard.boundary_distance(bed,q))
   if guard.inside(bed,q):all_bad+=1
  if q.x> -7.4 and q.x<17.4 and q.y> -209.4 and q.y< -178.6:
   if first_index<0:first_index=i
   last_index=i;points.append(q)
 ck(route.points.size()==357 and all_bad==0 and all_min>1.4,"all exact existing P37 source points outside and distant")
 ck(last_index-first_index+1==points.size() and points.size()>160,"contiguous exact route subsequence available in native ROI")
 for side:int in [1,-1]:
  var seq:=points.duplicate();if side==-1:seq.reverse()
  await place(seq[0]);var bc:=contacts;var bf:=frames;var bg:=grounded;var ok:=true
  for q:Vector2 in seq:
   if not await move_to(q,2.5) or any_inside(at()):ok=false;break
  ck(ok and contacts==bc,"actual source P37 local route section "+str(side))
  route_tests.append({"direction":side,"source_index_start":first_index,"source_index_end":last_index,"sections":seq.size(),"frames":frames-bf,"grounded":grounded-bg,"contacts":contacts-bc,"pass":ok and contacts==bc})
 # Existing saved inside one bed: only that wall waits; other cores remain blockable.
 var center:Vector2=guard.centers[1];await place(center)
 ck(not guard.active[1] and guard.reasons[1]=="RECOVERY_INSIDE_WALK_OUT","inside old save open recovery")
 ck(guard.active[0] and guard.active[2] and guard.active[3],"other three beds remain independent")
 var prev:=at();var maxstep:=0.0;var enabled:=false;var early:=false
 for i:int in range(100):
  await tick(Vector2(-3.4,0))
  maxstep=maxf(maxstep,prev.distance_to(at()));prev=at()
  if guard.active[1]:
   enabled=true
   if not guard.player_clear(1,at()):early=true
   break
 ck(enabled and not early and maxstep<.12,"inside recovery normal exit without warp")
 recovery["inside"]={"bed":1,"max_step_m":maxstep,"enabled_after_clear":enabled,"pass":enabled and not early and maxstep<.12}
 # Near-rim old save at fourth core, avoid visual bench side.
 var q:=Vector2(INF,0)
 for v:Vector2 in guard.outlines[2]:
  if v.x<q.x:q=v
 var outdir:Vector2=(q-guard.centers[2]).normalized()
 var near:=q+outdir*.15
 await place(near)
 ck(not guard.active[2] and guard.reasons[2]=="RECOVERY_NEAR_RIM_WALK_OUT","near-rim old save wait")
 prev=at();maxstep=0.0;enabled=false;early=false
 for i:int in range(80):
  await tick(outdir*3.4)
  maxstep=maxf(maxstep,prev.distance_to(at()));prev=at()
  if guard.active[2]:
   enabled=true
   if not guard.player_clear(2,at()):early=true
   break
 ck(enabled and not early and maxstep<.12,"near-rim normal exit and enable")
 recovery["near"]={"bed":2,"max_step_m":maxstep,"enabled_after_clear":enabled,"pass":enabled and not early and maxstep<.12}
 # Model residency and exact local chunk independent behavior.
 visual.hide();ck(not guard.active.has(true),"visual hide disables four synchronously")
 visual.show();guard.update_live();ck(guard.active[2],"actual visual restore at safe position")
 # Actual production scenery loader forget invokes hide and queue_free; signals
 # synchronously drop the invisible blockers before actual source unload.
 scenery._forget(RING.VISUAL_ID);ck(not guard.active.has(true) and not scenery.loaded.has(RING.VISUAL_ID),"actual scenery forget disables all four")
 await process_frame
 ck(await load_visual() and guard.active[2],"actual production scenic reload resumes clear bed")
 visual=scenery.loaded[RING.VISUAL_ID]
 actual._unload("hub_context");ck(not guard.active.has(true) and not actual.model_nodes.has("hub_context"),"actual hub-owner unload signal disables all four")
 await process_frame
 actual._instantiate(hub_row,load(hub_row.path));pc.update_near(at());await physics_frame;guard.update_live();ck(guard.active[2],"actual source hub model and source chunks reload restores")
 var keys:Array[String]=guard.local_chunk_keys(0)
 ck(keys.size()==2 and pc.active.has(keys[0]),"actual exact source hub chunk records resolved")
 if keys.size()==2 and pc.active.has(keys[0]):
  pc._remove_chunk(keys[0]);guard.update_live();ck(not guard.active[0] and guard.active[2],"only dependent bed(s) disable if one exact chunk lost")
  pc.update_near(at());await physics_frame;guard.update_live();ck(guard.active[0],"local source chunk restored")
 var rs={"scope":"Native actual merged full-world terrain, PavingCollision and actual/scenic production loaders with exact imported scene source pins, exact actual player capsule; no real-world access claim.","checks":checks,"failures":failures,"frames":frames,"grounded":grounded,"ring_contacts":contacts,"radial_trials":radial,"between_bed_tests":gap_tests,"rim_tests":rim_tests,"local_P37_tests":route_tests,"recovery":recovery,"all_P37_points":route.points.size(),"all_P37_min_point_boundary_m":all_min,"all_P37_inside_points":all_bad,"candidate_ring_sha256":RING.DATA_SHA,"source_direct_test_only":guard.source_direct_test_only}
 var file:=FileAccess.open("user://p64_mumbo_f1_full_world_proof.json",FileAccess.WRITE);file.store_string(JSON.stringify(rs,"\t"));file.close()
 print("P64_MUMBO_F1_FOUR_CORE_FULL_WORLD_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," radial=",radial.size()," gaps=",gap_tests.size()," rim=",rim_tests.size()," route=",route_tests.size()," frames=",frames," grounded=",grounded," contacts=",contacts," P37 min=",all_min)
 quit(0 if failures==0 else 1)
