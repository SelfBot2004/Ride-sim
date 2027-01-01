extends CanvasLayer
## Touch-first modal camera UI; source-only preview, not actual operator/visitor access.
signal closed
var opened:=false
var world:Node
var player:CharacterBody3D
var inspection:Node
var area_id: String = "hub_f1"
var surface:Control
var title:Label
var notice:Label
var prev_button:Button
var next_button:Button
var exit_button:Button
var buttons:Array[Button]=[]
var views_button:Button
var view_choices:Array[Button]=[]
var picker_open:=false
var _pressed:Dictionary={}
var _physics_was_enabled:=true
var _hud_was_visible:=true
var _journal_physics_was_enabled:=true
func _ready()->void:
	layer=31
	surface=Control.new()
	add_child(surface)
	surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	surface.mouse_filter=Control.MOUSE_FILTER_STOP
	title=_label(Color(0.94,0.99,1))
	notice=_label(Color(1,.87,.64))
	notice.text="Model preview only • dimensions and public access unverified"
	prev_button=_button("PREV",_previous)
	next_button=_button("NEXT",_next)
	exit_button=_button("EXIT",close_panel)
	views_button=_button("VIEWS",_toggle_picker)
	buttons=[prev_button,views_button,next_button,exit_button]
	surface.hide()
	set_process_input(false)
	set_process(false)
	get_viewport().size_changed.connect(_layout)
func _label(c:Color)->Label:
	var l:=Label.new()
	l.add_theme_color_override("font_color",c)
	l.add_theme_color_override("font_shadow_color",Color.BLACK)
	l.add_theme_constant_override("shadow_offset_x",2)
	l.add_theme_constant_override("shadow_offset_y",2)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_child(l)
	return l
func _button(t:String,f:Callable)->Button:
	var b:=Button.new()
	b.text=t
	b.focus_mode=Control.FOCUS_NONE
	b.pressed.connect(f)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(.05,.15,.18,.94)
	style.border_color=Color(.42,.68,.67)
	style.set_border_width_all(1)
	style.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal",style)
	surface.add_child(b)
	return b
func open_panel(owner_world:Node,modal_player:CharacterBody3D,camera_preview:Node,area:String="hub_f1")->bool:
	if opened:return true
	world=owner_world
	player=modal_player
	inspection=camera_preview
	area_id=area
	if not is_instance_valid(player) or not is_instance_valid(inspection) or not world.model_inspection_available(area_id):return false
	if not inspection.activate(0):return false
	_physics_was_enabled=player.is_physics_processing()
	_hud_was_visible=player.hud.visible
	player.set_operator_modal(true)
	player.set_physics_process(false)
	if is_instance_valid(world.visit_session):
		_journal_physics_was_enabled=world.visit_session.is_physics_processing()
		world.visit_session.set_physics_process(false)
	player.hud.hide()
	player.register_touch_exclusion(surface)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	opened=true
	_build_picker()
	surface.show()
	set_process_input(true)
	set_process(true)
	_refresh()
	_layout()
	return true
func close_panel()->void:
	if not opened:return
	opened=false
	_hide_picker()
	if is_instance_valid(inspection):inspection.exit_inspection()
	surface.hide()
	_pressed.clear()
	set_process_input(false)
	set_process(false)
	if is_instance_valid(player):
		player.set_operator_modal(false)
		player.set_physics_process(_physics_was_enabled)
		player.hud.visible=_hud_was_visible
	if is_instance_valid(world) and is_instance_valid(world.visit_session):
		world.visit_session.set_physics_process(_journal_physics_was_enabled)
	closed.emit()
func _exit_tree()->void:
	if opened:close_panel()
func _process(_delta:float)->void:
	if opened and (not is_instance_valid(world) or not world.model_inspection_available(area_id)):
		close_panel()
func _refresh()->void:
	title.text="%s  •  %s (%d/%d)" % [world.model_inspection_title(area_id),inspection.inspection_label(inspection.active_index()),inspection.active_index()+1,inspection.inspection_count()]
	notice.text=world.model_inspection_notice(area_id)
func _build_picker()->void:
	_hide_picker()
	for b in view_choices:
		b.queue_free()
	view_choices.clear()
	for i in range(inspection.inspection_count()):
		var b:=_button("%d • %s" % [i+1,inspection.inspection_label(i)],_choose_view.bind(i))
		b.clip_text=true
		b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
		b.hide()
		view_choices.append(b)
func _hide_picker()->void:
	picker_open=false
	_pressed.clear()
	for b in view_choices:b.hide()
	if is_instance_valid(views_button):views_button.text="VIEWS"
func _toggle_picker()->void:
	if not opened or not world.model_inspection_available(area_id):return
	if picker_open:
		_hide_picker()
		return
	picker_open=true
	views_button.text="HIDE"
	for b in view_choices:b.show()
	_layout()
func _choose_view(index:int)->void:
	if not opened or not picker_open or not world.model_inspection_available(area_id):return
	if inspection.activate(index):
		_hide_picker()
		_refresh()
func _previous()->void:
	if opened and world.model_inspection_available(area_id) and inspection.previous_view():
		_hide_picker()
		_refresh()
func _next()->void:
	if opened and world.model_inspection_available(area_id) and inspection.next_view():
		_hide_picker()
		_refresh()
func _layout()->void:
	var view:=get_viewport().get_visible_rect().size
	if view.x<160 or view.y<160:view=Vector2(1280,720)
	layout_for(view,preload("res://scripts/player.gd").safe_margins_for(view,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))
func layout_for(view:Vector2,safe:Vector4)->void:
	var x:=safe.x+12.0
	var y:=safe.y+12.0
	var w:=maxf(1,view.x-safe.x-safe.z-24.)
	var scale:=clampf(minf(view.x,view.y)/720.,.68,1.3)
	var button_h:=maxf(48.,55.*scale)
	var gap:=8.
	var b_width:float=minf(160.,(w-3.*gap)/4.)
	var bar_w:=4.*b_width+3.*gap
	var bar_x:=x+(w-bar_w)*.5
	var bar_y:=view.y-safe.w-12.-button_h
	title.position=Vector2(x,y)
	title.size=Vector2(w,maxf(34.,42.*scale))
	title.add_theme_font_size_override("font_size",maxi(16,roundi(21.*scale)))
	notice.position=Vector2(x,y+title.size.y+3)
	notice.size=Vector2(w,maxf(30.,40.*scale))
	notice.add_theme_font_size_override("font_size",maxi(13,roundi(15.*scale)))
	for i in range(buttons.size()):
		buttons[i].position=Vector2(bar_x+i*(b_width+gap),bar_y)
		buttons[i].size=Vector2(b_width,button_h)
		buttons[i].add_theme_font_size_override("font_size",maxi(14,roundi(17.*scale)))
	if picker_open and not view_choices.is_empty():
		# Two or three columns depending on available height; each numbered
		# choice is an existing authored camera, never a new viewpoint.
		var top:=notice.position.y+notice.size.y+6.
		var available_h:=maxf(1.,bar_y-top-6.)
		var cols:=2 if w>=220. else 1
		if available_h<ceilf(float(view_choices.size())/cols)*52.:cols=3
		while cols<4 and w>=4.*132.+3.*gap and (available_h-(ceili(float(view_choices.size())/cols)-1)*gap)/ceili(float(view_choices.size())/cols)<44.:cols+=1
		var rows:=ceili(float(view_choices.size())/cols)
		var cell_w:float=(w-(cols-1)*gap)/cols
		var cell_h:=minf(54.,(available_h-(rows-1)*gap)/rows)
		for i in range(view_choices.size()):
			var b:=view_choices[i]
			b.position=Vector2(x+(i%cols)*(cell_w+gap),top+floorf(float(i)/cols)*(cell_h+gap))
			b.size=Vector2(cell_w,maxf(1.,cell_h))
			b.add_theme_font_size_override("font_size",maxi(14,roundi(16.*scale)))
func _button_at(p:Vector2)->Button:
	if picker_open:
		for b in view_choices:
			if b.visible and b.get_global_rect().has_point(p):return b
	for b in buttons:
		if b.get_global_rect().has_point(p):return b
	return null
func _input(event:InputEvent)->void:
	if not opened:return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var b:=_button_at(event.position)
			if b!=null:_pressed[event.index]=b
		else:
			if _pressed.has(event.index):
				var b:Button=_pressed[event.index]
				_pressed.erase(event.index)
				if not event.canceled and b.get_global_rect().has_point(event.position):b.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION:
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:
			close_panel()
			get_viewport().set_input_as_handled()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened:
		if is_instance_valid(world) and world.has_method("claim_android_back") and not bool(world.call("claim_android_back")):return
		close_panel()
