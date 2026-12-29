extends Node3D
## Optional camera inspection of the EXISTING authored F1/Hub visual model.
## No player teleport/walking, access unlock, ride dispatch, collision or real-life operating claim.
signal inspection_changed(active:bool, index:int, label:String)
const SOURCE_LIGHTS = preload("res://scripts/authored_inspection_lights.gd")
const LABEL_NOTICE := "Authored interior model preview — dimensions and public access not verified"
const VIEWS: Array[Dictionary] = [
	{"id":"pit","label":"F1 pit interior","camera":Vector3(1,1.6,-90),"target":Vector3(3,1.7,-81.55),"fov":67.0,"fill":true},
	{"id":"upper","label":"Upper hall and suspended No. 14","camera":Vector3(-4.0,5.0,-90.5),"target":Vector3(2.3,6.1,-96.35),"fov":67.0,"fill":true},
	{"id":"car","label":"Suspended No. 14 close-up","camera":Vector3(5.1,6.2,-93.1),"target":Vector3(2.3,6.1,-96.35),"fov":60.0,"fill":true},
	{"id":"roadster","label":"F1 decorative roadster outside pit","camera":Vector3(27.4,1.6,-96.1),"target":Vector3(23.9,.45,-93.5),"fov":60.0,"fill":false}
]
var _camera:Camera3D
var _fill:OmniLight3D
var _authored_lights:Node3D
var _previous:WeakRef
var _active_index: int=-1
func _ready()->void:
	_camera=Camera3D.new()
	_camera.name="HubInteriorInspectionCamera"
	_camera.near=.04
	_camera.far=140.
	add_child(_camera)
	_fill=OmniLight3D.new()
	_fill.name="InspectionFill_NotRealParkLighting"
	_fill.light_color=Color(1.0,.96,.90)
	_fill.light_energy=1.5
	_fill.omni_range=18.
	_fill.omni_attenuation=1.1
	_fill.shadow_enabled=false
	_fill.visible=false
	_camera.add_child(_fill)
	_authored_lights=SOURCE_LIGHTS.create("hub_f1")
	add_child(_authored_lights)
func inspection_count()->int:
	return VIEWS.size()
func inspection_label(index:int)->String:
	return str(VIEWS[index].label) if index>=0 and index<VIEWS.size() else ""
func active_index()->int:
	return _active_index
func is_active()->bool:
	return _active_index>=0
func activate(index:int)->bool:
	if _camera==null or not is_inside_tree() or index<0 or index>=VIEWS.size():
		return false
	if _active_index<0:
		var previous:=get_viewport().get_camera_3d()
		if previous==null or previous==_camera:return false
		_previous=weakref(previous)
	var v:=VIEWS[index]
	# Coordinates are source world metres, never player-relative.
	_camera.global_position=v.camera
	_camera.look_at(v.target,Vector3.UP)
	_camera.fov=v.fov
	_fill.visible=v.fill
	var source_view:bool=v.id in ["upper","car"]
	SOURCE_LIGHTS.set_active(_authored_lights,source_view)
	# Preserve an inspection visibility floor while source area art supplies
	# the actual above-car illumination. This is not installed park lighting.
	_fill.light_energy=0.8 if source_view else 1.5
	_camera.make_current()
	_active_index=index
	inspection_changed.emit(true,index,inspection_label(index))
	return true
func next_view()->bool:
	if not is_active():return activate(0)
	return activate((_active_index+1)%inspection_count())
func previous_view()->bool:
	if not is_active():return activate(inspection_count()-1)
	return activate(posmod(_active_index-1,inspection_count()))
func exit_inspection()->bool:
	if not is_active():return false
	_fill.visible=false
	SOURCE_LIGHTS.set_active(_authored_lights,false)
	_camera.clear_current(false)
	var original:Camera3D=_previous.get_ref() if _previous!=null else null
	_previous=null
	_active_index=-1
	if is_instance_valid(original) and original.is_inside_tree():
		original.make_current()
	inspection_changed.emit(false,-1,"")
	return true
func _exit_tree()->void:
	if _active_index>=0 and is_instance_valid(_camera):
		exit_inspection()
