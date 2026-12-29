extends SceneTree
## Run headlessly from preview directory: godot --headless --path . --script tests/player_touch_test.gd
var failures: Array[String] = []
var player: CharacterBody3D
class FakeTerrain extends Node3D:
	func height_at(x: float, z: float) -> float:
		return 0.0 if absf(x) < 30.0 and absf(z) < 30.0 else NAN
func check(ok: bool, caption: String) -> void:
	if not ok:
		failures.append(caption)
		push_error(caption)
class FakeWorld extends Node3D:
	var available := false
	var requests := 0
	func operator_available() -> bool:
		return available
	func request_operator() -> void:
		requests += 1
	func preview_destinations() -> Array[Dictionary]:
		return [{"name": "Test district", "position": Vector3(10.0, 2.0, 10.0)}, {"name":"Outside", "position": Vector3(31.0, 0.0, 0.0)}]
func _initialize() -> void:
	call_deferred("_run")
func _run() -> void:
	var world := FakeWorld.new()
	world.name = "World"
	root.add_child(world)
	var terrain := FakeTerrain.new()
	terrain.name = "Terrain"
	world.add_child(terrain)
	var floor_body := StaticBody3D.new()
	var floor_shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60.0, 1.0, 60.0)
	floor_shape.shape = box
	floor_body.position.y = -0.5
	floor_body.add_child(floor_shape)
	terrain.add_child(floor_body)
	var controller := load("res://scripts/player.gd")
	player = CharacterBody3D.new()
	player.set_script(controller)
	player.position = Vector3(0.0, 0.15, 0.0)
	world.add_child(player)
	await process_frame
	check(player.get_node("BodyCapsule").position.y > 0.8, "feet origin capsule")
	check(player.get_node("PlayerCamera").position.y > 1.5, "camera above ground")
	var size: Vector2 = root.get_visible_rect().size
	# Regress the P01 oversized-info-card render using actual Control rects after
	# multiple scene frames; then run the same layout with portrait safe margins.
	for i in range(4):
		await process_frame
	check(not player.help_expanded and player.message_panel.size.y < size.y * 0.25, "initial default compact info card does not fill screen")
	check(not player.operator_button.visible, "operator hidden when authentic asset unavailable")
	for sample in [[Vector2(1280,720),Vector4(60,20,36,28)], [Vector2(360,800),Vector4(12,34,12,25)]]:
		var sample_size: Vector2 = sample[0]
		var insets: Vector4 = sample[1]
		var allowed := Rect2(Vector2(insets.x,insets.y), sample_size - Vector2(insets.x+insets.z,insets.y+insets.w))
		player.layout_hud_for(sample_size,insets)
		await process_frame
		var compact: Rect2 = player.message_panel.get_global_rect()
		check(allowed.encloses(compact) and compact.size.y < sample_size.y * 0.25, "portrait/landscape info card compact and inside safe area")
		check(not player.instruction_label.visible and player.credits_label.visible, "compact mode hides only instructions")
		var panel_bounds := Rect2(Vector2.ZERO,player.message_panel.size)
		check(panel_bounds.encloses(player.headline.get_rect()) and panel_bounds.encloses(player.position_label.get_rect()) and panel_bounds.encloses(player.credits_label.get_rect()), "compact labels all fit panel")
		player.help_expanded = true
		player.layout_hud_for(sample_size,insets)
		await process_frame
		var expanded: Rect2 = player.message_panel.get_global_rect()
		check(allowed.encloses(expanded) and expanded.size.y > compact.size.y and expanded.size.y < sample_size.y * 0.45, "expanded info remains compact in safe area")
		check(player.instruction_label.visible and "ODbL 1.0" in player.credits_label.text.replace("\n", " ") and "OGL v3.0" in player.credits_label.text.replace("\n", " "), "expanded controls and license details accessible")
		var joy := Rect2(player.stick.centre-Vector2.ONE*player.stick.radius,Vector2.ONE*player.stick.radius*2)
		for button in player.action_buttons:
			var bounds: Rect2 = button.get_global_rect()
			check(allowed.encloses(bounds) and bounds.size.y >= 48.0 and not joy.intersects(bounds), "safe-area action controls do not overlap joystick")
		player.help_expanded = false
		player.layout_hud_for(sample_size,insets)
		await process_frame
		check(player.message_panel.size.y <= compact.size.y+1.0, "info shrinks after toggle")
		print("HUD ",sample_size," compact ",compact.size," expanded ",expanded.size)
	player._layout_hud()
	var a := Vector2(size.x * 0.2, size.y * 0.5)
	var b := Vector2(size.x * 0.8, size.y * 0.5)
	check(player.begin_touch(2, a), "movement finger accepted")
	check(player.begin_touch(8, b), "look finger accepted")
	check(not player.begin_touch(3, a), "movement cannot be stolen")
	check(not player.begin_touch(4, b), "look cannot be stolen")
	check(player.update_touch(2, a + Vector2(0.0, -200.0), Vector2(0.0, -200.0)), "movement drag processed")
	check(player.move_axis.y < -0.98, "upward movement normalized")
	check(player.update_touch(8, b + Vector2(0.0, -10000.0), Vector2(10.0, -10000.0)), "look drag processed")
	check(is_equal_approx(player.look_pitch, 1.45), "pitch clamped")
	check(not player.end_touch(99), "unrelated release ignored")
	check(player.end_touch(8) and player.movement_finger == 2, "independent touch release")
	player.rotation.y = 0.0
	for i in range(40):
		await physics_frame
	check(player.position.z < -0.4, "player moves forward on mock collision")
	check(player.end_touch(2) and player.move_axis == Vector2.ZERO, "movement release clears input")
	var padded: Vector4 = controller.safe_margins_for(Vector2(1000.0, 500.0), Vector2(2000.0,1000.0), Rect2(100.0,50.0,1800.0,850.0))
	check(padded.is_equal_approx(Vector4(50,25,50,50)), "safe-area viewport conversion")
	check(controller.safe_margins_for(Vector2(1000,500), Vector2.ZERO, Rect2()) == Vector4.ZERO, "headless unsupported safe area fallback")
	var walk_before: bool = player.sprint_locked
	player.sprint_button.pressed.emit()
	check(player.sprint_locked != walk_before, "sprint toggle")
	player.position = Vector3(7.0, 5.0, 1.0)
	player.reset_button.pressed.emit()
	check(player.position.is_equal_approx(Vector3(0.0,0.15,0.0)), "reset restores root-selected feet spawn")
	player.position = Vector3(31.0, 0.15, 0.0)
	await physics_frame
	await physics_frame
	check(absf(player.position.x) < 0.02, "out-of-bounds respawn")
	# Exercise actual Godot InputEvent types and dispatch path, not only helper methods.
	var t := InputEventScreenTouch.new()
	t.index = 5
	t.position = a
	t.pressed = true
	player._input(t)
	check(player.movement_finger == 5, "InputEventScreenTouch movement press")
	var d := InputEventScreenDrag.new()
	d.index = 5
	d.position = a + Vector2(200.0, 0.0)
	d.relative = Vector2(200.0, 0.0)
	player._input(d)
	check(player.move_axis.x > 0.98, "InputEventScreenDrag movement")
	var tap := InputEventScreenTouch.new()
	tap.index = 10
	tap.position = player.sprint_button.get_global_rect().get_center()
	tap.pressed = true
	var old_sprint: bool = player.sprint_locked
	player._input(tap)
	tap.pressed = false
	player._input(tap)
	check(player.sprint_locked != old_sprint and player.movement_finger == 5, "secondary finger taps run while moving")
	t.pressed = false
	player._input(t)
	check(player.movement_finger == -1 and player.move_axis.is_zero_approx(), "InputEventScreenTouch movement release")
	tap.index = 11
	tap.pressed = true
	player._input(tap)
	var before_cancel: bool = player.sprint_locked
	tap.pressed = false
	tap.canceled = true
	player._input(tap)
	check(player.sprint_locked == before_cancel, "cancelled button touch ignored")
	for button in player.action_buttons:
		var rect: Rect2 = button.get_global_rect()
		check(Rect2(Vector2.ZERO,size).encloses(rect) and rect.size.y >= 48.0, "action button fits viewport with minimum touch height")
	var key := InputEventKey.new()
	key.keycode = KEY_R
	key.pressed = true
	player.position = Vector3(3.0, 0.15, 0.0)
	player._input(key)
	check(player.position.is_equal_approx(Vector3(0.0,0.15,0.0)), "keyboard reset")
	var other := Button.new()
	other.position = b
	other.size = Vector2(80.0, 50.0)
	root.add_child(other)
	player.register_touch_exclusion(other)
	var ext := InputEventScreenTouch.new()
	ext.index = 13
	ext.position = b + Vector2(10.0, 10.0)
	ext.pressed = true
	player._input(ext)
	check(player.look_finger == -1, "registered checkpoint UI touch not stolen")
	player.map_button.pressed.emit()
	await process_frame
	check(player.map_open and player.map_buttons.size() == 3, "map populated from parent destination API")
	check(player.map_buttons[1].disabled, "out of terrain destination disabled")
	check(not player.begin_touch(15,a), "map modal does not start movement")
	player.map_buttons[0].pressed.emit()
	check(not player.map_open and player.position.is_equal_approx(Vector3(10.0,0.15,10.0)), "map teleport snaps to valid terrain and closes")
	check(not player.teleport_destination(Vector3(100,0,0)), "invalid direct teleport refused")
	player.reset_button.pressed.emit()
	check(player.position.is_equal_approx(Vector3(0.0,0.15,0.0)), "map teleport preserves entrance reset")
	world.available = true
	for i in range(20):
		await physics_frame
	check(player.operator_button.visible, "operator visible only on availability")
	player.operator_button.pressed.emit()
	check(world.requests == 1, "optional interface requests root operator")
	player.set_operator_modal(true)
	check(not player.operator_button.visible and not player.begin_touch(55,a), "operator modal suspends touch locomotion")
	player.set_operator_modal(false)
	check(player.operator_button.visible, "operator closing restores conditional button")
	world.available = false
	for i in range(20):
		await physics_frame
	check(not player.operator_button.visible, "operator hidden after availability removed")
	var result := "PASS player touch/physics/HUD tests" if failures.is_empty() else "FAIL: " + str(failures)
	print(result)
	quit(0 if failures.is_empty() else 1)
