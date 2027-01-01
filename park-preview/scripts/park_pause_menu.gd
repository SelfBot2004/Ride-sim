extends CanvasLayer
## Offline main/pause menu, existing source-backed visit checkpoints and local
## diagnostics. No cloud services, no save deletion, no real ride safety claims.
signal closed
var park:Node
var player:CharacterBody3D
var visit:Node
var opened:=false
var startup:=false
var selected_tab:="visit"
var surface:Control
var card:Panel
var title:Label
var status:Label
var body:Label
var gamepad_help:=false
var footer:Label
var close_button:Button
var tabs:Dictionary={}
var buttons:Dictionary={}
var active_buttons:Array[Button]=[]
var touch_ids:Dictionary={}
var _message:=""
var _clock:=0.0
var _held_controller:Node
var _held_auto:=false
var _last_view:=Vector2.ZERO
var _last_safe:=Vector4.ZERO

func _ready()->void:
	layer=34
	_build()
	get_viewport().size_changed.connect(_layout_for_view)
	surface.hide();set_process(false);set_process_input(false)

func open_menu(world:Node,subject:CharacterBody3D,journal:Node,first:bool=false)->void:
	if opened:return
	park=world;player=subject;visit=journal;startup=first;opened=true;selected_tab="visit";_message="";touch_ids.clear()
	surface.show();set_process(true);set_process_input(true)
	if is_instance_valid(player):
		player.register_touch_exclusion(surface)
		player.set_operator_modal(true)
	_hold_visual()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_refresh()

func _hold_visual()->void:
	if not is_instance_valid(park):return
	var c:Variant=park.get("navigator_controller")
	if is_instance_valid(c) and c.get("auto_advance") is bool:
		_held_controller=c
		_held_auto=bool(c.get("auto_advance"))
		if _held_auto:c.set("auto_advance",false)

func _release_visual()->void:
	if is_instance_valid(_held_controller) and _held_auto and _held_controller.get("auto_advance")==false:
		_held_controller.set("auto_advance",true)
	_held_controller=null;_held_auto=false

func close_menu()->void:
	if not opened:return
	opened=false;touch_ids.clear();surface.hide();set_process(false);set_process_input(false)
	_release_visual()
	if is_instance_valid(player):player.set_operator_modal(false)
	closed.emit()

func _exit_tree()->void:
	if opened:
		_release_visual()
		if is_instance_valid(player):player.set_operator_modal(false)

func _process(delta:float)->void:
	_clock+=delta
	if selected_tab=="performance" and _clock>=1.0:
		_clock=0.0;_refresh(false)

func _build()->void:
	surface=Control.new();surface.name="OfflineMenuSurface";surface.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(surface);surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade:=ColorRect.new();shade.color=Color(0.015,0.035,0.045,0.40);shade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_child(shade);shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=Panel.new();card.mouse_filter=Control.MOUSE_FILTER_STOP
	var skin:=StyleBoxFlat.new();skin.bg_color=Color(0.035,0.075,0.10,0.98);skin.border_color=Color(0.35,0.67,0.66);skin.set_border_width_all(2);skin.set_corner_radius_all(14)
	card.add_theme_stylebox_override("panel",skin);surface.add_child(card)
	title=_label(Color(0.92,0.99,0.98))
	status=_label(Color(0.78,0.95,0.92))
	body=_label(Color(0.85,0.91,0.91))
	footer=_label(Color(0.98,0.84,0.53))
	close_button=_button("BACK",close_menu)
	tabs.visit=_button("PLAY",_choose_tab.bind("visit"))
	tabs.controls=_button("CONTROLS",_choose_tab.bind("controls"))
	tabs.performance=_button("PERFORMANCE",_choose_tab.bind("performance"))
	buttons.continue=_button("CONTINUE",_continue)
	buttons.resume=_button("RESUME WALK",_resume_walk)
	buttons.entrance=_button("ENTRANCE",_entrance)
	buttons.save=_button("SAVE VISIT",_save_visit)
	buttons.map=_button("MAP",_open_map)
	buttons.journal=_button("JOURNAL",_open_journal)
	buttons.graphics=_button("GFX: FAST",_cycle_graphics)
	buttons.copy=_button("COPY REPORT",_copy_report)
	buttons.velocity_test=_button("VELOCITY TEST RIDE",_velocity_test)
	buttons.pad_help=_button("GAMEPAD",_toggle_pad_help)

func _label(tint:Color)->Label:
	var l:=Label.new();l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_color_override("font_color",tint);card.add_child(l);return l
func _button(caption:String,action:Callable)->Button:
	var b:=Button.new();b.text=caption;b.clip_text=true;b.focus_mode=Control.FOCUS_NONE
	var normal:=StyleBoxFlat.new();normal.bg_color=Color(0.07,0.17,0.21);normal.border_color=Color(0.36,0.66,0.67);normal.set_border_width_all(1);normal.set_corner_radius_all(9)
	var pressed:=normal.duplicate() as StyleBoxFlat;pressed.bg_color=Color(0.14,0.37,0.40)
	var disabled:=normal.duplicate() as StyleBoxFlat;disabled.bg_color=Color(0.06,0.10,0.12);disabled.border_color=Color(0.17,0.24,0.26)
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("pressed",pressed);b.add_theme_stylebox_override("hover",pressed);b.add_theme_stylebox_override("disabled",disabled)
	b.pressed.connect(action);card.add_child(b);return b

func _toggle_pad_help()->void:
	gamepad_help=not gamepad_help
	_refresh()

func _journal()->Dictionary:
	if not is_instance_valid(visit) or not visit.has_method("get_view"):return {}
	var s:Variant=visit.call("get_view")
	return s if s is Dictionary else {}

func _refresh(relayout:bool=true)->void:
	var j:=_journal()
	var pending:bool=j.get("awaiting_continue",false)==true
	var has_saved:bool=j.get("has_saved",false)==true
	title.text="FLAMINGO LAND  •  OFFLINE PREVIEW" if startup else "PARK MENU  •  WALK PAUSED"
	for tab:String in tabs.keys():
		tabs[tab].disabled=tab==selected_tab
	for b:Button in buttons.values():b.hide()
	active_buttons.clear()
	match selected_tab:
		"visit":
			status.text="Checkpoint: "+str(j.get("checkpoint_name","Entrance"))+(" • saved visit ready" if pending else "")
			body.text="Continue a source-backed checkpoint or enter the park. Entrance keeps your journal; no save is deleted."
			buttons.continue.disabled=not (has_saved and j.get("can_resume",false)==true)
			buttons.resume.disabled=pending
			buttons.resume.text="ENTER PARK" if startup and not pending else "RESUME WALK"
			buttons.entrance.disabled=j.get("can_entrance",false)!=true
			buttons.save.disabled=pending or not is_instance_valid(visit)
			buttons.map.disabled=pending or not _has_world("request_park_map")
			buttons.journal.disabled=not _has_world("request_visit_journal")
			buttons.graphics.disabled=not _has_world("cycle_graphics_quality")
			buttons.graphics.text="GFX: "+str(park.call("quality_label")) if _has_world("quality_label") else "Graphics"
			active_buttons=[buttons.continue,buttons.resume,buttons.entrance,buttons.map,buttons.journal,buttons.graphics,buttons.save]
		"controls":
			status.text="Touch controls • all game-only"
			body.text="Left finger: move  |  Right finger: look\nWALK/RUN pace • MAP: existing model views\nVISIT: local checkpoint • OPERATOR: authored deck\nMENU or Android Back: pause walking\nDesktop: WASD, click look, P menu, Esc frees cursor"
			if gamepad_help:
				status.text="Controller • standard Godot button layout"
				body.text="Move/look: left/right sticks • L3 run\nStart menu • X map • Y visit\nD-pad menus • A select • B back\nMap: left pan / right pointer, A select\nA near ride: game-only action"
			buttons.pad_help.text="TOUCH / PC" if gamepad_help else "GAMEPAD"
			active_buttons=[buttons.graphics,buttons.pad_help]
			buttons.graphics.disabled=not _has_world("cycle_graphics_quality")
			buttons.graphics.text="GFX: "+str(park.call("quality_label")) if _has_world("quality_label") else "Graphics"
		"performance":
			status.text="Local diagnostics • this device/session only"
			var d:=diagnostic_report()
			var fps:float=d.fps
			body.text=("FPS: %.0f" % fps if fps>0 else "FPS: sampling") + "  |  Process: %.1f ms  |  Physics: %.1f ms\nGodot static heap: %.1f MiB (not total phone RAM)\nModels: actual %d/%d | scenery %d/%d | meshes %d\n" % [d.process_ms,d.physics_ms,d.static_heap_mib,d.models_loaded,d.models_available,d.scenic_loaded,d.scenic_available,d.mesh_instances+d.scenic_mesh_instances]
			if d.rendering_available:
				body.text+="Rendered draws: %d  |  Primitives: %d\n" % [d.draw_calls,d.primitives]
			else:body.text+="Rendering counters unavailable in headless mode.\n"
			body.text+="Quality: "+str(d.quality)+" • report contains no personal details"
			var test_available:=_velocity_test_present()
			buttons.copy.disabled=false;buttons.velocity_test.disabled=pending or not test_available
			buttons.velocity_test.text="VELOCITY TEST RIDE" if test_available else "TEST ASSETS UNAVAILABLE"
			active_buttons=[buttons.copy,buttons.velocity_test]
	for b in active_buttons:b.show()
	close_button.disabled=pending and startup
	footer.text=_message if not _message.is_empty() else ("Choose Continue or Entrance to preserve the previous visit." if pending else "Offline • actual-model preview • incomplete park")
	if relayout:_layout_for_view()

func _has_world(method:String)->bool:
	return is_instance_valid(park) and park.has_method(method)
func _choose_tab(tab:String)->void:
	selected_tab=tab;_message="";_refresh()

func _continue()->void:
	if is_instance_valid(visit) and bool(visit.resume_checkpoint()):close_menu()
	else:_message=str(_journal().get("feedback","Could not continue the checkpoint."));_refresh()
func _resume_walk()->void:
	if _journal().get("awaiting_continue",false)==true:return
	close_menu()
func _entrance()->void:
	if is_instance_valid(visit) and bool(visit.return_entrance()):close_menu()
	else:_message=str(_journal().get("feedback","Entrance unavailable."));_refresh()
# A public/source-only install has no private track/coach data. Do not save a
# checkpoint or switch into a test scene that is already known to be absent.
static func _velocity_test_present()->bool:
	for p:String in ["res://actual_assets/manifest.json","res://data/velocity_source_route.json","res://data/velocity_source_mounts.json"]:
		if not FileAccess.file_exists(p):return false
	for id:String in ["velocity_track","velocity_station","velocity_train"]:
		if not ResourceLoader.exists("res://actual_assets/"+id+".glb","PackedScene"):return false
	return true
func _velocity_test()->void:
	if not is_instance_valid(visit) or _journal().get("awaiting_continue",false)==true:return
	if not _velocity_test_present():
		_message="Local Velocity test assets unavailable.";_refresh();return
	if not visit.save_now():
		_message="Could not save your visit before the separate game test.";_refresh();return
	get_tree().change_scene_to_file("res://velocity_diagnostic.tscn")

func _save_visit()->void:
	if is_instance_valid(visit):visit.save_now();_message=str(_journal().get("feedback",""));_refresh()
func _open_map()->void:
	if _journal().get("awaiting_continue",false)==true or not _has_world("request_park_map"):return
	close_menu();park.call("request_park_map")
func _open_journal()->void:
	if not _has_world("request_visit_journal"):return
	close_menu();park.call("request_visit_journal")
func _cycle_graphics()->void:
	if is_instance_valid(player) and player.has_method("_cycle_quality"):player.call("_cycle_quality")
	elif _has_world("cycle_graphics_quality"):park.call("cycle_graphics_quality")
	_refresh()

## Actual engine monitors, no invented frame rate or phone memory. Rendering
## counters are omitted when the headless display server cannot render.
func diagnostic_report()->Dictionary:
	var loaded:=0;var available:=0;var meshes:=0
	if is_instance_valid(park):
		var actual:=park.get_node_or_null("ActualModels")
		if is_instance_valid(actual):
			var resident:Variant=actual.get("loaded_model_ids")
			var records:Variant=actual.get("records")
			var missing:Variant=actual.get("missing_model_ids")
			if resident is Array:loaded=resident.size()
			if records is Array:
				for row:Variant in records:
					if row is Dictionary and row.get("kind")=="authored_actual_recreation" and (not missing is Array or not missing.has(str(row.get("id","")))):available+=1
			var count:Variant=actual.get("mesh_instances")
			if count is int or count is float:meshes=maxi(0,int(count))
	var scenery:Dictionary={"available":0,"loaded":0,"pending":false,"mesh_instances":0,"triangles":0}
	if is_instance_valid(park):
		var preview:=park.get_node_or_null("ApproximateScenery")
		if is_instance_valid(preview) and preview.has_method("residency_report"):scenery=preview.residency_report()
	var render:=DisplayServer.get_name()!="headless"
	return {"schema":"flamingo-preview-local-diagnostics-v1","engine":Engine.get_version_info().get("string","Godot"),"os":OS.get_name(),"headless":not render,"viewport":[get_viewport().get_visible_rect().size.x,get_viewport().get_visible_rect().size.y],"fps":maxf(0.0,Performance.get_monitor(Performance.TIME_FPS)),"process_ms":maxf(0.0,Performance.get_monitor(Performance.TIME_PROCESS)*1000.0),"physics_ms":maxf(0.0,Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000.0),"static_heap_mib":maxf(0.0,Performance.get_monitor(Performance.MEMORY_STATIC)/1048576.0),"models_loaded":loaded,"models_available":available,"mesh_instances":meshes,"scenic_available":scenery.available,"scenic_loaded":scenery.loaded,"scenic_loading":scenery.pending,"scenic_mesh_instances":scenery.mesh_instances,"scenic_resident_triangles":scenery.triangles,"rendering_available":render,"draw_calls":int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)) if render else null,"primitives":int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)) if render else null,"quality":str(park.call("quality_label")) if _has_world("quality_label") else "unknown"}

func _copy_report()->void:
	var text:=JSON.stringify(diagnostic_report(),"",true)
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(text)
		_message="Local diagnostics copied." if DisplayServer.clipboard_get()==text else "Clipboard copy could not be verified."
	else:_message="Clipboard unavailable here; metrics remain visible."
	_refresh()

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
	if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var r:=view/screen
	return Vector4(clampf(safe.position.x*r.x,0,view.x*0.32),clampf(safe.position.y*r.y,0,view.y*0.32),clampf((screen.x-safe.end.x)*r.x,0,view.x*0.32),clampf((screen.y-safe.end.y)*r.y,0,view.y*0.32))

func _layout_for_view()->void:
	var v:=get_viewport().get_visible_rect().size
	if v.x<160 or v.y<160:v=Vector2(1280,720)
	layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func _text_rect(label:Label,width:float,y:float,x:float,font_size:int,lines:int)->float:
	label.add_theme_font_size_override("font_size",font_size)
	label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var h:=ceilf(label.get_theme_font("font").get_height(font_size)*lines+label.get_theme_constant("line_spacing")*maxi(0,lines-1))+2.0
	label.position=Vector2(x,y);label.size=Vector2(width,h)
	return h

func layout_for(view:Vector2,safe:Vector4)->void:
	_last_view=view;_last_safe=safe
	var scale:=clampf(minf(view.x,view.y)/720.0,0.68,1.2)
	var inset:=maxf(8.0,14.0*scale);var pad:=maxf(8.0,12.0*scale);var gap:=maxf(4.0,6.0*scale)
	var usable_w:=maxf(1.0,view.x-safe.x-safe.z-2*inset);var usable_h:=maxf(1.0,view.y-safe.y-safe.w-2*inset)
	var width:=minf(usable_w,670.0*scale);var inner:=maxf(1.0,width-2*pad)
	var bh:=maxf(48.0,54.0*scale);var cw:=maxf(68.0,85.0*scale)
	var y:=pad
	close_button.position=Vector2(width-pad-cw,y);close_button.size=Vector2(cw,bh);close_button.add_theme_font_size_override("font_size",maxi(12,roundi(16*scale)))
	_text_rect(title,inner-cw-gap,y,pad,maxi(14,roundi(21*scale)),2)
	y+=maxf(bh,title.size.y)+gap
	var tw:float=(inner-2*gap)/3.0
	var index:=0
	for id in ["visit","controls","performance"]:
		var b:Button=tabs[id]
		b.position=Vector2(pad+index*(tw+gap),y);b.size=Vector2(tw,bh);b.add_theme_font_size_override("font_size",maxi(11,roundi(15*scale)));index+=1
	y+=bh+gap
	y+=_text_rect(status,inner,y,pad,maxi(12,roundi(15*scale)),1)+gap
	# On narrow landscape keep the main menu compact; full controls/performance
	# text remains on dedicated tabs (no scroll trap).
	var body_lines:=2 if selected_tab=="visit" else (6 if selected_tab=="controls" else 6)
	if usable_h<340 and selected_tab=="visit":body_lines=1
	if usable_h<350 and selected_tab=="controls":body_lines=5
	y+=_text_rect(body,inner,y,pad,maxi(11,roundi(14*scale)),body_lines)+gap
	var cols:=3 if inner>=380.0*scale else 2
	if selected_tab=="visit" and usable_h<350 and inner>=300:cols=4
	var bw:float=(inner-float(cols-1)*gap)/float(cols)
	for i in range(active_buttons.size()):
		var b:=active_buttons[i]
		b.position=Vector2(pad+float(i%cols)*(bw+gap),y+floorf(float(i)/cols)*(bh+gap));b.size=Vector2(bw,bh);b.add_theme_font_size_override("font_size",maxi(10,roundi(15*scale if bw>106 else 12*scale)))
	var rows:=ceili(float(active_buttons.size())/cols)
	y+=rows*bh+maxi(0,rows-1)*gap+gap
	y+=_text_rect(footer,inner,y,pad,maxi(10,roundi(12*scale)),2 if usable_h>=340 else 1)+pad
	card.size=Vector2(width,y)
	card.position=Vector2(safe.x+inset+maxf(0.0,(usable_w-width)*0.5),safe.y+inset+maxf(0.0,(usable_h-y)*0.5))

func _button_at(p:Vector2)->Button:
	for b:Button in active_buttons+tabs.values()+[close_button]:
		if b.visible and not b.disabled and b.get_global_rect().has_point(p):return b
	return null
func _input(event:InputEvent)->void:
	if not opened:return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var b:=_button_at(event.position)
			if b!=null:touch_ids[event.index]=b
		elif touch_ids.has(event.index):
			var b:Button=touch_ids[event.index];touch_ids.erase(event.index)
			if not event.canceled and not b.disabled and b.visible and b.get_global_rect().has_point(event.position):b.pressed.emit()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag or (event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION):get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if not close_button.disabled:close_menu()
		get_viewport().set_input_as_handled()
func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened and not close_button.disabled:
		# Existing-menu activation and overlay closure share the same one-event claim.
		if is_instance_valid(park) and park.has_method("claim_android_back") and not bool(park.call("claim_android_back")):return
		close_menu()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:touch_ids.clear()
