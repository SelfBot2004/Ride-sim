extends SceneTree
func _initialize() -> void: call_deferred("run")
func wait_id(m:Node,id:String)->bool:
	var limit:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<limit:
		if m.loaded_model_ids.has(id):return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var m:Node=w.get_node("ActualModels")
	w.player.position=w.ground_spawn(Vector2(-37.53,-49.53))
	w.player.velocity=Vector3.ZERO
	assert(await wait_id(m,"navigator"))
	assert(not w.operator_available(),"ground-level player cannot open upper-booth controls")
	# Exact endpoint previously reached by 333-section actual capsule traversal.
	w.player.position=Vector3(-35.955486,1.75,-51.797352)
	w.player.velocity=Vector3.ZERO
	for i in range(8):await physics_frame
	assert(w.operator_available(),"authored deck enables game controls")
	assert(is_instance_valid(w.navigator_controller))
	var ctrl:Node=w.navigator_controller
	ctrl.auto_advance=false
	w.request_operator()
	assert(is_instance_valid(w.navigator_panel) and w.navigator_panel.opened and w.player.operator_modal)
	assert(not w.player.begin_touch(7,Vector2(100,300)))
	var target:=Vector3(-26.509755,6.705104,-50.717229)
	var direction: Vector3=(target-w.player.camera.global_position).normalized()
	assert((-w.player.camera.global_basis.z).dot(direction)>0.97,"operator camera faces authored ride centre")
	assert(m.model_nodes["navigator"].has_node("NavigatorAuthoredStaticCollision"))
	assert(ctrl.request_load())
	ctrl.advance_simulation(1.1)
	assert(ctrl.get_snapshot().state=="READY")
	assert(ctrl.request_start())
	ctrl.advance_simulation(2.0)
	assert(ctrl.get_snapshot().state=="RUNNING")
	assert(ctrl.request_stop())
	var old:float=ctrl.get_snapshot().visual_elapsed_sec
	ctrl.advance_simulation(10)
	assert(ctrl.get_snapshot().visual_elapsed_sec==old)
	assert(ctrl.request_start())
	ctrl.advance_simulation(10.0)
	assert(ctrl.get_snapshot().state=="COMPLETE")
	assert(ctrl.request_unload())
	assert(ctrl.get_snapshot().state=="IDLE")
	w.navigator_panel.close_panel()
	assert(not w.player.operator_modal)
	w.player.position=w.ground_spawn(Vector2(190,380))
	w.player.velocity=Vector3.ZERO
	await create_timer(2).timeout
	assert(not is_instance_valid(w.navigator_controller) and not w.operator_available())
	assert(not w.player.operator_modal and not is_instance_valid(w.navigator_panel))
	print("P05_ACTUAL_OPERATOR_INTEGRATION_PASS")
	quit(0)
