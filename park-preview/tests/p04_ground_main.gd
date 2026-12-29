extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete)
	var t:Node=w.terrain
	assert(t.terrain_ready and t.chunk_count==240)
	assert(t._material is ShaderMaterial)
	var m:ShaderMaterial=t._material
	for c in ["grass","gravel","paving"]:
		for s in ["color","rough","normal"]:
			var tex:Texture2D=m.get_shader_parameter(c+"_"+s)
			assert(tex!=null and tex.get_width()==2048 and tex.get_height()==2048)
	var mask:Texture2D=m.get_shader_parameter("evidence_mask")
	assert(mask.get_width()==961 and mask.get_height()==993)
	if t._zoo_detail!=null:
		assert(t.near_triangles==513024 and t.mid_triangles==134928 and t.far_triangles==53208)
	else:
		assert(t.near_triangles==476160 and t.mid_triangles==134160 and t.far_triangles==52440)
	print("P04_GROUND_MAIN_PASS mask=",mask.get_width(),"x",mask.get_height()," actual source textures 9, terrain indices verified for active survey detail")
	quit()
