extends SceneTree
## Actual source modal Back layering test; journal, inspection, operator/rider.
## No real access, ride operations, checkpoint or player movement claims.
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func back(w:Node)->void:
 root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 await process_frame
 # Give each intended independent Android Back a distinct frame and allow pending modal guard to expire.
 while Time.get_ticks_msec()<=int(w._menu_back_guard_until)+12:await process_frame
func pause_open(w:Node)->bool:return is_instance_valid(w.pause_menu) and w.pause_menu.opened
func ensure_guide(w:Node)->void:
 if not is_instance_valid(w.entrance_walk_guide) or not w.entrance_walk_guide.opened:
  ck(w.request_metropolis_west_walk_guide(),"actual source guide opens")
func run()->void:
 root.size=Vector2i(1280,720)
 var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(w);current_scene=w
 var p:CharacterBody3D=w.player;var session:Node=w.visit_session
 session.set_physics_process(false);session.awaiting_continue=false
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 for row:Dictionary in loader.records:loader._instantiate(row,load(row.path))
 for i:int in 30:await physics_frame
 p.set_physics_process(false)
 var at:=p.position;var old_state:Dictionary=session.state.duplicate(true);var old_points:Dictionary=session.checkpoints.duplicate(true)
 # Pre-create actual modal nodes before the guide, matching valid prior use and
 # ensuring overlay-first child notification order (the previously reproduced spill).
 ck(w.request_visit_journal() and w.visit_panel.opened,"journal can exist before guide")
 w.visit_panel.close_panel()
 var prior_fixture_pose:=p.position
 p.position=Vector3(-35.955486,1.700468,-51.797352)
 ck(w.model_inspection_available("hub_f1") and w.request_model_inspection("hub_f1"),"actual inspection can exist before guide")
 if is_instance_valid(w.hub_inspection_panel) and w.hub_inspection_panel.opened:w.close_hub_inspection()
 ck(w.operator_available(),"actual prior booth fixture valid")
 w.request_operator()
 ck(is_instance_valid(w.navigator_panel) and w.navigator_panel.opened,"actual operator can exist before guide")
 if is_instance_valid(w.navigator_panel) and w.navigator_panel.opened:w.navigator_panel.close_panel()
 p.position=prior_fixture_pose
 ensure_guide(w);var g:Node=w.entrance_walk_guide
 ck(w.visit_panel.get_index()<g.get_index() and w.hub_inspection_panel.get_index()<g.get_index() and w.navigator_panel.get_index()<g.get_index(),"actual overlay nodes precede hidden guide in tree")
 ck(g.opened and w.request_visit_journal() and w.visit_panel.opened and not g.surface.visible,"actual journal overlays source guide")
 await back(w)
 ck(not w.visit_panel.opened and g.opened and g.surface.visible and not pause_open(w) and p.position==at,"Back closes only actual journal over guide")
 if w.visit_panel.opened:w.visit_panel.close_panel()
 ensure_guide(w)
 # Pending cold-save journal must not close or disclose guide on Back.
 session.awaiting_continue=true
 ck(w.request_visit_journal() and w.visit_panel.opened and p.operator_modal and not g.surface.visible,"pending-save journal opens locked over guide")
 await back(w)
 ck(w.visit_panel.opened and session.awaiting_continue and g.opened and not g.surface.visible and not pause_open(w),"pending save remains locked on Back")
 session.awaiting_continue=false;w.visit_panel.close_panel()
 ck(g.opened and g.surface.visible,"journal explicit resolution restores guide")
 w.close_entrance_walk_guide()
 # Test harness-only placement at already-proven Navigator booth fixture; no production warp.
 p.position=Vector3(-35.955486,1.700468,-51.797352);at=p.position
 ensure_guide(w);g=w.entrance_walk_guide
 ck(w.model_inspection_available("hub_f1") and w.request_model_inspection("hub_f1") and w.hub_inspection_panel.opened and not g.surface.visible,"actual hub inspection overlays active guide")
 if is_instance_valid(w.hub_inspection_panel) and w.hub_inspection_panel.opened:
  await back(w)
  ck(not w.hub_inspection_panel.opened and g.opened and g.surface.visible and not pause_open(w) and p.position==at,"Back closes only actual inspection over guide")
  if w.hub_inspection_panel.opened:w.close_hub_inspection()
 ensure_guide(w)
 ck(w.operator_available(),"actual authored booth fixture admits visual operator")
 w.request_operator()
 var panel:Node=w.navigator_panel
 ck(is_instance_valid(panel) and panel.opened and not g.surface.visible,"actual operator overlays active guide")
 if is_instance_valid(panel) and panel.opened:
  panel._enter_rider()
  ck(panel.rider_open and not g.surface.visible,"actual authored rider camera nested in operator")
  if panel.rider_open:
   await back(w)
   ck(panel.opened and not panel.rider_open and g.opened and not g.surface.visible and p.position==at,"Back leaves rider only, not operator or hidden guide")
  await back(w)
  ck(not panel.opened and g.opened and g.surface.visible and not pause_open(w) and p.position==at,"Back closes only actual operator over guide")
  if panel.opened:panel.close_panel()
 ensure_guide(w)
 while Time.get_ticks_msec()<=int(w._menu_back_guard_until)+12:await process_frame
 await back(w)
 ck(not g.opened and not pause_open(w) and not p.operator_modal,"next distinct Back closes only guide")
 ck(p.position==at and session.state==old_state and session.checkpoints==old_points and not session.awaiting_continue,"all modal tests preserve known player position, checkpoint and old journal")
 print("P66_OTHER_MODAL_BACK_OVERLAY_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
