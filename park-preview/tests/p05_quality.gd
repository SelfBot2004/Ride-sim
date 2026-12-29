extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var q:Node=w.visual_quality
	assert(w.boot_complete and q!=null)
	q._persist=false
	assert(q.set_mode(0))
	var m:Node=w.layers.ActualModels
	m._test_mode=true
	for r:Dictionary in m.records:
		if r.id in ["navigator","hub_f1","water","fences","vegetation"]:
			m._instantiate(r,load(r.path))
	assert(q.model_geometry.size()==5)
	var old_meshes:int=m.mesh_instances
	var source_count:=0
	for id in q.model_geometry:source_count+=q.model_geometry[id].size()
	assert(source_count==old_meshes)
	for id in q.model_geometry:
		for g in q.model_geometry[id]:assert(g.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var at:=Vector3(-34,2,-53)
	assert(q.set_mode(1))
	q.refresh_shadows(at)
	assert(q.shadowed_instances>0)
	assert(q.model_geometry.navigator[0].cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	for g in q.model_geometry.water:assert(g.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for g in q.model_geometry.fences:assert(g.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert(q.set_mode(2));q.refresh_shadows(at)
	assert(root.msaa_3d==Viewport.MSAA_2X)
	var high_count:=int(q.shadowed_instances)
	assert(high_count>0)
	q.refresh_shadows(Vector3(10000,0,10000))
	assert(q.shadowed_instances==0)
	assert(q.set_mode(0));assert(root.msaa_3d==Viewport.MSAA_DISABLED)
	assert(q.shadowed_instances==0 and m.mesh_instances==old_meshes)
	assert(not q.set_mode(3) and q.mode==0)
	# Real HUD control is present and uses the actual world API.
	assert(w.player.quality_button!=null)
	w.player.quality_button.pressed.emit()
	assert(q.mode==1 and w.player.quality_button.text=="GFX: DETAIL")
	w.player.layout_hud_for(Vector2(1560,720),Vector4(78,0,50,24))
	assert(w.player.quality_button.get_global_rect().size.y>=48)
	m._unload("navigator")
	assert(not q.model_geometry.has("navigator"))
	q.set_mode(0)
	print("P05_QUALITY_PASS actual geometries=",source_count," optional nearby high shadow instances=",high_count," source geometry unchanged")
	quit()
