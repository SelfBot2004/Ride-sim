extends SceneTree
const PROFILE=preload("res://scripts/model_inspection_profiles.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
	var scene:PackedScene=load("res://main.tscn")
	var w=scene.instantiate();root.add_child(w)
	await process_frame
	assert(w.boot_complete)
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	for id:String in ["hub_f1","cliff","velocity"]:
		assert(not w.model_inspection_available(id) and not w.request_model_inspection(id))
	for area:String in ["hub_f1","cliff","velocity"]:
		var prof:Dictionary=PROFILE.get_profile(area)
		for row:Dictionary in loader.records:
			if row.id in prof.models:loader._instantiate(row,load(row.path))
		# Actual source checkpoint only, no walking/access claim.
		var h:float=w.terrain.height_at(prof.point.x,prof.point.y)
		assert(w.player.teleport_destination(Vector3(prof.point.x,h,prof.point.y)))
		await physics_frame
		assert(w.model_inspection_available(area))
		assert(w.request_park_map())
		var map:Node=w.park_map_panel;map.selected=area;map._update_selection()
		assert(map.travel_button.text==prof.button and not map.travel_button.disabled)
		var transform:Transform3D=w.player.global_transform
		var journal:Dictionary=w.visit_session.state.duplicate(true)
		map._travel()
		var panel:Node=w.hub_inspection_panel
		assert(panel.opened and w._inspection_area==area and not map.opened)
		assert(w.player.operator_modal and not w.player.is_physics_processing() and not w.player.hud.visible)
		var expected_views:int=11 if area=="velocity" else (5 if area=="cliff" else 4)
		assert(w.hub_inspection.inspection_count()==expected_views)
		for i in range(expected_views):
			assert(w.hub_inspection.active_index()==i)
			assert(root.get_camera_3d()!=w.player.camera)
			panel.next_button.pressed.emit()
		assert(w.hub_inspection.active_index()==0)
		panel.prev_button.pressed.emit()
		assert(w.hub_inspection.active_index()==expected_views-1)
		await physics_frame
		assert(w.player.global_transform==transform and w.visit_session.state==journal)
		var e:=InputEventKey.new();e.keycode=KEY_ESCAPE;e.pressed=true
		panel._input(e)
		assert(not panel.opened and root.get_camera_3d()==w.player.camera and not w.player.operator_modal)
		assert(w.player.global_transform==transform and w.visit_session.state==journal)
		assert(w.request_model_inspection(area))
		panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		assert(not panel.opened and root.get_camera_3d()==w.player.camera)
		assert(w.request_model_inspection(area))
		# Actual source model loss closes modal before asset unload; no stale camera.
		loader._unload(prof.models[0])
		assert(not panel.opened and root.get_camera_3d()==w.player.camera and not w.model_inspection_available(area))
		for id:String in prof.models:
			if loader.model_nodes.has(id):loader._unload(id)
		await process_frame
		print("P08_STATIC_PROFILE_PASS ",area," static cameras + source model gate, journal/transform restore and model unload")
	print("P08_STATIC_INSPECTION_PASS all three actual model profiles")
	quit()
