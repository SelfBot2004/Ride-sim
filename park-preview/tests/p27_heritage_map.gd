extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete and w.request_park_map())
	var p:Node=w.park_map_panel
	assert(p.opened and p.canvas.valid and p.place_rows.size()==87)
	assert(p.heritage_landmark.id=="nhle/1149704")
	var pt:Vector2=p.heritage_landmark.point
	assert(pt.distance_to(Vector2(366.3159782,310.8051896))<0.001)
	assert(absf(float(p.heritage_landmark.ground_y)-9.543)<0.01)
	for c in p.candidates:assert(c.id!="nhle/1149704")
	for r in p.route_rows:assert(r.id!="nhle/1149704")
	var initial:Vector3=w.player.position
	var count:=0
	for test_case in [[Vector2(1280,720),Vector4.ZERO],[Vector2(720,360),Vector4(20,0,22,24)],[Vector2(360,800),Vector4(0,30,0,22)],[Vector2(800,360),Vector4(25,0,30,22)]]:
		var view:Vector2=test_case[0];var safe:Vector4=test_case[1]
		p.layout_for(view,safe)
		p.canvas.fit()
		var s:Vector2=p.canvas.screen_from_world(pt)
		assert(Rect2(Vector2.ZERO,p.canvas.size).has_point(s))
		var screen:Vector2=s+p.canvas.position
		var press:=InputEventScreenTouch.new();press.index=3;press.pressed=true;press.position=screen;p._input(press)
		var release:=InputEventScreenTouch.new();release.index=3;release.pressed=false;release.position=screen;p._input(release)
		assert(p.selected_place=="nhle/1149704" and p.selected=="" and p.selected_ride=="")
		assert(p.travel_button.disabled and p.travel_button.text=="MAP ONLY")
		assert(p.status.text=="Historic obelisk • Grade II" and "Reference only" in p.detail.text and "No game destination" in p.detail.text)
		p._travel();assert(w.player.position==initial)
		p.canvas.zoom=4;p.canvas.centre=pt;p.canvas.recompute()
		var zpos:Vector2=p.canvas.screen_from_world(pt)
		assert(Rect2(Vector2.ZERO,p.canvas.size).has_point(zpos))
		assert(p.canvas.world_from_screen(zpos).distance_to(pt)<0.001)
		p.canvas.zoom_at(1.25,zpos)
		assert(p.canvas.world_from_screen(p.canvas.screen_from_world(pt)).distance_to(pt)<0.001)
		for b in p.toolbar+[p.close_button]:
			assert(b.size.y>=48)
			assert(b.position.x>=safe.x and b.position.y>=safe.y)
			assert(b.position.x+b.size.x<=view.x-safe.z+0.01 and b.position.y+b.size.y<=view.y-safe.w+0.01)
		count+=1
	p.toolbar[3].pressed.emit();assert(p.directory_open and p.place_category=="rides")
	p.toolbar[2].pressed.emit();assert(p.place_category=="zoo" and p.directory_rows.size()==23)
	p._back_action();assert(p.opened and not p.directory_open)
	p._back_action();assert(not p.opened and w.player.position==initial)
	print("P27_HERITAGE_MAP_PASS %d layout/touch/zoom cases, historical reference only, verified terrain, no travel, original OSM inventory intact"%count)
	quit()
