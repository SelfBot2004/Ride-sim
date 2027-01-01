extends CanvasLayer
## Local visit journal / safe-checkpoint Continue. Not a real park ticket or
## ride-control UI. Existing authored gameplay only, no generic rewards.
signal closed
var session: Node
var player: CharacterBody3D
var opened:=false
var surface:Control
var card:Panel
var title_label:Label
var checkpoint_label:Label
var stats_label:Label
var message_label:Label
var hint_label:Label
var resume_button:Button
var entrance_button:Button
var save_button:Button
var close_button:Button
var actions:Array[Button]=[]
var touches:Dictionary={}

func _ready()->void:
	layer=32
	surface=Control.new();surface.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(surface);surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new();shade.color=Color(0.02,0.04,0.06,0.22);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE;surface.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=Panel.new();card.mouse_filter=Control.MOUSE_FILTER_STOP
	var skin:=StyleBoxFlat.new();skin.bg_color=Color(0.035,0.075,0.105,0.98);skin.border_color=Color(0.37,0.64,0.67);skin.set_border_width_all(2);skin.set_corner_radius_all(12);card.add_theme_stylebox_override("panel",skin);surface.add_child(card)
	title_label=_label(Color(0.95,0.99,1.0))
	checkpoint_label=_label(Color(0.77,0.94,0.91))
	stats_label=_label(Color(0.85,0.91,0.91))
	message_label=_label(Color(0.98,0.81,0.48))
	hint_label=_label(Color(0.69,0.83,0.87))
	resume_button=_button("CONTINUE",_resume)
	entrance_button=_button("ENTRANCE",_entrance)
	save_button=_button("SAVE",_save)
	close_button=_button("CLOSE",close_panel)
	actions=[resume_button,entrance_button,save_button,close_button]
	get_viewport().size_changed.connect(_layout_for_view)
	surface.hide();set_process_input(false)

func open_panel(visit:Node,subject:CharacterBody3D)->void:
	if not is_instance_valid(visit):return
	session=visit;player=subject;opened=true;touches.clear()
	surface.show();set_process_input(true)
	if is_instance_valid(player):
		player.register_touch_exclusion(surface)
		player.set_operator_modal(true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if session.has_signal("changed") and not session.changed.is_connected(_refresh):session.changed.connect(_refresh)
	_refresh()

func close_panel()->void:
	if not opened:return
	# A startup save must be explicitly resolved. Closing this panel from the
	# startup menu otherwise bypasses Continue/Entrance leaving subsequent play untracked.
	if is_instance_valid(session) and session.get("awaiting_continue")==true:
		_refresh();return
	opened=false;surface.hide();set_process_input(false);touches.clear()
	if is_instance_valid(session) and session.has_signal("changed") and session.changed.is_connected(_refresh):session.changed.disconnect(_refresh)
	if is_instance_valid(player):player.set_operator_modal(false)
	closed.emit()

func _exit_tree()->void:
	if opened and is_instance_valid(player):player.set_operator_modal(false)

func _resume()->void:
	if is_instance_valid(session) and bool(session.resume_checkpoint()):close_panel()
	else:_refresh()
func _entrance()->void:
	if is_instance_valid(session) and bool(session.return_entrance()):close_panel()
	else:_refresh()
func _save()->void:
	if is_instance_valid(session):session.save_now();_refresh()

func _label(tint:Color)->Label:
	var l:=Label.new();l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_color_override("font_color",tint);card.add_child(l);return l
func _button(caption:String,callback:Callable)->Button:
	var b:=Button.new();b.text=caption;b.clip_text=true;b.focus_mode=Control.FOCUS_NONE
	var normal:=StyleBoxFlat.new();normal.bg_color=Color(0.08,0.18,0.23);normal.border_color=Color(0.40,0.71,0.72);normal.set_border_width_all(1);normal.set_corner_radius_all(9)
	var pressed:=normal.duplicate() as StyleBoxFlat;pressed.bg_color=Color(0.14,0.39,0.43)
	var disabled:=normal.duplicate() as StyleBoxFlat;disabled.bg_color=Color(0.065,0.095,0.12);disabled.border_color=Color(0.20,0.26,0.28)
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("hover",pressed);b.add_theme_stylebox_override("pressed",pressed);b.add_theme_stylebox_override("disabled",disabled)
	b.pressed.connect(callback);card.add_child(b);return b

func _refresh()->void:
	if not opened or not is_instance_valid(session):return
	var v:Dictionary=session.get_view()
	title_label.text="CONTINUE YOUR VISIT" if v.awaiting_continue else "VISIT JOURNAL"
	checkpoint_label.text="Checkpoint: "+str(v.checkpoint_name)+(" • unavailable" if not v.can_resume else "")
	stats_label.text="Ground walked: %.0f m\nAvailable viewpoints visited: %d / %d\nNavigator queue walks: %d\nHub plaza walks: %d\nEntrance approach walks: %d\nNavigator visual demos: %d" % [float(v.walk_m),int(v.visited),int(v.available),int(v.navigator_queue_walks),int(v.hub_plaza_walks),int(v.entrance_approach_walks),int(v.navigator_visual_cycles)]
	message_label.text=str(v.feedback)
	if v.awaiting_continue and message_label.text.is_empty():message_label.text="Your local visit is ready. Continue or choose Entrance."
	elif message_label.text.is_empty():message_label.text="Unsaved visit changes" if v.dirty else ("Visit saved locally" if v.has_saved else "No saved visit yet")
	hint_label.text="Saves source-backed game viewpoints, not arbitrary ride decks. Entrance keeps journal progress. No real access claims."
	resume_button.disabled=not v.can_resume
	entrance_button.disabled=not v.can_entrance
	save_button.disabled=v.awaiting_continue
	close_button.disabled=v.awaiting_continue
	_layout_for_view()

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
	if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var ratio:=view/screen
	return Vector4(clampf(safe.position.x*ratio.x,0,view.x*0.32),clampf(safe.position.y*ratio.y,0,view.y*0.32),clampf((screen.x-safe.end.x)*ratio.x,0,view.x*0.32),clampf((screen.y-safe.end.y)*ratio.y,0,view.y*0.32))

func _layout_for_view()->void:
	var v:=get_viewport().get_visible_rect().size
	if v.x<160 or v.y<160:v=Vector2(1280,720)
	layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func _label_rect(label:Label,width:float,y:float,pad:float,font_size:int,lines:int)->float:
	label.add_theme_font_size_override("font_size",font_size)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var h:=ceilf(label.get_theme_font("font").get_height(font_size)*lines+label.get_theme_constant("line_spacing")*maxi(0,lines-1))+2.0
	label.position=Vector2(pad,y);label.size=Vector2(width,h)
	return h

func layout_for(view:Vector2,safe:Vector4)->void:
	var scale:=clampf(minf(view.x,view.y)/720.0,0.68,1.2)
	var inset:=maxf(8.0,14.0*scale);var pad:=maxf(10.0,14.0*scale);var gap:=maxf(4.0,7.0*scale)
	var usable:=view.x-safe.x-safe.z-2*inset
	var width:=minf(usable,570.0*scale);var inner:=width-2*pad
	var y:=pad
	y+=_label_rect(title_label,inner,y,pad,maxi(15,roundi(21*scale)),1)+gap
	y+=_label_rect(checkpoint_label,inner,y,pad,maxi(13,roundi(17*scale)),1)+gap
	y+=_label_rect(stats_label,inner,y,pad,maxi(12,roundi(16*scale)),6)+gap
	y+=_label_rect(message_label,inner,y,pad,maxi(11,roundi(14*scale)),2)+gap
	y+=_label_rect(hint_label,inner,y,pad,maxi(10,roundi(12*scale)),2)+gap
	var bh:=maxf(48.0,56.0*scale);var cols:=4 if inner>=410.0*scale else 2
	var bw:float=(inner-float(cols-1)*gap)/float(cols)
	for i in range(actions.size()):
		var b:=actions[i]
		b.position=Vector2(pad+float(i%cols)*(bw+gap),y+floorf(float(i)/cols)*(bh+gap))
		b.size=Vector2(bw,bh);b.add_theme_font_size_override("font_size",maxi(11,roundi(15*scale)))
	var rows:=ceili(float(actions.size())/cols)
	y+=rows*bh+maxi(0,rows-1)*gap+pad
	card.size=Vector2(width,y)
	card.position=Vector2(safe.x+inset+(usable-width)*0.5,safe.y+inset+maxf(0.0,(view.y-safe.y-safe.w-2*inset-y)*0.5))

func _button_at(p:Vector2)->Button:
	for b in actions:
		if not b.disabled and b.get_global_rect().has_point(p):return b
	return null
func _input(event:InputEvent)->void:
	if not opened:return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var b:=_button_at(event.position)
			if b!=null:touches[event.index]=b
		elif touches.has(event.index):
			var b:Button=touches[event.index];touches.erase(event.index)
			if not event.canceled and not b.disabled and b.get_global_rect().has_point(event.position):b.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag or (event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION):get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:close_panel();get_viewport().set_input_as_handled()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened:
		# Pending save cannot close; retain original lock without consuming Back.
		if is_instance_valid(session) and session.get("awaiting_continue")==true:
			close_panel()
			return
		var park:Node=player.get_parent() if is_instance_valid(player) else null
		if is_instance_valid(park) and park.has_method("claim_android_back") and not bool(park.call("claim_android_back")):return
		close_panel()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:touches.clear()
