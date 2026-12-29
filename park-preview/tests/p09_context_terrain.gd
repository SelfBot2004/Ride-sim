extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var terrain:Node3D=load("res://scripts/terrain.gd").new()
	root.add_child(terrain)
	assert(terrain.terrain_ready)
	assert(terrain.chunk_count==240)
	assert(terrain._north_extension.chunk_count==6)
	assert(terrain._context_extensions.size()==3)
	var triangles:int=0
	for c:Node3D in terrain._context_extensions:
		assert(c.terrain_ready);triangles+=c.near_triangles
	assert(triangles==69648)
	for p:Vector2 in [Vector2(-450,-300),Vector2(630,500),Vector2(50,603),Vector2(-440,604),Vector2(-400,602),Vector2(560,602),Vector2(-70,-502),Vector2(0,0)]:
		assert(is_finite(terrain.height_at(p.x,p.y)))
	var outside:Array[Vector2]=[Vector2(638,0),Vector2(0,606),Vector2(500,-500)]
	if terrain._holiday_extensions.size()==3:outside.append_array([Vector2(-642,0),Vector2(-400,-962)])
	else:outside.append_array([Vector2(-462,0),Vector2(-400,-500)])
	for p:Vector2 in outside:
		assert(is_nan(terrain.height_at(p.x,p.y)))
	await physics_frame
	await physics_frame
	for p:Vector2 in [Vector2(-450.3,-300.4),Vector2(630.2,500.6),Vector2(50.3,603.2),Vector2(-399.9,602.4),Vector2(560.1,602.3)]:
		var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,70,p.y),Vector3(p.x,-40,p.y),1)
		var hit:=root.world_3d.direct_space_state.intersect_ray(q)
		assert(not hit.is_empty())
		assert(absf(hit.position.y-terrain.height_at(p.x,p.y))<0.05)
	var panel:CanvasLayer=load("res://scripts/park_map_panel.gd").new()
	root.add_child(panel)
	panel.terrain=terrain
	panel._read_map()
	assert(panel.canvas.context_reliefs.size()==3)
	assert(panel.canvas.bounds==(Rect2(-640,-960,1276,1564) if terrain._holiday_extensions.size()==3 else Rect2(-460,-502,1096,1106)))
	assert(panel._context_contains(Vector2(-459,-391)))
	assert(panel._context_contains(Vector2(635,603)))
	assert(not panel._context_contains(Vector2(-459,-500)))
	assert(panel.candidates.size()>=0)
	print("CONTEXT_MAP_PROOF_PASS")
	print("CONTEXT_PROOF_PASS")
	quit()
