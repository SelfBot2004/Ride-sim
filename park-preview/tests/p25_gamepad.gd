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
func press(index:JoyButton,down:bool=true,device:int=0)->void:
	var e:=InputEventJoypadButton.new();e.device=device;e.button_index=index;e.pressed=down
	Input.parse_input_event(e)
func frames(n:int)->void:
	for i in range(n):await physics_frame
func tap(index:JoyButton)->void:
	press(index);await process_frame;press(index,false);await process_frame
func _run()->void:
	root.size=Vector2i(1280,720)
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	await frames(25)
	var p:CharacterBody3D=w.player
	w.visit_session.set_physics_process(false)
	w.visit_session.awaiting_continue=false
	w.layers["ActualModels"]._test_mode=true
	ck(w.boot_complete and p.is_on_floor(),"actual world/player capsule boot grounded")
	var pos:=p.position
	motion(JOY_AXIS_LEFT_Y,-0.1);await frames(20)
	ck(p.position.distance_to(pos)<0.03,"radial drift deadzone")
	motion(JOY_AXIS_LEFT_Y,-0.7);await frames(30)
	ck(p.position.distance_to(pos)>0.5 and p.is_on_floor(),"actual analog walk grounded")
	motion(JOY_AXIS_LEFT_Y,0);await frames(20)
	var yaw:=p.rotation.y
	motion(JOY_AXIS_RIGHT_X,0.8);await frames(25)
	ck(absf(p.rotation.y-yaw)>0.3,"continuous right-stick yaw")
	motion(JOY_AXIS_RIGHT_X,0)
	motion(JOY_AXIS_RIGHT_Y,-1);await frames(70)
	ck(p.look_pitch>1.42 and p.look_pitch<=p.MAX_PITCH,"pitch clamp")
	motion(JOY_AXIS_RIGHT_Y,0)
	motion(JOY_AXIS_LEFT_Y,-1,1);await frames(5)
	ck(p.gamepad.device==0 and p.gamepad.left.length()==0,"second controller rejected")
	await tap(JOY_BUTTON_LEFT_STICK)
	ck(p.sprint_locked,"L3 run toggles")
	await tap(JOY_BUTTON_LEFT_STICK)
	ck(not p.sprint_locked,"L3 walk toggles")
	motion(JOY_AXIS_LEFT_Y,-0.7)
	await tap(JOY_BUTTON_START)
	ck(w.pause_menu.opened and p.operator_modal,"Start opens existing modal")
	var holdpos:=p.position
	await frames(20)
	ck(p.position.distance_to(holdpos)<0.06,"held stick cannot move during modal")
	await tap(JOY_BUTTON_DPAD_RIGHT)
	ck(is_instance_valid(p.gamepad.selected) and p.gamepad.selected.is_visible_in_tree(),"D-pad focuses visible existing button")
	var selected:Button=p.gamepad.selected
	await tap(JOY_BUTTON_DPAD_DOWN)
	ck(p.gamepad.selected!=selected,"spatial nav moves focus")
	# A through real focused menu item; D-pad moves horizontally on toolbar.
	p.gamepad._focus(w.pause_menu.tabs.controls,w.pause_menu)
	await tap(JOY_BUTTON_A)
	ck(w.pause_menu.selected_tab=="controls","A activates actual selected Controls button")
	p.gamepad._focus(w.pause_menu.buttons.pad_help,w.pause_menu)
	await tap(JOY_BUTTON_A)
	ck(w.pause_menu.gamepad_help and "D-pad" in w.pause_menu.body.text,"controller help toggled with gamepad")
	for sample in [[Vector2(1280,720),Vector4(22,16,26,20)],[Vector2(1560,720),Vector4(78,0,50,24)],[Vector2(390,844),Vector4(10,48,10,34)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		var view:Vector2=sample[0];var safe:Vector4=sample[1]
		w.pause_menu.layout_for(view,safe)
		var allowed:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		var b:Button=w.pause_menu.buttons.pad_help
		print("PAD_LAYOUT ",view," ",allowed," ",b.get_global_rect()," card ",w.pause_menu.card.get_global_rect())
		ck(allowed.encloses(b.get_global_rect()) and b.size.y>=47.99,"controller help safe "+str(view))
	w.pause_menu.layout_for(Vector2(1280,720),Vector4.ZERO)
	await tap(JOY_BUTTON_B)
	ck(not p.operator_modal and not w.pause_menu.opened,"B closes existing pause modal")
	holdpos=p.position
	await frames(25)
	ck(p.position.distance_to(holdpos)<0.06,"held stick remains suspended after modal")
	motion(JOY_AXIS_LEFT_Y,0);await frames(2);motion(JOY_AXIS_LEFT_Y,-0.7);await frames(25)
	ck(p.position.distance_to(holdpos)>0.3,"neutral re-arms movement")
	motion(JOY_AXIS_LEFT_Y,0)
	await tap(JOY_BUTTON_X)
	ck(w.park_map_panel.opened and p.map_open,"X opens existing map")
	motion(JOY_AXIS_RIGHT_X,0.8);await frames(30)
	ck(is_instance_valid(p.gamepad.cursor) and p.gamepad.cursor_scope==w.park_map_panel,"map pointer visible")
	ck(w.park_map_panel.canvas.get_global_rect().has_point(p.gamepad.cursor.get_global_rect().get_center()),"pointer clipped to map")
	motion(JOY_AXIS_RIGHT_X,0)
	var before:=p.position
	await tap(JOY_BUTTON_A)
	ck(p.position.distance_to(before)<0.05,"map cursor selection does not teleport")
	await tap(JOY_BUTTON_B)
	ck(not p.map_open and not w.park_map_panel.opened,"map B closes")
	await tap(JOY_BUTTON_Y)
	ck(w.visit_panel.opened and p.operator_modal,"Y opens Visit")
	await tap(JOY_BUTTON_B)
	ck(not w.visit_panel.opened and not p.operator_modal,"B closes Visit")
	press(JOY_BUTTON_A);await process_frame;press(JOY_BUTTON_A,false);await process_frame
	ck(not p.operator_modal,"context A does not open remote operator")
	motion(JOY_AXIS_LEFT_Y,-0.8);await frames(5)
	p._joy_connection_changed(0,false)
	await frames(20)
	ck(p.gamepad.device==-1 and p.gamepad.move_axis().length()==0,"disconnect releases stuck stick")
	var tp:=p.position
	await frames(20)
	ck(tp.distance_to(p.position)<0.03,"disconnected player stationary")
	# Reconnect / touch takeover: actual touch player retains independent finger path.
	motion(JOY_AXIS_LEFT_Y,-0.8,1);await frames(2)
	p.begin_touch(7,Vector2(100,300));await frames(20)
	tp=p.position;await frames(25)
	ck(tp.distance_to(p.position)<0.03,"touch movement ownership overrides pad")
	p.end_touch(7);motion(JOY_AXIS_LEFT_Y,0,1)
	for view in [Vector2(1280,720),Vector2(1560,720),Vector2(390,844)]:
		p.layout_hud_for(view,Vector4(16,12,20,28))
		ck(p.menu_button.size.y>=48 and p.map_button.size.y>=48,"touch controls retain minimum heights "+str(view))
	print("P25_GAMEPAD_", "PASS" if fails==0 else "FAIL"," checks=",checks," fails=",fails)
	quit(0 if fails==0 else 1)
