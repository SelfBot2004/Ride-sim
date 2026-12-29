extends RefCounted
## Visual game camera only, not an actual rider eye measurement or safety envelope.
## Seat 01 source saddle centre + .10 m outward + .78 m up in the authored disc local frame.
const EYE:=Vector3(4.229864,1.59,0.03407545)
const LOOK:=Vector3(0.99030954,-0.13864784,0.007977855)
const DISC:="DISC_ROTATION_ROOT — pivot center"
const CARRIAGE:="CARRIAGE_TRAVEL_ROOT — visual rail following"
var camera:Camera3D
var previous_camera:Camera3D
var player_hud:Control
var hud_was_visible:=false
func anchor(controller:Node)->Node3D:
	if not is_instance_valid(controller) or not controller.has_method("get_snapshot") or controller.get_snapshot().get("game_only")!=true:return null
	if controller.get_snapshot().get("state") in ["UNBOUND","ERROR"]:return null
	var model:=controller.get_parent()
	if not is_instance_valid(model):return null
	var disc:=model.find_child(DISC,true,false) as MeshInstance3D
	if disc==null or disc.mesh==null or disc.mesh.get_surface_count()<1:return null
	if disc.get_parent().name!=CARRIAGE:return null
	return disc
func available(controller:Node,player:Node)->bool:
	return anchor(controller)!=null and is_instance_valid(player) and player.get("camera") is Camera3D
func enter(controller:Node,player:Node)->bool:
	if is_instance_valid(camera):return true
	if not available(controller,player):return false
	var target:=anchor(controller)
	previous_camera=player.get("camera") as Camera3D
	player_hud=player.get("hud") as Control
	if is_instance_valid(player_hud):
		hud_was_visible=player_hud.visible
		player_hud.hide()
	camera=Camera3D.new()
	camera.name="NavigatorSeat01GameCamera"
	camera.fov=72
	camera.near=0.05
	camera.far=previous_camera.far
	target.add_child(camera)
	camera.transform=Transform3D(Basis.looking_at(LOOK,Vector3.UP),EYE)
	camera.make_current()
	return true
func leave()->void:
	if is_instance_valid(camera):
		camera.clear_current(false)
		camera.queue_free()
	camera=null
	if is_instance_valid(previous_camera):previous_camera.make_current()
	previous_camera=null
	if is_instance_valid(player_hud):player_hud.visible=hud_was_visible
	player_hud=null
