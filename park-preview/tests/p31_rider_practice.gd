extends SceneTree
var checks:=0
var failures:=0
func check(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func tap(panel:CanvasLayer,button:Button,canceled:bool=false)->void:
	var e:=InputEventScreenTouch.new();e.index=4;e.position=button.get_global_rect().get_center();e.pressed=true;panel._input(e);e.pressed=false;e.canceled=canceled;panel._input(e)
func step(p:CanvasLayer,stage:String,recommend:String)->void:
	var view:Dictionary=p.practice.get_view(p.controller.get_snapshot())
	check(view.stage==stage,"stage "+stage)
	check(str(view.recommended)==recommend,"recommend "+recommend)
	check(p._rider_raw.contains(str(view.hint)),"actual rider hint "+stage)
	check(p.rider_label.text.replace("\n"," ").contains(str(view.hint).replace("  "," ")),"visible text "+stage)
	var style:StyleBox=p.rider_action.get_theme_stylebox("normal")
	check(style==(p._rider_highlight_style if not recommend.is_empty() else p._rider_normal_style),"actual style "+stage)
func advance(p:CanvasLayer,seconds:float)->void:
	p.controller.advance_simulation(seconds);p._refresh_snapshot()
func _run()->void:
	root.size=Vector2i(1280,720)
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	await process_frame
	w.visit_session.set_physics_process(false)
	w.visit_session.awaiting_continue=false
	w.layers["ActualModels"]._test_mode=true
	var asset:Node=(load("res://actual_assets/navigator.glb") as PackedScene).instantiate()
	w.layers["ActualModels"].add_child(asset);w._model_loaded("navigator",asset)
	var c:Node=w.navigator_controller;c.auto_advance=false
	var p:=CanvasLayer.new();p.set_script(load("res://scripts/navigator_operator_panel.gd"))
	w.add_child(p);w.navigator_panel=p
	w.player.position=Vector3(-35.955486,1.700468,-51.797352)
	w.request_operator()
	check(p.opened and w.player.operator_modal,"operator opens")
	tap(p,p.rider_button)
	check(p.rider_open and p.rider_label.text.count("\n")==1 and p.rider_action.get_theme_stylebox("normal")==p._rider_normal_style,"ordinary game POV unchanged")
	tap(p,p.rider_back);tap(p,p.practice_button);tap(p,p.rider_button)
	check(p.rider_open,"practice seat view opens")
	step(p,"LOAD","load")
	var orig:Vector3=w.player.position
	tap(p,p.rider_action,true);step(p,"LOAD","load")
	tap(p,p.rider_action);step(p,"WAIT_READY","")
	advance(p,1.0);step(p,"PLAY","start")
	tap(p,p.rider_action);step(p,"PAUSE","stop")
	advance(p,0.75);tap(p,p.rider_action);step(p,"RESUME","start")
	for spec in [[Vector2(2340,1080),Vector4(80,0,100,48)],[Vector2(780,360),Vector4(30,0,30,18)],[Vector2(360,780),Vector4(0,28,0,28)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		p.layout_for(spec[0],spec[1])
		var allowed:=Rect2(Vector2(spec[1].x,spec[1].y),spec[0]-Vector2(spec[1].x+spec[1].z,spec[1].y+spec[1].w))
		var br:Rect2=p.rider_banner.get_global_rect()
		check(allowed.encloses(br),"banner safe "+str(spec[0]))
		check(p.rider_label.text.replace("\n"," ").contains("4/5  Resume the paused visual clip.".replace("  "," ")),"complete hint on compact display")
		for b:Button in [p.rider_previous,p.rider_next,p.rider_action,p.rider_back]:
			var box:Rect2=b.get_global_rect()
			check(br.encloses(box) and box.size.x>=48 and box.size.y>=48 and not box.intersects(p.rider_label.get_global_rect()),"safe rider buttons "+str(spec[0]))
	p.layout_for(Vector2(1280,720),Vector4.ZERO)
	tap(p,p.rider_action);step(p,"FINISH","")
	advance(p,20);step(p,"UNLOAD","unload")
	tap(p,p.rider_action)
	check(p.practice.runs==1 and p._rider_raw.contains("Practice complete"),"completed full practice in rider POV")
	check(w.player.position==orig,"player position unchanged")
	tap(p,p.rider_back);tap(p,p.practice_button);tap(p,p.rider_button)
	check(not p.practice.enabled and not p._rider_raw.contains("Practice") and p.rider_action.get_theme_stylebox("normal")==p._rider_normal_style,"practice off restores normal banner")
	w._model_unloading("navigator",asset)
	check(not p.opened and not p.rider_open and root.get_camera_3d()==w.player.camera,"unload restores player camera")
	print("P31_RIDER_PRACTICE ",JSON.stringify({"checks":checks,"failures":failures,"runs":p.practice.runs}))
	quit(1 if failures else 0)
