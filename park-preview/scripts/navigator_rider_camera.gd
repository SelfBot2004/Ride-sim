extends RefCounted
## Visual game cameras only, not rider eye measurements or a safety envelope.
## Exact individually-authored K33 saddle centres, with game offsets (.10m
## outward, .78m up) tested against the original imported visual animation.
const EYE:=Vector3(4.229864,1.59,0.03407545)
const LOOK:=Vector3(0.99030954,-0.13864784,0.007977855)
const DISC:="DISC_ROTATION_ROOT — pivot center"
const CARRIAGE:="CARRIAGE_TRAVEL_ROOT — visual rail following"
const MODEL_PATH:="res://actual_assets/navigator.glb"
const TABLE_PATH:="res://actual_assets/navigator_seat_povs.json"
const EXPECTED_ASSET_SHA:="834b8da6b2008085f0968e6a84b89b4129bde6b8f72bcb50e53d4622408abd61"
const EXPECTED_TABLE_SHA:="02a507cccb6a9e40eef22a17c455e29b4a18baca88ed142f499f47108e707721"
const EXPECTED_MASTER_SHA:="7fbb3cd6c8cde3de3be95afb8138a4d91030fe57e19dae094049c42a04d17c4e"
var camera:Camera3D
var previous_camera:Camera3D
var player_hud:Control
var hud_was_visible:=false
var _checked:=false
var _seats:Array[Dictionary]=[]
var _seat_index:=0
var _checked_disc_id:=0
var _mesh_ok:=false

static func _vector(value:Variant)->Vector3:
	if not value is Array or value.size()!=3:return Vector3.INF
	for n in value:
		if not (n is float or n is int) or not is_finite(float(n)):return Vector3.INF
	return Vector3(float(value[0]),float(value[1]),float(value[2]))

func _prepare_seats()->bool:
	if _checked:return not _seats.is_empty()
	_checked=true
	if not FileAccess.file_exists(TABLE_PATH) or FileAccess.get_sha256(TABLE_PATH)!=EXPECTED_TABLE_SHA:return false
	# Imported APKs need not retain raw glTF; validate the allow-listed source
	# manifest and mesh surface counts. In source projects hash raw bytes too.
	if FileAccess.file_exists(MODEL_PATH) and FileAccess.get_sha256(MODEL_PATH)!=EXPECTED_ASSET_SHA:return false
	if not FileAccess.file_exists("res://actual_assets/manifest.json"):return false
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or not manifest.get("models") is Array:return false
	var source_ok:=false
	for rec:Variant in manifest.models:
		if rec is Dictionary and rec.get("id")=="navigator" and rec.get("kind")=="authored_actual_recreation" and rec.get("path")==MODEL_PATH and rec.get("asset_sha256")==EXPECTED_ASSET_SHA and rec.get("source_master_hash")==EXPECTED_MASTER_SHA:source_ok=true
	if not source_ok:return false
	var proof:Variant=JSON.parse_string(FileAccess.get_file_as_string(TABLE_PATH))
	if not proof is Dictionary or proof.get("schema")!=1 or proof.get("kind")!="authored_saddle_game_camera_points" or proof.get("asset_sha256")!=EXPECTED_ASSET_SHA or proof.get("master_sha256")!=EXPECTED_MASTER_SHA or proof.get("mesh_triangle_counts")!=[365635.0,469492.0,15836.0] or not proof.get("rows") is Array or proof.rows.size()!=40:return false
	var result:Array[Dictionary]=[]
	for i in range(proof.rows.size()):
		var row:Variant=proof.rows[i]
		if not row is Dictionary or row.get("seat")!=i+1:return false
		var offset:=_vector(row.get("eye"));var look:=_vector(row.get("look"));var center:=_vector(row.get("center"))
		var clearance:Variant=row.get("clearance_m")
		if not offset.is_finite() or not look.is_finite() or not center.is_finite() or not (clearance is float or clearance is int) or not is_finite(float(clearance)) or float(clearance)<0.20:return false
		var outward:=Vector3(center.x,0,center.z).normalized()
		if absf(look.length()-1.0)>0.001 or outward.length_squared()<0.99 or offset.distance_to(center+outward*.10+Vector3.UP*.78)>0.001:return false
		result.append({"seat":i+1,"eye":offset,"look":look})
	if result[0].eye.distance_to(EYE)>0.00001 or result[0].look.distance_to(LOOK)>0.00001:return false
	_seats=result
	return true

static func _triangles(node:MeshInstance3D)->int:
	if node==null or not node.mesh is ArrayMesh:return -1
	var mesh:=node.mesh as ArrayMesh
	var n:=0
	for s in range(mesh.get_surface_count()):
		if mesh.surface_get_primitive_type(s)!=Mesh.PRIMITIVE_TRIANGLES:return -1
		var count:=mesh.surface_get_array_index_len(s)
		if count<=0:count=mesh.surface_get_array_len(s)
		if count%3!=0:return -1
		n+=count/3
	return n

func anchor(controller:Node)->Node3D:
	if not is_instance_valid(controller) or not controller.has_method("get_snapshot") or controller.get_snapshot().get("game_only")!=true:return null
	if controller.get_snapshot().get("state") in ["UNBOUND","ERROR"]:return null
	var model:=controller.get_parent()
	if not is_instance_valid(model):return null
	var disc:=model.find_child(DISC,true,false) as MeshInstance3D
	if disc==null or disc.mesh==null or disc.mesh.get_surface_count()<1:return null
	if disc.get_parent().name!=CARRIAGE or not disc.get_parent().get_parent() is MeshInstance3D:return null
	if not _prepare_seats():return null
	if disc.get_instance_id()!=_checked_disc_id:
		_checked_disc_id=disc.get_instance_id()
		_mesh_ok=_triangles(disc)==469492 and _triangles(disc.get_parent() as MeshInstance3D)==15836 and _triangles(disc.get_parent().get_parent() as MeshInstance3D)==365635
	return disc if _mesh_ok else null

func available(controller:Node,player:Node)->bool:
	return anchor(controller)!=null and is_instance_valid(player) and player.get("camera") is Camera3D

func seat_number()->int:
	return int(_seats[_seat_index].seat) if not _seats.is_empty() else 0

func seat_count()->int:
	return _seats.size()

func _apply_seat()->void:
	var row:=_seats[_seat_index]
	camera.name="NavigatorSeat%02dGameCamera" % int(row.seat)
	camera.transform=Transform3D(Basis.looking_at(row.look,Vector3.UP),row.eye)

func change_seat(delta:int,controller:Node)->bool:
	if not is_instance_valid(camera) or camera.get_parent()!=anchor(controller) or _seats.is_empty():return false
	_seat_index=posmod(_seat_index+delta,_seats.size())
	_apply_seat()
	return true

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
	camera.fov=72
	camera.near=0.05
	camera.far=previous_camera.far
	target.add_child(camera)
	_apply_seat()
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
