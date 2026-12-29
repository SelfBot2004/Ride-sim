extends SceneTree
## Source-camera preview only, never access or operational certification.
const PROFILE=preload("res://scripts/model_inspection_profiles.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var w=load("res://main.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	var prof:Dictionary=PROFILE.get_profile("cliff")
	for row:Dictionary in loader.records:
		if row.id in prof.models:loader._instantiate(row,load(row.path))
	# Load the actual surrounding authored layers that can affect the camera.
	for row:Dictionary in loader.records:
		if row.id in ["paving","fences","water","vegetation"] and not loader.model_nodes.has(row.id):
			loader._instantiate(row,load(row.path))
	var h:float=w.terrain.height_at(prof.point.x,prof.point.y)
	assert(w.player.teleport_destination(Vector3(prof.point.x,h,prof.point.y)))
	await physics_frame
	assert(w.model_inspection_available("cliff"))
	var before:Transform3D=w.player.global_transform
	assert(w.request_model_inspection("cliff"))
	var camera:Node=w.hub_inspection
	assert(camera.inspection_count()==5 and camera.activate(4))
	var c:Camera3D=root.get_camera_3d()
	assert(c!=w.player.camera and c.global_position.distance_to(Vector3(-24.95,11.7,-174.25))<0.001 and absf(c.fov-40)<0.001)
	# A 0.25m sphere around the purely visual viewpoint must clear all loaded physical shapes.
	var probe:=PhysicsShapeQueryParameters3D.new()
	var shape:=SphereShape3D.new();shape.radius=.25
	probe.shape=shape;probe.transform=Transform3D(Basis.IDENTITY,c.global_position)
	probe.collision_mask=0xffffffff
	probe.collide_with_bodies=true
	probe.collide_with_areas=false
	await physics_frame
	assert(w.get_world_3d().direct_space_state.intersect_shape(probe,16).is_empty())
	# This is a source ring, not access. Three visible foreground band centers must project into the actual viewport.
	for y:float in [7.66,7.91,8.16]:
		var p:=Vector3(-24.95,y,-179.70)
		assert(not c.is_position_behind(p) and root.get_visible_rect().has_point(c.unproject_position(p)))
	assert(w.player.global_transform==before)
	w.close_hub_inspection()
	assert(root.get_camera_3d()==w.player.camera and not w.player.operator_modal and w.player.global_transform==before)
	print("P18_CLIFF_DOME_CAMERA_PASS 5 viewpoints, clear source camera and 3 projected bands; no player movement")
	quit()
