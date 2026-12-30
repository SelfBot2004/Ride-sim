extends RefCounted
## Standard Godot joypad mapping, game-only. Events exclusively own one pad.
## Modal transitions require each stick to return neutral; no held input leakage.
const DZ:=0.18
const LOOK_RATE:=2.4
const MAP_PAN_RATE:=460.0
const MAP_POINTER_RATE:=460.0
var device:=-1
var left:=Vector2.ZERO
var right:=Vector2.ZERO
var left_armed:=true
var right_armed:=true
var held:Dictionary={}
var selected:Button
var selected_scope:Node
var cursor:Control
var cursor_point:=Vector2.ZERO
var cursor_canvas_size:=Vector2.ZERO
var cursor_scope:Node

func reset_sticks()->void:
	left_armed=left.length()<=DZ
	right_armed=right.length()<=DZ

func clear_focus()->void:
	if is_instance_valid(selected):
		selected.release_focus()
		selected.focus_mode=Control.FOCUS_NONE
		selected.remove_theme_stylebox_override("focus")
	selected=null
	selected_scope=null
	if is_instance_valid(cursor):cursor.queue_free()
	cursor=null
	cursor_scope=null
	cursor_canvas_size=Vector2.ZERO

func drop_device(id:int)->void:
	if id!=device:return
	device=-1
	left=Vector2.ZERO
	right=Vector2.ZERO
	held.clear()
	left_armed=true
	right_armed=true
	clear_focus()

func axis(v:Vector2)->Vector2:
	var q:=v.limit_length()
	return q.normalized()*maxf(0.0,(q.length()-DZ)/(1.0-DZ))

func move_axis()->Vector2:
	return axis(left) if left_armed else Vector2.ZERO

func look_axis()->Vector2:
	return axis(right) if right_armed else Vector2.ZERO

func _modal(p:Node)->Node:
	if p.map_open and not p.park_map_modal:return p.map_panel
	var w:=p.get_parent()
	for child in w.get_children():
		if child is CanvasLayer and child.get("opened")==true:
			# Guides have opened too, but are explicitly non-modal.
			if child==w.get("park_map_panel") or child==w.get("pause_menu") or child==w.get("visit_panel") or child==w.get("hub_inspection_panel") or child==w.get("navigator_panel"):return child
	return null

func _buttons(node:Node, out:Array[Button])->void:
	if node is Button and node.is_visible_in_tree() and not node.disabled:
		out.append(node)
	for child in node.get_children():_buttons(child,out)

func _focus(b:Button,scope:Node)->void:
	clear_focus()
	selected=b
	selected_scope=scope
	b.focus_mode=Control.FOCUS_ALL
	var rim:=StyleBoxFlat.new()
	rim.bg_color=Color(0,0,0,0)
	rim.border_color=Color(1.0,0.83,0.34)
	rim.set_border_width_all(3)
	rim.set_corner_radius_all(8)
	b.add_theme_stylebox_override("focus",rim)
	b.grab_focus()

func _nav(scope:Node,dir:Vector2)->void:
	var buttons:Array[Button]=[]
	_buttons(scope,buttons)
	if buttons.is_empty():clear_focus();return
	if not is_instance_valid(selected) or selected_scope!=scope or not buttons.has(selected):
		# Initial selection never activates an action; choose visual top-left.
		buttons.sort_custom(func(a:Button,b:Button)->bool:
			var x:=a.get_global_rect().get_center()
			var y:=b.get_global_rect().get_center()
			return x.y<y.y if absf(x.y-y.y)>12.0 else x.x<y.x)
		_focus(buttons[0],scope)
		return
	var start:=selected.get_global_rect().get_center()
	var best:Button
	var score:=INF
	for b in buttons:
		if b==selected:continue
		var offset:=b.get_global_rect().get_center()-start
		var advance:=offset.dot(dir)
		if advance<1.0:continue
		var candidate:=advance+absf(offset.cross(dir))*2.5
		if candidate<score:score=candidate;best=b
	if is_instance_valid(best):_focus(best,scope)

func _back(p:Node,scope:Node)->void:
	var w:=p.get_parent()
	if scope==p.map_panel:p._close_map()
	elif scope==w.get("park_map_panel"):scope._back_action()
	elif scope==w.get("pause_menu"):
		if not scope.close_button.disabled:scope.close_menu()
	elif scope==w.get("navigator_panel"):
		if scope.rider_open:scope._leave_rider()
		else:scope.close_panel()
	elif is_instance_valid(scope) and scope.has_method("close_panel"):scope.close_panel()

func _show_cursor(scope:Node)->void:
	if is_instance_valid(cursor) and cursor_scope==scope:return
	clear_focus()
	cursor_scope=scope
	cursor_canvas_size=scope.canvas.size
	cursor_point=cursor_canvas_size*0.5
	var marker:=Panel.new()
	marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
	marker.size=Vector2(18,18)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.04,0.08,0.12,0.45)
	style.border_color=Color(1.0,0.83,0.34)
	style.set_border_width_all(3)
	style.set_corner_radius_all(9)
	marker.add_theme_stylebox_override("panel",style)
	scope.canvas.add_child(marker)
	cursor=marker

# Keep the pointer in the same normalized map position through orientation
# and safe-area changes, even with the stick at neutral. Never click stale
# coordinates outside a resized canvas.
func _sync_cursor(scope:Node)->void:
	if not is_instance_valid(cursor) or cursor_scope!=scope:return
	var size:Vector2=scope.canvas.size
	if size.x<=0.0 or size.y<=0.0:return
	if size!=cursor_canvas_size:
		if cursor_canvas_size.x>0.0 and cursor_canvas_size.y>0.0:
			cursor_point=cursor_point/cursor_canvas_size*size
		cursor_canvas_size=size
	var inset:=Vector2(minf(9.0,size.x*0.5),minf(9.0,size.y*0.5))
	cursor_point=cursor_point.clamp(inset,size-inset)
	cursor.position=cursor_point-cursor.size*0.5

func _map_touch_active(scope:Node)->bool:
	return not scope.map_touches.is_empty() or not scope.touch_buttons.is_empty() or scope.mouse_down

func tick(p:Node,dt:float)->void:
	var scope:=_modal(p) if p.map_open or p.operator_modal else null
	if is_instance_valid(selected) and selected_scope!=scope:clear_focus()
	if is_instance_valid(cursor) and cursor_scope!=scope:clear_focus()
	if scope==null or scope!=p.get_parent().get("park_map_panel"):return
	if _map_touch_active(scope):
		# A touch drag owns the map. Held sticks cannot restart motion as
		# soon as the finger leaves; neutral is required again.
		reset_sticks()
		clear_focus()
		return
	# Left stick moves the camera centre in the direction of the stick using
	# the map's existing zoom-aware, bounds-clamped pan operation.
	var pan_axis:=move_axis()
	if not scope.directory_open and scope.canvas.zoom>1.0 and pan_axis.length_squared()>0.0:
		scope.canvas.pan(-pan_axis*MAP_PAN_RATE*dt)
	var pointer_axis:=look_axis()
	if pointer_axis.length_squared()>0.0:
		_show_cursor(scope)
		_sync_cursor(scope)
		cursor_point+=pointer_axis*MAP_POINTER_RATE*dt
	if is_instance_valid(cursor) and cursor_scope==scope:_sync_cursor(scope)

func handle(p:Node,event:InputEvent)->bool:
	var joy:=event as InputEventJoypadMotion
	var button:=event as InputEventJoypadButton
	if joy==null and button==null:return false
	# Neutral events cannot steal a device; disconnect resets ownership.
	if device<0:
		if joy!=null and absf(joy.axis_value)<=DZ:return true
		if button!=null and not button.pressed:return true
		device=event.device
	if event.device!=device:return true
	if joy!=null:
		match joy.axis:
			JOY_AXIS_LEFT_X:left.x=joy.axis_value
			JOY_AXIS_LEFT_Y:left.y=joy.axis_value
			JOY_AXIS_RIGHT_X:right.x=joy.axis_value
			JOY_AXIS_RIGHT_Y:right.y=joy.axis_value
		if left.length()<=DZ:left_armed=true
		if right.length()<=DZ:right_armed=true
		return true
	var id:=button.button_index
	if not button.pressed:
		held.erase(id)
		return true
	if held.has(id):return true
	held[id]=true
	if p.map_open or p.operator_modal:
		var scope:=_modal(p)
		if not is_instance_valid(scope):return true
		if scope==p.get_parent().get("park_map_panel") and _map_touch_active(scope) and id!=JOY_BUTTON_B:return true
		match id:
			JOY_BUTTON_B:_back(p,scope)
			JOY_BUTTON_DPAD_UP:_nav(scope,Vector2.UP)
			JOY_BUTTON_DPAD_DOWN:_nav(scope,Vector2.DOWN)
			JOY_BUTTON_DPAD_LEFT:_nav(scope,Vector2.LEFT)
			JOY_BUTTON_DPAD_RIGHT:_nav(scope,Vector2.RIGHT)
			JOY_BUTTON_A:
				if is_instance_valid(cursor) and cursor_scope==scope:
					_sync_cursor(scope)
					if Rect2(Vector2.ZERO,scope.canvas.size).has_point(cursor_point):scope._select_at(cursor_point)
				elif is_instance_valid(selected) and selected_scope==scope and selected.is_visible_in_tree() and not selected.disabled:
					selected.pressed.emit()
				else:_nav(scope,Vector2.ZERO)
		return true
	match id:
		JOY_BUTTON_START:p._request_menu()
		JOY_BUTTON_X:p._toggle_map()
		JOY_BUTTON_Y:p._request_visit()
		JOY_BUTTON_LEFT_STICK:p._toggle_sprint()
		JOY_BUTTON_A:
			if p._operator_available():p._request_operator()
			elif is_instance_valid(p.underpass_button) and p.underpass_button.visible:p._request_underpass()
		JOY_BUTTON_B:
			var w:=p.get_parent()
			for name in ["underpass_walk_guide","hub_walk_guide","entrance_walk_guide","navigator_guide"]:
				var guide:Variant=w.get(name)
				if is_instance_valid(guide) and guide.opened:
					guide.close_guide()
					return true
			p._request_menu()
	return true
