extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var terrain:Node3D=load("res://scripts/terrain.gd").new()
	root.add_child(terrain)
	assert(terrain.terrain_ready)
	assert(terrain.chunk_count==240)
	assert(terrain._context_extensions.size()==3)
	assert(terrain._north_extension.chunk_count==6)
	assert(terrain._holiday_extensions.size()==3)
	var count:int=0;var near:int=0;var mid:int=0;var far:int=0
	for ext:Node3D in terrain._holiday_extensions:
		assert(ext.terrain_ready)
		count+=ext.chunk_count;near+=ext.near_triangles;mid+=ext.mid_triangles;far+=ext.far_triangles
	assert(near==232884)
	assert(far<near/3)
	for p:Vector2 in [Vector2(-640,-960),Vector2(-600,-850),Vector2(-400,-700),Vector2(-80,-600),Vector2(50,-700),Vector2(-600,-350),Vector2(-500,-2),Vector2(-460,-392),Vector2(-70,-502),Vector2(-70,-392)]:
		assert(is_finite(terrain.height_at(p.x,p.y)))
	for p:Vector2 in [Vector2(-642,-500),Vector2(-630,-962),Vector2(88,-700),Vector2(-642,-200),Vector2(-500,2),Vector2(500,-500)]:
		assert(is_nan(terrain.height_at(p.x,p.y)))
	await physics_frame
	await physics_frame
	var n:int=0;var max_error:=0.0
	for z:float in [-950.2,-870.9,-720.3,-609.3,-502.8,-498.9,-392.1,-390.9,-160.9,-4.5]:
		for x:float in [-639.2,-620.5,-460.7,-459.7,-400.9,-399.9,-70.1,-69.9,35.1,85.2]:
			var y:float=terrain.height_at(x,z)
			if not is_finite(y):continue
			var q:=PhysicsRayQueryParameters3D.create(Vector3(x,80,z),Vector3(x,-40,z),1)
			var hit:=root.world_3d.direct_space_state.intersect_ray(q)
			assert(not hit.is_empty())
			var error:float=absf(hit.position.y-y)
			max_error=maxf(max_error,error)
			assert(error<0.05)
			n+=1
	var panel:CanvasLayer=load("res://scripts/park_map_panel.gd").new()
	root.add_child(panel)
	panel.terrain=terrain
	panel._read_map()
	assert(panel.canvas.context_reliefs.size()==3)
	assert(panel.canvas.holiday_reliefs.size()==3)
	assert(panel.canvas.holiday_outline_lines.size()>7080)
	assert(panel.canvas.holiday_foot_lines.size()==26)
	assert(panel.canvas.holiday_service_lines.size()==736)
	assert(panel.canvas.mapped_water_edges.size()==6)
	assert(panel.canvas.paths.size()==145)
	var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/park_network_completion.json"))
	var found:=0
	for raw:Dictionary in d.records:
		for actual:Dictionary in panel.canvas.paths:
			if actual.id!="way/"+str(raw.id):continue
			assert(actual.points.size()==raw.points.size())
			for k:int in actual.points.size():
				assert(actual.points[k]==Vector2(float(raw.points[k][0]),float(raw.points[k][1])))
			found+=1
	assert(found==13)
	var h:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/holiday_network.json"))
	for join:Dictionary in d.exact_source_joins:
		var first:=Vector2.INF
		var second:=Vector2.INF
		for raw:Dictionary in d.records:
			if raw.id==join.restored_base_way:
				var ix:int=raw.node_ids.find(join.exact_osm_node)
				assert(ix>=0)
				first=Vector2(float(raw.points[ix][0]),float(raw.points[ix][1]))
		for raw:Dictionary in h.lines:
			if raw.id==join.holiday_way:
				var ix:int=raw.node_ids.find(join.exact_osm_node)
				assert(ix>=0)
				second=Vector2(float(raw.points[ix][0]),float(raw.points[ix][1]))
		assert(first.is_finite() and first==second)

	var filled:=0
	var outlined:=0
	var area:=0.0
	for row:Dictionary in panel.canvas.mapped_water_edges:
		assert(row.id not in ["189084247","189151102"])
		if row.kind=="water_fill":filled+=1;area+=float(row.area)
		else:outlined+=1
	assert(filled==3 and outlined==3 and absf(area-4027.390991886009)<0.001)
	assert(not panel._mapped_water_label(Vector2(-25,20)).is_empty())
	assert(panel._mapped_water_label(Vector2(56,-50)).is_empty())
	assert(panel._mapped_water_label(Vector2(-275,-615)).is_empty())
	assert(panel.canvas.bounds==Rect2(-640,-960,1276,1564))
	assert(panel._holiday_contains(Vector2(-600,-800)))
	assert(not panel._holiday_contains(Vector2(100,-800)))
	for candidate:Dictionary in panel.candidates:assert(panel.canvas.base_bounds.has_point(candidate.point))
	for layout:Array in [[Vector2(1280,720),Vector4(32,18,24,20)],[Vector2(1560,720),Vector4(72,0,50,24)],[Vector2(390,844),Vector4(8,48,8,34)],[Vector2(640,360),Vector4(12,6,12,10)]]:
		panel.layout_for(layout[0],layout[1]);panel.canvas.fit()
		var safe:=Rect2(Vector2(layout[1].x,layout[1].y),layout[0]-Vector2(layout[1].x+layout[1].z,layout[1].y+layout[1].w))
		assert(safe.encloses(panel.canvas.get_global_rect()))
		assert(Rect2(Vector2.ZERO,panel.canvas.size).has_point(panel.canvas.screen_from_world(Vector2(-600,-900))))
	var q:Vector2=Vector2(-300,-800)
	assert(panel.canvas.world_from_screen(panel.canvas.screen_from_world(q)).distance_to(q)<0.01)
	print("P23_PARK_NETWORK_COMPLETION_PASS paths=",panel.canvas.paths.size()," exact_joins=",d.exact_source_joins.size()," water_edges=",panel.canvas.mapped_water_edges.size()," mapped_area=",area," chunks=",count," near=",near," mid=",mid," far=",far," rays=",n," maxerr=",max_error," outline vertices=",panel.canvas.holiday_outline_lines.size())
	quit()
