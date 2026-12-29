extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete)
	assert(w.request_park_map())
	var panel:Node=w.park_map_panel
	panel.toolbar[3].pressed.emit()
	assert(panel.directory_open)
	var entries:Dictionary={}
	for r in panel.directory_rows:entries[r.id]=r
	for id in ["navigator","velocity","cliff-hanger","flamingo-1","kumali","mumbo-jumbo"]:assert(entries.has(id))
	for id in ["navigator","velocity","cliff-hanger","flamingo-1"]:assert(entries[id].available,"Expected admitted game viewpoint "+id)
	for id in ["kumali","mumbo-jumbo"]:assert(not entries[id].available, "No invented destination "+id)
	assert(entries.has("hub_west_plaza") and entries.has("entrance"))
	var initial:Vector3=w.player.position
	var nav_index:=-1
	for i in range(panel.directory_rows.size()):
		if panel.directory_rows[i].id=="navigator":nav_index=i;break
	assert(nav_index>=0)
	panel.directory_page=nav_index/panel.canvas.rows_per_page()
	panel._sync_directory()
	var row_i:int=nav_index%int(panel.canvas.rows_per_page())
	var hit:=Vector2(25,panel.canvas.DIR_HEADER+row_i*panel.canvas.DIR_ROW+20)
	panel._select_at(hit)
	assert(not panel.directory_open and panel.selected=="navigator")
	assert(w.player.position==initial and not panel.travel_button.disabled)
	panel.toolbar[3].pressed.emit()
	panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	assert(panel.opened and not panel.directory_open)
	print("P11_DIRECTORY_MAIN_PASS ",entries.size()," exact mapped / admitted entries, no travel on selection")
	quit()
