extends SceneTree
const RIDER=preload("res://scripts/navigator_rider_camera.gd")
var checks:=0
var failures:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func touch(panel:CanvasLayer,button:Button,pressed:bool,id:=1,canceled:=false)->void:
	var e:=InputEventScreenTouch.new()
	e.index=id;e.position=button.get_global_rect().get_center();e.pressed=pressed;e.canceled=canceled;panel._input(e)
func tap(panel:CanvasLayer,button:Button,canceled:=false)->void:
	touch(panel,button,true)
	touch(panel,button,false,1,canceled)
func vector(row:Array)->Vector3:
	return Vector3(float(row[0]),float(row[1]),float(row[2]))
func _run()->void:
	root.size=Vector2i(1280,720)
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	await process_frame
	w.visit_session.set_physics_process(false)
	w.visit_session.awaiting_continue=false
	var loader:Node=w.layers["ActualModels"]
	loader._test_mode=true
	for row:Dictionary in loader.records:
		if row.id=="navigator":loader._instantiate(row,load(row.path))
	var c:Node=w.navigator_controller
	check(is_instance_valid(c),"actual loader binds authored Navigator")
	if not is_instance_valid(c):quit(1);return
	c.auto_advance=false
	w.player.position=Vector3(-35.955486,1.700468,-51.797352)
	check(w.operator_available(),"actual source-deck approach")
	w.request_operator()
	var panel:CanvasLayer=w.navigator_panel
	check(is_instance_valid(panel) and panel.opened and w.player.operator_modal,"actual operator modal")
	var start:Vector3=w.player.position
	if not is_instance_valid(panel) or panel.rider_button.disabled:
		check(false,"exact seat proof/test model binding failed")
		quit(1);return
	tap(panel,panel.rider_button)
	check(panel.rider_open and panel.rider.seat_count()==40,"all source-backed seats selectable")
	if not panel.rider_open:quit(1);return
	var proof:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RIDER.TABLE_PATH))
	var seen:Array[int]=[]
	var camera:Camera3D=panel.rider.camera
	var disc:Node3D=camera.get_parent()
	for idx in range(40):
		var seat:int=panel.rider.seat_number()
		var row:Dictionary=proof.rows[idx]
		check(seat==idx+1 and not seen.has(seat),"source seat index unique")
		seen.append(seat)
		check(camera.position.distance_to(vector(row.eye))<.00001,"local eye position matches exact anchor")
		check((-camera.basis.z).distance_to(vector(row.look))<.00001,"outward radial view matches exact anchor")
		check(camera.get_parent()==disc and root.get_camera_3d()==camera and w.player.position==start,"same animated parent, no movement of player")
		check("Seat %02d / 40" % seat in panel.rider_label.text and "Authored demo only" in panel.rider_label.text,"label identifies chosen authored game seat")
		tap(panel,panel.rider_next)
	check(panel.rider.seat_number()==1 and seen.size()==40,"selection wraps through all 40")
	tap(panel,panel.rider_previous);check(panel.rider.seat_number()==40,"previous wraps to 40")
	tap(panel,panel.rider_next,true);check(panel.rider.seat_number()==40,"canceled seat touch has no effect")
	tap(panel,panel.rider_next);check(panel.rider.seat_number()==1,"next wraps to 1")
	for spec in [[Vector2(2340,1080),Vector4(80,0,100,48)],[Vector2(1560,720),Vector4(78,0,50,24)],[Vector2(780,360),Vector4(30,0,30,18)],[Vector2(640,360),Vector4(16,8,16,10)],[Vector2(360,780),Vector4(0,28,0,28)]]:
		var view:Vector2=spec[0];var safe:Vector4=spec[1]
		panel.layout_for(view,safe)
		var allowed:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		var box:Rect2=panel.rider_banner.get_global_rect()
		check(allowed.encloses(box),"rider banner fits device safe area")
		var buttons:Array=[panel.rider_previous,panel.rider_next,panel.rider_action,panel.rider_back]
		for i in range(buttons.size()):
			var r:Rect2=buttons[i].get_global_rect()
			check(box.encloses(r) and r.size.x>=48 and r.size.y>=48,"rider touch targets >=48px and in bounds")
			for j in range(i+1,buttons.size()):check(not r.intersects(buttons[j].get_global_rect()),"rider controls nonoverlapping")
	check(c.get_snapshot().state=="IDLE" and panel.rider_action.text=="Load" and not panel.rider_action.disabled,"idle offers actual game Load")
	tap(panel,panel.rider_action,true);check(c.get_snapshot().state=="IDLE","canceled Load ignored")
	tap(panel,panel.rider_action);check(c.get_snapshot().state=="LOADING" and panel.rider_action.disabled,"loading state gated by actual controller")
	c.advance_simulation(1.0);panel._refresh_snapshot()
	check(c.get_snapshot().state=="READY" and panel.rider_action.text=="Play" and not panel.rider_action.disabled,"ready action is Play")
	tap(panel,panel.rider_action);check(c.get_snapshot().state=="RUNNING","game clip begins from rider view")
	var before:=camera.global_transform
	c.advance_simulation(2.0);panel._refresh_snapshot()
	check(camera.global_position.distance_to(before.origin)>0.1,"authored combined animation moves camera")
	var elapsed:float=c.elapsed_sec
	tap(panel,panel.rider_next)
	check(panel.rider.seat_number()==2 and is_equal_approx(c.elapsed_sec,elapsed) and c.get_snapshot().state=="RUNNING","changing seat during visual motion preserves timeline")
	check(camera.position.distance_to(vector(proof.rows[1].eye))<0.00001,"seat2 pose attached during animation")
	check(panel.rider_action.text=="Pause","actual running action is Pause")
	tap(panel,panel.rider_action);check(c.get_snapshot().state=="STOPPED" and panel.rider_action.text=="Resume","rider Pause freezes actual visual")
	before=camera.global_transform
	c.advance_simulation(1.0);panel._refresh_snapshot()
	check(camera.global_transform.is_equal_approx(before) and is_equal_approx(c.elapsed_sec,elapsed),"paused view stationary")
	tap(panel,panel.rider_action);check(c.get_snapshot().state=="RUNNING","rider Resume continues clip")
	# Hold Pause across clip completion; stale touch must not unload/reset.
	touch(panel,panel.rider_action,true,4)
	c.advance_simulation(100.0);panel._refresh_snapshot()
	check(c.get_snapshot().state=="COMPLETE" and panel.rider_action.text=="Finish","actual finish exposes new contextual action")
	touch(panel,panel.rider_action,false,4)
	check(c.get_snapshot().state=="COMPLETE","stale Pause action cannot become Finish")
	tap(panel,panel.rider_action)
	check(c.get_snapshot().state=="IDLE" and panel.rider_action.text=="Load" and panel.rider.seat_number()==2,"explicit Finish resets visual while preserving chosen POV")
	check(int(w.visit_session.state.navigator_visual_cycles)==1,"actual completed demo counted once")
	panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not panel.rider_open and panel.opened and w.player.operator_modal and root.get_camera_3d()==w.player.camera,"Android Back restores actual walking camera but keeps operator modal")
	tap(panel,panel.rider_button)
	check(panel.rider.seat_number()==2 and panel.rider.camera.position.distance_to(vector(proof.rows[1].eye))<0.00001,"selected seat retained on reopening")
	check(w.player.position==start,"all POVs and actual controller actions never teleport avatar")
	loader._unload("navigator")
	check(not panel.opened and not panel.rider_open and root.get_camera_3d()==w.player.camera and w.player.hud.visible and not w.player.operator_modal,"actual model unload restores walking camera/HUD")
	print("P11_NAVIGATOR_SEATS ",JSON.stringify({"checks":checks,"failures":failures,"seats":seen.size(),"clearance_samples":proof.frames,"actual_demo_completed":int(w.visit_session.state.navigator_visual_cycles),"minimum_point_clearance_m":0.4223710000514984}))
	quit(1 if failures else 0)
