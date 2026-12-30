extends SceneTree
const PROFILE=preload("res://scripts/model_inspection_profiles.gd")
func _initialize()->void:call_deferred("run")
func tap(panel:Node,b:Button)->void:
	var t:=InputEventScreenTouch.new()
	t.index=7;t.position=b.get_global_rect().get_center();t.pressed=true;panel._input(t)
	t.pressed=false;panel._input(t)
func run()->void:
	var w=load("res://main.tscn").instantiate()
	root.add_child(w)
	await process_frame
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	var p:Dictionary=PROFILE.get_profile("velocity")
	for row:Dictionary in loader.records:
		if row.id in p.models:loader._instantiate(row,load(row.path))
	var h:float=w.terrain.height_at(p.point.x,p.point.y)
	assert(w.player.teleport_destination(Vector3(p.point.x,h,p.point.y)))
	await physics_frame
	var before:Transform3D=w.player.global_transform
	var journal:Dictionary=w.visit_session.state.duplicate(true)
	assert(w.request_model_inspection("velocity"))
	var panel:Node=w.hub_inspection_panel
	assert(panel.view_choices.size()==11 and not panel.picker_open)
	tap(panel,panel.views_button)
	assert(panel.picker_open and panel.view_choices[10].visible)
	for size in [Vector2(960,443),Vector2(800,360),Vector2(720,1280)]:
		var margins:=Vector4(30,8,8,24)
		panel.layout_for(size,margins)
		var safe:=Rect2(Vector2(margins.x,margins.y),size-Vector2(margins.x+margins.z,margins.y+margins.w))
		for b:Button in panel.view_choices:
			assert(safe.encloses(b.get_global_rect()))
			assert(b.size.y>=44)
			for other:Button in panel.buttons:assert(not b.get_global_rect().intersects(other.get_global_rect()))
	tap(panel,panel.view_choices[10])
	assert(not panel.picker_open and w.hub_inspection.active_index()==10)
	assert(w.player.global_transform==before and w.visit_session.state==journal)
	tap(panel,panel.views_button);tap(panel,panel.view_choices[0])
	assert(w.hub_inspection.active_index()==0)
	tap(panel,panel.views_button)
	assert(panel.picker_open)
	panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(not panel.opened and not panel.picker_open and root.get_camera_3d()==w.player.camera)
	assert(w.player.global_transform==before and w.visit_session.state==journal)
	assert(w.request_model_inspection("velocity"))
	tap(panel,panel.views_button)
	loader._unload("velocity_train")
	assert(not panel.opened and not panel.picker_open and root.get_camera_3d()==w.player.camera)
	print("P19_VIEW_PICKER_PASS 11 source viewpoints; direct touchscreen selection, safe layout and back/unload")
	quit()
