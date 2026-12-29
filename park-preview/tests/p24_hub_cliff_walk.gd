extends SceneTree
const ROUTE=preload("res://scripts/hub_cliff_route_data.gd")
var player:CharacterBody3D
var guide:Node
var frames:=0
var grounded:=0
var passed:=0
func _initialize()->void:call_deferred("run")
func step(t:Vector3,limit:int=180)->bool:
	for tick:int in range(limit):
		await physics_frame
		var delta:=Vector2(t.x-player.position.x,t.z-player.position.z)
		if delta.length()<.055:return true
		var speed:=minf(2.5,delta.length()*60.)
		var u:=delta.normalized()*speed
		player.velocity.x=u.x;player.velocity.z=u.y
		player.velocity.y=player.velocity.y-19./60. if not player.is_on_floor() else -.10
		player.move_and_slide()
		guide._update_live(1./60.)
		frames+=1
		if player.is_on_floor():grounded+=1
	return false
func run()->void:
	var d:=ROUTE.verified()
	assert(not d.is_empty() and ROUTE.verified("res://no-map.json").is_empty())
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(w)
	assert(w.boot_complete)
	var l:Node=w.layers["ActualModels"];l._test_mode=true
	for row:Dictionary in l.records:
		if row.id in ROUTE.REQUIRED:l._instantiate(row,load(row.path))
	for id:String in ROUTE.REQUIRED:assert(l.model_nodes.has(id))
	var j:Node=w.visit_session
	j.set_physics_process(false);j.save_path="user://p24_hub_cliff_walk_test.json"
	j.awaiting_continue=false;j.state=j._new_state()
	j.state.hub_plaza_walks=3;j.state.navigator_queue_walks=2;j.state.entrance_approach_walks=1
	player=w.player;player.set_physics_process(false)
	var a:Variant=d.points[0]
	player.position=Vector3(float(a[0]),w.terrain.height_at(float(a[0]),float(a[1]))+.15,float(a[1]))
	for i:int in range(45):
		await physics_frame
		player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	var start:=player.position
	assert(w.request_hub_walk_guide())
	assert(not w.hub_walk_guide.cliff_mode and w.hub_walk_guide.points.size()==116)
	w.close_hub_walk_guide()
	assert(w.request_park_map())
	var map:Node=w.park_map_panel
	var found:=false
	for row:Dictionary in map.canvas.authored_routes:
		if row.id=="hub_cliff_walk" and row.points.size()==697:found=true
	assert(found)
	map.selected="hub_cliff_walk";map._update_selection()
	assert(map.travel_button.text=="GUIDE WALK" and not map.travel_button.disabled)
	map._travel()
	assert(not map.opened and player.position==start)
	guide=w.hub_walk_guide;guide.set_process(false)
	assert(guide.cliff_mode and guide.opened and guide.route_valid and guide.toward_west and absf(guide.total_m-ROUTE.LENGTH_M)<.004)
	guide._update_live(0)
	assert(guide.phase=="TRACKING")
	var saved_residents:Array=l.loaded_model_ids.duplicate()
	l.loaded_model_ids.erase("fences");guide._update_live(.1)
	assert(guide.phase=="STREAMING" and guide.station_m==0)
	l.loaded_model_ids.assign(saved_residents);guide._update_live(.1)
	assert(guide.phase=="TRACKING")
	for i:int in range(10):guide._update_live(.1)
	assert(guide.station_m==0)
	assert(w.request_park_map() and not guide.surface.visible)
	w.close_park_map();assert(guide.surface.visible)
	for size:Vector2 in [Vector2(1080,2340),Vector2(2340,1080),Vector2(720,360)]:
		guide.layout_for(size,Vector4(30,24,24,32))
		assert(guide.close_button.size.x>=48 and guide.close_button.size.y>=48)
		assert(guide.card.position.x>=30 and guide.card.position.y>=24 and guide.card.position.x+guide.card.size.x<=size.x-24 and guide.card.position.y+guide.card.size.y<=size.y-32)
	for direction:int in [1,-1]:
		if direction<0:
			var end:=player.position
			w.close_hub_walk_guide()
			# Navigator is 118m away at Cliff endpoint, outside loader near range.
			# Local source residency allows the reverse walk to start without it.
			l.loaded_model_ids.erase("navigator")
			assert(w.request_hub_cliff_walk_guide() and player.position==end)
			guide=w.hub_walk_guide;guide.set_process(false)
			assert(not guide.toward_west)
			guide._update_live(.1);assert(guide.phase=="TRACKING")
			l.loaded_model_ids.assign(saved_residents)
		var points:PackedVector3Array=guide.points.duplicate()
		for target:Vector3 in points:
			assert(await step(target))
			passed+=1
			if passed==300:
				var station:float=guide.station_m
				l.loaded_model_ids.erase("fences");guide._update_live(.1)
				assert(guide.phase=="STREAMING" and guide.station_m==station)
				l.loaded_model_ids.assign(saved_residents);guide._update_live(.1)
				assert(guide.phase=="TRACKING" and absf(guide.station_m-station)<.001)
		guide._update_live(.1)
		assert(guide.phase=="ARRIVED" and absf(guide.station_m-guide.total_m)<.001)
	assert(passed==1394 and grounded==frames)
	assert(j.state.hub_plaza_walks==3 and j.state.navigator_queue_walks==2 and j.state.entrance_approach_walks==1)
	assert(j.save_now())
	var loaded:Dictionary=j._read_file(j.save_path)
	assert(loaded.hub_plaza_walks==3 and loaded.navigator_queue_walks==2 and loaded.entrance_approach_walks==1)
	w.close_hub_walk_guide()
	assert(not guide.opened and not guide.surface.visible)
	assert(w.request_hub_walk_guide() and not guide.cliff_mode and guide.points.size()==116)
	assert(w.request_navigator_guide() and not guide.opened)
	w.close_navigator_guide()
	print("P24_HUB_CLIFF_WALK_PASS sections=",passed," grounded=",grounded," frames=",frames," meters=",ROUTE.LENGTH_M," existing guides/journal preserved")
	quit()
