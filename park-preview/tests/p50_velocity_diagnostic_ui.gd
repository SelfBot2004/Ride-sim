extends SceneTree
const SCRIPT=preload("res://scripts/velocity_diagnostic_scene.gd")
var count:=0
var failed:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 count+=1
 if not ok:failed+=1;push_error("P50 fixture: "+label)
func joy(n:Node,id:int,down:bool,device:int=7)->void:
 var e:=InputEventJoypadButton.new();e.device=device;e.button_index=id;e.pressed=down;n._input(e)
func tap_joy(n:Node,id:int,device:int=7)->void:
 joy(n,id,true,device);joy(n,id,false,device)
func touch(n:Node,idx:int,at:Vector2,down:bool,cancel:bool=false)->void:
 var e:=InputEventScreenTouch.new();e.index=idx;e.position=at;e.pressed=down;e.canceled=cancel;n._input(e)
func drag(n:Node,idx:int,at:Vector2)->void:
 var e:=InputEventScreenDrag.new();e.index=idx;e.position=at;n._input(e)
func mouse(n:Node,at:Vector2,down:bool,device:int=0)->void:
 var e:=InputEventMouseButton.new();e.device=device;e.position=at;e.button_index=MOUSE_BUTTON_LEFT;e.pressed=down;n._input(e)
func center(n:Node,id:String)->Vector2:return n.buttons[id].get_global_rect().get_center()

func verify_layout(n:Node,view:Vector2,inset:Vector4)->void:
 n.layout_for(view,inset)
 await process_frame
 var safe:=Rect2(Vector2(inset.x,inset.y),view-Vector2(inset.x+inset.z,inset.y+inset.w))
 var rects:Array[Rect2]=[]
 for id:String in SCRIPT.ACTIONS:
  var r:Rect2=n.buttons[id].get_global_rect()
  check(safe.grow(.05).encloses(r),str(view)+" safe + "+id+" "+str(r))
  check(r.size.x>=47.95 and r.size.y>=47.95,str(view)+" touch size "+id+" "+str(r))
  for q:Rect2 in rects:check(not r.intersects(q),"six independent touch targets")
  rects.append(r)
 var top:Rect2=n.top_card.get_global_rect();var controls:Rect2=n.controls_card.get_global_rect()
 check(safe.grow(.05).encloses(top) and safe.grow(.05).encloses(controls),"cards remain in safe area")
 check(not top.intersects(controls),"readout not over controls")
 for l:Label in [n.heading,n.readout,n.disclaimer]:
  check(top.grow(.05).encloses(l.get_global_rect()),"visible text rect within safe card")
  check(l.get_visible_line_count()==l.get_line_count(),"all status label lines visible "+str(l.text)+" "+str(l.get_visible_line_count())+"/"+str(l.get_line_count())+" rect "+str(l.size))
 print("P50_LAYOUT ",view," safe ",inset," targets ",rects)

func run()->void:
 var n:Node=load("res://velocity_diagnostic.tscn").instantiate()
 root.add_child(n)
 var use_return_fixture:bool="--fixture-return" in OS.get_cmdline_user_args()
 if use_return_fixture:current_scene=n
 await process_frame
 if "--expect-unavailable" in OS.get_cmdline_user_args() or not FileAccess.file_exists("res://actual_assets/manifest.json") or not ResourceLoader.exists("res://actual_assets/velocity_train.glb","PackedScene"):
  check(not n.source_ready and n.train==null and not n.playing,"missing private assets fail closed before train loading")
  for id:String in SCRIPT.ACTIONS:check(n.buttons[id].disabled==(id!="exit"),"only Exit enabled on failure")
  tap_joy(n,JOY_BUTTON_A);tap_joy(n,JOY_BUTTON_LEFT_SHOULDER);tap_joy(n,JOY_BUTTON_Y);tap_joy(n,JOY_BUTTON_X)
  check(n.train==null and not n.playing and not n.external_view,"missing assets cannot mutate visual controls")
  n.layout_for(Vector2(360,800),Vector4(12,24,12,32));touch(n,1,center(n,"play"),true);touch(n,1,center(n,"play"),false)
  check(not n.playing and n.train==null,"disabled touch rejected")
  if "--android-back" in OS.get_cmdline_user_args():n.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
  else:tap_joy(n,JOY_BUTTON_B)
  check(n.exit_pending,"B/Android Back returns even when private assets absent")
  if use_return_fixture:
   await process_frame;await process_frame;check(is_instance_valid(current_scene) and current_scene.name=="ReturnToParkFixture","actual fixture return scene transition")
  else:n.queue_free()
  if failed>0:quit(1);return
  print("P50_VELOCITY_UNAVAILABLE_UI_PASS ",count," checks; no source load/motion; Exit works");quit();return
 check(n.source_ready and n.train.active and n.train.coaches.size()==8,"exact local diagnostic source active")
 for pair:Array in [[Vector2(1280,720),Vector4(60,12,32,24)],[Vector2(800,360),Vector4(32,8,24,16)],[Vector2(720,360),Vector4(25,5,24,14)],[Vector2(360,800),Vector4(12,24,12,32)],[Vector2(320,568),Vector4(10,22,10,28)],[Vector2(2340,1080),Vector4(80,18,0,30)]]:
  await verify_layout(n,pair[0],pair[1])
 check(SCRIPT.safe_insets(Vector2(1280,720),Vector2(2340,1080),Rect2(80,20,2180,1010)).x>40.0,"safe physical inset converted to logical")
 # Real native viewport input dispatch (not only direct callback).
 n._layout_for_view()
 var p0:=center(n,"play");var e0:=InputEventScreenTouch.new();e0.index=11;e0.position=p0;e0.pressed=true
 root.push_input(e0,true);e0=InputEventScreenTouch.new();e0.index=11;e0.position=p0;e0.pressed=false;root.push_input(e0,true)
 check(n.playing,"native viewport touch dispatch activates once")
 n.action("play");check(not n.playing,"return paused")
 var resize_before:int=n.layout_revision;root.size=Vector2i(640,360);await process_frame
 check(n.last_view.is_equal_approx(root.get_visible_rect().size),"live viewport resize callback sync")
 check(n.layout_revision>=resize_before,"layout revision nondecreasing")
 # Native mapped button events, entry latch from prior scene and distinct pad ownership.
 n.entry_blocked[Vector2i(7,JOY_BUTTON_A)]=true
 joy(n,JOY_BUTTON_A,true);check(not n.playing,"held A from entry cannot start")
 joy(n,JOY_BUTTON_A,false);joy(n,JOY_BUTTON_A,true);check(n.playing,"A starts on new press")
 joy(n,JOY_BUTTON_A,true);check(n.playing,"repeated press ignored")
 joy(n,JOY_BUTTON_A,false);tap_joy(n,JOY_BUTTON_A,8);check(n.playing and n.pad_device==7,"second controller blocked")
 tap_joy(n,JOY_BUTTON_A);check(not n.playing,"A pauses")
 for i:int in range(10):tap_joy(n,JOY_BUTTON_RIGHT_SHOULDER)
 check(n.train.synthetic_speed==20.0 and n.buttons.faster.disabled,"speed capped; faster disabled")
 for i:int in range(12):tap_joy(n,JOY_BUTTON_LEFT_SHOULDER)
 check(n.train.synthetic_speed==2.0 and n.buttons.slower.disabled,"speed floor; slower disabled")
 tap_joy(n,JOY_BUTTON_RIGHT_SHOULDER);check(n.train.synthetic_speed==4.0,"shoulder steps exactly 2")
 var ej:=InputEventJoypadButton.new();ej.device=7;ej.button_index=JOY_BUTTON_X;ej.pressed=true;root.push_input(ej,true)
 ej=InputEventJoypadButton.new();ej.device=7;ej.button_index=JOY_BUTTON_X;ej.pressed=false;root.push_input(ej,true)
 check(n.external_view and n.buttons.camera.text.begins_with("Rider"),"X toggles existing camera")
 check(n.train.set_offset(24.0),"known valid source frame");tap_joy(n,JOY_BUTTON_Y);check(is_zero_approx(n.train.virtual_offset),"Y restores frame zero")
 n._joy_connection_changed(7,false);tap_joy(n,JOY_BUTTON_X,8);check(n.pad_device==8 and not n.external_view,"disconnect reassigns pad on new press")
 # Input-event release from a stale layout cannot trigger controls after rotation.
 n.layout_for(Vector2(360,800),Vector4(12,24,12,32));var at:=center(n,"play")
 touch(n,1,at,true);check(not n.playing and n.touch_index==1,"touch press alone nonactivating")
 n.layout_for(Vector2(1280,720),Vector4(60,12,32,24));touch(n,1,center(n,"play"),false);check(not n.playing,"stale release after resize canceled")
 at=center(n,"play");touch(n,2,at,true);touch(n,2,at,false,true);check(not n.playing,"canceled touch rejected")
 touch(n,3,at,true);drag(n,3,Vector2.ZERO);touch(n,3,at,false);check(not n.playing,"drag outside cancels press")
 touch(n,4,at,true);touch(n,5,center(n,"camera"),true);touch(n,5,center(n,"camera"),false);check(not n.external_view,"second finger cannot trigger another action")
 tap_joy(n,JOY_BUTTON_X,8);check(not n.external_view,"controller action suppressed while touching")
 touch(n,4,at,false);check(n.playing,"touch release toggles once")
 mouse(n,at,true,InputEvent.DEVICE_ID_EMULATION);mouse(n,at,false,InputEvent.DEVICE_ID_EMULATION);check(n.playing,"emulated mouse duplicate suppressed")
 mouse(n,at,true);mouse(n,at,false);check(not n.playing,"desktop native pointer release works")
 joy(n,JOY_BUTTON_A,true,8);check(n.playing,"controller starts again")
 n.notification(NOTIFICATION_APPLICATION_FOCUS_OUT);check(not n.playing and n.entry_blocked.has(Vector2i(8,JOY_BUTTON_A)),"focus loss pauses and requires release")
 joy(n,JOY_BUTTON_A,true,8);check(not n.playing,"held after focus return does not restart")
 joy(n,JOY_BUTTON_A,false,8);tap_joy(n,JOY_BUTTON_A,8);check(n.playing,"release then fresh controller press re-arms")
 tap_joy(n,JOY_BUTTON_A,8);check(not n.playing,"pause before exit")
 # Existing frame delta clamp remains on actual train model, no math rewrite.
 n.action("restart");n.train.synthetic_speed=10.0;n.action("play");n._process(.2);check(absf(n.train.virtual_offset-.5)<.001,"existing visual delta clamp maintained")
 n.action("play")
 tap_joy(n,JOY_BUTTON_B,8);check(n.exit_pending and not n.playing,"B queues return and pauses");check(n.buttons.exit.disabled,"duplicate exit cannot trigger")
 if use_return_fixture:
  await process_frame;await process_frame;check(is_instance_valid(current_scene) and current_scene.name=="ReturnToParkFixture","actual fixture return scene transition")
 else:n.free()
 if failed>0:quit(1);return
 print("P50_VELOCITY_DIAGNOSTIC_UI_PASS ",count," checks; safe layouts, direct controls, stale touches, joy ownership, source guard");quit()
