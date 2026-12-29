extends "res://scripts/hub_walk_guide.gd"
## Optional on-foot guide for one exact 46.08m paved OSM approach line,
## bidirectionally traversed by the real game capsule. No real access claim.
const ENTRANCE=preload("res://scripts/entrance_route_data.gd")
var toward_park:=true

func _build()->void:
	super._build()
	title_label.text="ENTRANCE APPROACH WALK"

func _read_route()->void:
	route_valid=false;points.clear();stations.clear();total_m=0.0;authored_m=0.0
	var d:=ENTRANCE.verified()
	if d.is_empty() or not is_instance_valid(world):return
	var terrain_node:Variant=world.get("terrain")
	if not is_instance_valid(terrain_node) or not terrain_node.has_method("height_at"):return
	for v:Variant in d.points:
		if not v is Array or v.size()!=2:return
		var x:=float(v[0]);var z:=float(v[1])
		var p:=Vector3(x,float(terrain_node.call("height_at",x,z)),z)
		if not p.is_finite():return
		points.append(p)
	toward_park=not is_instance_valid(player) or _horizontal(player.global_position,points[0])<=_horizontal(player.global_position,points[-1])
	if not toward_park:points.reverse()
	stations.append(0.0)
	for i in range(1,points.size()):
		var distance:=_horizontal(points[i-1],points[i])
		if distance<=0.00001:return
		total_m+=distance;stations.append(total_m)
	if absf(total_m-ENTRANCE.LENGTH_M)>0.003:return
	authored_m=total_m
	route_valid=true

func _navigator_resident()->bool:
	if not is_instance_valid(loader) or not is_instance_valid(world):return false
	var resident:Variant=loader.get("loaded_model_ids")
	if not resident is Array:return false
	for id:String in ENTRANCE.REQUIRED:
		if not resident.has(id):return false
	var layers:Variant=world.get("layers")
	if not layers is Dictionary:return false
	var p:Variant=layers.get("PavingCollision");var f:Variant=layers.get("FenceCollision")
	if not is_instance_valid(p) or p.get("available")!=true or not is_instance_valid(f) or f.get("available")!=true or f.get("model_active")!=true:return false
	var active_models:Variant=p.get("active_models")
	return active_models is Dictionary and active_models.has("paving")

func _notify_completion()->void:
	var journal:Variant=world.get("visit_session") if is_instance_valid(world) else null
	if is_instance_valid(journal) and journal.has_method("record_entrance_walk_completed"):
		journal.call("record_entrance_walk_completed",self,completion_serial)

func _update_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player)
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Loading entrance surroundings";detail_label.text="Requires actual source models."
		"WAITING":status_label.text="Go to approach start";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else "Walk toward park side" if toward_park else "Walk toward arrival";detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Approach walk complete";detail_label.text="46.08 m • game walk complete"
	arrow.queue_redraw()
