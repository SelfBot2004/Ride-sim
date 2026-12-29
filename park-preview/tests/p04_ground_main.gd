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
	var near_delta:=316 if t._velocity_underpass!=null else 0
	var mid_delta:=3260 if t._velocity_underpass!=null else 0
	var far_delta:=3964 if t._velocity_underpass!=null else 0
	if t._zoo_detail!=null:
		assert(t.near_triangles==513024+near_delta and t.mid_triangles==134928+mid_delta and t.far_triangles==53208+far_delta)
	else:
		assert(t.near_triangles==476160+near_delta and t.mid_triangles==134160+mid_delta and t.far_triangles==52440+far_delta)
	print("P04_GROUND_MAIN_PASS mask=",mask.get_width(),"x",mask.get_height()," actual source textures 9, terrain indices verified for active survey detail")
	quit()
