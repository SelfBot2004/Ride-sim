extends SceneTree
## Isolated merged UI regression: no route/collider/player production changes.
## Actual map directory hit-test, controller held dedupe, Android tree Back broadcast, old modes/cold save.
const SESSION=preload("res://scripts/visit_session.gd")
const SAVE:="user://p66_combined_guide_inputs_review.json"
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func press(id:JoyButton,down:bool=true)->void:
 var e:=InputEventJoypadButton.new();e.device=0;e.button_index=id;e.pressed=down
 Input.parse_input_event(e);Input.flush_buffered_events()
func tap(id:JoyButton)->void:
 press(id);await process_frame;press(id,false);await process_frame
func modal_open(w:Node)->bool:
 return is_instance_valid(w.pause_menu) and w.pause_menu.opened
func wait_back_guard(w:Node)->void:
 # Runtime guard is real wall-clock msec, unaffected by fixed process FPS.
 while Time.get_ticks_msec()<=int(w._menu_back_guard_until)+12:await process_frame
func run()->void:
 root.size=Vector2i(1280,720)
 var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(w);current_scene=w
 ck(w.boot_complete,"actual merged world boot")
 var session:Node=w.visit_session;session.set_physics_process(false);session.awaiting_continue=false;session.save_path=SAVE
 for suf in ["",".bak",".tmp"]:
  if FileAccess.file_exists(SAVE+suf):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suf))
 session.state.checkpoint_id="entrance";session.state.hub_plaza_walks=3;session.state.navigator_queue_walks=5;session.state.navigator_visual_cycles=4;session.state.entrance_approach_walks=2;session.state.walk_m=12.5
 var old_state:Dictionary=session.state.duplicate(true);var old_checkpoints:Dictionary=session.checkpoints.duplicate(true)
 var p:CharacterBody3D=w.player
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 # Actual UI route admission is source-pinned, without assuming real access or teleport.
 for row:Dictionary in loader.records:loader._instantiate(row,load(row.path))
 for i:int in 30:await physics_frame
 ck(p.is_on_floor(),"real existing capsule grounded before UI tests")
 p.set_physics_process(false)
 var at:=p.global_position
 var ids:=["metropolis_west_walk","aquarium_shortcut_walk","metropolis_arrival_walk"]
 var modes:=["metropolis_west_mode","aquarium_shortcut_mode","metropolis_arrival_mode"]
 var titles:=["WESTERN PLAZA FOOTWAY","AQUARIUM SHORTCUT","ARRIVAL PICNIC-PLAZA WALK"]
 var counts:=[84,525,98]
 ck(w.request_park_map(),"map opens")
 var m:Node=w.park_map_panel
 m._toggle_directory()
 ck(m.directory_open and m.opened,"directory opens")
 # Held D-pad event can focus once, not trigger travel or double-navigation.
 press(JOY_BUTTON_DPAD_RIGHT);await process_frame
 var focused:Variant=p.gamepad.selected
 ck(is_instance_valid(focused),"D-pad focus exists")
 press(JOY_BUTTON_DPAD_RIGHT);await process_frame
 ck(p.gamepad.selected==focused and m.opened and m.directory_open,"duplicate held D-pad does not navigate/activate")
 press(JOY_BUTTON_DPAD_RIGHT,false);await process_frame
 press(JOY_BUTTON_B);await process_frame
 ck(m.opened and not m.directory_open,"first B closes directory only")
 press(JOY_BUTTON_B);await process_frame
 ck(m.opened and not m.directory_open,"duplicate held B does not close underlying map")
 press(JOY_BUTTON_B,false);await process_frame
 await tap(JOY_BUTTON_B)
 ck(not m.opened and not p.map_open and not modal_open(w),"released next B closes only map")
 # Initial no-guide Android Back needs safe deferred first pause construction.
 await wait_back_guard(w)
 root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 await process_frame;await process_frame
 ck(modal_open(w) and is_instance_valid(w.pause_menu.surface),"first ordinary Back safely creates valid pause menu")
 if modal_open(w):await tap(JOY_BUTTON_B)
 ck(not modal_open(w) and not p.operator_modal,"ordinary first Back menu closes normally")
 await wait_back_guard(w)
 root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
 await process_frame
 ck(modal_open(w) and p.operator_modal,"later ordinary Back opens existing pause exactly once")
 if modal_open(w):await tap(JOY_BUTTON_B)
 ck(not modal_open(w) and not p.operator_modal,"later ordinary Back menu closes normally")
 for k:int in 3:
  ck(w.request_park_map(),"map reopens for "+ids[k])
  m=w.park_map_panel;m._toggle_directory()
  var matches:Array[int]=[]
  for i:int in m.directory_rows.size():
   if m.directory_rows[i].id==ids[k]:matches.append(i)
  ck(matches.size()==1,"new directory row unique "+ids[k])
  if matches.size()!=1:quit(1);return
  var idx:int=matches[0];var rows:int=m.canvas.rows_per_page()
  m.directory_page=floori(float(idx)/rows);m._sync_directory()
  var local_y:=-1
  for y:int in int(m.canvas.size.y):
   if m.canvas.directory_index_at(Vector2(20,y))==idx:local_y=y+6;break
  ck(local_y>=0,"actual directory row hit-tests "+ids[k])
  if local_y<0:quit(1);return
  var e:=InputEventScreenTouch.new();e.index=8;e.position=m.canvas.get_global_rect().position+Vector2(20,local_y);e.pressed=true
  m._input(e);e.pressed=false;m._input(e)
  ck(not m.directory_open and m.opened and m.selected==ids[k] and m.travel_button.text=="GUIDE WALK" and not m.travel_button.disabled and "no teleport" in m.detail.text,"actual directory touch selection / scoped action "+ids[k])
  ck(p.global_position==at,"map selection never moves player")
  for candidate:Dictionary in m.candidates:ck(candidate.id!=ids[k],"no new teleport candidate")
  # Actual controller A dispatches the focused GUIDE button. Duplicate held A cannot activate another action.
  p.gamepad._focus(m.travel_button,m)
  press(JOY_BUTTON_A);await process_frame
  var guide:Node=w.entrance_walk_guide
  ck(not m.opened and not p.map_open and is_instance_valid(guide) and guide.opened and guide.route_valid,"controller A opens guide "+ids[k])
  if not is_instance_valid(guide) or not guide.opened:quit(1);return
  ck(guide.title_label.text==titles[k] and guide.points.size()==counts[k] and bool(guide.get(modes[k])),"exact active route/title "+ids[k])
  for j:int in 3:
   if j!=k:ck(not bool(guide.get(modes[j])),"inactive alternate mode "+modes[j])
  press(JOY_BUTTON_A);await process_frame
  ck(guide.opened and not p.operator_modal and not modal_open(w) and p.global_position==at,"duplicate held A cannot activate underlying action")
  press(JOY_BUTTON_A,false);await process_frame
  if k==0: # shared overlay implementation; avoid redundant full map scans
   # Broadcast Back through actual overlay stack: directory, map, then guide.
   # Ensure one event removes only one layer, never hidden guide or pause.
   ck(w.request_park_map() and not guide.surface.visible,"actual map overlays active guide")
   m=w.park_map_panel;m._toggle_directory()
   root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
   await process_frame
   ck(m.opened and not m.directory_open and guide.opened and not guide.surface.visible,"Back broadcast closes directory only over guide "+ids[k])
   root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
   await process_frame
   ck(not m.opened and not p.map_open and guide.opened and guide.surface.visible and not modal_open(w),"Back broadcast closes map only over guide "+ids[k])
   if not guide.opened:
    printerr("BACK_OVERLAY_SPILL_ROUTE ",ids[k])
    ck(bool(w.call(["request_metropolis_west_walk_guide","request_aquarium_shortcut_guide","request_metropolis_arrival_walk_guide"][k])),"restore guide for isolated Back test after spill")
   ck(w.request_pause_menu(false,false) and modal_open(w) and not guide.surface.visible,"pause overlays active guide")
   root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
   await process_frame
   ck(not modal_open(w) and guide.opened and guide.surface.visible,"Back broadcast closes pause only over guide")
   if modal_open(w):w.pause_menu.close_menu()
   if not guide.opened:ck(bool(w.call("request_metropolis_west_walk_guide")),"restore after pause-overlay spill")
  # Player and guide receive one Android Back tree broadcast. Expire prior guard first.
  await wait_back_guard(w)
  root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  await process_frame
  ck(not guide.opened and not modal_open(w) and not p.operator_modal and not p.map_open,"one actual Back tree broadcast closes active guide only "+ids[k])
  if guide.opened or modal_open(w):
   printerr("BACK_BROADCAST_STATE route=",ids[k]," guide_open=",guide.opened," pause_open=",modal_open(w)," operator=",p.operator_modal," map=",p.map_open)
   if modal_open(w):w.pause_menu.close_menu()
   if guide.opened:guide.close_guide()
  # B held dedupe also protects reopened nonmodal guide against menu spill.
  ck(bool(w.call(["request_metropolis_west_walk_guide","request_aquarium_shortcut_guide","request_metropolis_arrival_walk_guide"][k])),"reopen exact guide")
  press(JOY_BUTTON_B);await process_frame
  ck(not guide.opened and not modal_open(w),"B closes one nonmodal guide")
  press(JOY_BUTTON_B);await process_frame
  ck(not modal_open(w),"duplicate held guide B cannot open pause")
  press(JOY_BUTTON_B,false);await process_frame
 var guide:Node=w.entrance_walk_guide
 ck(w.request_entrance_inner_walk_guide() and guide.inner_mode and guide.points.size()==321,"old inner guide remains active")
 for mode:String in modes:ck(not bool(guide.get(mode)),"old guide clears new mode "+mode)
 ck(w.request_aquarium_east_loop_guide() and guide.aquarium_east_mode,"old Aquarium East guide remains active")
 for mode:String in modes:ck(not bool(guide.get(mode)),"old Aquarium East clears new mode "+mode)
 w.close_entrance_walk_guide()
 ck(p.global_position==at and session.state==old_state and session.checkpoints==old_checkpoints,"all UI interactions leave player / journal / checkpoints unchanged")
 ck(session.save_now(),"old journal save writes")
 var cold:=SESSION.new();w.add_child(cold);cold.save_path=SAVE;cold.configure(w,p,loader,w.terrain,w.spawn);cold.set_physics_process(false)
 ck(cold.awaiting_continue and cold.state.checkpoint_id=="entrance" and cold.state.walk_m==12.5 and cold.state.hub_plaza_walks==3 and cold.state.navigator_queue_walks==5 and cold.state.navigator_visual_cycles==4 and cold.state.entrance_approach_walks==2,"cold restore exact old counters and checkpoint")
 for id:String in ids:ck(not cold.checkpoints.has(id),"cold save no new checkpoint "+id)
 for suf in ["",".bak",".tmp"]:
  if FileAccess.file_exists(SAVE+suf):DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE+suf))
 print("P66_COMBINED_GUIDE_INPUTS_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures)
 quit(1 if failures else 0)
