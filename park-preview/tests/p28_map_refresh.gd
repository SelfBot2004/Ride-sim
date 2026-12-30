extends SceneTree
var checks:=0
var fails:=0
var draws:=0
var rows:Array=[]
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:fails+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1280,720)
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var l:Node=w.layers["ActualModels"];l._test_mode=true
	w.player.set_physics_process(false);w.visit_session.set_physics_process(false)
	ck(w.boot_complete and w.request_park_map(),"actual P27 world and map boot")
	var m:Node=w.park_map_panel
	m.set_process(false)
	m.canvas.draw.connect(func():draws+=1)
	await process_frame;await process_frame
	ck(m.canvas.holiday_outline_lines.size()==7364 and m.canvas.authored_routes.size()==11,"all existing map source geometry and routes loaded")
	for directory:bool in [false,true]:
		if directory!=m.directory_open:m._toggle_directory()
		if directory:
			m.place_category="rides";m._update_selection()
		await process_frame;await process_frame
		for i:int in range(20):m._process(.5)
		var old:int=m.model_refresh_passes
		var start:=Time.get_ticks_usec()
		for i:int in range(500):m._process(.5)
		var idle_usec:=Time.get_ticks_usec()-start
		ck(m.model_refresh_passes==old,"500 stationary polls skip rebuild "+str(directory))
		var before:=draws
		for i:int in range(20):
			m._process(.5)
			await process_frame
		ck(draws==before,"20 stationary polls no redundant canvas draw "+str(directory))
		var start_force:=Time.get_ticks_usec()
		for i:int in range(500):m._refresh_models()
		var forced_usec:=Time.get_ticks_usec()-start_force
		ck(m.model_refresh_passes==old+500,"forced path still fully recomputes")
		ck(idle_usec<forced_usec,"actual CPU time lower than identical forced polls "+str(directory))
		rows.append({"directory":directory,"stationary_500_usec":idle_usec,"forced_500_usec":forced_usec,"stationary_draws_20_polls":draws-before,"route_rows":m.canvas.authored_routes.size(),"caravan_outline_vertices":m.canvas.holiday_outline_lines.size(),"directory_rows":m.directory_rows.size()})
		await process_frame;await process_frame
	# Real residency transitions remain visible within one poll.
	var available0:int=m.available_ids.size()
	var old:int=m.model_refresh_passes
	var row:Dictionary={}
	for v:Dictionary in l.records:
		if v.id=="paving":row=v;break
	ck(not row.is_empty(),"existing paving source row")
	l._instantiate(row,load(row.path))
	m._process(.5)
	ck(m.model_refresh_passes==old+1 and m.loaded_ids.has("paving") and "1 loaded" in m.progress.text,"real load reflected in next poll")
	old=m.model_refresh_passes
	l._unload("paving")
	m._process(.5)
	ck(m.model_refresh_passes==old+1 and not m.loaded_ids.has("paving") and "0 loaded" in m.progress.text,"real unload reflected in next poll")
	await process_frame
	# Failure list transition suppresses affected route and recovers on restoration.
	var route0:int=m.canvas.authored_routes.size()
	old=m.model_refresh_passes
	l.missing_model_ids.append("navigator");m._process(.5)
	ck(m.model_refresh_passes==old+1 and m.missing_ids.has("navigator") and m.available_ids.size()==available0-1 and m.canvas.authored_routes.size()<route0,"missing source suppresses dependent guides")
	l.missing_model_ids.erase("navigator");m._process(.5)
	ck(m.available_ids.size()==available0 and m.canvas.authored_routes.size()==route0,"restored model re-admits source guides")
	# Manifest record membership is also part of the exact polled state.
	old=m.model_refresh_passes
	var saved:Array=l.records.duplicate()
	l.records.erase(row);m._process(.5)
	ck(m.model_refresh_passes==old+1 and not m.available_ids.has("paving"),"record removal invalidates map")
	l.records.assign(saved);m._process(.5)
	ck(m.available_ids.has("paving") and m.canvas.authored_routes.size()==route0,"record restoration refreshes map")
	# Camera/player test placement only; actual action below must not move player.
	var pos:Vector3=w.player.position
	w.player.position.x+=.50
	old=m.model_refresh_passes;m._process(.5)
	ck(m.model_refresh_passes==old+1 and m.canvas.player_xz==Vector2(w.player.position.x,w.player.position.z),"player marker updates after actual xz change")
	w.player.position=pos;m._process(.5)
	# Existing direct UI draw still works while periodic poll is idle.
	if m.directory_open:m._toggle_directory()
	await process_frame;await process_frame
	var draw_before:=draws
	m._zoom_button(1.333333)
	await process_frame;await process_frame
	ck(draws>draw_before,"direct map zoom still redraws")
	# Directory category/page/touch selection retain direct behavior.
	m._toggle_directory()
	m.place_category="rides";m._update_selection()
	ck(m.canvas.directory_open and not m.directory_rows.is_empty(),"directory direct controls")
	m._toggle_directory()
	var found:=false
	for k:int in range(40):
		m._next_view()
		if m.selected=="entrance_inner_walk":found=true;break
	ck(found and m.travel_button.text=="GUIDE WALK" and not m.travel_button.disabled,"existing P26 voluntary route selection retained")
	var before_pos:Vector3=w.player.position
	m._travel()
	ck(not m.opened and w.player.position==before_pos and is_instance_valid(w.entrance_walk_guide) and w.entrance_walk_guide.inner_mode,"existing route action no teleport")
	w.close_entrance_walk_guide()
	ck(w.request_park_map(),"reopen revalidates source map")
	ck(m.canvas.authored_routes.size()==route0 and m.canvas.holiday_outline_lines.size()==7364,"all source markers retained after reopen")
	w.close_park_map();ck(not w.player.map_open and not m.opened,"close restores walking")
	print("P28_MAP_REFRESH_", "PASS" if fails==0 else "FAIL"," checks=",checks," fails=",fails," samples=",JSON.stringify(rows))
	quit(1 if fails else 0)
