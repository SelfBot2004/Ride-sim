extends SceneTree
const LINK=preload("res://scripts/inner_underpass_link_data.gd")
const UNDER=preload("res://scripts/velocity_underpass_guide.gd")
func _initialize()->void:call_deferred("run")
func settle(p:CharacterBody3D):
 for i in range(40):
  await physics_frame
  p.velocity=Vector3(0,-.4,0);p.move_and_slide()
func button_a(pressed:bool):
 var e:=InputEventJoypadButton.new();e.device=0;e.button_index=JOY_BUTTON_A;e.pressed=pressed
 Input.parse_input_event(e);Input.flush_buffered_events();await process_frame
func run():
 var w=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(w);current_scene=w
 var l:Node=w.layers["ActualModels"];l._test_mode=true
 for row in l.records:
  if row.id in LINK.REQUIRED:l._instantiate(row,load(row.path))
 var p:CharacterBody3D=w.player;p.set_physics_process(false);w.visit_session.set_physics_process(false)
 p.position=w.ground_spawn(LINK.INNER_XZ)
 await settle(p)
 p._frame_clock=.25;p._physics_process(1.0/60.0)
 assert(p.underpass_button.visible and p.underpass_button.text=="TO UNDERPASS")
 var before:=p.position
 # Controller A invokes the same context action, without moving the capsule.
 await button_a(true);await button_a(false)
 assert(is_instance_valid(w.entrance_walk_guide) and w.entrance_walk_guide.opened and w.entrance_walk_guide.underpass_link_mode and p.position==before)
 w.close_entrance_walk_guide()
 p.position=UNDER.SOUTH+Vector3(0,.15,0);await settle(p)
 p._frame_clock=.25;p._physics_process(1.0/60.0)
 assert(p.underpass_button.visible and p.underpass_button.text=="UNDERPASS")
 before=p.position
 # Existing button signal is the touch target path.
 p.underpass_button.pressed.emit()
 assert(is_instance_valid(w.underpass_walk_guide) and w.underpass_walk_guide.opened and p.position==before)
 w.close_underpass_walk_guide()
 p.position=w.spawn;await settle(p)
 p._frame_clock=.25;p._physics_process(1.0/60.0)
 assert(not p.underpass_button.visible)
 print("P35_UNDERPASS_CONTEXT_PASS actual controller A, existing touch button, correct local availability and no displacement")
 quit()
