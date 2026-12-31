extends SceneTree
var checks:=0
var fails:=0
func ck(ok:bool,desc:String)->void:
	checks+=1
	if not ok:fails+=1;printerr("FAIL ",desc)
func _initialize()->void:call_deferred("_run")
func motion(axis:JoyAxis,value:float,device:int=0)->void:
	var e:=InputEventJoypadMotion.new();e.device=device;e.axis=axis;e.axis_value=value
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func press(index:JoyButton,down:bool=true)->void:
	var e:=InputEventJoypadButton.new();e.device=0;e.button_index=index;e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
func frames(n:int)->void:
	for i in range(n):await physics_frame
func tap(index:JoyButton)->void:
	press(index);await process_frame;press(index,false);await process_frame
func _run()->void:
	root.size=Vector2i(1280,720)
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	w.visit_session.set_physics_process(false);w.visit_session.awaiting_continue=false
	w.layers["ActualModels"]._test_mode=true
	await frames(30)
	var p:CharacterBody3D=w.player
	ck(p.is_on_floor(),"actual capsule grounded")
	motion(JOY_AXIS_LEFT_Y,-.8)
	await frames(10)
	await tap(JOY_BUTTON_X)
	var m:Node=w.park_map_panel
	ck(m.opened and p.map_open,"actual map opened")
	m.canvas.zoom_at(4.0,m.canvas.size*.5)
	var before:Vector2=m.canvas.centre
	await frames(24)
	ck(m.canvas.centre.distance_to(before)<.001,"held movement stick does not spill into map pan")
	motion(JOY_AXIS_LEFT_Y,0);await frames(2)
	await frames(12)
	var player_at:=p.global_position
	motion(JOY_AXIS_LEFT_X,.8);await frames(45)
	var pan:float=m.canvas.centre.distance_to(before)
	ck(pan>10 and m.canvas.centre.x>before.x,"left stick browses zoomed map east")
	ck(p.global_position.distance_to(player_at)<.05,"map pan does not move player")
	motion(JOY_AXIS_LEFT_X,0);await process_frame;await frames(2)
	ck(p.gamepad.left.is_zero_approx() and p.gamepad.move_axis().is_zero_approx(),"neutral event actually delivered to production pad")
	var still:Vector2=m.canvas.centre
	await frames(20)
	ck(m.canvas.centre.distance_to(still)<.001,"neutral pan remains idle")
	motion(JOY_AXIS_LEFT_X,-.08);await process_frame;await frames(20)
	ck(absf(p.gamepad.left.x+.08)<.00001 and absf(p.gamepad.left.y)<.00001 and p.gamepad.move_axis().is_zero_approx(),"small event delivered and production deadzone produces zero")
	ck(m.canvas.centre.distance_to(still)<.001,"map neutral deadzone no drift")
	motion(JOY_AXIS_LEFT_X,0)
	motion(JOY_AXIS_RIGHT_X,1.0);await frames(130)
	motion(JOY_AXIS_RIGHT_X,0);await frames(2)
	ck(is_instance_valid(p.gamepad.cursor),"right pad pointer remains available")
	var old_cursor:Vector2=p.gamepad.cursor_point
	var old_size:Vector2=m.canvas.size
	var old_norm:=old_cursor/old_size
	m.layout_for(Vector2(390,844),Vector4(16,45,16,32))
	# Synchronous live resize, no stick movement; the baseline left cursor x>new width.
	p.gamepad.tick(p,1.0/60.0)
	var new_cursor:Vector2=p.gamepad.cursor_point
	var new_size:Vector2=m.canvas.size
	ck(Rect2(Vector2.ZERO,new_size).has_point(new_cursor),"neutral pointer remapped and clipped after resize")
	ck((new_cursor/new_size).distance_to(old_norm)<.035,"relative pointer position retained through rotation")
	ck(Rect2(Vector2.ZERO,new_size).encloses(Rect2(p.gamepad.cursor.position,p.gamepad.cursor.size)),"visible marker wholly contained in canvas")
	# A same-frame re-layout should clamp before selection, not only in tick.
	m.layout_for(Vector2(340,640),Vector4(15,45,15,32))
	var a:=InputEventJoypadButton.new();a.device=0;a.button_index=JOY_BUTTON_A;a.pressed=true
	p.gamepad.handle(p,a)
	a.pressed=false;p.gamepad.handle(p,a)
	ck(Rect2(Vector2.ZERO,m.canvas.size).has_point(p.gamepad.cursor_point),"A synchronously checks resized cursor bounds")
	ck(p.global_position.distance_to(player_at)<.05 and m.opened,"map A selects without teleport")
	m.layout_for(Vector2(1280,720),Vector4.ZERO)
	m.canvas.fit();m.canvas.zoom_at(4.0,m.canvas.size*.5)
	# Existing touch map input ownership, not synthetic map geometry.
	var touch:=InputEventScreenTouch.new();touch.index=7;touch.position=m.canvas.get_global_rect().get_center();touch.pressed=true
	m._input(touch)
	ck(m.map_touches.has(7),"actual map touch drag owns input")
	var c0:Vector2=m.canvas.centre
	motion(JOY_AXIS_LEFT_X,.9);await frames(20)
	ck(m.canvas.centre.distance_to(c0)<.001 and not is_instance_valid(p.gamepad.cursor),"touch suppresses map stick motion and pointer")
	var drag:=InputEventScreenDrag.new();drag.index=7;drag.position=touch.position+Vector2(40,0);drag.relative=Vector2(40,0)
	m._input(drag)
	ck(m.canvas.centre.distance_to(c0)>5,"existing touch pan still functions")
	touch.pressed=false;touch.position=drag.position;m._input(touch)
	var touch_end:Vector2=m.canvas.centre
	await frames(20)
	ck(m.canvas.centre.distance_to(touch_end)<.001,"held controller latch remains neutral after touch release")
	motion(JOY_AXIS_LEFT_X,0);await frames(2)
	motion(JOY_AXIS_LEFT_X,.9);await frames(20)
	ck(m.canvas.centre.distance_to(touch_end)>5,"neutral re-arms map pan after touch")
	m._toggle_directory()
	var dir_pos:Vector2=m.canvas.centre
	await frames(20)
	ck(m.directory_open and m.canvas.centre.distance_to(dir_pos)<.001,"left stick not panning hidden map in directory")
	motion(JOY_AXIS_LEFT_X,0)
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ck(is_instance_valid(p.gamepad.selected),"existing D-pad focus works in directory")
	await tap(JOY_BUTTON_B)
	ck(m.opened and not m.directory_open,"B closes directory first")
	motion(JOY_AXIS_LEFT_X,.8)
	await frames(10)
	await tap(JOY_BUTTON_B)
	ck(not m.opened and not p.map_open,"B closes map")
	var exit_at:=p.global_position
	await frames(20)
	ck(p.global_position.distance_to(exit_at)<.06,"held map pan cannot leak into walking")
	motion(JOY_AXIS_LEFT_X,0);await frames(2);motion(JOY_AXIS_LEFT_X,.8);await frames(25)
	ck(p.global_position.distance_to(exit_at)>.2,"neutral re-arms actual walk")
	motion(JOY_AXIS_LEFT_X,0)
	await tap(JOY_BUTTON_START)
	p.gamepad._focus(w.pause_menu.tabs.controls,w.pause_menu);await tap(JOY_BUTTON_A)
	p.gamepad._focus(w.pause_menu.buttons.pad_help,w.pause_menu);await tap(JOY_BUTTON_A)
	ck("left pan / right pointer" in w.pause_menu.body.text,"help documents map controller controls")
	await tap(JOY_BUTTON_B)
	print("P37_MAP_PAD_", "PASS" if fails==0 else "FAIL"," checks=",checks," fails=",fails," pan_m=",pan," resized=",new_cursor," canvas=",new_size)
	quit(0 if fails==0 else 1)
