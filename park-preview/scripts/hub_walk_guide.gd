extends "res://scripts/navigator_queue_guide.gd"
## Live, optional, non-movement guidance for the one exact P08 game-tested
## Hub hardstanding walk. No navigation mesh, geometry or teleport is added.
const ROUTE_HASH := "4c6e35da89d7393b709f072847659a1c9f53ee087b2d0ea001cc7c0d5558e2c1"
const COLLISIONS := {"paving_collision":"2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83","fence_collision":"45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056","hub_collision_default":"7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f","navigator_collision":"fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d"}
const REQUIRED_MODELS := ["hub_context","hub_f1","paving","fences","navigator"]
const CLIFF_WALK=preload("res://scripts/hub_cliff_route_data.gd")
const EAST_WALK=preload("res://scripts/cliff_east_walk_data.gd")
const FACILITIES_WALK=preload("res://scripts/cliff_facilities_walk_data.gd")
const SPLOSH_WALK=preload("res://scripts/splosh_east_walk_data.gd")
var splosh_mode:=false
const FACILITIES_LOOP=preload("res://scripts/cliff_facilities_loop_data.gd")
var facilities_loop_mode:=false
var facilities_mode:=false
var east_mode:=false
var cliff_mode:=false
var streaming_pos:=Vector3.INF
var prior_stream_phase:=""
var toward_west := true
var completion_serial := 0

func _build()->void:
	super._build()
	title_label.text="HUB PLAZA WALK"

func _read_route()->void:
	title_label.text="CLIFF VIEWPOINT–FACILITIES LOOP" if facilities_loop_mode else "SPLISH SPLOSH-SIDE PATH" if splosh_mode else "FACILITIES-SIDE PATH" if facilities_mode else "CLIFF EAST PATH" if east_mode else ("HUB TO CLIFF WALK" if cliff_mode else "HUB PLAZA WALK")
	streaming_pos=Vector3.INF;prior_stream_phase=""
	if cliff_mode:
		_read_cliff_route()
		return
	route_valid=false;points.clear();stations.clear();total_m=0.0;authored_m=0.0
	data_path="res://data/hub_west_route.json"
	if not FileAccess.file_exists(data_path) or FileAccess.get_sha256(data_path)!=ROUTE_HASH:return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(data_path))
	if not d is Dictionary or d.get("id")!="hub_west_plaza" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("bidirectional_sections")!=232:return
	if d.get("route_proof_sha256")!="139893215bfdf543388e3fe4ca3f6f1cb1cfdaec5ef963e0b12fbd98b88a711f" or d.get("source_collision_sha256")!=COLLISIONS:return
	for id:String in COLLISIONS:
		var path:="res://actual_assets/"+id+".bin"
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=COLLISIONS[id]:return
	if not is_instance_valid(world):return
	var terrain_node:Variant=world.get("terrain")
	if not is_instance_valid(terrain_node) or not terrain_node.has_method("height_at"):return
	var raw:Variant=d.get("points")
	if not raw is Array or raw.size()!=116:return
	for v:Variant in raw:
		if not v is Array or v.size()!=2:return
		var x:=float(v[0]);var z:=float(v[1])
		var y:=float(terrain_node.call("height_at",x,z))
		var p:=Vector3(x,y,z)
		if not p.is_finite():return
		points.append(p)
	# Orient the same validated path toward the opposite endpoint. No alternate
	# shortcut or route between a remote player and the first endpoint is claimed.
	toward_west=not is_instance_valid(player) or _horizontal(player.global_position,points[0])<=_horizontal(player.global_position,points[-1])
	if not toward_west:points.reverse()
	stations.append(0.0)
	for i in range(1,points.size()):
		var distance:=_horizontal(points[i-1],points[i])
		if distance<=0.00001:return
		total_m+=distance;stations.append(total_m)
	if absf(total_m-float(d.get("route_length_m",-1)))>0.003:return
	authored_m=total_m
	route_valid=true

func _read_cliff_route()->void:
	route_valid=false;points.clear();stations.clear();total_m=0.0;authored_m=0.0
	var d:=FACILITIES_LOOP.verified() if facilities_loop_mode else SPLOSH_WALK.verified() if splosh_mode else FACILITIES_WALK.verified() if facilities_mode else EAST_WALK.verified() if east_mode else CLIFF_WALK.verified()
	if d.is_empty() or not is_instance_valid(world):return
	var t:Variant=world.get("terrain")
	if not is_instance_valid(t):return
	for q:Variant in d.points:
		if not q is Array or q.size()!=2:return
		var x:=float(q[0]);var z:=float(q[1])
		var pt:=Vector3(x,float(t.call("height_at",x,z)),z)
		if not pt.is_finite():return
		points.append(pt)
	toward_west=not is_instance_valid(player) or _horizontal(player.global_position,points[0])<=_horizontal(player.global_position,points[-1])
	if not toward_west:points.reverse()
	stations.append(0.0)
	for i:int in range(1,points.size()):
		var distance:=_horizontal(points[i-1],points[i])
		if distance<=0.00001:return
		total_m+=distance;stations.append(total_m)
	if absf(total_m-(FACILITIES_LOOP.LENGTH_M if facilities_loop_mode else SPLOSH_WALK.LENGTH_M if splosh_mode else FACILITIES_WALK.LENGTH_M if facilities_mode else EAST_WALK.LENGTH_M if east_mode else CLIFF_WALK.LENGTH_M))>0.004:return
	authored_m=total_m
	route_valid=true

func _navigator_resident()->bool:
	if cliff_mode:return _cliff_models_near()
	if not is_instance_valid(loader):return false
	var resident:Variant=loader.get("loaded_model_ids")
	if not resident is Array:return false
	for id in REQUIRED_MODELS:
		if not resident.has(id):return false
	return true

# Streaming contract: only models that could affect the local walk must be
# resident; farther assets load normally before the player reaches them.
func _cliff_models_near()->bool:
	if not is_instance_valid(loader) or not is_instance_valid(world) or not is_instance_valid(player):return false
	var layers:Dictionary=world.get("layers")
	var p:Variant=layers.get("PavingCollision");var f:Variant=layers.get("FenceCollision")
	if not is_instance_valid(p) or p.get("available")!=true or not is_instance_valid(f) or f.get("available")!=true or f.get("model_active")!=true:return false
	var active:Variant=p.get("active_models")
	if not active is Dictionary or not active.has("paving") or not active.has("hub_context"):return false
	var at:=Vector2(player.global_position.x,player.global_position.z)
	var resident:Variant=loader.get("loaded_model_ids")
	if not resident is Array:return false
	for row:Dictionary in loader.get("records"):
		if row.id not in (FACILITIES_LOOP.REQUIRED if facilities_loop_mode else SPLOSH_WALK.REQUIRED if splosh_mode else FACILITIES_WALK.REQUIRED if facilities_mode else EAST_WALK.REQUIRED if east_mode else CLIFF_WALK.REQUIRED):continue
		var b:Rect2=row.bounds_rect
		var d:=at.distance_to(Vector2(clampf(at.x,b.position.x,b.end.x),clampf(at.y,b.position.y,b.end.y)))
		if d<=40.0 and not resident.has(row.id):return false
	return true

# A local streaming interruption cannot advance progress or silently teleport.
# Resume only if the player stayed at the held position, otherwise reset.
func _update_live(delta:float)->void:
	if not cliff_mode:
		super._update_live(delta);return
	if not route_valid:
		phase="UNAVAILABLE";_update_hud();return
	var present:=_navigator_resident()
	_asset_present=present
	if not present:
		if phase!="STREAMING":
			prior_stream_phase=phase
			streaming_pos=player.global_position
		phase="STREAMING";_update_hud();return
	if phase=="STREAMING":
		if streaming_pos.is_finite() and player.global_position.distance_to(streaming_pos)<=0.65 and prior_stream_phase in ["TRACKING","ARRIVED"]:
			phase=prior_stream_phase;last_pos=player.global_position
		else:_reset_tracking()
		streaming_pos=Vector3.INF;prior_stream_phase=""
	if is_instance_valid(player):update_position(player.global_position,delta)
	_update_hud()

func update_position(pos:Vector3,delta:float)->void:
	if not route_valid or not pos.is_finite() or not is_finite(delta) or delta<0.0:return
	if phase=="ARRIVED":
		if last_pos.is_finite() and pos.distance_to(last_pos)>4.0:_reset_tracking()
		last_pos=pos
		return
	# Grounded physical motion only. A fall, free flight or teleport cannot
	# advance the progress cursor. The same P08 queue guide's bound is reused.
	if not is_instance_valid(player) or not player is CharacterBody3D or not player.is_on_floor():
		if phase=="TRACKING":
			if last_pos.is_finite() and pos.distance_to(last_pos)>2.4:_reset_tracking()
			else:off_route=true
		last_pos=pos
		return
	var old_phase:=phase
	super.update_position(pos,delta)
	if phase=="DECK":
		phase="ARRIVED"
		if old_phase=="TRACKING" and opened and _navigator_resident():
			completion_serial+=1
			_notify_completion()
	elif old_phase=="TRACKING" and phase=="WAITING":
		off_route=false

func _notify_completion()->void:
	if cliff_mode:return # Preserve existing visit-journal schema and Hub count.
	var journal:Variant=world.get("visit_session") if is_instance_valid(world) else null
	if is_instance_valid(journal) and journal.has_method("record_hub_walk_completed"):
		journal.call("record_hub_walk_completed",self,completion_serial)

func target_point()->Vector3:
	if phase=="ARRIVED":return Vector3.INF
	return super.target_point()

func _update_hud()->void:
	if cliff_mode:
		_update_cliff_hud()
		return
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player)
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Loading Hub surroundings";detail_label.text="Requires the five actual models."
		"WAITING":status_label.text="Go to Hub start" if toward_west else "Go to west start";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else "Walk toward west plaza" if toward_west else "Walk toward Hub";detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Plaza walk complete";detail_label.text="25.24 m • game walk complete"
	arrow.queue_redraw()


func _update_cliff_hud()->void:
	if facilities_loop_mode:
		_update_facilities_loop_hud();return
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text=("Go to Cliff-east junction" if toward_west else "Go to Splosh-side path start") if splosh_mode else ("Go to eastern path junction" if toward_west else "Go to facilities-side path start") if facilities_mode else ("Go to Cliff junction" if toward_west else "Go to eastern path start") if east_mode else ("Go to Hub start" if toward_west else "Go to Cliff viewpoint");detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else (("Walk toward Splosh-side path" if toward_west else "Walk toward Cliff-east junction") if splosh_mode else ("Walk toward facilities-side path" if toward_west else "Walk toward eastern path junction") if facilities_mode else (("Walk toward eastern path" if toward_west else "Walk toward Cliff junction") if east_mode else ("Walk toward Cliff viewpoint" if toward_west else "Walk toward Hub")));detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Splosh-side walk complete" if splosh_mode else "Facilities-side walk complete" if facilities_mode else "Eastern path walk complete" if east_mode else "Viewpoint walk complete";detail_label.text="86.79 m • no water play or ride access" if splosh_mode else "70.47 m • no facility access claim" if facilities_mode else "218.27 m • game walk only" if east_mode else "140.74 m • no loading platform access"
	arrow.queue_redraw()


func _update_facilities_loop_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Cliff viewpoint junction" if toward_west else "Go to facilities-side junction";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward facilities-side junction" if toward_west else "Walk toward Cliff viewpoint junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Cliff facilities loop complete";detail_label.text="%.2f m • no facility entry claim" % total_m
	arrow.queue_redraw()
