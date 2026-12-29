extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var terrain := Node3D.new()
	terrain.name = "Terrain"
	terrain.set_script(load("res://scripts/terrain.gd"))
	world.add_child(terrain)
	var rides := Node3D.new()
	rides.name = "Rides"
	rides.set_script(load("res://scripts/rides.gd"))
	world.add_child(rides)
	await process_frame
	print("RIDE_STATS ",rides.get_meta("rendered_rides"), " ",rides.get_meta("triangle_count")," ",rides.get_meta("mesh_batch_count"))
	assert(int(rides.get_meta("rendered_rides")) == 20)
	assert(int(rides.get_meta("triangle_count")) > 0)
	assert(int(rides.get_meta("triangle_count")) < 125000)
	assert(int(rides.get_meta("mesh_batch_count")) < 250)
	var mesh_count := 0
	var labels := 0
	var tris := 0
	for child: Node in rides.get_children():
		assert(not child is CollisionObject3D)
		if child is Label3D:
			labels += 1
			assert(child.text.ends_with("TEMPORARY"))
			var p: Vector3 = child.position
			assert(is_finite(p.y))
		elif child is MeshInstance3D:
			mesh_count += 1
			assert(child.visibility_range_end > 0)
			for surface: int in range(child.mesh.get_surface_count()):
				var arr: Array = child.mesh.surface_get_arrays(surface)
				var vertices: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				tris += vertices.size()/3
				for p: Vector3 in vertices:
					var actual: Vector3 = p+child.position
					assert(is_finite(actual.x) and is_finite(actual.y) and is_finite(actual.z))
					assert(is_finite(float(terrain.call("height_at",actual.x,actual.z))))
	assert(labels==20 and mesh_count==int(rides.get_meta("mesh_batch_count")))
	print("RIDES_PREVIEW_PASS labels=",labels," batches=",mesh_count," triangles=",tris," collision=0")
	world.queue_free()
	await process_frame
	quit(0)
