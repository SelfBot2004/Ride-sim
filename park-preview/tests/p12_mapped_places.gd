extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete and w.request_park_map())
	var p:Node=w.park_map_panel
	assert(p.place_rows.size()==87,"Exact native OSM source inventory")
	assert(p.canvas.places.is_empty(),"Default map avoids clutter")
	p.toolbar[3].pressed.emit()
	assert(p.directory_open and p.place_category=="rides")
	var counts={"zoo":23,"food":23,"shops":12,"facilities":7,"other":22}
	var names:Dictionary={}
	for category in ["zoo","food","shops","facilities","other"]:
		p.toolbar[2].pressed.emit()
		assert(p.place_category==category and p.directory_page==0)
		assert(p.directory_rows.size()==counts[category])
		assert(p.canvas.places.size()==counts[category])
		for row in p.directory_rows:
			assert(not row.available and row.candidate=="" and row.is_place)
			names[row.id]=row.name
	assert(names.size()==87 and names.get("way/1444847984")=="Saki Monkey")
	assert(names.get("node/8149901536")=="Zoo Shop")
	assert(names.get("way/875606198")=="The Diner")
	assert(not names.has("way/189087345"),"Laser tag excluded")
	p.toolbar[2].pressed.emit()
	assert(p.place_category=="rides")
	p.toolbar[2].pressed.emit()
	assert(p.place_category=="zoo")
	var i:=-1
	for k in range(p.directory_rows.size()):
		if p.directory_rows[k].id=="way/1444847984":i=k;break
	assert(i>=0)
	var initial:Vector3=w.player.position
	p._select_directory(i)
	assert(not p.directory_open and p.selected_place=="way/1444847984")
	assert(p.travel_button.disabled and p.travel_button.text=="MAP ONLY")
	assert(w.player.position==initial)
	assert("Saki Monkey" in p.status.text)
	p._select_at(p.canvas.screen_from_world(p._mapped_place(p.selected_place).point))
	assert(p.selected_place=="way/1444847984" and p.travel_button.disabled)
	p.toolbar[3].pressed.emit();p._back_action()
	assert(p.opened and not p.directory_open)
	p._back_action()
	assert(not p.opened)
	print("P12_PLACES_PASS 87 source entries / 44 outlines / 5 categories, no automatic travel")
	quit()
