extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete and is_instance_valid(w.terrain.get("_saki_lake")))
	assert(w.request_park_map())
	var p:Node=w.park_map_panel
	var c:Control=p.canvas
	assert(c.saki_water_triangles.size()==41 and c.saki_water_rings.size()==2)
	var sum:=0.0
	for tri:PackedVector2Array in c.saki_water_triangles:
		sum+=absf((tri[1]-tri[0]).cross(tri[2]-tri[0]))*.5
		assert(not Geometry2D.is_point_in_polygon((tri[0]+tri[1]+tri[2])/3.0,c.saki_water_rings[1]))
	assert(absf(sum-1836.8171)<.01)
	assert(p._saki_water_contains(Vector2(230,430)))
	assert(not p._saki_water_contains(Vector2(278,447)))
	c.fit();c.centre=Vector2(230,430);c.zoom=5;c.recompute()
	p._select_at(c.screen_from_world(Vector2(230,430)))
	assert(p.travel_button.disabled and "Saki Monkey island lake" in p.status.text)
	p.close_panel()
	var lake:Node3D=w.terrain.get("_saki_lake")
	w.terrain.remove_child(lake)
	assert(w.request_park_map())
	assert(c.saki_water_triangles.is_empty() and c.saki_water_rings.is_empty(),"No admitted visual => no water overlay")
	p.close_panel();w.terrain.add_child(lake)
	print("P11_SAKI_MAP_PASS source 41 triangles, island hole, no destination, admission gating")
	quit()
