extends Node3D
## Independent local game-only visual diagnostic. Never changes the saved park
## or represents real ride controls, forces, access, or operation.
const TRAIN_SCRIPT=preload("res://scripts/velocity_diagnostic_train.gd")
const SOURCE_IDS=["velocity_track","velocity_station","velocity_train"]
const ACTIONS=["play","slower","faster","camera","restart","exit"]
const JOY_ACTIONS={JOY_BUTTON_A:"play",JOY_BUTTON_LEFT_SHOULDER:"slower",JOY_BUTTON_RIGHT_SHOULDER:"faster",JOY_BUTTON_X:"camera",JOY_BUTTON_Y:"restart",JOY_BUTTON_B:"exit"}
const RETURN_SCENE="res://main.tscn"
# Camera-only art framing, independent of the sampled linked train and visual loads.
const RIDER_EYE:=Vector3(.15,1.65,.465)
const RIDER_FOV:=78.0
const CHASE_FOV:=62.0
const RIDER_HORIZON_BLEND:=.64
const CHASE_BACK:=4.8
const CHASE_HEIGHT:=4.2
const CHASE_SIDE:=-5.3
# Local camera profile from exact current art. Smooth visual framing only;
# not physical track clearances, a safety analysis, or a real operation model.
const CHASE_FRAMING_WINDOWS:=[Vector4(7.375,8.0,-1.5,-.6)]

var train:Node3D
var camera:Camera3D
var readout:Label
var heading:Label
var disclaimer:Label
var top_card:Panel
var controls_card:Panel
var buttons:Dictionary={}
var playing:=false
var external_view:=false
var source_ready:=false
var failed_reason:=""
var exit_pending:=false
var pad_device:=-1
var pad_held:Dictionary={}
var entry_blocked:Dictionary={}
var touch_index:=-1
var touch_action:=""
var mouse_action:=""
var layout_revision:=0
var pointer_revision:=-1
var last_view:=Vector2.ZERO
var last_safe:=Vector4.ZERO
var safe_poll_elapsed:=0.0

func _ready()->void:
 var environment:=WorldEnvironment.new()
 var e:=Environment.new()
 e.background_mode=Environment.BG_COLOR;e.background_color=Color(.32,.44,.57)
 e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color(.86,.90,1.0);e.ambient_light_energy=.8
 environment.environment=e;add_child(environment)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-30,0);sun.light_energy=1.1;add_child(sun)
 camera=Camera3D.new();camera.near=.08;camera.far=180;camera.fov=72;add_child(camera);camera.make_current()
 _build_ui()
 get_viewport().size_changed.connect(_layout_for_view)
 Input.joy_connection_changed.connect(_joy_connection_changed)
 _seed_entry_latches()
 _layout_for_view()
 if not _sources_present():
  _unavailable("Required local diagnostic assets are unavailable or do not match the park manifest.")
  return
 # Existing train's exact source route/mount/hash/pose checks are the only motion authority.
 train=Node3D.new();train.set_script(TRAIN_SCRIPT);add_child(train)
 if not train.ready_source():
  train.queue_free();train=null
  _unavailable("Local train or route source could not be validated.")
  return
 var context:Array[Node3D]=[]
 for id:String in ["velocity_track","velocity_station"]:
  var asset:=load("res://actual_assets/"+id+".glb") as PackedScene
  if asset==null:
   for object:Node3D in context:object.free()
   train.queue_free();train=null;_unavailable("Local park visual source could not be loaded.");return
  var object:=asset.instantiate()
  if not object is Node3D:
   object.free()
   for prior:Node3D in context:prior.free()
   train.queue_free();train=null;_unavailable("Local park visual source is not a 3D scene.");return
  context.append(object)
 for object:Node3D in context:add_child(object)
 source_ready=true
 _refresh_buttons()
 update_camera()

func _sources_present()->bool:
 # No attempt to load or fabricate omitted private assets. Use only current
 # local manifest and actual imported scenes; raw source files are checked
 # when present (host builds), as in the normal park loader.
 var manifest_path:="res://actual_assets/manifest.json"
 if not FileAccess.file_exists(manifest_path):return false
 var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
 if not parsed is Dictionary or not parsed.get("models") is Array:return false
 var seen:Dictionary={}
 for row:Variant in parsed.models:
  if not row is Dictionary:continue
  var id:=str(row.get("id",""))
  if not id in SOURCE_IDS:continue
  if seen.has(id):return false
  var path:="res://actual_assets/"+id+".glb"
  var digest:=str(row.get("asset_sha256",""))
  if row.get("path")!=path or digest.length()!=64 or not row.get("metrics") is Dictionary or row.metrics.get("sha256")!=digest or not ResourceLoader.exists(path,"PackedScene"):return false
  if FileAccess.file_exists(path) and FileAccess.get_sha256(path)!=digest:return false
  seen[id]=true
 return seen.size()==SOURCE_IDS.size() and FileAccess.file_exists(TRAIN_SCRIPT.ROUTE_FILE) and FileAccess.file_exists(TRAIN_SCRIPT.MOUNT_FILE)

func _unavailable(reason:String)->void:
 source_ready=false;playing=false;failed_reason=reason
 _cancel_pointers();_refresh_buttons()
 readout.text=reason
 disclaimer.text="Return to the park. No diagnostic movement is available."

func _panel(tint:Color)->StyleBoxFlat:
 var s:=StyleBoxFlat.new();s.bg_color=tint;s.border_color=Color(.24,.44,.49,.94);s.set_border_width_all(1);s.set_corner_radius_all(12);return s

func _label(parent:Control,tint:Color)->Label:
 var l:=Label.new();l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_color_override("font_color",tint);l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART;l.clip_text=true;parent.add_child(l);return l

func _build_ui()->void:
 var canvas:=CanvasLayer.new();add_child(canvas)
 top_card=Panel.new();top_card.add_theme_stylebox_override("panel",_panel(Color(.036,.075,.10,.92)));top_card.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(top_card)
 heading=_label(top_card,Color(.88,.97,1.0));heading.text="VELOCITY  /  GAME-ONLY DIAGNOSTIC"
 readout=_label(top_card,Color(.94,.96,.95));readout.text="Checking local source…"
 disclaimer=_label(top_card,Color(.61,.81,.85));disclaimer.text="Synthetic game visuals only • not actual ride forces or controls"
 controls_card=Panel.new();controls_card.add_theme_stylebox_override("panel",_panel(Color(.036,.075,.10,.94)));controls_card.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(controls_card)
 for id:String in ACTIONS:
  var b:=Button.new();b.name="Diagnostic_"+id;b.focus_mode=Control.FOCUS_NONE;b.mouse_filter=Control.MOUSE_FILTER_IGNORE;b.toggle_mode=true;b.clip_text=true;b.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
  var normal:=_panel(Color(.08,.19,.23));normal.set_corner_radius_all(8)
  var hot:=normal.duplicate() as StyleBoxFlat;hot.bg_color=Color(.13,.36,.39);hot.border_color=Color(.55,.89,.83)
  var disabled:=normal.duplicate() as StyleBoxFlat;disabled.bg_color=Color(.055,.095,.115);disabled.border_color=Color(.15,.23,.26)
  b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("pressed",hot);b.add_theme_stylebox_override("disabled",disabled)
  b.add_theme_color_override("font_color",Color(.94,.98,.99));b.add_theme_color_override("font_disabled_color",Color(.42,.52,.55));b.pressed.connect(action.bind(id))
  controls_card.add_child(b);buttons[id]=b
 _refresh_buttons()

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
 if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
 var r:=view/screen
 return Vector4(clampf(safe.position.x*r.x,0,view.x*.32),clampf(safe.position.y*r.y,0,view.y*.32),clampf((screen.x-safe.end.x)*r.x,0,view.x*.32),clampf((screen.y-safe.end.y)*r.y,0,view.y*.32))

func _layout_for_view()->void:
 var v:=get_viewport().get_visible_rect().size
 if v.x<=0 or v.y<=0:return
 layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func _label_height(l:Label,font_size:int,lines:int)->float:
 return ceilf(float(lines)*l.get_theme_font("font").get_height(font_size)+float(maxi(0,lines-1))*l.get_theme_constant("line_spacing")+6.0)

func _place_label(l:Label,x:float,y:float,w:float,h:float,font_size:int)->void:
 l.add_theme_font_size_override("font_size",font_size);l.position=Vector2(x,y);l.size=Vector2(w,h)

func layout_for(view:Vector2,safe:Vector4)->void:
 if view==last_view and safe==last_safe:return
 last_view=view;last_safe=safe
 layout_revision+=1;_cancel_pointers()
 var s:=clampf(minf(view.x,view.y)/720.0,.70,1.17)
 var inset:=maxf(5.0,10.0*s);var pad:=maxf(5.0,9.0*s);var gap:=maxf(4.0,7.0*s)
 var w:=maxf(1.0,view.x-safe.x-safe.z-2.0*inset);var h:=maxf(1.0,view.y-safe.y-safe.w-2.0*inset)
 var left:=safe.x+inset;var top:=safe.y+inset
 var cols:=6 if w>=820.0 else (3 if w>=380.0 else 2)
 # A tiny viewport with high aspect ratio still uses every available column.
 if h<280.0 and w>=540.0:cols=6
 var rows:=ceili(6.0/float(cols));var title_font:=maxi(12,roundi(20.0*s));var label_font:=maxi(11,roundi(16.0*s));var hint_font:=maxi(10,roundi(13.0*s))
 var title_h:=_label_height(heading,title_font,2 if w<300.0 else 1)
 var status_h:=_label_height(readout,label_font,3 if w<330.0 else 2)
 var hint_h:=_label_height(disclaimer,hint_font,2 if w<480.0 else 1)
 var top_h:=title_h+status_h+hint_h+2.0*pad
 # On unusually small windows keep safety text and control access, allowing
 # taller status where space exists without forcing off-screen controls.
 var bh:=maxf(48.0,56.0*s)
 var available_bh:=(h-top_h-3.0*pad-gap*float(rows))/float(rows)
 if available_bh<bh:bh=maxf(24.0,available_bh)
 var control_h:=float(rows)*bh+float(rows-1)*gap+2.0*pad
 if top_h+control_h+gap>h:
  top_h=maxf(1.0,h-control_h-gap)
  var factor:=maxf(.1,(top_h-2.0*pad)/(title_h+status_h+hint_h))
  title_h*=factor;status_h*=factor;hint_h*=factor
 top_card.position=Vector2(left,top);top_card.size=Vector2(w,top_h)
 _place_label(heading,pad,pad,maxf(1.0,w-2.0*pad),title_h,title_font)
 _place_label(readout,pad,pad+title_h,maxf(1.0,w-2.0*pad),status_h,label_font)
 _place_label(disclaimer,pad,pad+title_h+status_h,maxf(1.0,w-2.0*pad),hint_h,hint_font)
 controls_card.position=Vector2(left,top+h-control_h);controls_card.size=Vector2(w,control_h)
 var bw:=maxf(1.0,(w-2.0*pad-float(cols-1)*gap)/float(cols))
 for i:int in range(ACTIONS.size()):
  var b:Button=buttons[ACTIONS[i]]
  b.position=Vector2(pad+float(i%cols)*(bw+gap),pad+floorf(float(i)/float(cols))*(bh+gap));b.size=Vector2(bw,bh)
  var fs:=maxi(10,roundi((17.0 if bw>=115.0 else 13.0)*s))
  b.add_theme_font_size_override("font_size",fs)

func _refresh_buttons()->void:
 if buttons.is_empty():return
 buttons.play.text=("Pause" if playing else "Play")+" · A"
 buttons.slower.text="Slower · LB";buttons.faster.text="Faster · RB"
 buttons.camera.text=("Rider" if external_view else "Chase")+" · X"
 buttons.restart.text="Restart · Y";buttons.exit.text="Exit · B"
 for id:String in ACTIONS:
  var b:Button=buttons[id];b.disabled=exit_pending or (id!="exit" and not source_ready)
 if source_ready and is_instance_valid(train):
  buttons.slower.disabled=exit_pending or train.synthetic_speed<=2.0
  buttons.faster.disabled=exit_pending or train.synthetic_speed>=20.0

func _available()->bool:
 return source_ready and is_instance_valid(train) and train.active and train.coaches.size()==8

func action(id:String)->void:
 if exit_pending:return
 if id=="exit":_request_exit();return
 if not _available():return
 match id:
  "play":playing=not playing
  "slower":train.synthetic_speed=maxf(2.0,train.synthetic_speed-2.0)
  "faster":train.synthetic_speed=minf(20.0,train.synthetic_speed+2.0)
  "camera":external_view=not external_view
  "restart":
   # Reset stays paused until a fresh Play command. No surprise motion.
   playing=false
   if not train.set_offset(0.0):
    _unavailable("Local train frame could not be restored.");return
  _:return
 _refresh_buttons();update_camera()

func _process(delta:float)->void:
 if exit_pending:return
 if DisplayServer.get_name()!="headless":
  safe_poll_elapsed+=delta
  if safe_poll_elapsed>=.35:safe_poll_elapsed=0.0;_layout_for_view()
 if not source_ready:return
 if not _available():
  _unavailable("Local diagnostic source is no longer available.");return
 if playing:
  if not train.move_frame(minf(delta,.05)):
   _unavailable("Local diagnostic frame could not be updated.");return
  update_camera()

# Pure transform from the exact front-coach pose. The camera is not a vehicle
# controller; orientation is bounded using independent world horizon vectors.
static func camera_pose(frame:Transform3D,external:bool,offset:float=0.0,period:float=0.0)->Transform3D:
 if not frame.is_finite():return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
 var forward:=frame.basis.x.normalized()
 if forward.length_squared()<.99:return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
 var eye:Vector3
 var look:Vector3
 var up:Vector3
 if external:
  var horizontal:=Vector3(forward.x,0,forward.z).normalized()
  if horizontal.length_squared()<.99:return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
  var side:=horizontal.cross(Vector3.UP).normalized()
  eye=frame.origin-horizontal*CHASE_BACK+Vector3.UP*CHASE_HEIGHT+side*CHASE_SIDE
  if period>0.0 and is_finite(offset):
   for w:Vector4 in CHASE_FRAMING_WINDOWS:
    var delta:=fposmod(offset-w.x+.5*period,period)-.5*period
    if absf(delta)<w.y:
     var t:=.5+.5*cos(PI*delta/w.y)
     eye+=(Vector3.UP*w.z+side*w.w)*t
  # Look just behind the lead coach so more of the linked train fits the
  # exterior composition. Gravity-up orientation never inherits train roll.
  var target:=frame.origin-horizontal*1.25+Vector3.UP*.78
  look=(target-eye).normalized()
  up=Vector3.UP
 else:
  # The exact source has two side-by-side bikes; this camera is centered over
  # one bike instead of low between them, and looks just down towards its art.
  eye=frame*RIDER_EYE
  look=(forward-.08*frame.basis.y.normalized()).normalized()
  var coach_up:=(frame.basis.y-look*frame.basis.y.dot(look)).normalized()
  var level_up:=(Vector3.UP-look*Vector3.UP.dot(look)).normalized()
  if level_up.length_squared()<.99:level_up=coach_up
  up=coach_up.lerp(level_up,RIDER_HORIZON_BLEND).normalized()
 if not eye.is_finite() or not look.is_finite() or look.length_squared()<.99 or up.cross(look).length_squared()<.0001:return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
 return Transform3D(Basis.looking_at(look,up),eye)

func update_camera()->void:
 if not _available():return
 var front:Node3D=train.coaches[-1]
 var pose:=camera_pose(front.global_transform,external_view,train.virtual_offset,train.route.length_m)
 if not pose.is_finite():
  _unavailable("Local visual camera pose could not be resolved.");return
 camera.global_transform=pose
 camera.fov=CHASE_FOV if external_view else RIDER_FOV
 heading.text="VELOCITY  /  CHASE  ·  GAME-ONLY" if external_view else "VELOCITY  /  RIDER  ·  GAME-ONLY"
 var g:Vector3=train.diagnostic_g()
 readout.text=("%s  •  Synthetic %.1f m/s  •  Offset %.1f m\nVisual load %.2f g | up %.2f / side %.2f"%["Playing" if playing else "Paused",train.synthetic_speed,train.virtual_offset,g.length(),g.y,g.z])
 disclaimer.text="Synthetic game visuals only • not actual ride forces or controls"

func _button_at(p:Vector2)->String:
 for id:String in ACTIONS:
  var b:Button=buttons.get(id)
  if is_instance_valid(b) and not b.disabled and b.is_visible_in_tree() and b.get_global_rect().has_point(p):return id
 return ""

func _cancel_pointers()->void:
 touch_index=-1;touch_action="";mouse_action="";pointer_revision=-1
 if not buttons.is_empty():
  for b:Button in buttons.values():b.set_pressed_no_signal(false)

func _pointer_down(is_touch:bool,index:int,at:Vector2)->void:
 if touch_index>=0 or not mouse_action.is_empty():return
 var id:=_button_at(at)
 if id.is_empty():return
 pointer_revision=layout_revision
 if is_touch:touch_index=index;touch_action=id
 else:mouse_action=id
 buttons[id].set_pressed_no_signal(true)

func _pointer_up(is_touch:bool,index:int,at:Vector2,canceled:bool)->void:
 if is_touch and touch_index!=index:return
 if not is_touch and mouse_action.is_empty():return
 var id:=touch_action if is_touch else mouse_action
 var admit:=not canceled and pointer_revision==layout_revision and not id.is_empty() and _button_at(at)==id
 _cancel_pointers()
 if admit:action(id)

func _seed_entry_latches()->void:
 for dev:int in Input.get_connected_joypads():
  for id:int in JOY_ACTIONS.keys():
   if Input.is_joy_button_pressed(dev,id):entry_blocked[Vector2i(dev,id)]=true

func _joy_connection_changed(dev:int,connected:bool)->void:
 if connected:return
 if dev==pad_device:pad_device=-1;pad_held.clear()
 for key:Vector2i in entry_blocked.keys():
  if key.x==dev:entry_blocked.erase(key)

func _joy(event:InputEventJoypadButton)->void:
 var id:=event.button_index
 if not JOY_ACTIONS.has(id):return
 var key:=Vector2i(event.device,id)
 if not event.pressed:
  entry_blocked.erase(key)
  if event.device==pad_device:pad_held.erase(id)
  return
 if entry_blocked.has(key):return
 if pad_device<0:pad_device=event.device
 if event.device!=pad_device or pad_held.has(id):return
 pad_held[id]=true
 if (touch_index>=0 or not mouse_action.is_empty()) and id!=JOY_BUTTON_B:return
 action(JOY_ACTIONS[id])

func _input(event:InputEvent)->void:
 if buttons.is_empty() or exit_pending:return
 if event is InputEventJoypadButton:
  _joy(event);get_viewport().set_input_as_handled()
 elif event is InputEventJoypadMotion:get_viewport().set_input_as_handled()
 elif event is InputEventScreenTouch:
  if event.pressed and not event.canceled:_pointer_down(true,event.index,event.position)
  else:_pointer_up(true,event.index,event.position,event.canceled)
  get_viewport().set_input_as_handled()
 elif event is InputEventScreenDrag:
  if event.index==touch_index and _button_at(event.position)!=touch_action:_cancel_pointers()
  get_viewport().set_input_as_handled()
 elif event is InputEventMouseButton:
  if event.device==InputEvent.DEVICE_ID_EMULATION:
   get_viewport().set_input_as_handled();return
  if event.button_index==MOUSE_BUTTON_LEFT:
   if event.pressed:_pointer_down(false,0,event.position)
   else:_pointer_up(false,0,event.position,false)
   get_viewport().set_input_as_handled()
 elif event is InputEventMouseMotion:
  if not mouse_action.is_empty() and _button_at(event.position)!=mouse_action:_cancel_pointers()
 elif event is InputEventKey and event.pressed and not event.echo:
  var id:=""
  match event.keycode:
   KEY_ESCAPE:id="exit"
   KEY_SPACE:id="play"
   KEY_X:id="camera"
   KEY_Y:id="restart"
   KEY_BRACKETLEFT:id="slower"
   KEY_BRACKETRIGHT:id="faster"
  if not id.is_empty():action(id);get_viewport().set_input_as_handled()

func _request_exit()->void:
 if exit_pending:return
 exit_pending=true;playing=false;_cancel_pointers();_refresh_buttons()
 call_deferred("_return_to_park")

func _return_to_park()->void:
 if not is_inside_tree():return
 if not ResourceLoader.exists(RETURN_SCENE,"PackedScene") or get_tree().change_scene_to_file(RETURN_SCENE)!=OK:
  exit_pending=false;_unavailable("Park return scene unavailable. Diagnostic stopped.")

func _notification(what:int)->void:
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree() and not buttons.is_empty():_request_exit()
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN and not buttons.is_empty():
  _layout_for_view()
  _seed_entry_latches()
 elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not buttons.is_empty():
  playing=false
  _cancel_pointers()
  for id:int in pad_held.keys():entry_blocked[Vector2i(pad_device,id)]=true
  pad_held.clear()
  _seed_entry_latches();_refresh_buttons();update_camera()
