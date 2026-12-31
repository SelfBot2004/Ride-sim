extends SceneTree
const ROUTE=preload("res://scripts/splosh_east_walk_data.gd")
const OLD=preload("res://scripts/entrance_route_data.gd")
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE:="user://p59_splosh_route_test.json"
var player:CharacterBody3D
var guide:Node
var frames:=0
var grounded:=0
var passed:=0
var checks:=0
var failures:=0
var contacts:Dictionary={}
var gap_ground_contacts:=0
var gap_physics_frames:=0
var gap_grounded_frames:=0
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
		var in_gap:=Vector2(player.position.x,player.position.z).distance_to(Vector2(69.8,-128.6))<=1.1
		if in_gap:
			gap_physics_frames+=1
			if player.is_on_floor():gap_grounded_frames+=1
		for i:int in player.get_slide_collision_count():
			var col:=player.get_slide_collision(i).get_collider() as Node
			if col!=null:
				var nm:=str(col.name)
				contacts[nm]=int(contacts.get(nm,0))+1
				if in_gap and nm=="Ground_224_128":gap_ground_contacts+=1
	return false
func _run()->void:
	var d:=ROUTE.verified()
	ck(not d.is_empty() and d.points.size()==446 and not OLD.verified().is_empty(),"new exact branch source pins plus old 234-point guide")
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
	session.state.checkpoint_id="entrance";session.state.hub_plaza_walks=3;session.state.navigator_queue_walks=5;session.state.navigator_visual_cycles=4;session.state.entrance_approach_walks=2;session.state.walk_m=12.5
	for row:Dictionary in loader.records:
		loader._instantiate(row,load(row.path))
	ck(loader.model_nodes.size()==12,"all 12 actual model groups loaded")
	player=w.player;player.set_physics_process(false)
	# Test setup only: stand at existing entrance approach endpoint. Neither the
	# route nor guide ever moves player; all subsequent traversal uses capsule.
	var points:Array[Vector3]=[]
	for q:Variant in d.points:
		points.append(Vector3(float(q[0]),w.terrain.height_at(float(q[0]),float(q[1])),float(q[1])))
	var parent_route:=preload("res://scripts/cliff_east_walk_data.gd").verified()
	ck(not parent_route.is_empty() and parent_route.points[d.parent_point_index]==d.points[0],"exact shared native intersection; parent source verified")
	var approach:Array[Vector3]=[]
	for i:int in range(int(d.parent_point_index)-20,int(d.parent_point_index)+1):
		var q:Variant=parent_route.points[i]
		approach.append(Vector3(float(q[0]),w.terrain.height_at(float(q[0]),float(q[1])),float(q[1])))
	# Test-only initial placement on existing P31 source walk, not a new runtime checkpoint.
	player.position=approach[0]+Vector3(0,.15,0)
	for i:int in 45:
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	ck(w.request_cliff_east_walk_guide(),"parent guide can open on existing path")
	guide=w.hub_walk_guide;guide.set_process(false)
	ck(guide.cliff_mode and guide.east_mode and not guide.facilities_mode and not guide.splosh_mode and guide.points.size()==1102,"parent guide unchanged")
	for pt:Vector3 in approach:
		if not await step(pt):ck(false,"blocked source approach");quit(1);return
	ck(player.is_on_floor() and player.position.distance_to(points[0])<.35,"walked to exact junction from parent path")
	var start:=player.position
	# Count branch only in final physical proof, not incoming parent path.
	frames=0;grounded=0;contacts.clear()
	ck(session.checkpoints.has("zoo_walk_start") and not session.checkpoints.has("splosh_east_walk"),"no new checkpoint teleport")
	ck(w.request_park_map(),"source map opens")
	var map:Node=w.park_map_panel
	var found:=false
	for row:Dictionary in map.canvas.authored_routes:
		if row.id==d.id and row.points.size()==446:found=true
	ck(found,"actual new map route")
	for item:Dictionary in map.candidates:ck(item.id!="splosh_east_walk","branch is not a teleport candidate")
	map._toggle_directory()
	var branch_row:=false
	for item:Dictionary in map.directory_rows:
		if item.id==d.id and "Splosh-side" in item.name:branch_row=true
	ck(branch_row,"distinct branch directory row")
	map._toggle_directory()
	for i:int in 60:
		map._next_view()
		if map.selected==d.id:break
	ck(map.selected==d.id and map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled and "no teleport" in map.detail.text,"labelled connected guide and no arrival claim")
	map._travel()
	ck(not map.opened and player.position==start,"map GUIDE WALK never teleports")
	if map.opened:
		printerr("ASSERT guide admission",map.message,map.status.text);quit(1);return
	guide=w.hub_walk_guide
	if not is_instance_valid(guide):ck(false,"guide missing");quit(1);return
	guide.set_process(false);guide._update_live(0)
	ck(guide.splosh_mode and not guide.facilities_mode and not guide.east_mode and guide.cliff_mode and guide.phase=="TRACKING" and guide.toward_west and absf(guide.total_m-ROUTE.LENGTH_M)<.004,"new 86.7859m Splosh-side mode exact direction")
	for i:int in 15:guide._update_live(.1)
	ck(guide.station_m==0.0,"stillness cannot advance")
	ck(w.request_park_map() and not guide.surface.visible,"modal hides guide")
	w.close_park_map();ck(guide.surface.visible,"closing modal restores guide")
	var pause_point:=player.position
	ck(w.request_pause_menu() and not guide.surface.visible,"actual pause hides guide")
	w.pause_menu.close_menu();ck(guide.surface.visible and player.position==pause_point,"pause close restores guide without moving player")
	var first_serial:int=guide.completion_serial
	for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(v,Vector4(30,24,24,32))
		ck(guide.close_button.size.x>=47.99 and guide.close_button.size.y>=47.99 and guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=v.x-24 and guide.card.position.y+guide.card.size.y<=v.y-32,"guide safe touch layout "+str(v))
	for direction:int in [1,-1]:
		var seq:=points.duplicate()
		if direction==-1:
			seq.reverse();w.close_hub_walk_guide()
			ck(w.request_splosh_east_walk_guide(),"reverse mode opens at actual opposite endpoint")
			guide=w.hub_walk_guide;guide.set_process(false);guide._update_live(0)
			ck(not guide.toward_west and guide.phase=="TRACKING","reverse direction exact")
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
		ck(guide.completion_serial==first_serial+(1 if direction==1 else 2),"one grounded completion transition per traversal")
		for extra:int in 8:guide._update_live(.1)
		ck(guide.completion_serial==first_serial+(1 if direction==1 else 2),"arrival idle cannot double credit")
		var endpoint:=player.position
		for i:int in 30:
			await physics_frame
			player.velocity=Vector3(0,-.15,0);player.move_and_slide()
		ck(player.is_on_floor() and player.position.distance_to(endpoint)<.05,"endpoint clear stationary capsule")
	ck(passed==892 and grounded==frames,"892 sections fully grounded")
	ck(gap_physics_frames>0 and gap_grounded_frames==gap_physics_frames and gap_ground_contacts>0,"existing Ground chunk supports omitted visual-face region; no new collider")
	for nm:String in contacts:ck(nm=="Ground_224_128" or nm.begins_with("AuthoredPaving"),"only actual legitimate ground/paving contacts "+nm)
	ck(session.state.hub_plaza_walks==3 and session.state.navigator_queue_walks==5 and session.state.navigator_visual_cycles==4 and session.state.entrance_approach_walks==2,"new route never changes old completion counters")
	# Existing controller B closes this guide without opening menu.
	var button:=InputEventJoypadButton.new();button.device=0;button.button_index=JOY_BUTTON_B;button.pressed=true
	Input.parse_input_event(button);Input.flush_buffered_events();await process_frame
	var release:=InputEventJoypadButton.new();release.device=0;release.button_index=JOY_BUTTON_B;release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events();await process_frame
	ck(not guide.opened and not (is_instance_valid(w.pause_menu) and w.pause_menu.opened),"gamepad B closes guide only")
	ck(w.request_cliff_facilities_walk_guide() and guide.facilities_mode and not guide.splosh_mode and guide.points.size()==357,"existing facilities guide intact")
	ck(w.request_cliff_east_walk_guide() and guide.east_mode and not guide.facilities_mode and not guide.splosh_mode and guide.points.size()==1102,"P36 east guide intact")
	ck(w.request_hub_cliff_walk_guide() and guide.cliff_mode and not guide.east_mode and not guide.splosh_mode and guide.points.size()==697,"old Hub-Cliff guide intact")
	ck(w.request_hub_walk_guide() and not guide.cliff_mode and not guide.east_mode and guide.points.size()==116,"old Hub plaza mode intact")
	ck(w.request_entrance_inner_walk_guide() and not guide.opened and w.entrance_walk_guide.opened,"old inner guide intact; no overlap")
	ck(w.request_underpass_link_guide() and w.entrance_walk_guide.underpass_link_mode,"P35 connector intact")
	player._reset_spawn();ck(not w.entrance_walk_guide.opened,"reset closes guide without changing save")
	ck(session.save_now(),"existing save writes")
	var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE;cold.configure(w,player,loader,w.terrain,w.spawn);cold.set_physics_process(false)
	ck(cold.awaiting_continue and cold.state.entrance_approach_walks==2 and cold.state.hub_plaza_walks==3 and cold.state.navigator_queue_walks==5 and cold.state.navigator_visual_cycles==4 and cold.state.walk_m==12.5 and cold.state.checkpoint_id=="entrance" and cold.checkpoints.has("zoo_walk_start") and not cold.checkpoints.has("splosh_east_walk"),"cold save previous checkpoint, old counters and distance preserved")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	print("P59_SPLOSH_EAST_WALK_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," sections=",passed," grounded=",grounded," frames=",frames," gap_grounded=",gap_grounded_frames," gap_frames=",gap_physics_frames," gap_ground_contacts=",gap_ground_contacts," contacts=",contacts)
	quit(1 if failures else 0)
