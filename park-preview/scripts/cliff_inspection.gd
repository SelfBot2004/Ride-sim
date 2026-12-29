extends Node3D
## Source-model camera only: no teleport, public/employee access or real ride operation.
signal inspection_changed(active:bool,index:int,label:String)
const SOURCE_LIGHTS = preload("res://scripts/authored_inspection_lights.gd")
const LABEL_NOTICE := "Static authored Cliff Hanger model • queue traversal on HOLD • no ride motion"
const VIEWS:Array[Dictionary]=[
	{"id":"cliff_approach","label":"Queue and arch exterior","camera":Vector3(-12.8,2.75,-163.0),"target":Vector3(-27.5,6.1,-184.1),"fov":54.0,"fill":false},
	{"id":"cliff_loading","label":"Loading carriage at authored home","camera":Vector3(-24.95,2.25,-175.0),"target":Vector3(-24.95,2.6,-183.25),"fov":53.0,"fill":false},
	{"id":"cliff_booth","label":"Rock-side booth and pool model","camera":Vector3(-39.0,2.9,-176.0),"target":Vector3(-31.05,1.9,-184.8),"fov":43.0,"fill":false},
	{"id":"cliff_tower","label":"Elevated crown inspection (camera only)","camera":Vector3(-14.5,49.5,-174.5),"target":Vector3(-24.95,58.4,-183.25),"fov":38.0,"fill":false},
	{"id":"cliff_dome_rail","label":"Dome rail and finials (camera only)","camera":Vector3(-24.95,11.70,-174.25),"target":Vector3(-24.95,7.95,-183.25),"fov":40.0,"fill":false}
]
var _camera:Camera3D
var _authored_lights:Node3D
var _previous:WeakRef
var _model:WeakRef
var _active_index:int=-1
func _ready()->void:
	_camera=Camera3D.new()
	_camera.name="CliffStaticInspectionCamera"
	_camera.near=.08
	_camera.far=160.
	add_child(_camera)
	_authored_lights=SOURCE_LIGHTS.create("cliff")
	add_child(_authored_lights)
	set_process(false)
func bind_model(model:Node3D)->bool:
	if is_active():exit_inspection()
	_model=null
	if model==null or not model.is_inside_tree():return false
	if not model.has_node("CliffAuthoredStaticCollision"):return false
	_model=weakref(model)
	return true
func available()->bool:
	if _model==null:return false
	var model:Node3D=_model.get_ref()
	return is_instance_valid(model) and model.is_inside_tree()
func inspection_count()->int:return VIEWS.size()
func inspection_label(index:int)->String:return str(VIEWS[index].label) if index>=0 and index<VIEWS.size() else ""
func active_index()->int:return _active_index
func is_active()->bool:return _active_index>=0
func activate(index:int)->bool:
	if not available() or _camera==null or index<0 or index>=VIEWS.size():return false
	if _active_index<0:
		var previous:=get_viewport().get_camera_3d()
		if previous==null or previous==_camera:return false
		_previous=weakref(previous)
	var v:=VIEWS[index]
	_camera.global_position=v.camera
	_camera.look_at(v.target,Vector3.UP)
	_camera.fov=v.fov
	SOURCE_LIGHTS.set_active(_authored_lights,v.id=="cliff_booth")
	_camera.make_current()
	_active_index=index
	set_process(true)
	inspection_changed.emit(true,index,inspection_label(index))
	return true
func next_view()->bool:
	return activate(0) if not is_active() else activate((_active_index+1)%inspection_count())
func previous_view()->bool:
	return activate(inspection_count()-1) if not is_active() else activate(posmod(_active_index-1,inspection_count()))
func exit_inspection()->bool:
	if not is_active():return false
	SOURCE_LIGHTS.set_active(_authored_lights,false)
	_camera.clear_current(false)
	var original:Camera3D=_previous.get_ref() if _previous!=null else null
	_previous=null
	_active_index=-1
	set_process(false)
	if is_instance_valid(original) and original.is_inside_tree():original.make_current()
	inspection_changed.emit(false,-1,"")
	return true
func _process(_delta:float)->void:
	if is_active() and not available():exit_inspection()
func _exit_tree()->void:
	if is_active() and is_instance_valid(_camera):exit_inspection()
