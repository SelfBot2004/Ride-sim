extends SceneTree
func _initialize()->void:call_deferred("run")
func wait_id(m:Node,id:String)->bool:
	var deadline:=Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline:
		if m.loaded_model_ids.has(id):return true
		await create_timer(.1).timeout
	return false
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var m:Node=w.get_node("ActualModels")
	assert(await wait_id(m,"fences"))
	assert(await wait_id(m,"paving"))
	await create_timer(.3).timeout
	assert(w.layers.FenceCollision.available and w.layers.FenceCollision.model_active)
	assert(w.layers.PavingCollision.available and w.layers.PavingCollision.active_models.has("paving"))
	w.player.position=w.ground_spawn(Vector2(-38,-170))
	w.player.velocity=Vector3.ZERO
	assert(await wait_id(m,"hub_f1"))
	assert(await wait_id(m,"cliff"))
	var hub:Node=m.model_nodes["hub_f1"]
	var cliff:Node=m.model_nodes["cliff"]
	assert(hub.has_node("HubAuthoredCollision"))
	assert(cliff.has_node("CliffAuthoredStaticCollision"))
	assert(hub.get_node("HubAuthoredCollision").get_child_count()==4)
	await physics_frame
	await physics_frame
	# Distant move unloads the collision bodies with matching visual owner.
	w.player.position=w.ground_spawn(Vector2(190,380))
	w.player.velocity=Vector3.ZERO
	await create_timer(2).timeout
	assert(not m.model_nodes.has("cliff") and not m.model_nodes.has("hub_f1"))
	assert(not is_instance_valid(hub) and not is_instance_valid(cliff))
	print("P03_COLLISION_INTEGRATION_PASS")
	quit(0)
