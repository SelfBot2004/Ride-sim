extends SceneTree
const ROUTE = "res://tests/nav_route.json"
var player: CharacterBody3D
var terrain: Node3D
var checks := 0
func _initialize() -> void:
	call_deferred("_run")
func _vec(a: Array) -> Vector3:
	return Vector3(float(a[0]),float(a[1]),float(a[2]))
func _run() -> void:
	var world:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	if not world.boot_complete:
		printerr("main scene boot failed");quit(1);return
	terrain=world.terrain
	var actual:Node=world.layers["ActualModels"]
	actual._test_mode=true
	var required=["paving","fences","hub_f1","navigator"]
	for row:Dictionary in actual.records:
		if str(row.id) in required:
			actual._instantiate(row,load(row.path))
	for id in required:
		if not actual.model_nodes.has(id):
			printerr("missing integrated model ",id);quit(1);return
	print("INTEGRATED_ROUTE_MODELS ",actual.loaded_model_ids)
	var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(ROUTE))
	var points:Array[Vector3]=[]
	for row:Array in route.source_route:points.append(_vec(row))
	player=world.player
	player.set_physics_process(false)
	player.position=_vec(route.approach_witness_dtm)+Vector3.UP*0.10
	var start:=player.position
	assert(world.request_navigator_guide())
	var guidance:Node=world.navigator_guide
	assert(guidance.opened)
	for i in range(8):await physics_frame
	var q:=0
	var frames:=0
	var best_frame:=0
	var max_cross_track:=0.0
	var checkpoints:Array=[]
	var contact_counts:Dictionary={}
	var floor_count:=0
	while q<points.size() and frames<18000:
		await physics_frame
		frames+=1
		var p:=player.position
		var target:=points[q]
		var d:=Vector2(target.x-p.x,target.z-p.z)
		if d.length()<0.055:
			if q%25==0 or q==points.size()-1:checkpoints.append({"section":q,"actual":[p.x,p.y,p.z],"authored":[target.x,target.y,target.z],"on_floor":player.is_on_floor()})
			q+=1;best_frame=frames
			continue
		if frames-best_frame>180:
			break
		var speed:=minf(1.6,d.length()*60.0)
		var u:=d.normalized()*speed
		player.velocity.x=u.x;player.velocity.z=u.y
		if not player.is_on_floor():
			player.velocity.y-=19.0/60.0
		else:
			player.velocity.y=-0.1
		player.move_and_slide()
		if player.is_on_floor(): floor_count+=1
		for ci in player.get_slide_collision_count():
			var c:=player.get_slide_collision(ci)
			var n:=c.get_collider() as Node
			if n:
				var key:=str(n.name)
				contact_counts[key]=int(contact_counts.get(key,0))+1
	for i in range(18):await physics_frame
	var end:=player.position
	assert(guidance.phase=="DECK", "guide tracks actual capsule all the way to deck, got "+str(guidance.phase))
	assert(world.operator_available())
	assert(guidance.station_m>51.0)
	world.request_operator()
	assert(world.navigator_panel.opened)
	await process_frame
	assert(not guidance.surface.visible)
	world.navigator_panel.close_panel()
	await process_frame
	assert(guidance.surface.visible)
	world.close_navigator_guide()
	assert(not guidance.opened)
	print("P05_GUIDE_ROUTE_DECK_PASS progress=",guidance.station_m)
	var output={"complete":q==points.size(),"passed_sections":q,"total_sections":points.size(),"physics_frames":frames,"start":[start.x,start.y,start.z],"finish":[end.x,end.y,end.z],"expected_end":[points[-1].x,points[-1].y,points[-1].z],"contact_counts":contact_counts,"floor_contact_frames":floor_count,"checkpoints":checkpoints,"blocked_target": [points[q].x,points[q].y,points[q].z] if q<points.size() else []}
	print("NAV_ROUTE ",JSON.stringify(output))
	quit(0 if q==points.size() else 1)
