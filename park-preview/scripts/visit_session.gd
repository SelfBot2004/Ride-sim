extends Node
## Local game-only Visit Journal. Saves a canonical source-backed viewpoint ID,
## never an arbitrary floor, ride deck or private real-world location record.
signal changed
const ORIGIN := [477811.6840217991,480005.8051896143,23.0]
const FILE_SCHEMA := 1
const AUTOSAVE_SEC := 12.0
const MAX_SAVE_BYTES := 65536
var save_path := "user://flamingo_visit_v1.json"
var map_path := "res://data/park_map_data.json"
var park: Node
var player: CharacterBody3D
var loader: Node
var terrain: Node
var entrance := Vector3.INF
var checkpoints: Dictionary = {}
var state: Dictionary = {}
var has_saved := false
var awaiting_continue := false
var dirty := false
var feedback := ""
var _save_clock := 0.0
var _checkpoint_clock := 0.0
var _last_position := Vector3.INF
var _controller: Node
var _controller_previous := ""
var _guide_previous := ""
var _guide_id := 0
var _hub_guide_id := 0
var _hub_completed_serial := 0
var _entrance_guide_id := 0
var _entrance_completed_serial := 0

func configure(world:Node,subject:CharacterBody3D,actual:Node,ground:Node,spawn:Vector3)->void:
	park=world;player=subject;loader=actual;terrain=ground;entrance=spawn
	_read_checkpoints()
	state=_new_state()
	if entrance.is_finite():state.checkpoint_id="entrance"
	var saved:=_read_file(save_path)
	if saved.is_empty():
		saved=_read_file(save_path+".bak")
		if not saved.is_empty():feedback="Recovered your previous saved visit."
	if not saved.is_empty():
		state=saved
		# Additive extension of v1: older valid envelopes did not contain this stat.
		if not state.has("hub_plaza_walks"):state.hub_plaza_walks=0
		if not state.has("entrance_approach_walks"):state.entrance_approach_walks=0
		has_saved=true
		awaiting_continue=true
	else:
		has_saved=false;awaiting_continue=false
	_last_position=player.global_position
	set_physics_process(true)
	changed.emit()

func _new_state()->Dictionary:
	return {"schema":FILE_SCHEMA,"origin":ORIGIN,"checkpoint_id":"entrance","yaw":0.0,"pitch":0.0,"walk_m":0.0,"visited_ids":[],"navigator_visual_cycles":0,"navigator_queue_walks":0,"hub_plaza_walks":0,"entrance_approach_walks":0,"saved_unix":0}

func _read_checkpoints()->void:
	checkpoints.clear()
	if entrance.is_finite():
		checkpoints["entrance"]={"id":"entrance","name":"Entrance","point":Vector2(entrance.x,entrance.z),"required_models":[]}
	if not FileAccess.file_exists(map_path):return
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not data is Dictionary or data.get("schema")!=1 or data.get("origin")!=ORIGIN:return
	for row:Variant in data.get("candidates",[]):
		if not row is Dictionary or not row.get("point_xz") is Array or row.point_xz.size()!=2 or not row.get("required_models") is Array:continue
		var id:=str(row.get("id",""))
		var p:=Vector2(float(row.point_xz[0]),float(row.point_xz[1]))
		if id.is_empty() or id.length()>64 or not p.is_finite() or checkpoints.has(id):continue
		checkpoints[id]={"id":id,"name":str(row.get("name",id)),"point":p,"required_models":row.required_models}

	var zoo:=preload("res://scripts/zoo_paths_route_data.gd").start_checkpoint(preload("res://scripts/zoo_paths_route_data.gd").verified(map_path))
	if not zoo.is_empty():checkpoints[zoo.id]=zoo

static func _finite(value:Variant)->bool:
	return (value is int or value is float) and is_finite(float(value))

static func validate_payload(value:Variant)->bool:
	if not value is Dictionary or value.get("schema")!=FILE_SCHEMA or value.get("origin")!=ORIGIN:return false
	if not value.get("checkpoint_id") is String or value.checkpoint_id.is_empty() or value.checkpoint_id.length()>64:return false
	for key in ["yaw","pitch","walk_m","navigator_visual_cycles","navigator_queue_walks","saved_unix"]:
		if not _finite(value.get(key)):return false
	if absf(float(value.yaw))>TAU+0.001 or absf(float(value.pitch))>1.45+0.001:return false
	if float(value.walk_m)<0.0 or float(value.walk_m)>10000000:return false
	for key in ["navigator_visual_cycles","navigator_queue_walks","saved_unix"]:
		var n:=float(value[key])
		if n<0.0 or n>10000000000.0 or floorf(n)!=n:return false
	for key in ["hub_plaza_walks","entrance_approach_walks"]:
		if value.has(key):
			if not _finite(value[key]):return false
			var count:=float(value[key])
			if count<0.0 or count>10000000000.0 or floorf(count)!=count:return false
	if not value.get("visited_ids") is Array or value.visited_ids.size()>128:return false
	var seen:Dictionary={}
	for id:Variant in value.visited_ids:
		if not id is String or id.is_empty() or id.length()>64 or seen.has(id):return false
		seen[id]=true
	return true

func _read_file(path:String)->Dictionary:
	if not FileAccess.file_exists(path):return {}
	var f:=FileAccess.open(path,FileAccess.READ)
	if f==null or f.get_length()>MAX_SAVE_BYTES:return {}
	var envelope:Variant=JSON.parse_string(f.get_as_text())
	f.close()
	if not envelope is Dictionary or envelope.get("schema")!=FILE_SCHEMA or not envelope.get("payload_json") is String or not envelope.get("sha256") is String:return {}
	if envelope.payload_json.sha256_text()!=envelope.sha256:return {}
	var value:Variant=JSON.parse_string(envelope.payload_json)
	return value if validate_payload(value) else {}

## Crash-safe commit: verified temp file, last verified primary retained as backup,
## then same-directory rename. A corrupt primary never replaces a valid backup.
func save_now()->bool:
	if awaiting_continue:
		feedback="Choose Continue or Entrance before replacing the previous visit."
		changed.emit();return false
	var snapshot:=state.duplicate(true)
	snapshot.saved_unix=int(Time.get_unix_time_from_system())
	if not validate_payload(snapshot):
		feedback="Visit data invalid; previous save preserved.";changed.emit();return false
	var payload:=JSON.stringify(snapshot,"",true,true)
	var envelope:=JSON.stringify({"schema":FILE_SCHEMA,"payload_json":payload,"sha256":payload.sha256_text()})
	var temp:=save_path+".tmp";var backup:=save_path+".bak"
	var f:=FileAccess.open(temp,FileAccess.WRITE)
	if f==null:feedback="Could not write local visit save.";changed.emit();return false
	f.store_string(envelope);f.flush();f.close()
	if _read_file(temp).is_empty():feedback="Save verification failed; previous visit preserved.";changed.emit();return false
	var current_valid:=not _read_file(save_path).is_empty()
	var primary_abs:=ProjectSettings.globalize_path(save_path)
	var backup_abs:=ProjectSettings.globalize_path(backup)
	var temp_abs:=ProjectSettings.globalize_path(temp)
	if FileAccess.file_exists(save_path):
		if current_valid:
			if FileAccess.file_exists(backup) and DirAccess.remove_absolute(backup_abs)!=OK:
				feedback="Could not rotate backup; previous visit preserved.";changed.emit();return false
			if DirAccess.rename_absolute(primary_abs,backup_abs)!=OK:
				feedback="Could not preserve previous visit.";changed.emit();return false
		else:
			if DirAccess.remove_absolute(primary_abs)!=OK:
				feedback="Could not replace invalid primary; backup preserved.";changed.emit();return false
	if DirAccess.rename_absolute(temp_abs,primary_abs)!=OK:
		if not FileAccess.file_exists(save_path) and FileAccess.file_exists(backup):DirAccess.copy_absolute(backup_abs,primary_abs)
		feedback="Could not commit visit save; previous backup preserved.";changed.emit();return false
	if _read_file(save_path).is_empty():
		if FileAccess.file_exists(backup):DirAccess.copy_absolute(backup_abs,primary_abs)
		feedback="Committed save failed verification.";changed.emit();return false
	state.saved_unix=snapshot.saved_unix
	has_saved=true;dirty=false;_save_clock=0.0
	feedback="Visit saved locally."
	changed.emit()
	return true

func _available_model_ids()->Array[String]:
	var ids:Array[String]=[]
	if not is_instance_valid(loader):return ids
	var rows:Variant=loader.get("records")
	var missing:Variant=loader.get("missing_model_ids")
	if rows is Array:
		for row:Variant in rows:
			if row is Dictionary and row.get("kind")=="authored_actual_recreation":
				var id:=str(row.get("id",""))
				if not id.is_empty() and not ids.has(id) and (not missing is Array or not missing.has(id)):ids.append(id)
	return ids

func _checkpoint_available(id:String,resident:bool=false)->bool:
	if not checkpoints.has(id) or not is_instance_valid(terrain) or not terrain.has_method("height_at"):return false
	var row:Dictionary=checkpoints[id]
	var available:=_available_model_ids()
	var loaded:Variant=loader.get("loaded_model_ids") if is_instance_valid(loader) else []
	for model:Variant in row.required_models:
		if not available.has(str(model)) or (resident and (not loaded is Array or not loaded.has(str(model)))):return false
	return is_finite(float(terrain.call("height_at",row.point.x,row.point.y)))

func _capture_checkpoint()->void:
	if not player.is_on_floor():return
	var here:=Vector2(player.global_position.x,player.global_position.z)
	var nearest:=""
	var distance:=2.5
	for id:String in checkpoints.keys():
		if not _checkpoint_available(id,true):continue
		var row:Dictionary=checkpoints[id]
		var ground:=float(terrain.call("height_at",row.point.x,row.point.y))
		# Never save nearby upper decks or roofs as a ground checkpoint.
		if absf(player.global_position.y-ground)>0.80:continue
		var d:float=row.point.distance_to(here)
		if d<distance:
			distance=d;nearest=id
	if nearest.is_empty():return
	var yaw:=wrapf(player.global_rotation.y,-PI,PI)
	var pitch:=clampf(float(player.get("look_pitch")) if _finite(player.get("look_pitch")) else 0.0,-1.45,1.45)
	if state.checkpoint_id!=nearest or absf(wrapf(yaw-float(state.yaw),-PI,PI))>0.06 or absf(pitch-float(state.pitch))>0.06:
		state.checkpoint_id=nearest;state.yaw=yaw;state.pitch=pitch;dirty=true
	if not state.visited_ids.has(nearest):
		state.visited_ids.append(nearest);dirty=true;changed.emit()

func _physics_process(delta:float)->void:
	if not is_instance_valid(player):return
	var pos:=player.global_position
	if awaiting_continue:
		_last_position=pos;return
	if _last_position.is_finite() and player.is_on_floor() and delta>0.0 and delta<0.25:
		var distance:=Vector2(pos.x-_last_position.x,pos.z-_last_position.z).length()
		# Genuine grounded walking only. A map teleport / reset jumps beyond the
		# maximum per-frame player speed and never adds distance.
		if distance>=0.0005 and distance<=maxf(0.12,delta*7.2):
			state.walk_m=float(state.walk_m)+distance
			dirty=true
	_last_position=pos
	_checkpoint_clock+=delta
	if _checkpoint_clock>=0.35:
		_checkpoint_clock=0.0
		_capture_checkpoint()
		_observe_guide()
	_save_clock+=delta
	if dirty and _save_clock>=AUTOSAVE_SEC:
		_save_clock=0.0;save_now()

func _observe_guide()->void:
	var g:Variant=park.get("navigator_guide") if is_instance_valid(park) else null
	if not is_instance_valid(g) or not g.has_method("snapshot") or g.get("opened")!=true:
		_guide_id=0;_guide_previous="";return
	var id:int=g.get_instance_id()
	var snap:Variant=g.call("snapshot")
	if not snap is Dictionary:return
	var phase:=str(snap.get("phase",""))
	if id!=_guide_id:
		_guide_id=id;_guide_previous=phase;return
	if _guide_previous=="TRACKING" and phase=="DECK" and snap.get("route_valid")==true and _finite(snap.get("station_m")) and _finite(snap.get("total_m")) and float(snap.total_m)>0 and float(snap.station_m)>=float(snap.total_m)-0.01:
		state.navigator_queue_walks=int(state.navigator_queue_walks)+1;dirty=true;changed.emit()
	_guide_previous=phase

## Called synchronously on a genuine Hub guide endpoint transition, so closing
## and immediately reopening the same guide cannot lose or double-credit it.
## The guide only reaches ARRIVED through the existing grounded source walk.
func record_hub_walk_completed(guide:Node,serial:int)->void:
	if awaiting_continue or not is_instance_valid(park) or not is_instance_valid(guide):return
	if guide!=park.get("hub_walk_guide") or guide.get("opened")!=true or serial<=0:return
	if guide.get("completion_serial")!=serial or not guide.has_method("snapshot") or not guide.has_method("_navigator_resident") or not guide.call("_navigator_resident"):return
	if not is_instance_valid(player) or not player.is_on_floor():return
	var snap:Variant=guide.call("snapshot")
	if not snap is Dictionary or snap.get("route_valid")!=true or snap.get("phase")!="ARRIVED":return
	if not _finite(snap.get("station_m")) or not _finite(snap.get("total_m")) or not is_equal_approx(float(snap.total_m),25.2417134) or absf(float(snap.station_m)-float(snap.total_m))>0.001:return
	var guide_id:=guide.get_instance_id()
	if guide_id!=_hub_guide_id:
		_hub_guide_id=guide_id;_hub_completed_serial=0
	if serial<=_hub_completed_serial:return
	_hub_completed_serial=serial
	state.hub_plaza_walks=int(state.get("hub_plaza_walks",0))+1
	dirty=true
	changed.emit()

## Exact source approach guide reports a grounded full traversal once.
## Old saved v1 journals retain all existing values; no retroactive credit.
func record_entrance_walk_completed(guide:Node,serial:int)->void:
	if awaiting_continue or not is_instance_valid(park) or not is_instance_valid(guide):return
	if guide!=park.get("entrance_walk_guide") or guide.get("opened")!=true or serial<=0:return
	if guide.get("completion_serial")!=serial or not guide.has_method("snapshot") or not guide.has_method("_navigator_resident") or not guide.call("_navigator_resident"):return
	if not is_instance_valid(player) or not player.is_on_floor():return
	var snap:Variant=guide.call("snapshot")
	if not snap is Dictionary or snap.get("route_valid")!=true or snap.get("phase")!="ARRIVED":return
	if not _finite(snap.get("station_m")) or not _finite(snap.get("total_m")) or not is_equal_approx(float(snap.total_m),46.082602004173346) or absf(float(snap.station_m)-float(snap.total_m))>0.001:return
	var guide_id:=guide.get_instance_id()
	if guide_id!=_entrance_guide_id:
		_entrance_guide_id=guide_id;_entrance_completed_serial=0
	if serial<=_entrance_completed_serial:return
	_entrance_completed_serial=serial
	state.entrance_approach_walks=int(state.get("entrance_approach_walks",0))+1
	dirty=true
	changed.emit()

func bind_navigator_controller(controller:Node)->void:
	if is_instance_valid(_controller) and _controller.has_signal("state_changed") and _controller.state_changed.is_connected(_controller_changed):
		_controller.state_changed.disconnect(_controller_changed)
	_controller=controller;_controller_previous=""
	if is_instance_valid(controller) and controller.has_method("get_snapshot") and controller.has_signal("state_changed"):
		var snap:Variant=controller.call("get_snapshot")
		if snap is Dictionary and snap.get("game_only")==true:_controller_previous=str(snap.get("state",""))
		controller.state_changed.connect(_controller_changed)

func _controller_changed(_previous:int,_current:int)->void:
	if not is_instance_valid(_controller):return
	var snap:Variant=_controller.call("get_snapshot")
	if not snap is Dictionary or snap.get("game_only")!=true:return
	var current:=str(snap.get("state",""))
	if not awaiting_continue and _controller_previous=="RUNNING" and current=="COMPLETE" and _finite(snap.get("visual_progress")) and float(snap.visual_progress)>=0.999:
		state.navigator_visual_cycles=int(state.navigator_visual_cycles)+1;dirty=true;changed.emit()
	_controller_previous=current

## Called after the existing source-aware map confirms a successful destination
## selection. Stores canonical viewpoint identity; visit count still requires
## actual model residency and a physically grounded player.
func note_checkpoint_selected(id:String)->void:
	if awaiting_continue or not _checkpoint_available(id):return
	state.checkpoint_id=id
	state.yaw=wrapf(player.global_rotation.y,-PI,PI)
	state.pitch=clampf(float(player.get("look_pitch")) if _finite(player.get("look_pitch")) else 0.0,-1.45,1.45)
	_last_position=player.global_position
	dirty=true
	changed.emit()

func resume_checkpoint()->bool:
	if not has_saved and awaiting_continue:
		feedback="No valid saved visit.";changed.emit();return false
	return _go(str(state.checkpoint_id),true)

func return_entrance()->bool:
	return _go("entrance",false)

func _go(id:String,restore_camera:bool)->bool:
	if not _checkpoint_available(id) or not is_instance_valid(player) or not player.has_method("teleport_destination"):
		feedback="Saved viewpoint unavailable. Choose Entrance to keep your journal.";changed.emit();return false
	var row:Dictionary=checkpoints[id]
	var h:=float(terrain.call("height_at",row.point.x,row.point.y))
	if not bool(player.call("teleport_destination",Vector3(row.point.x,h,row.point.y))):
		feedback="Could not reach this preview checkpoint.";changed.emit();return false
	if restore_camera:
		player.rotation.y=float(state.yaw)
		player.set("look_pitch",float(state.pitch))
		var camera:Variant=player.get("camera")
		if camera is Camera3D:camera.rotation.x=float(state.pitch)
	else:
		player.rotation.y=0.0;player.set("look_pitch",0.0)
		var camera:Variant=player.get("camera")
		if camera is Camera3D:camera.rotation.x=0.0
		state.yaw=0.0;state.pitch=0.0
	awaiting_continue=false
	state.checkpoint_id=id
	_last_position=player.global_position
	dirty=true
	feedback="Continued at "+str(row.name)+"."
	if id=="navigator" and park.has_method("request_navigator_guide"):park.call("request_navigator_guide")
	elif park.has_method("close_navigator_guide"):park.call("close_navigator_guide")
	changed.emit()
	return true

func get_view()->Dictionary:
	var id:=str(state.get("checkpoint_id","entrance"))
	var checkpoint_name:=str(checkpoints.get(id,{}).get("name","Unavailable checkpoint"))
	var total:=0;var visited:=0
	for key:String in checkpoints.keys():
		if _checkpoint_available(key):
			total+=1
			if state.visited_ids.has(key):visited+=1
	return {"checkpoint_name":checkpoint_name,"checkpoint_id":id,"can_resume":_checkpoint_available(id),"can_entrance":_checkpoint_available("entrance"),"has_saved":has_saved,"awaiting_continue":awaiting_continue,"dirty":dirty,"walk_m":float(state.get("walk_m",0.0)),"visited":visited,"available":total,"navigator_visual_cycles":int(state.get("navigator_visual_cycles",0)),"navigator_queue_walks":int(state.get("navigator_queue_walks",0)),"hub_plaza_walks":int(state.get("hub_plaza_walks",0)),"entrance_approach_walks":int(state.get("entrance_approach_walks",0)),"feedback":feedback}

func _notification(what:int)->void:
	if what in [NOTIFICATION_APPLICATION_PAUSED,NOTIFICATION_WM_CLOSE_REQUEST] and dirty and not awaiting_continue:
		save_now()
