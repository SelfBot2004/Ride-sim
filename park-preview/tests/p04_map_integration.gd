extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var player:Node=w.player
	player.map_button.pressed.emit()
	assert(is_instance_valid(w.park_map_panel))
	var panel:Node=w.park_map_panel
	assert(panel.opened and player.map_open and player.park_map_modal)
	assert(not player.begin_touch(3,Vector2(100,200)))
	var nav:Dictionary={}
	for v in panel.candidates:
		if v.id=="navigator":nav=v;break
	assert(not nav.is_empty() and nav.available)
	var route_ids:Array[String]=[]
	for r in panel.canvas.authored_routes:route_ids.append(str(r.id))
	assert(route_ids.has("navigator_queue") and route_ids.has("hub_west_plaza"))
	panel.selected="navigator"
	panel._update_selection()
	assert(not panel.travel_button.disabled)
	panel.travel_button.pressed.emit()
	assert(not panel.opened and not player.map_open and not player.park_map_modal)
	assert(Vector2(player.position.x,player.position.z).distance_to(nav.point)<0.01)
	var expected:Vector2=(nav.look-nav.point).normalized()
	assert(Vector2(-player.global_basis.z.x,-player.global_basis.z.z).normalized().dot(expected)>0.99)
	player.map_button.pressed.emit()
	assert(panel.opened and player.map_open)
	panel.close_button.pressed.emit()
	assert(not panel.opened and not player.map_open)
	print("P04_MAP_MAIN_PASS valid candidate count=",panel.candidates.size(), " Navigator route trace=",panel.canvas.authored_routes.size())
	quit()
