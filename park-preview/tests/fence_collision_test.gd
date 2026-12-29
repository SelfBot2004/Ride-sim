extends SceneTree
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	var container:=Node3D.new()
	root.add_child(container)
	var layer:=Node3D.new()
	layer.set_script(load("res://scripts/fence_collision.gd"))
	container.add_child(layer)
	assert(layer.available)
	assert(layer.records.size()==51)
	layer.set_model_active(true)
	var samples: Array=JSON.parse_string(FileAccess.get_file_as_string("res://tests/fence_collision_samples.json"))
	var passed:=0
	var maximum:=0
	for s in samples:
		var c:=Vector3(s["centre"][0],s["centre"][1],s["centre"][2])
		var n:=Vector3(s["normal"][0],s["normal"][1],s["normal"][2])
		layer.update_near(Vector2(c.x,c.z))
		await physics_frame
		await physics_frame
		maximum=maxi(maximum,layer.active.size())
		var query:=PhysicsRayQueryParameters3D.create(c+n*0.06,c-n*0.06,2)
		var hit:=container.get_world_3d().direct_space_state.intersect_ray(query)
		assert(not hit.is_empty(),"Fence ray missing at "+str(c))
		assert(hit.position.distance_to(c)<=0.061)
		passed+=1
	layer.update_near(Vector2(-1000,-1000))
	await process_frame
	assert(layer.active.is_empty())
	print("FENCE_COLLISION_PASS ",passed,"/40 sample rays; maximum chunks=",maximum,"; far unload passed")
	quit()
