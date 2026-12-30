extends SceneTree
const LINK=preload("res://scripts/inner_underpass_link_data.gd")
const INNER=preload("res://scripts/entrance_inner_route_data.gd")
const UNDER=preload("res://scripts/velocity_underpass_guide.gd")
var player:CharacterBody3D
var guide:Node
var checks:=0
var failures:=0
var frames:=0
var grounded:=0
var contacts:Dictionary={}
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func step(t:Vector3,limit:int=180)->bool:
 for i in range(limit):
  await physics_frame
  var d:=Vector2(t.x-player.position.x,t.z-player.position.z)
  if d.length()<.04:return true
  var u:=d.normalized()*minf(2.5,d.length()*60)
  player.velocity.x=u.x;player.velocity.z=u.y
  player.velocity.y=-.1 if player.is_on_floor() else player.velocity.y-19./60.
  player.move_and_slide()
  if is_instance_valid(guide) and guide.opened:guide._update_live(1./60.)
  frames+=1
  if player.is_on_floor():grounded+=1
  for j in player.get_slide_collision_count():
   var c:=player.get_slide_collision(j).get_collider() as Node
   if c!=null:contacts[str(c.name)]=int(contacts.get(str(c.name),0))+1
 return false
func run()->void:
 var d:=LINK.verified()
 ck(not d.is_empty() and d.points.size()==20,"source strict exact link")
 ck(LINK.verified("res://no-map.json").is_empty(),"missing map fails closed")
 if d.is_empty():quit(1);return
 var w=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(w);current_scene=w
 ck(w.boot_complete and w.terrain._velocity_underpass.installed,"existing exact underpass floor/shell installed")
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 for row:Dictionary in loader.records:
  if row.id in LINK.REQUIRED or row.id in ["hub_f1","navigator"]:loader._instantiate(row,load(row.path))
 ck(LINK.resident(w),"all existing actual models and collision resident")
 player=w.player;player.set_physics_process(false);w.visit_session.set_physics_process(false)
 w.visit_session.awaiting_continue=false;w.visit_session.state.entrance_approach_walks=2;w.visit_session.state.hub_plaza_walks=3
 var checkpoints:Dictionary=w.visit_session.checkpoints.duplicate()
 var parent:=INNER.verified();var inner:Array[Vector3]=[]
 for q:Variant in parent.points:
  inner.append(Vector3(q[0],w.terrain.height_at(q[0],q[1]),q[1]))
 var seq:Array[Vector3]=[]
 for q:Variant in d.points:
  seq.append(Vector3(q[0],w.terrain.height_at(q[0],q[1]),q[1]))
 ck(Vector2(inner[-1].x,inner[-1].z)==Vector2(seq[0].x,seq[0].z) and Vector2(seq[-1].x,seq[-1].z)==Vector2(UNDER.SOUTH.x,UNDER.SOUTH.z),"exact parent and tunnel endpoints")
 # Test-only initial position on previous source route, then actual natural movement to junction.
 player.position=inner[-21]+Vector3(0,.15,0)
 for i in range(45):
  await physics_frame;player.velocity=Vector3(0,-.4,0);player.move_and_slide()
 ck(w.request_entrance_inner_walk_guide(),"previous inner guide")
 guide=w.entrance_walk_guide;guide.set_process(false)
 for i in range(inner.size()-21,inner.size()):
  if not await step(inner[i]):ck(false,"existing inner approach blocked");quit(1);return
 ck(player.is_on_floor() and w.underpass_link_context()=="TO UNDERPASS","actual local junction context")
 var here:=player.position
 # Map route separate, never a teleport candidate. Touch safe region shared.
 ck(w.request_park_map(),"map opens")
 var m:Node=w.park_map_panel;var found:=false
 for row in m.canvas.authored_routes:
  if row.id==d.id and row.points.size()==20:found=true
 ck(found,"source link map row")
 for row in m.candidates:ck(row.id!=d.id,"not a new checkpoint candidate")
 for i in range(40):
  m._next_view()
  if m.selected==d.id:break
 ck(m.selected==d.id and m.travel_button.text=="GUIDE WALK" and "no teleport" in m.detail.text,"explicit voluntary link")
 m._travel()
 ck(not m.opened and player.position==here and w.entrance_walk_guide.underpass_link_mode,"map link does not move player")
 w.close_entrance_walk_guide()
 # Same existing context button and controller A route used by underpass before.
 player._request_underpass()
 guide=w.entrance_walk_guide;guide.set_process(false);guide._update_live(0)
 ck(guide.opened and guide.underpass_link_mode and guide.phase=="TRACKING" and player.position==here,"context opens exact forward link voluntarily")
 for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
  guide.layout_for(v,Vector4(30,24,24,32))
  ck(guide.close_button.size.x>=47.99 and guide.close_button.size.y>=47.99 and guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=v.x-24 and guide.card.position.y+guide.card.size.y<=v.y-32,"safe area link guide")
 frames=0;grounded=0;contacts.clear()
 for pt in seq:
  if not await step(pt):ck(false,"blocked connector forward");quit(1);return
 guide._update_live(.1)
 ck(guide.phase=="ARRIVED" and w.underpass_walk_available(),"physical link reaches existing south entry gate")
 var south:=player.position
 player._request_underpass()
 ck(w.underpass_walk_guide.opened and not guide.opened and player.position==south,"existing UNDERPASS button naturally hands off without movement")
 guide=w.underpass_walk_guide;guide.set_process(false);guide._update_live(0)
 ck(guide.route_valid and guide.toward_north and guide.phase=="TRACKING","original 80.93m underpass guide unchanged")
 var pass_rows:Array=JSON.parse_string(FileAccess.get_file_as_string(UNDER.WALK_PATH))
 var points:Array[Vector3]=[]
 for q:Variant in pass_rows:
  var pt:=Vector3(q[0],q[1],q[2])
  if points.is_empty() or pt!=points[-1]:points.append(pt)
 for direction in [1,-1]:
  var walk:=points.duplicate()
  if direction<0:
   walk.reverse();w.close_underpass_walk_guide()
   ck(w.request_underpass_walk_guide(),"underpass reverse entry")
   guide=w.underpass_walk_guide;guide.set_process(false);guide._update_live(0)
   ck(not guide.toward_north,"reverse underpass")
  for pt in walk:
   if not await step(pt):ck(false,"underpass blocked "+str(pt));quit(1);return
  guide._update_live(.1)
  ck(guide.phase=="ARRIVED","underpass arrival "+str(direction))
 ck(w.underpass_link_context()=="TO JUNCTION","south exit shows optional reverse link")
 var back:=player.position
 player._request_underpass()
 guide=w.entrance_walk_guide;guide.set_process(false);guide._update_live(0)
 ck(guide.opened and guide.underpass_link_mode and not guide.toward_park and not w.underpass_walk_guide.opened and back==player.position,"reverse link handoff no movement")
 var reverse:=seq.duplicate();reverse.reverse()
 for pt in reverse:
  if not await step(pt):ck(false,"connector reverse blocked");quit(1);return
 guide._update_live(.1)
 ck(guide.phase=="ARRIVED" and player.is_on_floor(),"reverse arrives at inner junction")
 ck(grounded==frames,"all link+underpass physical frames grounded")
 ck(w.visit_session.checkpoints==checkpoints and w.visit_session.state.entrance_approach_walks==2 and w.visit_session.state.hub_plaza_walks==3,"no new checkpoint or completion credit")
 var btn:=InputEventJoypadButton.new();btn.device=0;btn.button_index=JOY_BUTTON_B;btn.pressed=true
 Input.parse_input_event(btn);Input.flush_buffered_events();await process_frame
 var release:=InputEventJoypadButton.new();release.device=0;release.button_index=JOY_BUTTON_B;release.pressed=false
 Input.parse_input_event(release);Input.flush_buffered_events();await process_frame
 ck(not guide.opened,"controller B closes link")
 ck(w.request_entrance_inner_walk_guide() and guide.inner_mode and not guide.underpass_link_mode and guide.points.size()==321,"old inner mode restored")
 print("P35_INNER_UNDERPASS_LINK_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," frames=",frames," grounded=",grounded," contacts=",contacts)
 quit(1 if failures else 0)
