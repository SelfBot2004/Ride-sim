extends Node3D
## Optional camera inspection of the EXISTING authored Velocity visual model.
## No player teleport/walking, access unlock, ride dispatch, collision or real-life operating claim.
signal inspection_changed(active:bool, index:int, label:String)
const PROFILE=preload("res://scripts/velocity_inspection_profile.gd")
const LABEL_NOTICE=PROFILE.LABEL_NOTICE
const VIEWS=PROFILE.VIEWS
var _camera:Camera3D
var _fill:OmniLight3D
var _previous:WeakRef
var _active_index: int=-1
func _ready()->void:
	_camera=Camera3D.new()
	_camera.name="VelocityStaticInspectionCamera"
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
