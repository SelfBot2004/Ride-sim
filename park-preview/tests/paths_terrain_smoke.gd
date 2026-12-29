extends SceneTree
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var terrain := Node3D.new()
	terrain.set_script(load("res://scripts/terrain.gd"))
	terrain.name="Terrain"
	world.add_child(terrain)
	assert(terrain.terrain_ready)
	var paths := Node3D.new()
	paths.set_script(load("res://scripts/paths.gd"))
	world.add_child(paths)
	assert(paths.stats.rendered_records>100)
	var sample_count:=0
	var max_offset_error:=0.0
	for c:MeshInstance3D in paths.get_children():
		assert(c.get_child_count()==0)
		var verts:PackedVector3Array=c.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for vertex:Vector3 in verts:
			var p:=vertex+c.position
			var y:float=terrain.height_at(p.x,p.z)
			assert(is_finite(y))
			var delta:=p.y-y
			assert(delta>0.03 and delta<0.14)
			max_offset_error=maxf(max_offset_error,absf(delta))
			sample_count+=1
	print("PATHS_ACTUAL_TERRAIN_PASS vertex_count=",sample_count," max_offset=",max_offset_error," ",JSON.stringify(paths.stats))
	quit()
