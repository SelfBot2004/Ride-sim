extends CharacterBody3D
## Feet-origin player controller. Art preview only, no real ride-control logic.

const WALK_SPEED := 3.4
const SPRINT_SPEED := 5.6
const GRAVITY := 19.0
const CAMERA_HEIGHT := 1.58
const DEADZONE := 0.12
const MAX_PITCH := 1.45
const MOUSE_SENSITIVITY := 0.0024
const TOUCH_SENSITIVITY := 3.0

var gamepad:=preload("res://scripts/gamepad_input.gd").new()
var movement_finger: int = -1
var look_finger: int = -1
var move_anchor := Vector2.ZERO
var move_axis := Vector2.ZERO
var look_pitch := 0.0
var sprint_locked := false
var spawn_position := Vector3.ZERO
var spawn_yaw := 0.0
var camera: Camera3D
var terrain: Node
var hud: Control
var message_panel: Panel
var headline: Label
var instruction_label: Label
var position_label: Label
var credits_label: Label
var action_buttons: Array[Button] = []
var external_touch_exclusions: Array[Control] = []
var touch_button_ids: Dictionary = {}
var reset_button: Button
var sprint_button: Button
var help_button: Button
var map_button: Button
var quality_button: Button
var menu_button: Button
var operator_button: Button
var underpass_button: Button
var operator_modal := false
var map_panel: PanelContainer
var map_buttons: Array[Button] = []
var map_open := false
var park_map_modal := false
var stick: TouchStick
var help_expanded := false
var _layout_size := Vector2.ZERO
var _joystick_radius := 60.0
var _frame_clock := 0.0

class TouchStick extends Control:
	var centre := Vector2.ZERO
	var axis := Vector2.ZERO
	var radius := 60.0
	var active := false
	func _draw() -> void:
		var alpha := 0.85 if active else 0.40
		draw_circle(centre, radius, Color(0.04, 0.10, 0.14, 0.30 * alpha))
		draw_arc(centre, radius, 0.0, TAU, 48, Color(0.75, 0.91, 0.94, alpha), 2.0, true)
		draw_circle(centre + axis * radius * 0.65, radius * 0.36, Color(0.54, 0.88, 0.88, alpha))
		draw_arc(centre + axis * radius * 0.65, radius * 0.36, 0.0, TAU, 32, Color(0.94, 0.99, 1.0, alpha), 1.5, true)

func _ready() -> void:
	spawn_position = position
	spawn_yaw = rotation.y
	terrain = get_parent().get_node_or_null("Terrain")
	collision_mask = 3 # terrain and authored fence collision
	floor_snap_length = 0.30
	floor_max_angle = deg_to_rad(48.0)
	floor_stop_on_slope = true
	# A capsule's height includes both rounded ends. Local origin is the sole/feet.
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.72
	var collider := CollisionShape3D.new()
	collider.name = "BodyCapsule"
	collider.shape = shape
	collider.position.y = shape.height * 0.5 + 0.015
	add_child(collider)
	camera = Camera3D.new()
	camera.name = "PlayerCamera"
	camera.position.y = CAMERA_HEIGHT
	camera.fov = 72.0
	camera.near = 0.10
	camera.far = 280.0
	camera.current = true
	add_child(camera)
	Input.joy_connection_changed.connect(_joy_connection_changed)
	_build_hud()
	get_viewport().size_changed.connect(_layout_hud)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_layout_hud()

## Insets in viewport coordinates. Zero/unsupported safe area is treated as full screen.
static func safe_margins_for(viewport_size: Vector2, display_size: Vector2, safe_rect: Rect2) -> Vector4:
	if display_size.x <= 0.0 or display_size.y <= 0.0 or safe_rect.size.x <= 0.0 or safe_rect.size.y <= 0.0:
		return Vector4.ZERO
	var scale := viewport_size / display_size
	return Vector4(
		clampf(safe_rect.position.x * scale.x, 0.0, viewport_size.x * 0.35),
		clampf(safe_rect.position.y * scale.y, 0.0, viewport_size.y * 0.35),
		clampf((display_size.x - safe_rect.end.x) * scale.x, 0.0, viewport_size.x * 0.35),
		clampf((display_size.y - safe_rect.end.y) * scale.y, 0.0, viewport_size.y * 0.35)
	)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "PlayerHUD"
	layer.layer = 20
	add_child(layer)
	hud = Control.new()
	hud.name = "Screen"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(hud)
	message_panel = Panel.new()
	message_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.075, 0.105, 0.88)
	panel_style.border_color = Color(0.28, 0.52, 0.56, 0.7)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 12
	panel_style.content_margin_right = 12
	panel_style.content_margin_top = 8
	panel_style.content_margin_bottom = 8
	message_panel.add_theme_stylebox_override("panel", panel_style)
	headline = Label.new()
	headline.text = "FLAMINGO LAND  •  PREVIEW"
	headline.add_theme_color_override("font_color", Color(0.90, 0.99, 0.99))
	headline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	headline.clip_text = true
	message_panel.add_child(headline)
	instruction_label = Label.new()
	instruction_label.text = "Left finger: move  ·  Right finger: look\nDesktop: WASD · click to look · Esc to free cursor · M for map"
	instruction_label.clip_text = true
	instruction_label.add_theme_color_override("font_color", Color(0.75, 0.86, 0.90))
	instruction_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_panel.add_child(instruction_label)
	position_label = Label.new()
	position_label.text = "Actual model integration • Incomplete park"
	position_label.clip_text = true
	position_label.add_theme_color_override("font_color", Color(0.96, 0.81, 0.49))
	position_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	message_panel.add_child(position_label)
	credits_label = Label.new()
	credits_label.clip_text = true
	credits_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits_label.add_theme_color_override("font_color", Color(0.70, 0.83, 0.86))
	message_panel.add_child(credits_label)
	hud.add_child(message_panel)
	stick = TouchStick.new()
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(stick)
	reset_button = _make_button("RESET", _reset_spawn)
	sprint_button = _make_button("WALK", _toggle_sprint)
	help_button = _make_button("INFO", _toggle_help)
	map_button = _make_button("MAP", _toggle_map)
	action_buttons = [reset_button, sprint_button, help_button, map_button]
	if get_parent().has_method("cycle_graphics_quality"):
		quality_button=_make_button("GFX: "+str(get_parent().call("quality_label")), _cycle_quality)
		action_buttons.append(quality_button)
	if get_parent().has_method("request_visit_journal"):
		action_buttons.append(_make_button("VISIT", _request_visit))
	if get_parent().has_method("request_pause_menu"):
		menu_button = _make_button("MENU", _request_menu)
	operator_button = _make_button("OPERATOR", _request_operator)
	operator_button.visible = _operator_available()
	underpass_button = _make_button("UNDERPASS", _request_underpass)
	underpass_button.hide()

func _make_button(caption: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = caption
	b.clip_text = true # prevent button labels from expanding past safe bounds
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.09, 0.12, 0.90)
	normal.border_color = Color(0.49, 0.76, 0.78, 0.9)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(12)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.13, 0.36, 0.42, 0.95)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", pressed)
	b.add_theme_stylebox_override("pressed", pressed)
	b.pressed.connect(callback)
	hud.add_child(b)
	return b

func _layout_hud() -> void:
	if not is_instance_valid(hud):
		return
	var view := get_viewport().get_visible_rect().size
	if view.x <= 0.0 or view.y <= 0.0:
		return
	var safe := safe_margins_for(view, Vector2(DisplayServer.screen_get_size()), Rect2(DisplayServer.get_display_safe_area()))
	layout_hud_for(view, safe)

## Layout is explicit rather than Container minimum-size driven. At first frame
## auto-wrapping Containers can measure labels at zero width, expanding to the
## full viewport height. Labels are wrapped only after the usable width is known.
func _measured_label(label: Label, raw: String, width: float, font_size: int, offset: Vector2) -> float:
	label.add_theme_font_size_override("font_size", font_size)
	var font := label.get_theme_font("font")
	var wrapped := PackedStringArray()
	for paragraph in raw.split("\n"):
		var line := ""
		for word in paragraph.split(" ", false):
			var candidate := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
				wrapped.append(line)
				line = word
			else:
				line = candidate
		wrapped.append(line)
	label.text = "\n".join(wrapped)
	var spacing := float(label.get_theme_constant("line_spacing"))
	var lines := maxi(1, wrapped.size())
	var height := ceilf(font.get_height(font_size) * lines + spacing * (lines - 1)) + 1.0
	label.position = offset
	label.size = Vector2(width, height)
	return height

func layout_hud_for(view: Vector2, safe: Vector4) -> void:
	_layout_size = view
	var ui_scale := clampf(minf(view.x, view.y) / 720.0, 0.68, 1.4)
	var inset := maxf(8.0, 14.0 * ui_scale)
	var pad := 8.0 * ui_scale
	var x0 := safe.x + inset
	var y0 := safe.y + inset
	var usable := maxf(1.0, view.x - safe.x - safe.z - 2.0 * inset)
	var width := minf(usable, (475.0 if help_expanded else 360.0) * ui_scale)
	var margin := maxf(6.0, 10.0 * ui_scale)
	var text_width := maxf(1.0, width - 2.0 * margin)
	var y := margin
	var gap := maxf(2.0, 3.0 * ui_scale)
	y += _measured_label(headline, "FLAMINGO LAND  •  PREVIEW", text_width, roundi(18.0 * ui_scale), Vector2(margin, y)) + gap
	y += _measured_label(position_label, "Actual model integration • Incomplete park", text_width, roundi(13.0 * ui_scale), Vector2(margin, y)) + gap
	var credit_text := "© OpenStreetMap contributors · EA LiDAR"
	if help_expanded:
		credit_text = "© OpenStreetMap contributors (ODbL 1.0) · Environment Agency LiDAR (OGL v3.0)"
	y += _measured_label(credits_label, credit_text, text_width, roundi(12.0 * ui_scale), Vector2(margin, y))
	instruction_label.visible = help_expanded
	if help_expanded:
		y += gap
		y += _measured_label(instruction_label, "Left finger: move · Right finger: look\nDesktop: WASD · click to look · Esc to free cursor · M for map\nGFX: Fast / Detail / High • VISIT: local checkpoint journal\nMENU: pause / controls • Desktop P\nGamepad: left/right sticks • Start menu", text_width, roundi(14.0 * ui_scale), Vector2(margin, y))
	message_panel.position = Vector2(x0, y0)
	message_panel.size = Vector2(width, y + margin)
	var bh := maxf(48.0, 60.0 * ui_scale)
	var bw := maxf(84.0, 100.0 * ui_scale)
	_joystick_radius = clampf(70.0 * ui_scale, 40.0, 95.0)
	# Keep the joystick separated from buttons even on portrait and narrow displays.
	var cols := 4
	if 4.0 * bw + 3.0 * pad + 2.0 * _joystick_radius + pad > usable:
		cols = 2
	bw = minf(bw, maxf(42.0, (usable - float(cols - 1) * pad - 2.0 * _joystick_radius - pad) / float(cols)))
	var bx := view.x - safe.z - inset - bw
	var by := view.y - safe.w - inset - bh
	for n in range(action_buttons.size()):
		var button := action_buttons[n]
		button.position = Vector2(bx - float(n % cols) * (bw + pad), by - floorf(float(n) / cols) * (bh + pad))
		button.size = Vector2(bw, bh)
		button.add_theme_font_size_override("font_size", maxi(12, roundi(17.0 * ui_scale)))
	var opw := minf(usable, maxf(95.0, 126.0 * ui_scale))
	var opx := view.x - safe.z - inset - opw
	var opy := y0
	if opx < message_panel.position.x + message_panel.size.x + pad:
		opy = message_panel.position.y + message_panel.size.y + pad
	operator_button.position = Vector2(opx, opy)
	operator_button.size = Vector2(opw, bh)
	operator_button.add_theme_font_size_override("font_size", maxi(12, roundi(15.0 * ui_scale)))
	underpass_button.position=operator_button.position
	underpass_button.size=operator_button.size
	underpass_button.add_theme_font_size_override("font_size",maxi(12,roundi(14.0*ui_scale)))
	stick.radius = _joystick_radius
	if movement_finger < 0:
		stick.centre = Vector2(safe.x + inset + _joystick_radius, view.y - safe.w - inset - _joystick_radius)
	stick.queue_redraw()
	if is_instance_valid(menu_button):
		var mh:=maxf(48.0,50.0*ui_scale)
		menu_button.position=Vector2(x0,view.y-safe.w-inset-2.0*_joystick_radius-pad-mh)
		menu_button.size=Vector2(maxf(78.0,100.0*ui_scale),mh)
		menu_button.add_theme_font_size_override("font_size",maxi(12,roundi(16*ui_scale)))
	if map_open and is_instance_valid(map_panel):
		_layout_map(safe, ui_scale)

## Root checkpoint/map controls can register their own GUI rectangles. Player
## does not steal touches or desktop clicks over these controls.
func register_touch_exclusion(control: Control) -> void:
	if is_instance_valid(control) and not external_touch_exclusions.has(control):
		external_touch_exclusions.append(control)

func _external_ui_at(p: Vector2) -> bool:
	for control in external_touch_exclusions:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(p):
			return true
	return false

func _button_at(p: Vector2) -> Button:
	if operator_modal:
		return null
	if not map_open and is_instance_valid(menu_button) and menu_button.visible and menu_button.get_global_rect().has_point(p):
		return menu_button
	if not map_open and is_instance_valid(operator_button) and operator_button.visible and not operator_button.disabled and operator_button.get_global_rect().has_point(p):
		return operator_button
	if not map_open and is_instance_valid(underpass_button) and underpass_button.visible and underpass_button.get_global_rect().has_point(p):
		return underpass_button
	for button in (map_buttons if map_open else action_buttons):
		if is_instance_valid(button) and not button.disabled and button.get_global_rect().has_point(p):
			return button
	return null

func _joy_connection_changed(id:int,connected:bool)->void:
	if not connected:gamepad.drop_device(id)

func _input(event: InputEvent) -> void:
	if gamepad.handle(self,event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if event.pressed:gamepad.clear_focus()
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _external_ui_at(touch.position):
				return
			var button := _button_at(touch.position)
			if button != null:
				touch_button_ids[touch.index] = button
				get_viewport().set_input_as_handled()
			elif map_open or operator_modal:
				get_viewport().set_input_as_handled()
			elif begin_touch(touch.index, touch.position):
				get_viewport().set_input_as_handled()
		else:
			if touch_button_ids.has(touch.index):
				var button: Button = touch_button_ids[touch.index]
				touch_button_ids.erase(touch.index)
				if not touch.canceled and button.get_global_rect().has_point(touch.position):
					button.pressed.emit()
				get_viewport().set_input_as_handled()
			elif end_touch(touch.index):
				get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if touch_button_ids.has(drag.index) or update_touch(drag.index, drag.position, drag.relative):
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		# Mobile touch is handled independently above; suppress the mirrored mouse event.
		if _external_ui_at(mouse.position):
			return
		if mouse.device == InputEvent.DEVICE_ID_EMULATION:
			get_viewport().set_input_as_handled()
		elif mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT and _button_at(mouse.position) == null and not map_open and not operator_modal:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if not operator_modal and motion.device != InputEvent.DEVICE_ID_EMULATION and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			apply_look(motion.relative, MOUSE_SENSITIVITY)
	elif event is InputEventKey:
		if operator_modal or park_map_modal: return # active panel owns Back/Escape and action keys
		var key := event as InputEventKey
		if key.pressed and not key.echo:
			match key.keycode:
				KEY_ESCAPE:
					if map_open:
						_close_map()
					elif Input.get_mouse_mode()==Input.MOUSE_MODE_CAPTURED:
						Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
					else:
						_request_menu()
				KEY_P: _request_menu()
				KEY_R: _reset_spawn()
				KEY_V: _request_visit()
				KEY_H: _toggle_help()
				KEY_M: _toggle_map()

## Touches on each half are independently latched by finger ID; crossing the midline
## never changes roles. Additional fingers cannot steal either control.
func begin_touch(finger_id: int, p: Vector2) -> bool:
	if map_open or operator_modal or finger_id == movement_finger or finger_id == look_finger:
		return false
	if p.x < _layout_size.x * 0.48:
		if movement_finger != -1:
			return false
		movement_finger = finger_id
		move_anchor = p
		move_axis = Vector2.ZERO
		stick.centre = p
		stick.active = true
		stick.axis = Vector2.ZERO
		stick.queue_redraw()
	else:
		if look_finger != -1:
			return false
		look_finger = finger_id
	return true

func update_touch(finger_id: int, p: Vector2, relative: Vector2) -> bool:
	if finger_id == movement_finger:
		var q := (p - move_anchor) / _joystick_radius
		q = q.limit_length()
		var strength := maxf(0.0, (q.length() - DEADZONE) / (1.0 - DEADZONE))
		move_axis = q.normalized() * strength
		stick.axis = move_axis
		stick.queue_redraw()
		return true
	if finger_id == look_finger:
		apply_look(relative, TOUCH_SENSITIVITY / maxf(_layout_size.x, 1.0))
		return true
	return false

func end_touch(finger_id: int) -> bool:
	if finger_id == movement_finger:
		movement_finger = -1
		move_axis = Vector2.ZERO
		stick.axis = Vector2.ZERO
		stick.active = false
		_layout_hud()
		return true
	if finger_id == look_finger:
		look_finger = -1
		return true
	return false

func apply_look(change: Vector2, sensitivity: float) -> void:
	rotation.y -= change.x * sensitivity
	look_pitch = clampf(look_pitch - change.y * sensitivity, -MAX_PITCH, MAX_PITCH)
	camera.rotation.x = look_pitch

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and map_open and not operator_modal and not park_map_modal:
		_close_map()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and not map_open and not operator_modal:
		_request_menu(true)
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(stick):
		gamepad.reset_sticks()
		gamepad.clear_focus()
		if movement_finger != -1:
			end_touch(movement_finger)
		if look_finger != -1:
			end_touch(look_finger)
		touch_button_ids.clear()

func _cycle_quality() -> void:
	if is_instance_valid(quality_button) and get_parent().has_method("cycle_graphics_quality"):
		quality_button.text="GFX: "+str(get_parent().call("cycle_graphics_quality"))

func _toggle_sprint() -> void:
	sprint_locked = not sprint_locked
	sprint_button.text = "RUN" if sprint_locked else "WALK"

func _toggle_help() -> void:
	help_expanded = not help_expanded
	help_button.text = "CLOSE" if help_expanded else "INFO"
	_layout_hud()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

func _request_underpass()->void:
	var park:=get_parent()
	# The ordinary underpass remains primary at its established entry; the
	# optional link uses the same existing touch/gamepad context control.
	if park.has_method("request_underpass_walk_guide") and bool(park.call("request_underpass_walk_guide")):
		underpass_button.hide()
	elif park.has_method("request_underpass_link_context") and bool(park.call("request_underpass_link_context")):
		underpass_button.hide()

func _operator_available() -> bool:
	var world := get_parent()
	if not is_instance_valid(world) or not world.has_method("request_operator"):
		return false
	if world.has_method("operator_available"):
		return bool(world.call("operator_available"))
	return true

func _request_menu(from_back:bool=false) -> void:
	if operator_modal or map_open:return
	if not get_parent().has_method("request_pause_menu"):return
	_clear_operator_input()
	get_parent().call("request_pause_menu",from_back,false)

func _request_visit() -> void:
	if operator_modal or map_open:return
	if not get_parent().has_method("request_visit_journal"):return
	_clear_operator_input()
	get_parent().call("request_visit_journal")

func _request_operator() -> void:
	if not _operator_available() or operator_modal or map_open:
		return
	_clear_operator_input()
	get_parent().call("request_operator")

func _clear_operator_input() -> void:
	gamepad.reset_sticks()
	gamepad.clear_focus()
	if movement_finger != -1:
		end_touch(movement_finger)
	if look_finger != -1:
		end_touch(look_finger)
	touch_button_ids.clear()
	velocity.x = 0.0
	velocity.z = 0.0
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

## World calls this while its own operator UI is displayed. External controls
## registered above still receive input; free movement/look are suspended.
func set_operator_modal(open: bool) -> void:
	operator_modal = open
	gamepad.reset_sticks()
	gamepad.clear_focus()
	if open:
		if map_open:
			_close_map()
		_clear_operator_input()
	operator_button.visible = _operator_available() and not open
	underpass_button.hide()

func set_park_map_modal(open: bool) -> void:
	park_map_modal=open
	gamepad.reset_sticks()
	gamepad.clear_focus()
	map_open=open
	if open:
		_clear_operator_input()
		operator_button.visible=false
		underpass_button.hide()

func _toggle_map() -> void:
	if operator_modal:
		return
	if map_open:
		_close_map()
		return
	var world:=get_parent()
	if world.has_method("request_park_map") and bool(world.call("request_park_map")):
		return
	map_open = true
	gamepad.reset_sticks()
	gamepad.clear_focus()
	velocity.x = 0.0
	velocity.z = 0.0
	if movement_finger != -1:
		end_touch(movement_finger)
	if look_finger != -1:
		end_touch(look_finger)
	touch_button_ids.clear()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	map_panel = PanelContainer.new()
	map_panel.name = "DestinationPicker"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.08, 0.11, 0.97)
	style.border_color = Color(0.49, 0.76, 0.78, 0.9)
	style.set_corner_radius_all(14)
	style.set_border_width_all(2)
	style.set_content_margin_all(12)
	map_panel.add_theme_stylebox_override("panel", style)
	hud.add_child(map_panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	map_panel.add_child(column)
	var title := Label.new()
	title.text = "EXPLORE THE PREVIEW"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	column.add_child(title)
	var notice := Label.new()
	notice.text = "Approximate destinations, not verified public access routes."
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_color_override("font_color", Color(0.96, 0.81, 0.49))
	column.add_child(notice)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	column.add_child(grid)
	if get_parent().has_method("preview_destinations"):
		var destinations: Variant = get_parent().call("preview_destinations")
		if destinations is Array:
			for entry in destinations:
				if not entry is Dictionary or not entry.get("name") is String or not entry.get("position") is Vector3:
					continue
				var destination: Vector3 = entry["position"]
				var button := _make_button(entry["name"], teleport_destination.bind(destination))
				button.reparent(grid)
				button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				button.disabled = not is_finite(_ground_at(destination))
				map_buttons.append(button)
	if map_buttons.is_empty():
		var empty := Label.new()
		empty.text = "No preview checkpoints available."
		grid.add_child(empty)
	var back := _make_button("BACK", _close_map)
	back.reparent(column)
	map_buttons.append(back)
	_layout_hud()
	map_panel.queue_sort()

func _layout_map(safe: Vector4, ui_scale: float) -> void:
	var view := get_viewport().get_visible_rect().size
	var width := maxf(220.0, minf(view.x - safe.x - safe.z - 20.0, 560.0 * ui_scale))
	for button in map_buttons:
		button.custom_minimum_size = Vector2(0.0, maxf(48.0, 55.0 * ui_scale))
		button.add_theme_font_size_override("font_size", maxi(13, roundi(17.0 * ui_scale)))
	map_panel.size = Vector2(width, 0.0)
	map_panel.position = Vector2(safe.x + (view.x - safe.x - safe.z - width) * 0.5, safe.y + 12.0)
	# Container children may settle one frame later; center after minimum size recalculation.
	call_deferred("_centre_map", safe)

func _centre_map(safe: Vector4) -> void:
	if not map_open or not is_instance_valid(map_panel):
		return
	var view := get_viewport().get_visible_rect().size
	map_panel.position = Vector2(
		safe.x + maxf(4.0, (view.x - safe.x - safe.z - map_panel.size.x) * 0.5),
		safe.y + maxf(4.0, (view.y - safe.y - safe.w - map_panel.size.y) * 0.5)
	)

func _close_map() -> void:
	gamepad.reset_sticks()
	gamepad.clear_focus()
	if park_map_modal:
		park_map_modal=false
		map_open=false
		var world:=get_parent()
		if world.has_method("close_park_map"):world.call("close_park_map")
		return
	map_open = false
	map_buttons.clear()
	touch_button_ids.clear()
	if is_instance_valid(map_panel):
		map_panel.queue_free()
		map_panel = null

func teleport_destination(target: Vector3) -> bool:
	gamepad.reset_sticks()
	gamepad.clear_focus()
	var ground := _ground_at(target)
	if not is_finite(ground):
		return false
	_close_map()
	if movement_finger != -1:
		end_touch(movement_finger)
	if look_finger != -1:
		end_touch(look_finger)
	if get_parent().has_method("close_underpass_walk_guide"):get_parent().call("close_underpass_walk_guide")
	if get_parent().has_method("close_hub_walk_guide"):get_parent().call("close_hub_walk_guide")
	if get_parent().has_method("close_entrance_walk_guide"):get_parent().call("close_entrance_walk_guide")
	position = Vector3(target.x, ground + 0.15, target.z)
	velocity = Vector3.ZERO
	look_pitch = 0.0
	camera.rotation.x = 0.0
	reset_physics_interpolation()
	return true

func _reset_spawn() -> void:
	gamepad.reset_sticks()
	gamepad.clear_focus()
	if get_parent().has_method("close_underpass_walk_guide"):get_parent().call("close_underpass_walk_guide")
	if get_parent().has_method("close_hub_walk_guide"):get_parent().call("close_hub_walk_guide")
	if get_parent().has_method("close_entrance_walk_guide"):get_parent().call("close_entrance_walk_guide")
	if get_parent().has_method("close_navigator_guide"):get_parent().call("close_navigator_guide")
	if map_open:
		_close_map()
	position = spawn_position
	rotation.y = spawn_yaw
	look_pitch = 0.0
	camera.rotation.x = 0.0
	velocity = Vector3.ZERO
	if movement_finger != -1:
		end_touch(movement_finger)
	if look_finger != -1:
		end_touch(look_finger)
	touch_button_ids.clear()
	reset_physics_interpolation()

func _ground_at(p: Vector3) -> float:
	if is_instance_valid(terrain) and terrain.has_method("height_at"):
		return float(terrain.call("height_at", p.x, p.z))
	return NAN

func _physics_process(delta: float) -> void:
	gamepad.tick(self,delta)
	if not map_open and not operator_modal and look_finger<0:
		apply_look(gamepad.look_axis(),gamepad.LOOK_RATE*delta)
	_frame_clock += delta
	if _frame_clock >= 0.25:
		_frame_clock = 0.0
		operator_button.visible = _operator_available() and not operator_modal and not map_open
		if is_instance_valid(underpass_button):
			var park:=get_parent()
			var underpass:=park.has_method("underpass_walk_available") and bool(park.call("underpass_walk_available"))
			var link:=str(park.call("underpass_link_context")) if park.has_method("underpass_link_context") and not underpass else ""
			underpass_button.text="UNDERPASS" if underpass else link
			underpass_button.visible=not operator_button.visible and (underpass or not link.is_empty())
		if is_instance_valid(menu_button):menu_button.visible=not operator_modal and not map_open
	var keyboard := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	)
	var input_axis := Vector2.ZERO if map_open or operator_modal else (keyboard + (move_axis if movement_finger>=0 else gamepad.move_axis())).limit_length()
	var direction := transform.basis * Vector3(input_axis.x, 0.0, input_axis.y)
	var speed := SPRINT_SPEED if sprint_locked or Input.is_physical_key_pressed(KEY_SHIFT) else WALK_SPEED
	var target := direction * speed
	var accel := 14.0 if input_axis.length_squared() > 0.0 else 20.0
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)
	if is_instance_valid(terrain):
		var ground := _ground_at(position)
		if not is_finite(ground) or position.y < ground - 5.0:
			_reset_spawn()
			return
		var ahead := position + Vector3(velocity.x * delta, 0.0, velocity.z * delta)
		if not is_finite(_ground_at(ahead)):
			velocity.x = 0.0
			velocity.z = 0.0
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif velocity.y < 0.0:
		velocity.y = -0.2
	move_and_slide()
