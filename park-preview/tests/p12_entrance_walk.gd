extends SceneTree
const ROUTE=preload("res://scripts/entrance_route_data.gd")
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE:="user://p12_entrance_walk_test.json"
var player:CharacterBody3D
var guide:Node
var frames:=0
var grounded:=0
var passed:=0
var checks:=0
var failures:=0
var contacts:Dictionary={}
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func step(t:Vector3,limit:int=180)->bool:
	for tick in range(limit):
		await physics_frame
		var delta:=Vector2(t.x-player.position.x,t.z-player.position.z)
		if delta.length()<0.045:return true
		var speed:=minf(1.8,delta.length()*60.)
		var u:=delta.normalized()*speed
		player.velocity.x=u.x;player.velocity.z=u.y
		player.velocity.y=player.velocity.y-19./60. if not player.is_on_floor() else -.10
		player.move_and_slide()
		guide._update_live(1./60.)
		frames+=1
		if player.is_on_floor():grounded+=1
		for i in range(player.get_slide_collision_count()):
			var col:=player.get_slide_collision(i).get_collider() as Node
			if col!=null:contacts[str(col.name)]=int(contacts.get(str(col.name),0))+1
	return false
func _run():
	var d:=ROUTE.verified()
	check(not d.is_empty() and d.points.size()==234,"exact source way, ground, collision and visual hashes admitted")
	check(ROUTE.verified("res://no-map.json").is_empty(),"missing source route fails closed")
	if d.is_empty():quit(1);return
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w)
	check(w.boot_complete,"actual world boots")
	var l:Node=w.layers["ActualModels"];l._test_mode=true
	var session:Node=w.visit_session
	session.set_physics_process(false);session.save_path=SAVE
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	var old:Dictionary=session._new_state()
	old.erase("entrance_approach_walks")
	old.hub_plaza_walks=3;old.navigator_visual_cycles=4;old.navigator_queue_walks=5
	old.walk_m=12.5
	var payload:=JSON.stringify(old,"",true,true)
	var f:=FileAccess.open(SAVE,FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema":1,"payload_json":payload,"sha256":payload.sha256_text()}));f.close()
	session.configure(w,w.player,l,w.terrain,w.spawn);session.set_physics_process(false)
	check(session.awaiting_continue and int(session.state.entrance_approach_walks)==0 and int(session.state.hub_plaza_walks)==3,"legacy v1 migrated additively")
	for bad:Variant in [-1,0.5,"1",NAN,10000000001]:
		var malformed:=old.duplicate(true);malformed.entrance_approach_walks=bad
		check(not SESSION.validate_payload(malformed),"invalid approach count rejected")
	check(session.resume_checkpoint(),"legacy Continue preserves prior journal")
	for row:Dictionary in l.records:
		if row.id in ROUTE.REQUIRED:l._instantiate(row,load(row.path))
	for id:String in ROUTE.REQUIRED:check(l.model_nodes.has(id),"actual source model resident "+id)
	player=w.player
	player.set_physics_process(false)
	for i in range(45):
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	var start:=player.position
	check(w.request_park_map(),"actual world map opens")
	var map:Node=w.park_map_panel
	var route_found:=false
	for row:Dictionary in map.canvas.authored_routes:
		if row.id=="entrance_approach" and row.points.size()==234:route_found=true
	check(route_found,"actual map shows exact admitted 234-point guide")
	for i in range(12):
		map._next_view()
		if map.selected=="entrance_approach":break
	check(map.selected=="entrance_approach" and map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled,"map Next View selects actual walking guide")
	map._travel()
	check(not map.opened and player.position==start,"map Guide Walk opens with no teleport")
	guide=w.entrance_walk_guide
	if not is_instance_valid(guide):check(false,"guide missing");quit(1);return
	check(guide.route_valid and guide.opened and guide.toward_park and absf(guide.total_m-ROUTE.LENGTH_M)<0.003,"exact route activated toward park side")
	guide.set_process(false);guide._update_live(0)
	check(guide.phase=="TRACKING","grounded canonical spawn starts guide")
	var resident:Array=l.loaded_model_ids.duplicate()
	l.loaded_model_ids.erase("fences");guide._update_live(.1)
	check(guide.phase=="STREAMING" and guide.station_m==0,"loss of actual model residency clears tracking")
	l.loaded_model_ids.assign(resident);guide._update_live(.1)
	check(guide.phase=="TRACKING","actual residence restores tracking")
	for i in range(20):guide._update_live(.1)
	check(guide.station_m==0 and int(session.state.entrance_approach_walks)==0,"stillness cannot create completion")
	check(w.request_park_map() and not guide.surface.visible,"map modal hides guide")
	w.close_park_map();check(guide.surface.visible,"closing map restores guide")
	for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(v,Vector4(30,24,24,32))
		check(guide.close_button.size.x>=48 and guide.close_button.size.y>=48 and guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=v.x-24 and guide.card.position.y+guide.card.size.y<=v.y-32,"guide touch target and card inside safe area")
	var points:Array[Vector3]=[]
	for xz:Array in d.points:
		points.append(Vector3(float(xz[0]),w.terrain.height_at(float(xz[0]),float(xz[1])),float(xz[1])))
	for direction in [1,-1]:
		var seq:=points.duplicate()
		if direction==-1:
			seq.reverse()
			w.close_entrance_walk_guide()
			check(w.request_entrance_walk_guide(),"reverse guide opens from actual opposite endpoint")
			guide=w.entrance_walk_guide;guide.set_process(false);guide._update_live(0)
			check(not guide.toward_park and guide.phase=="TRACKING","reverse route direction inferred from endpoint")
		for t:Vector3 in seq:
			if not await step(t):
				check(false,"physical route blocked at "+str(t));quit(1);return
			passed+=1
		guide._update_live(.1)
		check(guide.phase=="ARRIVED" and absf(guide.station_m-guide.total_m)<.001,"source approach physically completed")
		var expected:=1 if direction==1 else 2
		check(int(session.state.entrance_approach_walks)==expected,"actual grounded route completion credited once")
		for i in range(10):guide._update_live(.1)
		session.record_entrance_walk_completed(guide,guide.completion_serial)
		check(int(session.state.entrance_approach_walks)==expected,"duplicate serial and idle arrival cannot count again")
	check(passed==468 and grounded==frames,"468 point traversals fully grounded")
	check(w.request_hub_walk_guide() and not guide.opened,"opening distinct Hub guide closes entrance guide")
	check(w.request_entrance_walk_guide() and not w.hub_walk_guide.opened,"entrance guide closes Hub guide")
	player._reset_spawn()
	check(not guide.opened and int(session.state.entrance_approach_walks)==2,"reset closes route and retains actual completions")
	check(int(session.state.hub_plaza_walks)==3 and int(session.state.navigator_visual_cycles)==4 and int(session.state.navigator_queue_walks)==5,"all previous journal counts preserved")
	check(session.save_now(),"actual local saved journal")
	var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE;cold.configure(w,player,l,w.terrain,w.spawn);cold.set_physics_process(false);w.visit_session=cold
	check(cold.awaiting_continue and int(cold.state.entrance_approach_walks)==2 and int(cold.state.hub_plaza_walks)==3 and is_equal_approx(float(cold.state.walk_m),12.5),"cold save reopens with prior and new stats")
	check(cold.resume_checkpoint(),"cold Continue")
	check(w.request_visit_journal() and "Entrance approach walks: 2" in w.visit_panel.stats_label.text,"actual Visit Journal displays new source walk stat")
	for sample in [[Vector2(1280,720),Vector4(22,16,26,20)],[Vector2(390,844),Vector4(10,48,10,34)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		var view:Vector2=sample[0];var safe:Vector4=sample[1]
		w.visit_panel.layout_for(view,safe)
		var allowed:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		check(allowed.encloses(w.visit_panel.card.get_global_rect()),"six-stat journal inside safe area")
		for b:Button in w.visit_panel.actions:check(w.visit_panel.card.get_global_rect().encloses(b.get_global_rect()) and b.size.y>=47.99,"journal touch target fits")
	w.visit_panel.close_panel()
	check(not w.visit_panel.opened and not player.operator_modal,"Journal Close restores walking")
	print("P12_ENTRANCE_WALK ",JSON.stringify({"checks":checks,"failures":failures,"sections":passed,"frames":frames,"grounded":grounded,"walks":cold.state.entrance_approach_walks,"length_m":d.route_length_m,"contacts":contacts}))
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	quit(1 if failures else 0)
