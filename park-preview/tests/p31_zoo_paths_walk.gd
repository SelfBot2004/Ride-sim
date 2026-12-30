extends SceneTree
const ROUTE=preload("res://scripts/zoo_paths_route_data.gd")
const OLD=preload("res://scripts/entrance_route_data.gd")
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE:="user://p31_zoo_walk_test.json"
var player:CharacterBody3D
var guide:Node
var frames:=0
var grounded:=0
var passed:=0
var checks:=0
var failures:=0
var contacts:Dictionary={}
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func step(t:Vector3,limit:int=180)->bool:
	for tick:int in range(limit):
		await physics_frame
		var delta:=Vector2(t.x-player.position.x,t.z-player.position.z)
		if delta.length()<0.05:return true
		var speed:=minf(2.5,delta.length()*60.0)
		var u:=delta.normalized()*speed
		player.velocity.x=u.x;player.velocity.z=u.y
		player.velocity.y=player.velocity.y-19.0/60.0 if not player.is_on_floor() else -.1
		player.move_and_slide()
		guide._update_live(1.0/60.0)
		frames+=1
		if player.is_on_floor():grounded+=1
		for i:int in player.get_slide_collision_count():
			var col:=player.get_slide_collision(i).get_collider() as Node
			if col!=null:contacts[str(col.name)]=int(contacts.get(str(col.name),0))+1
	return false
func _run()->void:
	var d:=ROUTE.verified()
	ck(not d.is_empty() and d.points.size()==2672 and not OLD.verified().is_empty(),"new exact zoo source pins plus old 234-point guide")
	ck(ROUTE.verified("res://nonexistent-map.json").is_empty(),"missing map fails closed")
	if d.is_empty():quit(1);return
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	ck(w.boot_complete,"actual world boot")
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	var session:Node=w.visit_session
	session.set_physics_process(false);session.save_path=SAVE;session.awaiting_continue=false
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	session.state.hub_plaza_walks=3;session.state.navigator_queue_walks=5;session.state.navigator_visual_cycles=4;session.state.entrance_approach_walks=2;session.state.walk_m=12.5
	for row:Dictionary in loader.records:
		if row.id in ROUTE.REQUIRED:loader._instantiate(row,load(row.path))
	for id:String in ROUTE.REQUIRED:ck(loader.model_nodes.has(id),"resident "+id)
	player=w.player;player.set_physics_process(false)
	# Test setup only: stand at existing entrance approach endpoint. Neither the
	# route nor guide ever moves player; all subsequent traversal uses capsule.
	var points:Array[Vector3]=[]
	for q:Variant in d.points:
		points.append(Vector3(float(q[0]),w.terrain.height_at(float(q[0]),float(q[1])),float(q[1])))
	player.position=points[0]+Vector3(0,.15,0)
	for i:int in 45:
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	# Explicit checkpoint is a distinct action from the walking HUD.
	var tested_start:=player.position
	player.position=w.spawn
	ck(w.request_park_map(),"checkpoint map opens")
	var first_map:Node=w.park_map_panel
	for i:int in 45:
		first_map._next_view()
		if first_map.selected=="zoo_walk_start":break
	ck(first_map.selected=="zoo_walk_start" and first_map.travel_button.text=="GO TO START" and "Separate game checkpoint teleport" in first_map.detail.text,"explicit separate checkpoint")
	ck(session.checkpoints.has("zoo_walk_start"),"source checkpoint in journal")
	first_map._travel()
	ck(not first_map.opened and Vector2(player.position.x,player.position.z).distance_to(Vector2(tested_start.x,tested_start.z))<.001 and session.state.checkpoint_id=="zoo_walk_start","explicit checkpoint lands exact validated start")
	for i:int in 30:
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	var start:=player.position
	ck(player.is_on_floor() and start.distance_to(tested_start)<.08,"actual checkpoint settled clear")
	ck(w.request_park_map(),"source map opens")
	var map:Node=w.park_map_panel
	var found:=false
	for row:Dictionary in map.canvas.authored_routes:
		if row.id==d.id and row.points.size()==2672:found=true
	ck(found,"actual new map route")
	for i:int in 30:
		map._next_view()
		if map.selected==d.id:break
	ck(map.selected==d.id and map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled and "no teleport" in map.detail.text,"labelled guide only, no teleport")
	map._travel()
	ck(not map.opened and player.position==start,"map GUIDE WALK never teleports")
	guide=w.entrance_walk_guide
	if not is_instance_valid(guide):ck(false,"guide missing");quit(1);return
	guide.set_process(false);guide._update_live(0)
	ck(guide.zoo_mode and not guide.inner_mode and guide.phase=="TRACKING" and guide.toward_park and absf(guide.total_m-ROUTE.LENGTH_M)<.004,"new 528.917m mode exact direction")
	for i:int in 15:guide._update_live(.1)
	ck(guide.station_m==0.0,"stillness cannot advance")
	ck(w.request_park_map() and not guide.surface.visible,"modal hides guide")
	w.close_park_map();ck(guide.surface.visible,"closing modal restores guide")
	for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(v,Vector4(30,24,24,32))
		ck(guide.close_button.size.x>=47.99 and guide.close_button.size.y>=47.99 and guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=v.x-24 and guide.card.position.y+guide.card.size.y<=v.y-32,"guide safe touch layout "+str(v))
	for direction:int in [1,-1]:
		var seq:=points.duplicate()
		if direction==-1:
			seq.reverse();w.close_entrance_walk_guide()
			ck(w.request_zoo_paths_walk_guide(),"reverse mode opens at actual opposite endpoint")
			guide=w.entrance_walk_guide;guide.set_process(false);guide._update_live(0)
			ck(not guide.toward_park and guide.phase=="TRACKING","reverse direction exact")
		for t:Vector3 in seq:
			if not await step(t):
				ck(false,"blocked physical section "+str(t));quit(1);return
			passed+=1
			if passed==160:
				var old:float=guide.station_m
				var resident:Array=loader.loaded_model_ids.duplicate()
				loader.loaded_model_ids.erase("fences");guide._update_live(.1)
				ck(guide.phase=="STREAMING" and guide.station_m==old,"local model loss holds progress")
				loader.loaded_model_ids.assign(resident);guide._update_live(.1)
				ck(guide.phase=="TRACKING" and absf(guide.station_m-old)<.01,"stationary reload resumes exact guide")
		guide._update_live(.1)
		ck(guide.phase=="ARRIVED" and absf(guide.station_m-guide.total_m)<.001,"physical guide arrived "+str(direction))
		var endpoint:=player.position
		for i:int in 30:
			await physics_frame
			player.velocity=Vector3(0,-.15,0);player.move_and_slide()
		ck(player.is_on_floor() and player.position.distance_to(endpoint)<.05,"endpoint clear stationary capsule")
	ck(passed==5344 and grounded==frames,"5344 sections fully grounded")
	ck(session.state.hub_plaza_walks==3 and session.state.navigator_queue_walks==5 and session.state.navigator_visual_cycles==4 and session.state.entrance_approach_walks==2,"new route never changes old completion counters")
	# Existing controller B closes this guide without opening menu.
	var button:=InputEventJoypadButton.new();button.device=0;button.button_index=JOY_BUTTON_B;button.pressed=true
	Input.parse_input_event(button);Input.flush_buffered_events();await process_frame
	var release:=InputEventJoypadButton.new();release.device=0;release.button_index=JOY_BUTTON_B;release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events();await process_frame
	ck(not guide.opened and not (is_instance_valid(w.pause_menu) and w.pause_menu.opened),"gamepad B closes guide only")
	ck(w.request_entrance_walk_guide() and not guide.inner_mode and not guide.zoo_mode and guide.points.size()==234,"old entrance guide intact")
	ck(w.request_hub_walk_guide() and not guide.opened,"old Hub guide closes entrance")
	ck(w.request_hub_cliff_walk_guide() and w.hub_walk_guide.cliff_mode and w.hub_walk_guide.points.size()==697,"old Hub-Cliff guide intact")
	ck(w.request_entrance_inner_walk_guide() and not w.hub_walk_guide.opened and guide.opened and guide.inner_mode and not guide.zoo_mode and guide.points.size()==321,"old inner guide intact; no overlapping guides")
	player._reset_spawn();ck(not guide.opened,"reset closes guide without changing save")
	ck(session.save_now(),"existing save writes")
	var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE;cold.configure(w,player,loader,w.terrain,w.spawn);cold.set_physics_process(false)
	ck(cold.awaiting_continue and cold.state.entrance_approach_walks==2 and cold.state.hub_plaza_walks==3 and cold.state.navigator_queue_walks==5 and cold.state.navigator_visual_cycles==4 and cold.state.walk_m==12.5 and cold.state.checkpoint_id=="zoo_walk_start" and cold.checkpoints.has("zoo_walk_start"),"cold save new checkpoint, old counters and distance preserved")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	print("P31_ZOO_PATHS_WALK_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," sections=",passed," grounded=",grounded," frames=",frames," contacts=",contacts)
	quit(1 if failures else 0)
