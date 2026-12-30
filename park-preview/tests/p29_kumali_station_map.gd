extends SceneTree
func _initialize()->void:call_deferred("run")
func touch_at(panel:Node,p:Vector2)->void:
	var screen:Vector2=panel.canvas.screen_from_world(p)+panel.canvas.position
	var press:=InputEventScreenTouch.new();press.index=4;press.pressed=true;press.position=screen;panel._input(press)
	var release:=InputEventScreenTouch.new();release.index=4;release.pressed=false;release.position=screen;panel._input(release)
func run()->void:
	root.size=Vector2i(1280,720)
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	w.player.set_physics_process(false)
	assert(w.boot_complete and w.request_park_map())
	var panel:Node=w.park_map_panel
	var player:Node=w.player
	var t:Node=panel.terrain
	var initial:Vector3=player.position
	assert(panel.canvas.authored_routes.size()==11)
	assert(panel.opened and panel.canvas.valid)
	assert(panel.place_rows.size()==87 and panel.canvas.places.is_empty())
	assert(panel.heritage_landmark.id=="nhle/1149704")
	assert(not panel.kumali_station.is_empty(),"station admitted")
	assert(panel.kumali_station.id=="osm/way/875702556" and panel.kumali_station.outline.size()==9)
	assert(panel.map_data.buildings.size()==43 and panel.ride_rows.size()==20 and panel.map_data.paths.size()==135)
	assert(panel.kumali_station.fence_plan_overlap_triangles==1048 and panel.kumali_station.fence_overlap_interpretation.centres_more_than_0_05m_inside==0 and panel.kumali_station.status=="HOLD")
	var pt:Vector2=panel.kumali_station.point
	assert(pt.distance_to(Vector2(86.222365,-242.770563))<0.001)
	assert(absf(t.height_at(pt.x,pt.y)+23-22.721155)<0.01)
	for c in panel.candidates:assert(c.id!="osm/way/875702556")
	var count:=0
	for test_case in [[Vector2(1280,720),Vector4.ZERO],[Vector2(720,360),Vector4(20,0,22,24)],[Vector2(360,800),Vector4(0,30,0,22)],[Vector2(800,360),Vector4(25,0,30,22)]]:
		var view:Vector2=test_case[0];var safe:Vector4=test_case[1]
		panel.layout_for(view,safe);panel.canvas.fit()
		for zoom in [1.0,4.0]:
			panel.canvas.zoom=zoom;panel.canvas.centre=pt;panel.canvas.recompute()
			var s:Vector2=panel.canvas.screen_from_world(pt)
			assert(Rect2(Vector2.ZERO,panel.canvas.size).has_point(s))
			touch_at(panel,pt)
			assert(panel.selected_place=="osm/way/875702556" and panel.selected=="" and panel.selected_ride=="")
			assert(panel.travel_button.disabled and panel.travel_button.text=="MAP ONLY")
			assert("mapped roof" in panel.status.text and "shared fence edge" in panel.detail.text and "no game destination" in panel.detail.text)
			panel._travel();assert(player.position==initial)
			panel.canvas.zoom_at(1.25,s)
			assert(panel.canvas.world_from_screen(panel.canvas.screen_from_world(pt)).distance_to(pt)<0.001)
			count+=1
		panel.canvas.fit();touch_at(panel,panel.heritage_landmark.point)
		assert(panel.selected_place=="nhle/1149704")
		for b in panel.toolbar+[panel.close_button]:
			assert(b.size.y>=48)
			assert(b.position.x>=safe.x and b.position.y>=safe.y)
			assert(b.position.x+b.size.x<=view.x-safe.z+0.01 and b.position.y+b.size.y<=view.y-safe.w+0.01)
	# Adjacent real Kumali perimeter remains independently selectable.
	var kumali:Dictionary={}
	for row in panel.ride_rows:
		if row.id=="kumali":kumali=row;break
	var other:=Vector2.INF
	for k in range(6,kumali.points.size()-1):
		var sample:Vector2=kumali.points[k].lerp(kumali.points[k+1],.5)
		if sample.distance_to(pt)>30 and not Geometry2D.is_point_in_polygon(sample,panel.kumali_station.outline):
			other=sample;break
	assert(other.is_finite())
	panel.canvas.fit()
	panel._select_at(panel.canvas.screen_from_world(other))
	assert(panel.selected_place!="osm/way/875702556")
	assert(panel.canvas.authored_routes.size()==11)
	panel.toolbar[3].pressed.emit();assert(panel.directory_open and panel.place_category=="rides")
	panel.toolbar[2].pressed.emit();assert(panel.place_category=="zoo" and panel.directory_rows.size()==23)
	panel._back_action();assert(panel.opened and not panel.directory_open)
	panel._back_action();assert(not panel.opened and player.position==initial)
	print("P29_KUMALI_STATION_MAP_PASS %d layout/touch/zoom cases; original maps/heritage/5 original + zoo path + connected north branch + underpass link intact; no motion or access claim"%count)
	quit()
