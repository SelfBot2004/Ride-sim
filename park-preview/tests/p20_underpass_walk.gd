extends SceneTree
var w:Node3D
var p:CharacterBody3D
var g:CanvasLayer
var frames:=0
var grounded:=0
var sections:=0
func _initialize()->void:call_deferred("run")
func step_to(target:Vector3,guide:bool=false)->bool:
	# P25 routes synthetic stick movement through the real touch ownership API.
	if p.movement_finger<0:assert(p.begin_touch(99,Vector2(10,300)))
	assert(p.movement_finger==99)
	for _tick:int in 240:
		await physics_frame
		var d:=Vector3(target.x-p.position.x,0,target.z-p.position.z)
		if d.length()<.07:
			p.move_axis=Vector2.ZERO
			return true
		var local:=p.transform.basis.inverse()*d.normalized()*minf(.55,d.length()*6.0)
		p.move_axis=Vector2(local.x,local.z)
		frames+=1
		if p.is_on_floor():grounded+=1
		
	return false
func run()->void:
	w=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w)
	assert(w.boot_complete)
	var loader:Node=w.layers["ActualModels"]
	loader._test_mode=true
	for row:Dictionary in loader.records:
		if row.id in w.UNDERPASS_GUIDE.WALK_MODELS:loader._instantiate(row,load(row.path))
	p=w.player
	w.visit_session.set_physics_process(false)
	var before:Dictionary=w.visit_session.get_view()
	assert(not w.request_underpass_walk_guide(),"Far-away entry must reject")
	var data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/velocity_underpass_walk.json"))
	var pts:Array[Vector3]=[]
	for a:Array in data:pts.append(Vector3(float(a[0]),float(a[1]),float(a[2])))
	# Test-only spawn on exterior paving. Real movement to the endpoint below.
	p.position=Vector3(-32,w.terrain.height_at(-32,58)+.16,58)
	for i:int in 25:await physics_frame
	assert(not w.request_underpass_walk_guide(),"Exterior beyond endpoint must reject")
	assert(await step_to(pts[0]),"Exterior entrance blocked")
	assert(p.end_touch(99))
	for i:int in 18:await physics_frame
	assert(w.underpass_walk_available())
	for i:int in 18:await physics_frame
	assert(p.underpass_button.visible)
	var touch:=InputEventScreenTouch.new();touch.index=7;touch.pressed=true;touch.position=p.underpass_button.get_global_rect().get_center()
	p._input(touch)
	touch.pressed=false;p._input(touch)
	g=w.underpass_walk_guide
	assert(is_instance_valid(g) and g.opened)
	assert(g.route_valid and g.toward_north and g.phase=="TRACKING" and g.points.size()==150)
	
	for view:Vector2 in [Vector2(960,443),Vector2(800,360),Vector2(720,1280)]:
		var safe:=Vector4(24,8,20,20)
		g.layout_for(view,safe)
		p.layout_hud_for(view,safe)
		assert(p.underpass_button.get_global_rect().position.x>=safe.x and p.underpass_button.get_global_rect().end.x<=view.x-safe.z)
		assert(g.card.get_rect().position.x>=safe.x and g.card.get_rect().end.x<=view.x-safe.z)
		assert(g.close_button.get_global_rect().end.y<view.y-safe.w)
	var at:=p.position
	assert(w.request_pause_menu())
	assert(not g.surface.visible)
	w.pause_menu.close_menu()
	assert(g.surface.visible and p.position.distance_to(at)<.001)
	for direction:int in [1,-1]:
		var seq:=pts.duplicate()
		if direction<0:seq.reverse()
		for t:Vector3 in seq:
			assert(await step_to(t,true),"Blocked "+str(t)+" at "+str(p.position))
			sections+=1
		for i:int in 12:
			await physics_frame
		assert(p.end_touch(99))
		assert(g.phase=="ARRIVED","Guide never completed "+str(g.snapshot()))
		assert(g.station_m==g.total_m and not g.target_point().is_finite())
		if direction==1:
			w.close_underpass_walk_guide()
			assert(w.request_underpass_walk_guide() and not g.toward_north)
			
	var final:=p.position
	assert(w.visit_session.get_view()==before,"Route unexpectedly changed save view")
	assert(w.request_pause_menu(true) and not g.opened and p.position==final)
	await create_timer(.25).timeout
	assert(w.request_underpass_walk_guide())
	loader._unload("velocity_station")
	assert(not g.opened and not w.underpass_walk_available() and p.position==final)
	assert(sections==302 and grounded>=frames*0.99)
	print("P20_UNDERPASS_WALK_PASS ",sections," sections; ",grounded,"/",frames," grounded; both directions; no save change; safe layout; pause/back/unload")
	quit()
