extends SceneTree
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var w=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w); current_scene=w
	var models=w.get_node("ActualModels")
	var expected:=OS.get_environment("FLAMINGO_EXPECT_ACTUAL").to_int()
	assert(w.boot_complete and w.layers.size()==4)
	assert(models.records.size()==expected, "Manifest count does not match request")
	assert(models.missing_model_ids.is_empty())
	var results:Dictionary=await models.validate_each_model_for_test()
	if expected>0:
		assert(models.manifest_valid and results.size()==expected)
		for v in results.values():assert(int(v)>0)
	for name0 in ["Paths","Buildings","Rides","EnvironmentProps"]:
		assert(w.get_node_or_null(name0)==null)
	print("ACTUAL_ASSET_INTEGRATION_PASS records=",models.records.size()," ",JSON.stringify(results))
	quit(0)
