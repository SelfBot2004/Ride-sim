extends SceneTree
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE_PATH:="user://p10_hub_journal.json"
var checks:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		printerr("P10_CHECK_FAILED ",msg)
		quit(1)
		assert(ok,msg)
var player:CharacterBody3D
var guide:Node
var world:Node
var phases:Array=[]
var contacts:Dictionary={}
var floor_contact:=0
var frames:=0
var passed:=0
var checkpoints:Array=[]
func _initialize()->void:
	call_deferred("run")
func to_vec(a:Array)->Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))
func _step(t:Vector3,limit:int=180)->bool:
	for tick in range(limit):
		await physics_frame
		var delta:=Vector2(t.x-player.position.x,t.z-player.position.z)
		if delta.length()<.055:return true
		var speed:=minf(1.8,delta.length()*60.)
		var u:=delta.normalized()*speed
		player.velocity.x=u.x
		player.velocity.z=u.y
		player.velocity.y=player.velocity.y-19./60. if not player.is_on_floor() else -.10
		player.move_and_slide()
		guide._update_live(1./60.)
		frames+=1
		if player.is_on_floor():floor_contact+=1
		for i in range(player.get_slide_collision_count()):
			var col:=player.get_slide_collision(i).get_collider() as Node
			if col!=null:contacts[str(col.name)]=int(contacts.get(str(col.name),0))+1
	return false
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w)
	world=w
	assert(w.boot_complete)
	var loader:Node=w.layers["ActualModels"]
	loader._test_mode=true
	# Reproduce the pending startup save using the genuine old v1 envelope
	# (P09 fields, and no Hub stat), keeping the prior bytes unmodified.
	var session:Node=w.visit_session
	session.set_physics_process(false)
	session.save_path=SAVE_PATH
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE_PATH+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+suffix))
	var old:Dictionary=session._new_state()
	old.erase("hub_plaza_walks")
	old.walk_m=13.25
	old.navigator_visual_cycles=2
	old.navigator_queue_walks=3
	old.visited_ids=["entrance"]
	var payload:=JSON.stringify(old,"",true,true)
	var f:=FileAccess.open(SAVE_PATH,FileAccess.WRITE)
	f.store_string(JSON.stringify({"schema":1,"payload_json":payload,"sha256":payload.sha256_text()}))
	f.close()
	var old_digest:=FileAccess.get_sha256(SAVE_PATH)
	check(SESSION.validate_payload(old),"older exact payload is accepted without Hub stats")
	for bad:Variant in [-1,0.5,"3",NAN,10000000001]:
		var malformed:=old.duplicate(true);malformed.hub_plaza_walks=bad
		check(not SESSION.validate_payload(malformed),"invalid Hub count rejected")
	session.configure(w,w.player,loader,w.terrain,w.spawn)
	session.set_physics_process(false)
	check(session.awaiting_continue and int(session.state.hub_plaza_walks)==0 and int(session.state.navigator_queue_walks)==3,"additive legacy load retains all counts, no inferred completion")
	check(w.request_pause_menu(false,true),"actual startup menu")
	var menu:CanvasLayer=w.pause_menu
	check(menu.opened and not menu.buttons.journal.disabled and menu.close_button.disabled,"pending save can inspect journal but cannot dismiss")
	menu.buttons.journal.pressed.emit()
	var panel:CanvasLayer=w.visit_panel
	check(not menu.opened and panel.opened and w.player.operator_modal and panel.close_button.disabled and panel.save_button.disabled,"pending Journal keeps player locked and save disabled")
	panel.close_panel()
	check(panel.opened and session.awaiting_continue,"direct Close cannot bypass pending")
	var e:=InputEventKey.new();e.keycode=KEY_ESCAPE;e.pressed=true
	panel._input(e)
	check(panel.opened,"Escape cannot bypass pending")
	panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	w.player._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(panel.opened and not menu.opened and w.player.operator_modal,"Android Back cannot bypass pending")
	check(not w.player.begin_touch(88,Vector2(100,300)) and FileAccess.get_sha256(SAVE_PATH)==old_digest,"pending choices retain old bytes and block walking")
	panel.resume_button.pressed.emit()
	check(not panel.opened and not session.awaiting_continue and not w.player.operator_modal and is_equal_approx(float(session.state.walk_m),13.25),"Continue admits gameplay and preserves old journal")
	var required:=["paving","hub_context","fences","hub_f1","navigator"]
	for row:Dictionary in loader.records:
		if row.id in required:loader._instantiate(row,load(row.path))
	for id in required:assert(loader.model_nodes.has(id), "Missing "+id)
	assert(w.layers["PavingCollision"].available and w.layers["FenceCollision"].available)
	assert(w.request_park_map())
	var map:Node=w.park_map_panel
	var shown:=false
	for route in map.canvas.authored_routes:
		if route.id=="hub_west_plaza" and route.points.size()==116:shown=true
	assert(shown,"Map contains admitted exact game-tested Hub path")
	player=w.player
	w.close_park_map()
	player.set_physics_process(false)
	w.visit_session.set_physics_process(false)
	var j:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://tests/hub_route_candidate.json"))
	var pts:Array[Vector3]=[]
	for a:Array in j.points:pts.append(to_vec(a))
	var end_node:Array=j.hub_west_mapped_path_node
	pts.append(Vector3(float(end_node[0]),w.terrain.height_at(float(end_node[0]),float(end_node[1])),float(end_node[1])))
	var checkpoint:=j.source_game_checkpoint as Array
	pts.push_front(Vector3(float(checkpoint[0]),w.terrain.height_at(float(checkpoint[0]),float(checkpoint[1])),float(checkpoint[1])))
	player.position=Vector3(float(checkpoint[0]),w.terrain.height_at(float(checkpoint[0]),float(checkpoint[1]))+.15,float(checkpoint[1]))
	for i in range(45):
		await physics_frame
		player.velocity=Vector3(0,-.4,0)
		player.move_and_slide()
	var start:=player.position
	assert(w.request_park_map())
	for i in range(8):
		map._next_view()
		if map.selected=="hub_west_plaza":break
	assert(map.selected=="hub_west_plaza")
	assert(map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled)
	map._travel()
	assert(not map.opened and player.position==start,"Explicit guide action cannot teleport player")
	guide=w.hub_walk_guide
	assert(guide.opened and guide.route_valid)
	assert(absf(guide.total_m-25.241714)<0.003 and guide.toward_west)
	guide.set_process(false)
	guide._update_live(0)
	print("GUIDE_START ",guide.snapshot()," player=",player.position," floor=",player.is_on_floor()," ground=",guide.points[0])
	assert(guide.phase=="TRACKING")
	# Actual model residency gate. Do not move the physical assets.
	var resident:Array=loader.loaded_model_ids.duplicate()
	loader.loaded_model_ids.erase("fences");guide._update_live(0.1)
	assert(guide.phase=="STREAMING" and guide.station_m==0)
	loader.loaded_model_ids.assign(resident);guide._update_live(0.1)
	assert(guide.phase=="TRACKING")
	# Safe-area layout and close target, portrait/landscape.
	for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(v,Vector4(30,24,24,32))
		assert(guide.close_button.size.x>=48 and guide.close_button.size.y>=48)
		assert(guide.card.position.x>=30 and guide.card.position.y>=24)
		assert(guide.card.position.x+guide.card.size.x<=v.x-24)
		assert(guide.card.position.y+guide.card.size.y<=v.y-32)
	# Ensure guidance doesn't advance when standing still.
	for i in range(30):guide._update_live(0.1)
	assert(guide.station_m==0)
	check(int(session.state.hub_plaza_walks)==0,"waiting, missing residence and stillness cannot award completion")
	# Modal visibility is shared with previous guide and journal/pause menu.
	assert(w.request_park_map());assert(not guide.surface.visible)
	w.close_park_map();assert(guide.surface.visible)

	var ok:=true
	var blocked:Vector3=Vector3.INF
	for direction in [1,-1]:
		var seq:=pts.duplicate()
		if direction<0:
			seq.reverse()
			w.close_hub_walk_guide()
			assert(w.request_hub_walk_guide())
			guide=w.hub_walk_guide
			guide.set_process(false)
			guide._update_live(0)
			print("GUIDE_START ",guide.snapshot()," player=",player.position," floor=",player.is_on_floor()," ground=",guide.points[0])
			assert(not guide.toward_west and guide.phase=="TRACKING")
		for t:Vector3 in seq:
			if not await _step(t):
				ok=false
				blocked=t
				break
			passed+=1
			if passed%15==0:checkpoints.append({"section":passed,"actual":[player.position.x,player.position.y,player.position.z],"on_floor":player.is_on_floor()})
		if not ok:break
		guide._update_live(0.1)
		phases.append(guide.snapshot())
		assert(guide.phase=="ARRIVED" and absf(guide.station_m-guide.total_m)<0.001,"Physical walk completes")
		var expected:=1 if direction==1 else 2
		check(int(session.state.hub_plaza_walks)==expected,"actual grounded route awards once synchronously")
		for i in range(10):guide._update_live(0.1)
		session.record_hub_walk_completed(guide,guide.completion_serial)
		check(int(session.state.hub_plaza_walks)==expected,"arrived idle updates and duplicate serial cannot award again")
	var end:=player.position
	# A map view / reset cannot silently retain a completed walk.
	w.close_hub_walk_guide()
	assert(not guide.opened)
	assert(w.request_hub_walk_guide())
	player._reset_spawn()
	assert(not guide.opened)
	check(int(session.state.hub_plaza_walks)==2 and int(session.state.navigator_queue_walks)==3 and int(session.state.navigator_visual_cycles)==2,"reopen/reset no invented credit, prior stats unchanged")
	check(session.save_now(),"new additive stats saved to actual local envelope")
	var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE_PATH
	cold.configure(w,player,loader,w.terrain,w.spawn);cold.set_physics_process(false)
	w.visit_session=cold
	check(cold.awaiting_continue and int(cold.state.hub_plaza_walks)==2 and float(cold.state.walk_m)==13.25,"cold load preserves both walks and original distance")
	check(cold.resume_checkpoint(),"cold Continue resolves actual canonical source checkpoint")
	check(w.request_visit_journal(),"actual journal opens from world")
	check("Hub plaza walks: 2" in w.visit_panel.stats_label.text and not w.visit_panel.close_button.disabled,"completed Hub count visible with Close enabled")
	for sample in [[Vector2(1280,720),Vector4(22,16,26,20)],[Vector2(1560,720),Vector4(78,0,50,24)],[Vector2(390,844),Vector4(10,48,10,34)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		var view:Vector2=sample[0];var safe:Vector4=sample[1]
		w.visit_panel.layout_for(view,safe)
		var allowed:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		check(allowed.encloses(w.visit_panel.card.get_global_rect()),"five-line actual journal stays inside safe area")
		for b:Button in w.visit_panel.actions:
			check(w.visit_panel.card.get_global_rect().encloses(b.get_global_rect()) and b.size.y>=47.99,"journal action touch target safe")
	w.visit_panel.close_panel()
	check(not w.visit_panel.opened and not player.operator_modal,"resolved journal Close returns to walking")
	var report:={ "checks":checks,"hub_plaza_walks":cold.state.hub_plaza_walks,"legacy_saved_walk_m":cold.state.walk_m, "guide_phases":phases,"complete":ok and passed==pts.size()*2,"passed_sections":passed,"target_sections":pts.size()*2,"physics_frames":frames,"floor_contact_frames":floor_contact,"contact_counts":contacts,"path_length_m":j.path_length_m,"start":[start.x,start.y,start.z],"finish":[end.x,end.y,end.z],"blocked_target":[blocked.x,blocked.y,blocked.z] if blocked.is_finite() else [],"checkpoints":checkpoints,"source_collision_sha256":j.source_collision_sha256}
	print("P10_HUB_JOURNAL ",JSON.stringify(report))
	var output:=FileAccess.open("user://p10_hub_journal_result.json",FileAccess.WRITE)
	output.store_string(JSON.stringify(report,"  "))
	output.close()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE_PATH+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH+suffix))
	quit(0 if report.complete else 1)
