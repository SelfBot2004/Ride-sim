extends Node3D
## Optional independent visual sandbox; never changes saved world or operating controls.
var train:Node3D
var camera:Camera3D
var readout:Label
var playing:=false
var external_view:=false
func _ready()->void:
 var environment:=WorldEnvironment.new();var e:=Environment.new();e.background_mode=Environment.BG_COLOR;e.background_color=Color(.32,.44,.57);e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR;e.ambient_light_color=Color(.86,.90,1.0);e.ambient_light_energy=.8;environment.environment=e;add_child(environment)
 var sun:=DirectionalLight3D.new();sun.rotation_degrees=Vector3(-38,-30,0);sun.light_energy=1.1;add_child(sun)
 for p:String in ["velocity_track","velocity_station"]:
  var sc:=load("res://actual_assets/"+p+".glb") as PackedScene
  if sc!=null:add_child(sc.instantiate())
 train=Node3D.new();train.set_script(preload("res://scripts/velocity_diagnostic_train.gd"));add_child(train)
 var success:bool=train.ready_source()
 camera=Camera3D.new();camera.near=.08;camera.far=180;camera.fov=72;add_child(camera);camera.make_current()
 var canvas:=CanvasLayer.new();add_child(canvas);var panel:=VBoxContainer.new();panel.position=Vector2(20,20);canvas.add_child(panel)
 readout=Label.new();readout.text="Game-only track test; synthetic speed, not measured physical forces";panel.add_child(readout)
 var buttons:=HBoxContainer.new();panel.add_child(buttons)
 for label:String in ["Play / pause","Slower","Faster","Camera","Restart","Exit test"]:
  var b:=Button.new();b.text=label;b.custom_minimum_size=Vector2(100,54);buttons.add_child(b);b.pressed.connect(action.bind(label))
 if success:update_camera()
 else:readout.text="Track test could not load source frames";set_process(false)
func action(label:String)->void:
 match label:
  "Play / pause":playing=not playing
  "Slower":train.synthetic_speed=maxf(2.0,train.synthetic_speed-2.0)
  "Faster":train.synthetic_speed=minf(20.0,train.synthetic_speed+2.0)
  "Camera":external_view=not external_view
  "Restart":train.set_offset(0.0)
  "Exit test":get_tree().change_scene_to_file("res://main.tscn")
func _process(delta:float)->void:
 if not is_instance_valid(train) or not train.active:return
 if playing and not train.move_frame(minf(delta,.05)):playing=false
 update_camera()
func update_camera()->void:
 var front:Node3D=train.coaches[-1];var frame:Transform3D=front.global_transform
 if external_view:
  camera.global_position=frame*Vector3(-4.0,3.0,4.5);camera.look_at(frame.origin,Vector3.UP)
 else:
  camera.global_position=frame*Vector3(.15,1.1,0.0);camera.look_at(camera.global_position+frame.basis.x*6.0,frame.basis.y)
 var g:Vector3=train.diagnostic_g();readout.text="GAME-ONLY VELOCITY TEST | synthetic %4.1f m/s | distance %6.1f m | visual load %.2f g (vertical %.2f / lateral %.2f)"%[train.synthetic_speed,train.virtual_offset,g.length(),g.y,g.z]

func _unhandled_input(event:InputEvent)->void:
 if event.is_action_pressed("ui_cancel"):
  get_viewport().set_input_as_handled();get_tree().change_scene_to_file("res://main.tscn")
func _notification(what:int)->void:
 if what==NOTIFICATION_WM_GO_BACK_REQUEST and is_inside_tree():get_tree().change_scene_to_file("res://main.tscn")
