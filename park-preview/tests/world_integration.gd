extends SceneTree
## Real Godot integration, not a device performance claim.
func _initialize() -> void:
	call_deferred("run")

func check(condition: bool, label: String) -> void:
	if not condition:
		push_error("FAIL "+label)
		quit(1)
		assert(condition,label)

func run() -> void:
	var scene := load("res://main.tscn") as PackedScene
	var world = scene.instantiate()
	root.add_child(world)
	current_scene = world
	for i in range(12):
		await physics_frame
	check(world.boot_complete, "complete boot")
	check(world.layers.size()==4 and world.layers.has("Terrain") and world.layers.has("ActualModels"), "terrain and authored model/collision loaders only")
	for title in ["Paths","Buildings","Rides","EnvironmentProps"]:
		check(world.get_node_or_null(title)==null,"no P01 stand-in layer "+title)
	var p: CharacterBody3D=world.player
	var terrain=world.terrain
	check(terrain.terrain_ready and terrain.chunk_count==240,"real terrain ready")
	check(p.get_node_or_null("PlayerCamera")!=null,"camera loaded")
	check(p.is_on_floor(),"spawn floor")
	var before:=p.position
	var ok: bool=p.call("begin_touch",1,Vector2(100,450))
	check(ok,"touch move accepted")
	p.call("update_touch",1,Vector2(100,382),Vector2(0,-68))
	for i in range(95):
		await physics_frame
	p.call("end_touch",1)
	var after:=p.position
	check(before.distance_to(after)>2.0,"actual touch traversal")
	check(p.is_on_floor(),"traversal remained grounded")
	var destinations: Array[Dictionary]=world.preview_destinations()
	check(destinations.size()==6,"six valid destination grounds")
	var positions: Array=[]
	for d in destinations:
		var pos: Vector3=d.position
		p.position=pos
		p.velocity=Vector3.ZERO
		for i in range(18):
			await physics_frame
		var h: float=terrain.height_at(pos.x,pos.z)
		check(is_finite(h),"finite sampled destination "+d.name)
		check(p.is_on_floor(),"grounded destination "+d.name)
		check(absf(p.position.y-h)<0.20,"destination collision at terrain "+d.name)
		var query:=PhysicsShapeQueryParameters3D.new()
		var capsule:=CapsuleShape3D.new()
		capsule.height=1.5;capsule.radius=0.24
		query.shape=capsule
		query.transform=Transform3D(Basis.IDENTITY,p.position+Vector3(0,0.92,0))
		query.exclude=[p.get_rid()]
		var overlaps: Array[Dictionary]=world.get_world_3d().direct_space_state.intersect_shape(query,4)
		check(overlaps.is_empty(),"clear player body volume "+d.name)
		positions.append({"name":d.name,"godot_position_m":[p.position.x,p.position.y,p.position.z],"ground_y":h})
	p.call("_reset_spawn")
	for i in range(12):
		await physics_frame
	check(p.position.distance_to(world.spawn)<0.25,"reset returns to arrival")
	var report := {
		"entry":"main.tscn in Godot 4.8",
		"all_layers_ready":true,
		"terrain_chunks":terrain.chunk_count,
		"actual_touch_walk_metres":before.distance_to(after),
		"grounded_destinations":positions,
		"reset_pass":true,
		"device_test":false,
		"note":"QA through real Godot physics; destination centres are preview-only and do not establish real access or route connectivity."
	}
	print("WORLD_INTEGRATION_PASS ",JSON.stringify(report))
	quit(0)
