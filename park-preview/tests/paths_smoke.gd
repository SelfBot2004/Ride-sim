extends SceneTree
class TestTerrain:
	extends Node3D
	func height_at(x:float,z:float) -> float:
		if x < -461.68 or x > 638.31 or z < -394.19 or z > 605.80:
			return NAN
		return 0.02*sin(x/8.0)+0.03*cos(z/13.0)
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var terrain := TestTerrain.new()
	terrain.name="Terrain"
	world.add_child(terrain)
	var paths := Node3D.new()
	paths.set_script(load("res://scripts/paths.gd"))
	world.add_child(paths)
	var st:Dictionary=paths.stats
	assert(st.source_records>100)
	assert(st.rendered_records>100)
	assert(st.triangles>10000)
	assert(st.batches>10)
	for c in paths.get_children():
		assert(c is MeshInstance3D)
		assert(c.mesh.get_surface_count()==1)
		assert(c.get_child_count()==0)
	print("PATHS_SMOKE_PASS ",JSON.stringify(st))
	quit()
