extends SceneTree
const ROUTE=preload("res://scripts/metropolis_arrival_walk_data.gd")
const LINK=preload("res://scripts/inner_underpass_link_data.gd")
const INNER=preload("res://scripts/entrance_inner_route_data.gd")
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE:="user://metropolis_arrival_test.json"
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
		if delta.length()<0.04:return true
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
	ck(not d.is_empty() and d.points.size()==98 and not LINK.verified().is_empty() and not INNER.verified().is_empty(),"new exact connector source plus existing guides")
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
	for row:Dictionary in loader.records:loader._instantiate(row,load(row.path))
	ck(loader.model_nodes.size()==12 and ROUTE.resident(w),"all 12 source models and actual collision layers ready")
	player=w.player;player.set_physics_process(false)
	var points:Array[Vector3]=[]
	for q:Variant in d.points:points.append(Vector3(float(q[0]),w.terrain.height_at(float(q[0]),float(q[1])),float(q[1])))
	ck(INNER.verified().points[100]==d.points[0],"exact already admitted inner guide interior sample100")
	# Test setup only: position at exact prior verified source endpoint, no new checkpoint or runtime teleport.
	player.position=points[0]+Vector3(0,.15,0)
	for i:int in 45:
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	ck(player.is_on_floor() and player.position.distance_to(points[0])<.35,"grounded exact prior junction")
	var start:=player.position
	var prior_checkpoints:Dictionary=session.checkpoints.duplicate(true)
	var prior_state:Dictionary=session.state.duplicate(true)
	ck(not session.checkpoints.has(d.id),"no new checkpoint")
	ck(w.request_park_map(),"source map opens")
	var map:Node=w.park_map_panel
	var found:=false
	for row:Dictionary in map.canvas.authored_routes:
		if row.id==d.id and row.points.size()==98:found=true
	ck(found,"actual new map guide, source path only")
	for item:Dictionary in map.candidates:ck(item.id!=d.id,"route is not a teleport candidate")
	map._toggle_directory()
	var branch_row:=false
	for item:Dictionary in map.directory_rows:
		if item.id==d.id and "Arrival picnic-plaza footway" in item.name:branch_row=true
	ck(branch_row,"distinct route directory row")
	map._toggle_directory()
	for i:int in 40:
		map._next_view()
		if map.selected==d.id:break
	ck(map.selected==d.id and map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled and "no teleport" in map.detail.text and "no teleport or onward route" in map.detail.text,"labelled scoped voluntary guide")
	map._travel()
	ck(not map.opened and player.position==start,"map guide never teleports")
	if map.opened:printerr("Guide admission failed ",map.message);quit(1);return
	guide=w.entrance_walk_guide
	if not is_instance_valid(guide):ck(false,"new guide missing");quit(1);return
	guide.set_process(false);guide._update_live(0)
	ck(guide.metropolis_arrival_mode and not guide.inner_mode and not guide.zoo_mode and not guide.underpass_link_mode and guide.phase=="TRACKING" and guide.toward_park and absf(guide.total_m-ROUTE.LENGTH_M)<.003,"exact 23.513m new mode with forward direction")
	for i:int in 15:guide._update_live(.1)
	ck(guide.station_m==0.0,"stillness no advancement")
	ck(w.request_park_map() and not guide.surface.visible,"map modal hides guide")
	w.close_park_map();ck(guide.surface.visible,"map close restores guide")
	ck(w.request_pause_menu(false,false) and not guide.surface.visible,"pause hides guide")
	w.pause_menu.close_menu();ck(guide.surface.visible,"pause close restores guide")
	ck(guide.station_m==0.0 and player.position==start,"pause/map never changes progress or pose")
	for v in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(v,Vector4(30,24,24,32))
		ck(guide.close_button.size.x>=47.99 and guide.close_button.size.y>=47.99 and guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=v.x-24 and guide.card.position.y+guide.card.size.y<=v.y-32,"safe area "+str(v))
	for direction:int in [1,-1]:
		var seq:=points.duplicate()
		if direction==-1:
			seq.reverse();w.close_entrance_walk_guide();var reverse_start:=player.position
			ck(w.request_metropolis_arrival_walk_guide() and player.position==reverse_start,"reverse guide at actual endpoint without teleport")
			guide=w.entrance_walk_guide;guide.set_process(false);guide._update_live(0)
			ck(not guide.toward_park and guide.phase=="TRACKING","reverse source direction exact")
		for t:Vector3 in seq:
			if not await step(t):ck(false,"blocked physical section "+str(t));quit(1);return
			passed+=1
			if passed==36:
				var old:float=guide.station_m
				var fence_node:Node=w.layers["FenceCollision"]
				loader._unload("fences");guide._update_live(.1)
				ck(guide.phase=="STREAMING" and guide.station_m==old and not guide.arrow.active and not fence_node.model_active and fence_node.active.is_empty(),"actual fence unload clears collider and holds guide progress")
				await process_frame
				for row:Dictionary in loader.records:
					if row.id=="fences":loader._instantiate(row,load(row.path));break
				guide._update_live(.1)
				ck(guide.phase=="TRACKING" and absf(guide.station_m-old)<.01 and fence_node.model_active and loader.loaded_model_ids.has("fences"),"stationary actual source reload resumes exact progress")
		guide._update_live(.1)
		ck(guide.phase=="ARRIVED" and absf(guide.station_m-guide.total_m)<.001 and "this verified path ends here" in guide.detail_label.text,"physical arrival reaches exact route boundary "+str(direction))
	ck(passed==196 and grounded==frames and contacts.keys().all(func(k):return str(k).begins_with("AuthoredPaving")),"all 196 sections grounded; original authored paving only")
	ck(session.state==prior_state and session.checkpoints==prior_checkpoints,"no changed visit state, checkpoint or old completion counter")
	var button:=InputEventJoypadButton.new();button.device=0;button.button_index=JOY_BUTTON_B;button.pressed=true
	Input.parse_input_event(button);Input.flush_buffered_events();await process_frame
	var release:=InputEventJoypadButton.new();release.device=0;release.button_index=JOY_BUTTON_B;release.pressed=false
	Input.parse_input_event(release);Input.flush_buffered_events();await process_frame
	ck(not guide.opened and not (is_instance_valid(w.pause_menu) and w.pause_menu.opened),"controller B closes guide only")
	ck(w.request_metropolis_arrival_walk_guide(),"guide reopens")
	guide._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ck(not guide.opened,"Android back closes guide")
	ck(w.request_inner_west_walk_guide() and guide.inner_west_mode and not guide.metropolis_arrival_mode,"old western junction guide resets new mode")
	ck(w.request_entrance_inner_walk_guide() and not guide.metropolis_arrival_mode and guide.inner_mode and guide.points.size()==321,"old inner source mode reset and intact")
	ck(w.request_underpass_link_guide() and guide.underpass_link_mode and not guide.metropolis_arrival_mode and guide.points.size()==20,"old underpass mode reset and intact")
	ck(w.request_aquarium_east_loop_guide() and guide.aquarium_east_mode and not guide.metropolis_arrival_mode,"Aquarium east mode resets arrival mode")
	ck(w.request_metropolis_arrival_walk_guide() and guide.metropolis_arrival_mode and not guide.aquarium_east_mode,"arrival mode resets old routes")
	if w.has_method("request_metropolis_west_walk_guide"):
		ck(w.call("request_metropolis_west_walk_guide") and guide.get("metropolis_west_mode") and not guide.metropolis_arrival_mode,"Metropolis west mode preserved")
	if w.has_method("request_aquarium_shortcut_guide"):
		ck(w.call("request_aquarium_shortcut_guide") and guide.get("aquarium_shortcut_mode") and not guide.metropolis_arrival_mode,"Aquarium shortcut mode preserved")
	ck(w.request_metropolis_arrival_walk_guide() and guide.metropolis_arrival_mode,"arrival re-admits after other modes")
	player._reset_spawn();ck(not guide.opened,"reset clears active guide")
	ck(session.state.hub_plaza_walks==3 and session.state.navigator_queue_walks==5 and session.state.navigator_visual_cycles==4 and session.state.entrance_approach_walks==2,"no unrelated journal credit")
	ck(session.save_now(),"existing save writes")
	var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE;cold.configure(w,player,loader,w.terrain,w.spawn);cold.set_physics_process(false)
	ck(cold.awaiting_continue and cold.state.entrance_approach_walks==2 and cold.state.hub_plaza_walks==3 and cold.state.navigator_queue_walks==5 and cold.state.navigator_visual_cycles==4 and cold.state.walk_m==12.5 and cold.state.checkpoint_id=="entrance" and not cold.checkpoints.has(d.id),"cold save state/counters and no new checkpoint")
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(SAVE+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suffix))
	print("METROPOLIS_ARRIVAL_GUIDE_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," sections=",passed," grounded=",grounded," frames=",frames," contacts=",contacts)
	quit(1 if failures else 0)
