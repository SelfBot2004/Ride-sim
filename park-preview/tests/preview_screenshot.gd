extends SceneTree
# CI graphical screenshot: actual Godot view, no fake rendering.
func _initialize() -> void:
	call_deferred("capture")
func capture() -> void:
	var world = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(world)
	current_scene=world
	for i in range(30):
		await process_frame
	await RenderingServer.frame_post_draw
	if not world.boot_complete:
		quit(1)
		return
	var target := OS.get_environment("FLAMINGO_SCREENSHOT")
	if target.is_empty():
		target="user://flamingo-preview.png"
	var image := root.get_texture().get_image()
	var err := image.save_png(target)
	print("PREVIEW_SCREENSHOT ",target," ",image.get_size()," err=",err)
	quit(0 if err == OK else 1)
