extends SceneTree
const SESSION=preload("res://scripts/visit_session.gd")
const ACTUAL_NAV="res://actual_assets/navigator.glb"
var checks:=0
var failures:=0
var path:="user://p08_menu_test.json"
func check(ok:bool,desc:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",desc)
func _initialize()->void:call_deferred("_run")
func tap(panel:CanvasLayer,b:Button,canceled:bool=false)->void:
	var e:=InputEventScreenTouch.new();e.index=8;e.position=b.get_global_rect().get_center();e.pressed=true;panel._input(e);e.pressed=false;e.canceled=canceled;panel._input(e)
func player_tap(p:CharacterBody3D,b:Button)->void:
	var e:=InputEventScreenTouch.new();e.index=9;e.position=b.get_global_rect().get_center();e.pressed=true;p._input(e);e.pressed=false;p._input(e)
func _run()->void:
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	root.size=Vector2i(1280,720)
	var w:Node=(load("res://main.tscn")as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	await process_frame
	check(w.boot_complete and is_instance_valid(w.visit_session),"actual P07 World source-only boot")
	w.visit_session.set_physics_process(false)
	w.visit_session.save_path=path
	w.visit_session.awaiting_continue=false
	var p:CharacterBody3D=w.player
	var l:Node=w.layers["ActualModels"];l._test_mode=true
	check(p.action_buttons.size()==6 and is_instance_valid(p.menu_button),"existing six HUD buttons retained + separate menu")
	check(w.request_pause_menu(false,true),"offline startup menu opens")
	var menu:CanvasLayer=w.pause_menu
	check(menu.opened and p.operator_modal and not p.begin_touch(11,Vector2(100,300)),"menu blocks walking during startup")
	check(menu.buttons.continue.disabled and not menu.buttons.resume.disabled,"fresh visit offers entrance/enter not nonexistent save")
	var before:=p.position
	tap(menu,menu.buttons.resume,true)
	check(menu.opened,"cancelled Enter ignored")
	tap(menu,menu.buttons.resume)
	check(not menu.opened and not p.operator_modal and p.position.is_equal_approx(before),"first Enter resumes walk without teleport")
	# Touch access is separate from existing six bottom actions.
	player_tap(p,p.menu_button)
	check(menu.opened and p.operator_modal,"separate HUD MENU touch opens actual World menu")
	check(not w.request_park_map() or not is_instance_valid(w.park_map_panel) or not w.park_map_panel.opened,"menu cannot overlap actual map direct request")
	check(not w.request_visit_journal(),"menu blocks journal direct overlap")
	# Actual local Visit save; no reset/delete controls exposed.
	w.visit_session.state.walk_m=7.5
	tap(menu,menu.buttons.save)
	check(FileAccess.file_exists(path) and w.visit_session.has_saved and "saved" in menu._message.to_lower(),"Save writes actual Visit journal")
	check(not menu.buttons.has("delete") and not menu.buttons.has("reset_save"),"no destructive save controls")
	tap(menu,menu.tabs.controls)
	check(menu.selected_tab=="controls" and "Left finger" in menu.body.text and "Android Back" in menu.body.text,"clear actual controls tab")
	tap(menu,menu.tabs.performance)
	var d:Dictionary=menu.diagnostic_report()
	check(menu.buttons.velocity_test.disabled==not menu._velocity_test_present(),"Velocity test entry is disabled if private source resources are absent")
	check(d.schema=="flamingo-preview-local-diagnostics-v1" and d.headless and d.draw_calls==null and d.primitives==null,"headless diagnostics do not fabricate render stats")
	check(d.fps>=0 and d.process_ms>=0 and d.physics_ms>=0 and d.models_available==l.records.size(),"actual local monitor data")
	check(not d.has("user_id") and not d.has("path") and not d.has("location"),"no personal or filesystem information in diagnostic report")
	var scenic:Node=w.get_node("ApproximateScenery")
	var sd:Dictionary=scenic.residency_report()
	check(d.scenic_available==sd.available and d.scenic_loaded==sd.loaded and d.scenic_loading==sd.pending and d.scenic_mesh_instances==sd.mesh_instances and d.scenic_resident_triangles==sd.triangles,"copied diagnostics accurately report separate scenic asset residency")
	tap(menu,menu.buttons.copy)
	check(not menu._message.is_empty(),"copy result reports actual clipboard state")
	tap(menu,menu.tabs.visit)
	var quality:String=w.quality_label()
	tap(menu,menu.buttons.graphics)
	check(w.quality_label()!=quality and p.quality_button.text.ends_with(w.quality_label()),"menu cycles actual graphic preset and existing HUD label")
	# All tabs at mobile safe-area dimensions; real Control rectangles measured.
	for sample in [[Vector2(1280,720),Vector4(22,16,26,20)],[Vector2(1560,720),Vector4(78,0,50,24)],[Vector2(390,844),Vector4(10,48,10,34)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		var view:Vector2=sample[0];var safe:Vector4=sample[1]
		var allowed:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		p.layout_hud_for(view,safe)
		var mr:Rect2=p.menu_button.get_global_rect()
		var joystick:=Rect2(p.stick.centre-Vector2.ONE*p.stick.radius,Vector2.ONE*p.stick.radius*2)
		check(allowed.encloses(mr) and mr.size.y>=47.99 and not mr.intersects(joystick),"separate MENU fits safe area above joystick "+str(view))
		for b in p.action_buttons:check(not mr.intersects(b.get_global_rect()),"MENU avoids existing bottom controls")
		for tab in ["visit","controls","performance"]:
			menu._choose_tab(tab);menu.layout_for(view,safe)
			var card:Rect2=menu.card.get_global_rect()
			check(allowed.encloses(card),"menu card in safe area "+str(view)+" "+tab)
			var all:Array=menu.active_buttons+menu.tabs.values()+[menu.close_button]
			for i in range(all.size()):
				var r:Rect2=all[i].get_global_rect()
				check(card.encloses(r) and r.size.y>=47.99,"menu touch target fits "+tab)
				for j in range(i+1,all.size()):check(not r.intersects(all[j].get_global_rect()),"menu controls nonoverlap")
			print("MENU_LAYOUT ",view," ",tab," ",card)
	menu._choose_tab("visit")
	tap(menu,menu.buttons.map)
	check(not menu.opened and w.park_map_panel.opened and p.park_map_modal,"menu opens existing map after closing itself")
	w.park_map_panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	p._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not w.park_map_panel.opened and not menu.opened,"one Android Back closes map, never reopens menu")
	OS.delay_msec(260)
	p._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(menu.opened,"subsequent exploration Back opens menu")
	# This is the next independent Back gesture, not another callback in the same Android broadcast.
	await process_frame
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST);p._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not menu.opened and not p.operator_modal,"one Android Back closes menu without reopening")
	w.request_pause_menu()
	tap(menu,menu.buttons.journal)
	check(not menu.opened and w.visit_panel.opened,"menu opens actual Visit Journal exclusively")
	w.visit_panel.close_panel()
	# Reopen saved state on actual source-only World: no silent save overwrite.
	var saved:=SESSION.new();saved.save_path=path;w.add_child(saved);saved.configure(w,p,l,w.terrain,w.spawn);saved.set_physics_process(false)
	w.visit_session=saved
	check(saved.has_saved and saved.awaiting_continue and is_equal_approx(float(saved.state.walk_m),7.5),"saved visit journal survives cold reload")
	w.request_pause_menu(false,true)
	check(menu.buttons.resume.disabled and menu.close_button.disabled and not menu.buttons.continue.disabled,"startup pending save requires explicit Continue or Entrance")
	menu._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(menu.opened and saved.awaiting_continue,"Back cannot accidentally discard pending saved visit")
	tap(menu,menu.buttons.continue)
	check(not menu.opened and not saved.awaiting_continue and is_equal_approx(float(saved.state.walk_m),7.5),"Continue source-backed checkpoint preserves journal")
	w.request_pause_menu()
	tap(menu,menu.buttons.entrance)
	check(not menu.opened and is_equal_approx(float(saved.state.walk_m),7.5),"Entrance preserves Visit journal")
	# Actual Navigator controller and authored asset: menu freezes auto-advance
	# without mutating game controller state; existing operator modal rejects menu.
	var packed:PackedScene=load(ACTUAL_NAV)
	check(packed!=null,"actual authored Navigator model parsed")
	if packed!=null:
		var asset:=packed.instantiate();l.add_child(asset);w._model_loaded("navigator",asset)
		check(is_instance_valid(w.navigator_controller),"actual Navigator controller bound")
		if is_instance_valid(w.navigator_controller):
			var ctrl:Node=w.navigator_controller
			ctrl.auto_advance=false;ctrl.request_load();ctrl.advance_simulation(1.0);ctrl.request_start();ctrl.advance_simulation(0.5);ctrl.auto_advance=true
			w.request_pause_menu()
			var elapsed:float=ctrl.elapsed_sec
			for i in range(5):await process_frame
			check(not ctrl.auto_advance and ctrl.get_snapshot().state=="RUNNING" and is_equal_approx(ctrl.elapsed_sec,elapsed),"menu freezes actual visual timeline without changing controller state")
			p.position=Vector3(-35.955486,1.700468,-51.797352)
			w.request_operator()
			check(not is_instance_valid(w.navigator_panel) or not w.navigator_panel.opened,"direct actual operator request cannot overlap menu")
			menu.close_menu()
			check(ctrl.auto_advance and ctrl.get_snapshot().state=="RUNNING","menu close restores prior auto-advance")
			ctrl.auto_advance=false
			p.position=Vector3(-35.955486,1.700468,-51.797352)
			w.request_operator()
			check(is_instance_valid(w.navigator_panel) and w.navigator_panel.opened and not w.request_pause_menu(),"active actual operator blocks menu overlap")
			w.navigator_panel.close_panel()
			ctrl.request_stop();ctrl.request_reset()
	for suffix in ["",".bak",".tmp"]:
		if FileAccess.file_exists(path+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(path+suffix))
	print("P08_PAUSE_MENU_TEST ",JSON.stringify({"checks":checks,"failures":failures,"diagnostics":"actual local engine monitors; headless render omitted"}))
	quit(1 if failures else 0)
