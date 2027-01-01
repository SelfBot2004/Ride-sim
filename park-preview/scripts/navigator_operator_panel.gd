extends CanvasLayer
## Game-only operator UI for an injected, authored Navigator visual controller.
## No simulated safety indicators or actual ride operations are implied.

signal closed

const RIDER = preload("navigator_rider_camera.gd")
const PRACTICE = preload("res://scripts/navigator_practice.gd")

const ACTIONS := [
	{"id":"load", "label":"Load (game)", "flag":"can_load", "method":"request_load"},
	{"id":"start", "label":"Play / resume", "flag":"can_start_or_resume", "method":"request_start"},
	{"id":"stop", "label":"Pause visual", "flag":"can_stop", "method":"request_stop"},
	{"id":"reset", "label":"Reset visual", "flag":"can_reset", "method":"request_reset"},
	{"id":"unload", "label":"Finish / unload", "flag":"can_unload", "method":"request_unload"}
]
const STATUS_NAMES := {
	"UNBOUND":"Asset not bound",
	"IDLE":"Idle",
	"LOADING":"Game loading",
	"READY":"Ready to play",
	"RUNNING":"Visual animation playing",
	"STOPPED":"Visual animation paused",
	"COMPLETE":"Visual animation finished",
	"ERROR":"Unavailable"
}
var controller: Node
var player: Node
var opened := false
var surface: Control
var card: Panel
var title_label: Label
var disclaimer_label: Label
var state_label: Label
var progress_label: Label
var error_label: Label
var practice_label: Label
var practice_button: Button
var practice := PRACTICE.new()
var rider := RIDER.new()
var rider_open := false
var rider_button:Button
var rider_back:Button
var rider_previous:Button
var rider_next:Button
var rider_action:Button
var _rider_action_id:=""
var _rider_raw:=""
var _rider_normal_style:StyleBox
var _rider_highlight_style:StyleBox
var rider_banner:Panel
var rider_label:Label
var _practice_raw := ""
var _practice_recommended := ""
var _normal_styles: Dictionary = {}
var _highlight_styles: Dictionary = {}
var progress_bar: ProgressBar
var close_button: Button
var buttons: Dictionary = {}
var _pressed_touches: Dictionary = {}
var _rider_action_touches:Dictionary={}
var _snapshot: Dictionary = {}
var _action_error := ""
var _pending_open := false
var _refresh_clock := 0.0
var _last_layout_view := Vector2.ZERO
var _last_layout_safe := Vector4.ZERO
var _state_raw := ""
var _progress_raw := ""
var _error_raw := ""

func _ready() -> void:
	layer = 30
	_build()
	get_viewport().size_changed.connect(_layout_for_viewport)
	surface.hide()
	set_process(false)
	set_process_input(false)
	if _pending_open:
		_show_bound()

## Can be called either before or after adding the CanvasLayer to World.
## For player modal integration, pass the existing Player CharacterBody3D.
func open_panel(visual_controller: Node, modal_player: Node = null) -> void:
	if rider_open:_leave_rider()
	if controller != visual_controller:
		practice = PRACTICE.new()
	controller = visual_controller
	player = modal_player
	_pending_open = true
	if is_node_ready():
		_show_bound()

func _show_bound() -> void:
	_pending_open = false
	opened = true
	_action_error = ""
	_pressed_touches.clear();_rider_action_touches.clear()
	surface.show()
	if is_instance_valid(player):
		if player.has_method("register_touch_exclusion"):
			player.call("register_touch_exclusion", surface)
		if player.has_method("set_operator_modal"):
			player.call("set_operator_modal", true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	set_process(true)
	set_process_input(true)
	_refresh_snapshot()
	_layout_for_viewport()

func close_panel() -> void:
	if not opened:
		return
	opened = false
	_leave_rider()
	_pressed_touches.clear();_rider_action_touches.clear()
	surface.hide()
	set_process(false)
	set_process_input(false)
	_release_player()
	closed.emit()

func _release_player() -> void:
	if is_instance_valid(player) and player.has_method("set_operator_modal"):
		player.call("set_operator_modal", false)

func _exit_tree() -> void:
	if opened:
		_leave_rider()
		_release_player()

func _process(delta: float) -> void:
	_refresh_clock += delta
	if _refresh_clock >= 0.1:
		_refresh_clock = 0.0
		_refresh_snapshot()

func _build() -> void:
	surface = Control.new()
	surface.name = "OperatorModalSurface"
	surface.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var scrim := ColorRect.new()
	scrim.color = Color(0.01,0.03,0.05,0.08)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	surface.add_child(scrim)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card = Panel.new()
	card.name = "OperatorCard"
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.035,0.075,0.10,0.98)
	bg.border_color = Color(0.28,0.54,0.58,0.95)
	bg.set_corner_radius_all(14)
	bg.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", bg)
	surface.add_child(card)
	title_label = _new_label(Color(0.91,0.99,1.0))
	disclaimer_label = _new_label(Color(0.76,0.86,0.88))
	state_label = _new_label(Color(0.9,0.99,1.0))
	progress_label = _new_label(Color(0.70,0.86,0.90))
	error_label = _new_label(Color(1.0,0.68,0.40))
	practice_label = _new_label(Color(0.65,0.96,0.88))
	practice_label.hide()
	close_button = _new_button("Close", close_panel)
	for item in ACTIONS:
		buttons[item.id] = _new_button(item.label, _request.bind(item))
		var normal:=buttons[item.id].get_theme_stylebox("normal") as StyleBoxFlat
		_normal_styles[item.id]=normal
		var highlight:=normal.duplicate() as StyleBoxFlat
		highlight.bg_color=Color(0.10,0.31,0.33)
		highlight.border_color=Color(0.56,0.96,0.80)
		highlight.set_border_width_all(2)
		_highlight_styles[item.id]=highlight
	practice_button=_new_button("Practice",_toggle_practice)
	rider_button=_new_button("Seat view",_enter_rider)
	rider_banner=Panel.new()
	rider_banner.name="NavigatorRiderBanner"
	rider_banner.add_theme_stylebox_override("panel",bg.duplicate())
	surface.add_child(rider_banner)
	rider_label=_new_label(Color(0.91,0.99,1.0))
	rider_label.reparent(rider_banner)
	rider_back=_new_button("Back",_leave_rider)
	rider_back.reparent(rider_banner)
	rider_previous=_new_button("< Seat",_change_rider_seat.bind(-1))
	rider_previous.reparent(rider_banner)
	rider_next=_new_button("Seat >",_change_rider_seat.bind(1))
	rider_next.reparent(rider_banner)
	rider_action=_new_button("Load",_rider_visual_action)
	rider_action.reparent(rider_banner)
	_rider_normal_style=rider_action.get_theme_stylebox("normal")
	_rider_highlight_style=_highlight_styles["load"]
	rider_banner.hide()
	progress_bar = ProgressBar.new()
	progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	progress_bar.min_value = 0.0
	progress_bar.max_value = 1.0
	progress_bar.step = 0.0
	progress_bar.show_percentage = false
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12,0.20,0.24)
	track.set_corner_radius_all(4)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = Color(0.27,0.76,0.76)
	progress_bar.add_theme_stylebox_override("background",track)
	progress_bar.add_theme_stylebox_override("fill",fill)
	card.add_child(progress_bar)

func _new_label(tint: Color) -> Label:
	var label := Label.new()
	label.clip_text = true
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color",tint)
	card.add_child(label)
	return label

func _new_button(caption: String, callback: Callable) -> Button:
	var button := Button.new()
	button.text = caption
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	button.clip_text = true
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.07,0.18,0.22)
	normal.border_color = Color(0.35,0.69,0.71)
	normal.set_corner_radius_all(9)
	normal.set_border_width_all(1)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.16,0.38,0.42)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.065,0.10,0.13)
	disabled.border_color = Color(0.15,0.23,0.25)
	button.add_theme_stylebox_override("normal",normal)
	button.add_theme_stylebox_override("hover",pressed)
	button.add_theme_stylebox_override("pressed",pressed)
	button.add_theme_stylebox_override("disabled",disabled)
	button.add_theme_color_override("font_color",Color(0.94,0.99,1.0))
	button.add_theme_color_override("font_hover_color",Color.WHITE)
	button.add_theme_color_override("font_disabled_color",Color(0.42,0.50,0.52))
	button.pressed.connect(callback)
	card.add_child(button)
	return button

static func _finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func _read_snapshot() -> Dictionary:
	if not is_instance_valid(controller) or not controller.has_method("get_snapshot"):
		return {}
	var value: Variant = controller.call("get_snapshot")
	return value if value is Dictionary else {}

func _valid_snapshot(snapshot: Dictionary) -> bool:
	return snapshot.get("game_only") == true and STATUS_NAMES.has(snapshot.get("state",""))

func _refresh_snapshot() -> void:
	var before_state := _state_raw
	var before_progress := _progress_raw
	var before_error := _error_raw
	var before_practice := _practice_raw
	_snapshot = _read_snapshot()
	var valid := _valid_snapshot(_snapshot)
	rider_button.disabled=not rider.available(controller,player)
	if rider_open and (rider_button.disabled or not is_instance_valid(rider.camera)):_leave_rider()
	var actual_state: String = str(_snapshot.get("state","")) if valid else ""
	_state_raw = "State: " + str(STATUS_NAMES.get(actual_state,"Controller unavailable"))
	state_label.add_theme_color_override("font_color", Color(1.0,0.72,0.42) if actual_state in ["ERROR","STOPPED"] or not valid else Color(0.78,0.98,0.95))
	for item in ACTIONS:
		var button: Button = buttons[item.id]
		button.disabled = not valid or _snapshot.get(item.flag) != true or not controller.has_method(item.method)
	_progress_raw = "No confirmed animation data"
	progress_bar.visible = false
	if valid:
		var duration: Variant = _snapshot.get("visual_duration_sec",null)
		var elapsed: Variant = _snapshot.get("visual_elapsed_sec",null)
		var progress: Variant = _snapshot.get("visual_progress",null)
		var load_progress: Variant = _snapshot.get("load_progress",null)
		if actual_state == "LOADING" and _finite_number(load_progress) and float(load_progress) >= 0.0 and float(load_progress) <= 1.0:
			_progress_raw = "Game loading: %d%%" % roundi(float(load_progress)*100.0)
			progress_bar.value = float(load_progress)
			progress_bar.show()
		elif _finite_number(duration) and _finite_number(elapsed) and _finite_number(progress) and float(duration)>0.0 and float(elapsed)>=0.0 and float(elapsed)<=float(duration) and float(progress)>=0.0 and float(progress)<=1.0:
			_progress_raw = "Authored animation: %.2f / %.2f s" % [float(elapsed),float(duration)]
			progress_bar.value = float(progress)
			progress_bar.show()
	var controller_error := str(_snapshot.get("error","")) if valid else "Visual controller is missing or invalid."
	_error_raw = controller_error if not controller_error.is_empty() else _action_error
	error_label.visible = not _error_raw.is_empty()
	practice.observe(_snapshot)
	_refresh_practice()
	if rider_open:_refresh_rider_controls()
	if before_state != _state_raw or before_progress != _progress_raw or before_error != _error_raw or before_practice != _practice_raw:
		_layout_for_viewport()

func _refresh_practice() -> void:
	var view:=practice.get_view(_snapshot)
	_practice_raw=str(view.hint)
	practice_label.visible=bool(view.enabled)
	practice_button.text="Practice ON" if view.enabled else "Practice"
	practice_button.disabled=(not _valid_snapshot(_snapshot) or _snapshot.get("state") in ["UNBOUND","ERROR"]) and not view.enabled
	var recommend:=str(view.recommended)
	if recommend!=_practice_recommended:
		_practice_recommended=recommend
		for id in buttons.keys():
			var style:StyleBox=(_highlight_styles[id] if id==recommend else _normal_styles[id])
			buttons[id].add_theme_stylebox_override("normal",style)

func _enter_rider()->void:
	if rider_open or not opened or not rider.enter(controller,player):return
	rider_open=true
	_pressed_touches.clear();_rider_action_touches.clear()
	card.hide()
	rider_banner.show()
	_refresh_rider_controls()
	_layout_for_viewport()

## The camera selector never moves the player or changes the existing authored
## animation state. The contextual button delegates to this panel's same
## previously allowed, game-only visual requests; no new ride controls.
func _change_rider_seat(delta:int)->void:
	if rider_open and rider.change_seat(delta,controller):_refresh_rider_controls()

func _refresh_rider_controls()->void:
	if not rider_open:return
	var state:=str(_snapshot.get("state","UNBOUND"))
	var labels:Dictionary={"IDLE":["load","Load"],"LOADING":["","Loading"],"READY":["start","Play"],"RUNNING":["stop","Pause"],"STOPPED":["start","Resume"],"COMPLETE":["unload","Finish"]}
	var choice:Array=labels.get(state,["","Unavailable"])
	_rider_action_id=str(choice[0])
	rider_action.text=str(choice[1])
	rider_action.disabled=true
	for item in ACTIONS:
		if item.id==_rider_action_id and _valid_snapshot(_snapshot) and _snapshot.get(item.flag)==true and controller.has_method(item.method):rider_action.disabled=false
	rider_previous.disabled=rider.seat_count()<2
	rider_next.disabled=rider.seat_count()<2
	var seat_title:="Seat %02d / %d  •  Game POV" % [rider.seat_number(),rider.seat_count()]
	var hint:="Authored demo only  •  "+str(STATUS_NAMES.get(state,"Unavailable"))
	var view:=practice.get_view(_snapshot)
	var recommendation:=str(view.recommended)
	var raw:=seat_title+"\n"+hint
	if view.enabled:
		raw+="\n"+str(view.hint)
	var recommended:=bool(view.enabled) and not rider_action.disabled and not recommendation.is_empty() and recommendation==_rider_action_id
	var style:=_rider_highlight_style if recommended else _rider_normal_style
	if rider_action.get_theme_stylebox("normal")!=style:
		rider_action.add_theme_stylebox_override("normal",style)
	if raw!=_rider_raw:
		_rider_raw=raw
		_layout_for_viewport()

func _rider_visual_action()->void:
	if not rider_open:return
	# Refresh again on tap; an authored clip can finish during touch hold.
	# Never turn an originally-selected Pause into a surprise Finish.
	var selected:=_rider_action_id
	_snapshot=_read_snapshot()
	_refresh_rider_controls()
	if rider_action.disabled or _rider_action_id!=selected:return
	for item in ACTIONS:
		if item.id==selected:
			_request(item)
			return

func _leave_rider()->void:
	if not rider_open:return
	rider_open=false
	rider.leave()
	_pressed_touches.clear();_rider_action_touches.clear()
	rider_banner.hide()
	card.show()
	_layout_for_viewport()

func _toggle_practice() -> void:
	_snapshot=_read_snapshot()
	practice.set_enabled(not practice.enabled,_snapshot)
	_refresh_practice()
	_layout_for_viewport()

func _request(item: Dictionary) -> void:
	var fresh := _read_snapshot()
	practice.observe(fresh)
	if not _valid_snapshot(fresh) or fresh.get(item.flag) != true or not controller.has_method(item.method):
		_action_error = "This command is not available in the current visual state."
	else:
		var response: Variant = controller.call(item.method)
		_action_error = "" if response == true else "Controller rejected the command."
		if response==true:
			practice.accepted(str(item.id),fresh,_read_snapshot())
	_refresh_snapshot()
	_layout_for_viewport()

static func safe_margins(view: Vector2, screen: Vector2, safe: Rect2) -> Vector4:
	if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var ratio := view / screen
	return Vector4(
		clampf(safe.position.x * ratio.x,0.0,view.x * 0.32),
		clampf(safe.position.y * ratio.y,0.0,view.y * 0.32),
		clampf((screen.x-safe.end.x)*ratio.x,0.0,view.x * 0.32),
		clampf((screen.y-safe.end.y)*ratio.y,0.0,view.y * 0.32))

func _layout_for_viewport() -> void:
	if not is_instance_valid(surface):
		return
	var view := get_viewport().get_visible_rect().size
	if view.x < 160 or view.y < 160:
		if _last_layout_view.x >= 160 and _last_layout_view.y >= 160:
			layout_for(_last_layout_view,_last_layout_safe)
			return
		view = Vector2(1280,720)
	layout_for(view,safe_margins(view,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func _label_layout(label: Label, message: String, width: float, size_px: int, xy: Vector2, max_lines: int = 5) -> float:
	label.add_theme_font_size_override("font_size",size_px)
	var font := label.get_theme_font("font")
	var lines := PackedStringArray()
	for paragraph in message.split("\n"):
		var line := ""
		for word in paragraph.split(" ",false):
			var candidate := word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x > width:
				lines.append(line)
				line = word
			else:
				line = candidate
		lines.append(line)
	if lines.size() > max_lines:
		lines.resize(max_lines)
		lines[max_lines - 1] += "…"
	label.text = "\n".join(lines)
	var height := ceilf(font.get_height(size_px)*maxi(lines.size(),1) + label.get_theme_constant("line_spacing")*maxi(lines.size()-1,0)) + 1.0
	label.position = xy
	label.size = Vector2(width,height)
	return height

## Explicit layout, independent from first-frame Container minimum sizes.
func layout_for(view: Vector2, safe: Vector4) -> void:
	if not is_instance_valid(surface):
		return
	_last_layout_view = view
	_last_layout_safe = safe
	var scale := clampf(minf(view.x,view.y)/720.0,0.68,1.2)
	if rider_open:
		var bw:=minf(570.0*scale,view.x-safe.x-safe.z-16.0)
		var bh:=maxf(48.0,56.0*scale)
		var pad:=8.0
		var gap:=6.0
		var text_size:=maxi(11,roundi(15.0*scale))
		var lh:=_label_layout(rider_label,_rider_raw,bw-2.0*pad,text_size,Vector2(pad,pad),5)
		var rider_buttons:Array[Button]=[rider_previous,rider_next,rider_action,rider_back]
		var button_w:=(bw-2.0*pad-3.0*gap)/4.0
		var header_h:=pad+lh+gap
		for i in range(rider_buttons.size()):
			var rb:Button=rider_buttons[i]
			rb.position=Vector2(pad+i*(button_w+gap),header_h)
			rb.size=Vector2(button_w,bh)
			rb.add_theme_font_size_override("font_size",maxi(11,roundi(15.0*scale)))
		rider_banner.position=Vector2(safe.x+8.0,safe.y+8.0)
		rider_banner.size=Vector2(bw,header_h+bh+pad)
		return
	var inset := maxf(8.0,14.0*scale)
	var usable_w := maxf(1.0,view.x - safe.x - safe.z - 2.0*inset)
	var usable_h := maxf(1.0,view.y - safe.y - safe.w - 2.0*inset)
	var width := minf(usable_w,520.0*scale)
	var pad := maxf(10.0,14.0*scale)
	var gap := maxf(5.0,8.0*scale)
	var inner := maxf(1.0,width-2.0*pad)
	var bh := maxf(48.0,56.0*scale)
	var close_w := minf(inner*0.40,maxf(72.0,88.0*scale))
	var y := pad
	close_button.position = Vector2(width-pad-close_w,y)
	close_button.size = Vector2(close_w,bh)
	close_button.add_theme_font_size_override("font_size",roundi(17.0*scale))
	var ride_w:=minf(inner*0.25,maxf(80.0,96.0*scale))
	rider_button.position=Vector2(width-pad-close_w-gap-ride_w,y)
	rider_button.size=Vector2(ride_w,bh)
	rider_button.add_theme_font_size_override("font_size",maxi(12,roundi(16.0*scale)))
	var title_h := _label_layout(title_label,"NAVIGATOR  •  VISUAL OPERATOR",maxf(1.0,inner-close_w-ride_w-2.0*gap),roundi(21.0*scale),Vector2(pad,y),3)
	y += maxf(title_h,bh)+gap
	var disclaimer:="Game-only authored clip • no actual ride timing or safety controls." if usable_h<400.0 else "Game-only authored animation preview. No actual ride timing, gates, restraints or safety controls."
	y += _label_layout(disclaimer_label,disclaimer,inner,roundi(14.0*scale),Vector2(pad,y),3)+gap
	y += _label_layout(state_label,_state_raw,inner,roundi(19.0*scale),Vector2(pad,y),2)+gap
	y += _label_layout(progress_label,_progress_raw,inner,roundi(14.0*scale),Vector2(pad,y),2)
	if progress_bar.visible:
		y += gap
		progress_bar.position = Vector2(pad,y)
		progress_bar.size = Vector2(inner,maxf(7.0,9.0*scale))
		y += progress_bar.size.y
	y += gap
	if error_label.visible:
		y += _label_layout(error_label,_error_raw,inner,roundi(14.0*scale),Vector2(pad,y),2 if usable_h<400.0 else 3)+gap
	if practice_label.visible:
		y += _label_layout(practice_label,_practice_raw,inner,roundi(14.0*scale),Vector2(pad,y),2)+gap
	var cols := 3 if inner >= 460.0*scale else 2
	var button_width := (inner-float(cols-1)*gap)/float(cols)
	for i in range(ACTIONS.size()+1):
		var button: Button = practice_button if i==ACTIONS.size() else buttons[ACTIONS[i].id]
		button.position = Vector2(pad+float(i%cols)*(button_width+gap),y+floorf(float(i)/cols)*(bh+gap))
		button.size = Vector2(button_width,bh)
		button.add_theme_font_size_override("font_size",maxi(12,roundi(17.0*scale)))
	var rows := ceili(float(ACTIONS.size()+1)/float(cols))
	y += rows*bh+maxi(0,rows-1)*gap+pad
	card.size = Vector2(width,y)
	card.position = Vector2(safe.x+inset+maxf(0.0,usable_w-width) if view.x>=view.y else safe.x+inset+(usable_w-width)*0.5,safe.y+inset+maxf(0.0,usable_h-y))

func _button_at(position: Vector2) -> Button:
	if rider_open:
		for b:Button in [rider_previous,rider_next,rider_action,rider_back]:
			if not b.disabled and b.get_global_rect().has_point(position):return b
		return null
	if not rider_button.disabled and rider_button.get_global_rect().has_point(position):
		return rider_button
	if close_button.get_global_rect().has_point(position):
		return close_button
	if not practice_button.disabled and practice_button.get_global_rect().has_point(position):
		return practice_button
	for button: Button in buttons.values():
		if not button.disabled and button.get_global_rect().has_point(position):
			return button
	return null

func _input(event: InputEvent) -> void:
	if not opened:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var selected := _button_at(event.position)
			if selected != null:
				_pressed_touches[event.index] = selected
				if selected==rider_action:_rider_action_touches[event.index]=_rider_action_id
		elif _pressed_touches.has(event.index):
			var selected: Button = _pressed_touches[event.index]
			_pressed_touches.erase(event.index)
			var same_action:bool=selected!=rider_action or _rider_action_touches.get(event.index,"")==_rider_action_id
			_rider_action_touches.erase(event.index)
			if same_action and not event.canceled and not selected.disabled and selected.get_global_rect().has_point(event.position):
				selected.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device == InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if rider_open:_leave_rider()
		else:close_panel()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_pressed_touches.clear();_rider_action_touches.clear()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and opened:
		var park:Node=player.get_parent() if is_instance_valid(player) else null
		if is_instance_valid(park) and park.has_method("claim_android_back") and not bool(park.call("claim_android_back")):return
		if rider_open:_leave_rider()
		else:close_panel()
