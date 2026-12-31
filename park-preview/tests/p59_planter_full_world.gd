extends SceneTree
const RING=preload("res://scripts/p59_planter_collision_runtime.gd")
const CENTER:=Vector2(76.60,-172.08)
var w:Node3D
var p:CharacterBody3D
var actual:Node
var scenery:Node
var pc:Node
var guard:Node
var checks:=0
var failures:=0
var frames:=0
var grounded:=0
var contacts:=0
var radial:Array=[]
var rim:Array=[]
var recovery_result:Dictionary={}
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func at()->Vector2:return Vector2(p.position.x,p.position.z)
func top_at(q:Vector2)->float:
 var ray:=PhysicsRayQueryParameters3D.create(Vector3(q.x,10.0,q.y),Vector3(q.x,-10.0,q.y),1,[p.get_rid()])
 var hit:=w.get_world_3d().direct_space_state.intersect_ray(ray)
 return float(hit.get("position",Vector3(0,-999,0)).y)
func tick(v:Vector2)->void:
 await physics_frame
 # Test drives the real player's exact CharacterBody3D; run the same priority
 # guard update explicitly before motion because test disables player input.
 guard.update_live()
 p.velocity.x=v.x;p.velocity.z=v.y
 p.velocity.y=p.velocity.y-19.0/60.0 if not p.is_on_floor() else -.2
 p.move_and_slide()
 frames+=1
 if p.is_on_floor():grounded+=1
 for i:int in range(p.get_slide_collision_count()):
  var n:Node=p.get_slide_collision(i).get_collider()
  if is_instance_valid(n) and n.name==&"LostKingdomPlantingRing_Candidate":contacts+=1
func place(q:Vector2)->void:
 await physics_frame
 var y:=top_at(q);ck(y> -100,"local source ground "+str(q))
 guard.deactivate("TEST_RELOCATE")
 p.position=Vector3(q.x,y+.22,q.y);p.velocity=Vector3.ZERO
 pc.update_near(q)
 for i:int in range(35):await tick(Vector2.ZERO)
 ck(p.is_on_floor(),"grounded local capsule "+str(q))
func move_to(q:Vector2)->bool:
 for i:int in range(180):
  var v:=q-at()
  if v.length()<.035:return true
  await tick(v.normalized()*minf(2.6,v.length()*60.0))
 return false
func load_planter()->bool:
 # Fixed-FPS test time can run much faster than import worker wall clock.
 # Drive the production loader rather than installing a fake scene.
 var prewarm:=load(RING.PLANTER) as PackedScene
 if prewarm==null:return false
 for i:int in range(1600):
  scenery._process(.36)
  if scenery.loaded.has(RING.VISUAL_ID):
   await physics_frame
   guard.update_live()
   return true
  OS.delay_msec(6)
  await process_frame
 printerr("STREAM_DIAGNOSTIC loaded=",scenery.loaded.keys()," pending=",scenery.pending," actual_pending=",actual.get("_pending")," at=",at())
 return false
func _initialize()->void:call_deferred("run")
func run()->void:
 w=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(w);current_scene=w
 ck(w.boot_complete and w.layers.size()==4,"P59 world boot and four existing layer entries unchanged")
 actual=w.layers["ActualModels"];actual._test_mode=true
 scenery=w.get_node("ApproximateScenery");scenery.set_process(false)
 pc=w.layers["PavingCollision"];guard=w.get_node("LostKingdomPlanterCollision")
 ck(guard.available and not guard.active and guard.process_physics_priority==-100,"guard source verified but disabled at remote spawn; priority before real player")
 if not guard.available:quit(1);return
 p=w.player;p.set_physics_process(false)
 w.visit_session.set_physics_process(false);w.visit_session.awaiting_continue=false
 # Exact relevant actual models through actual production loader and signals, no surrogate.
 var pavement_row:Dictionary={}
 for row:Dictionary in actual.records:
  if row.id=="paving":pavement_row=row
  if row.id in ["paving","fences","hub_context"]:actual._instantiate(row,load(row.path))
 ck(actual.model_nodes.has("paving") and actual.model_nodes.has("fences") and actual.model_nodes.has("hub_context"),"actual surrounding source models resident")
 await physics_frame
 await place(CENTER+Vector2(5.5,0))
 ck(not guard.active,"no hidden blocker before scenic source loads")
 ck(await load_planter(),"native scenic streamer loaded exact candidate")
 if not scenery.loaded.has(RING.VISUAL_ID):quit(1);return
 var v:Node3D=scenery.loaded[RING.VISUAL_ID]
 ck(v.find_children("*","CollisionObject3D",true,false).is_empty() and v.find_children("*","AnimationPlayer",true,false).is_empty(),"scenic exact static subtree remains collision-free")
 ck(guard.active and guard.body.collision_layer==2 and guard._local_paving_ready(),"actual local paving chunk + planter visual enable guard")
 # Exact streamed visibility / local paving collision / actual model ownership behavior.
 v.hide();ck(not guard.active and guard.body.collision_layer==0,"hide disables synchronously through visibility signal")
 v.show();guard.update_live();ck(guard.active,"restored candidate visible and out-of-band capsule")
 var exact_key:String=guard.local_chunk_key()
 ck(not exact_key.is_empty() and pc.active.has(exact_key),"exact source chunk key resolved from live record "+exact_key)
 if exact_key.is_empty() or not pc.active.has(exact_key):
  printerr("LOCAL_CHUNK_DIAGNOSTIC ",pc.active.keys()," reason=",guard.reason," records target ",pc.records.filter(func(row):return row.get("offset")==188847*4))
  quit(1);return
 pc._remove_chunk(exact_key);guard.update_live()
 ck(not guard.active and guard.reason=="ACTUAL_LOCAL_PAVING_NOT_RESIDENT","local actual paving chunk loss disables even while visual owner remains")
 pc.update_near(at());await physics_frame;guard.update_live();ck(guard.active,"local paving stream reload enables outside")
 scenery._forget(RING.VISUAL_ID)
 ck(not guard.active and guard.body.collision_layer==0 and not scenery.loaded.has(RING.VISUAL_ID),"actual scenic streamer forget disables synchronously")
 await process_frame
 ck(await load_planter() and guard.active,"actual source scenic stream reloaded")
 actual._unload("paving")
 ck(not guard.active and guard.body.collision_layer==0 and not actual.model_nodes.has("paving"),"actual paving model unloading signal disables synchronously")
 await process_frame
 actual._instantiate(pavement_row,load(pavement_row.path));pc.update_near(at());await physics_frame;guard.update_live();ck(guard.active,"actual paving reloaded and candidate resumes")
 # 16 directions at exact actual walk/sprint speeds, original full world collision enabled.
 for speed:float in [3.4,5.6]:
  for k:int in range(16):
   var ang:=TAU*k/16.0;var dir:=Vector2(cos(ang),sin(ang))
   await place(CENTER+dir*5.5)
   ck(guard.active,"guard active after local outside position "+str(k))
   var bc:=contacts;var bf:=frames;var bg:=grounded;var entered:=false;var md:=INF;var ml:=0.0
   for i:int in range(150):
    await tick((CENTER-at()).normalized()*speed)
    if guard.sample_inside(at()):entered=true
    md=minf(md,guard.boundary_distance(at()));ml=maxf(ml,p.position.y-top_at(at()))
   var hits:=contacts-bc;var ok:bool=not entered and hits>0 and md>.25 and ml<.18 and guard.active
   ck(ok,"actual radial "+str(k)+" speed "+str(speed)+" hits "+str(hits)+" md "+str(md)+" lift "+str(ml))
   radial.append({"heading":k,"speed":speed,"frames":frames-bf,"grounded":grounded-bg,"contacts":hits,"inside":entered,"min_boundary_m":md,"max_foot_lift_m":ml,"pass":ok})
 # Test-only walk around outer perimeter, not mapped new guide or access claim.
 var seq0:Array[Vector2]=[]
 for i:int in range(guard.outline.size()):
  var a:Vector2=CENTER+(guard.outline[i]-CENTER)*(1.22/.90)
  var b:Vector2=CENTER+(guard.outline[(i+1)%guard.outline.size()]-CENTER)*(1.22/.90)
  var n:=int(ceil(a.distance_to(b)/.19))
  for h:int in range(n):seq0.append(a.lerp(b,float(h)/n))
 seq0.append(seq0[0])
 for side:int in [1,-1]:
  var seq:=seq0.duplicate()
  if side==-1:seq.reverse()
  await place(seq[0]);var bc:=contacts;var bf:=frames;var bg:=grounded;var ok:=true
  for pt:Vector2 in seq:
   if not await move_to(pt):ok=false;break
  ck(ok and contacts==bc and not guard.sample_inside(at()),"actual walk around planter "+str(side))
  rim.append({"direction":side,"sections":seq.size(),"frames":frames-bf,"grounded":grounded-bg,"contacts":contacts-bc,"pass":ok and contacts==bc})
 # Historical inside save is reproducible in loaded world. Guard does not move player.
 await place(CENTER)
 ck(not guard.active and guard.reason=="RECOVERY_INSIDE_WALK_OUT","old saved center recovery")
 var prev:=at();var maxstep:=0.0;var saw_enable:=false;var ok_recovery:=true
 for i:int in range(170):
  await tick(Vector2(3.4,0))
  maxstep=maxf(maxstep,prev.distance_to(at()));prev=at()
  if guard.active:saw_enable=true
  if guard.sample_inside(at()) and guard.active:ok_recovery=false
  if at().x>CENTER.x+5.1:break
 ck(ok_recovery and saw_enable and guard.player_clear(at()) and maxstep<.12,"actual saved-inside recovery exits normally, no warp")
 recovery_result={"max_step_m":maxstep,"to":str(at()),"enabled_after_exit":saw_enable,"pass":ok_recovery and saw_enable and maxstep<.12}
 # Scoped residency also disables when position is far even with loaded test owners.
 await physics_frame
 p.position=Vector3(1000,0,1000);p.velocity=Vector3.ZERO;guard.update_live()
 ck(not guard.active and guard.reason=="OUTSIDE_LOCAL_RESIDENCY","far location cannot retain local collision")
 ck(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==RING.SOURCE_PINS["res://actual_assets/paving_collision.bin"],"global paving collider bytes unchanged")
 ck(FileAccess.get_sha256("res://data/terrain_heights.bin")==RING.SOURCE_PINS["res://data/terrain_heights.bin"],"global terrain bytes unchanged")
 ck(FileAccess.get_sha256("res://data/cliff_east_walk.json")==RING.SOURCE_PINS["res://data/cliff_east_walk.json"],"P58 exact route bytes unchanged")
 var out={"scope":"Native existing full main scene terrain + production actual model/paving/fence streamers + production scenic stream + exact player capsule; source-relative gameplay only","checks":checks,"failures":failures,"radial_trials":radial,"rim_trials":rim,"recovery":recovery_result,"frames":frames,"grounded":grounded,"contacts":contacts,"ring_sha256":RING.DATA_SHA,"metadata_sha256":RING.META_SHA}
 var f:=FileAccess.open("user://p59_full_world_proof.json",FileAccess.WRITE);f.store_string(JSON.stringify(out,"\t"));f.close()
 print("P59_PLANTER_FULL_WORLD_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," radial=",radial.size()," rim=",rim.size()," frames=",frames," grounded=",grounded," contacts=",contacts)
 quit(0 if failures==0 else 1)
