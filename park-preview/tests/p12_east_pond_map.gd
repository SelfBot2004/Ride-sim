extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete and is_instance_valid(w.terrain.get("_east_zoo_pond")))
	assert(w.request_park_map())
	var p:Node=w.park_map_panel
	var c:Control=p.canvas
	assert(c.east_pond_triangles.size()==19 and c.east_pond_ring.size()==21)
	assert(c.saki_water_triangles.size()==41 and c.saki_water_rings.size()==2)
	var sum:=0.0
	for tri:PackedVector2Array in c.east_pond_triangles:
		sum+=absf((tri[1]-tri[0]).cross(tri[2]-tri[0]))*.5
		assert(Geometry2D.is_point_in_polygon((tri[0]+tri[1]+tri[2])/3.0,c.east_pond_ring))
	assert(absf(sum-597.772069)<.01)
	var p0:=Vector2(310,-58)
	assert(p._east_pond_contains(p0))
	c.fit();c.centre=p0;c.zoom=8;c.recompute()
	p._select_at(c.screen_from_world(p0))
	assert(p.travel_button.disabled and "North-east mapped zoo pond" in p.status.text)
	p.close_panel()
	var pond:Node3D=w.terrain.get("_east_zoo_pond")
	w.terrain.remove_child(pond)
	assert(w.request_park_map())
	assert(c.east_pond_triangles.is_empty() and c.east_pond_ring.is_empty())
	assert(c.saki_water_triangles.size()==41)
	p.close_panel();w.terrain.add_child(pond)
	print("P12_EAST_POND_MAP_PASS 19 exact triangles, no destination, prior lake retained")
	quit()
