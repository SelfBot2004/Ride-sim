extends "res://scripts/hub_walk_guide.gd"
## Optional on-foot guide for one exact 46.08m paved OSM approach line,
## bidirectionally traversed by the real game capsule. No real access claim.
const ENTRANCE=preload("res://scripts/entrance_route_data.gd")
const INNER=preload("res://scripts/entrance_inner_route_data.gd")
const ZOO=preload("res://scripts/zoo_paths_route_data.gd")
var inner_mode:=false
var zoo_mode:=false
const ZOO_BRANCH=preload("res://scripts/zoo_north_branch_data.gd")
const ZOO_NATURE=preload("res://scripts/zoo_nature_walk_data.gd")
var zoo_nature_mode:=false
var zoo_branch_mode:=false
const UNDERPASS_LINK=preload("res://scripts/inner_underpass_link_data.gd")
var underpass_link_mode:=false
const INNER_WEST=preload("res://scripts/inner_west_walk_data.gd")
var inner_west_mode:=false
const AQUARIUM_WALK=preload("res://scripts/aquarium_west_walk_data.gd")
var aquarium_walk_mode:=false
const METROPOLIS_WEST=preload("res://scripts/metropolis_west_walk_data.gd")
var metropolis_west_mode:=false
const AQUARIUM_EAST=preload("res://scripts/aquarium_east_loop_data.gd")
var aquarium_east_mode:=false
const METROPOLIS_ARRIVAL=preload("res://scripts/metropolis_arrival_walk_data.gd")
var metropolis_arrival_mode:=false
const AQUARIUM_SHORTCUT=preload("res://scripts/aquarium_shortcut_walk_data.gd")
var aquarium_shortcut_mode:=false
const ZOO_MAIN_NORTH=preload("res://scripts/zoo_main_north_link_data.gd")
var zoo_main_north_mode:=false
const FARM_NATURE_SIDE_LOOP=preload("res://scripts/farm_nature_side_loop_data.gd")
var farm_nature_side_loop_mode:=false
const MUDDY_DUCK_POND=preload("res://scripts/muddy_duck_pond_loop_data.gd")
var muddy_duck_pond_loop_mode:=false
const BROAD=preload("res://scripts/broad_park_walk_data.gd")
var broad_walk_id:=""
var toward_park:=true

func _build()->void:
	super._build()
	title_label.text="ENTRANCE APPROACH WALK"

func _read_route()->void:
	route_valid=false;points.clear();stations.clear();total_m=0.0;authored_m=0.0
	title_label.text=BROAD.title(broad_walk_id).to_upper() if not broad_walk_id.is_empty() else "MUDDY DUCK POND-SIDE WALK" if muddy_duck_pond_loop_mode else "NATURE DISCOVERY SIDE LOOP" if farm_nature_side_loop_mode else "ZOO MAIN–NORTH JUNCTION" if zoo_main_north_mode else "WESTERN PLAZA FOOTWAY" if metropolis_west_mode else "AQUARIUM SHORTCUT" if aquarium_shortcut_mode else "ARRIVAL PICNIC-PLAZA WALK" if metropolis_arrival_mode else "AQUARIUM EAST LOOP" if aquarium_east_mode else "AQUARIUM-SIDE WALK" if aquarium_walk_mode else "WESTERN JUNCTION WALK" if inner_west_mode else "INNER JUNCTION LINK" if underpass_link_mode else "NATURE DISCOVERY-SIDE WALK" if zoo_nature_mode else "ZOO NORTH JUNCTION WALK" if zoo_branch_mode else "ZOO PATHS WALK" if zoo_mode else ("INNER PARK JUNCTION WALK" if inner_mode else "ENTRANCE APPROACH WALK")
	streaming_pos=Vector3.INF;prior_stream_phase=""
	var d:=BROAD.verified(broad_walk_id) if not broad_walk_id.is_empty() else MUDDY_DUCK_POND.verified() if muddy_duck_pond_loop_mode else FARM_NATURE_SIDE_LOOP.verified() if farm_nature_side_loop_mode else ZOO_MAIN_NORTH.verified() if zoo_main_north_mode else METROPOLIS_WEST.verified() if metropolis_west_mode else AQUARIUM_SHORTCUT.verified() if aquarium_shortcut_mode else METROPOLIS_ARRIVAL.verified() if metropolis_arrival_mode else AQUARIUM_EAST.verified() if aquarium_east_mode else AQUARIUM_WALK.verified() if aquarium_walk_mode else INNER_WEST.verified() if inner_west_mode else UNDERPASS_LINK.verified() if underpass_link_mode else ZOO_NATURE.verified() if zoo_nature_mode else ZOO_BRANCH.verified() if zoo_branch_mode else ZOO.verified() if zoo_mode else (INNER.verified() if inner_mode else ENTRANCE.verified())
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
	if absf(total_m-(BROAD.length_m(broad_walk_id) if not broad_walk_id.is_empty() else MUDDY_DUCK_POND.LENGTH_M if muddy_duck_pond_loop_mode else FARM_NATURE_SIDE_LOOP.LENGTH_M if farm_nature_side_loop_mode else ZOO_MAIN_NORTH.LENGTH_M if zoo_main_north_mode else METROPOLIS_WEST.LENGTH_M if metropolis_west_mode else AQUARIUM_SHORTCUT.LENGTH_M if aquarium_shortcut_mode else METROPOLIS_ARRIVAL.LENGTH_M if metropolis_arrival_mode else AQUARIUM_EAST.LENGTH_M if aquarium_east_mode else AQUARIUM_WALK.LENGTH_M if aquarium_walk_mode else INNER_WEST.LENGTH_M if inner_west_mode else UNDERPASS_LINK.LENGTH_M if underpass_link_mode else ZOO_NATURE.LENGTH_M if zoo_nature_mode else ZOO_BRANCH.LENGTH_M if zoo_branch_mode else ZOO.LENGTH_M if zoo_mode else (INNER.LENGTH_M if inner_mode else ENTRANCE.LENGTH_M)))>0.003:return
	authored_m=total_m
	route_valid=true

func _navigator_resident()->bool:
	if metropolis_arrival_mode:return METROPOLIS_ARRIVAL.resident(world)
	if metropolis_west_mode:return METROPOLIS_WEST.resident(world)
	if inner_west_mode:return INNER_WEST.resident(world)
	if underpass_link_mode:return UNDERPASS_LINK.resident(world)
	if not is_instance_valid(loader) or not is_instance_valid(world):return false
	var resident:Variant=loader.get("loaded_model_ids")
	if not resident is Array:return false
	for id:String in (BROAD.REQUIRED if not broad_walk_id.is_empty() else MUDDY_DUCK_POND.REQUIRED if muddy_duck_pond_loop_mode else FARM_NATURE_SIDE_LOOP.REQUIRED if farm_nature_side_loop_mode else ZOO_MAIN_NORTH.REQUIRED if zoo_main_north_mode else AQUARIUM_SHORTCUT.REQUIRED if aquarium_shortcut_mode else AQUARIUM_EAST.REQUIRED if aquarium_east_mode else AQUARIUM_WALK.REQUIRED if aquarium_walk_mode else ZOO.REQUIRED if zoo_mode else ENTRANCE.REQUIRED):
		if not resident.has(id):return false
	if inner_mode:
		if not is_instance_valid(player):return false
		var at:=Vector2(player.global_position.x,player.global_position.z)
		for row:Dictionary in loader.get("records"):
			if row.id not in INNER.REQUIRED:continue
			var b:Rect2=row.bounds_rect
			var distance:=at.distance_to(Vector2(clampf(at.x,b.position.x,b.end.x),clampf(at.y,b.position.y,b.end.y)))
			if distance<=40.0 and not resident.has(row.id):return false
	var layers:Variant=world.get("layers")
	if not layers is Dictionary:return false
	var p:Variant=layers.get("PavingCollision");var f:Variant=layers.get("FenceCollision")
	if not is_instance_valid(p) or p.get("available")!=true or not is_instance_valid(f) or f.get("available")!=true or f.get("model_active")!=true:return false
	var active_models:Variant=p.get("active_models")
	return active_models is Dictionary and active_models.has("paving")

func _notify_completion()->void:
	if not broad_walk_id.is_empty() or muddy_duck_pond_loop_mode or farm_nature_side_loop_mode or zoo_main_north_mode or metropolis_west_mode or aquarium_shortcut_mode or metropolis_arrival_mode or aquarium_east_mode or aquarium_walk_mode or inner_mode or zoo_mode or underpass_link_mode or inner_west_mode:return # Preserve P12 journal-count semantics.
	var journal:Variant=world.get("visit_session") if is_instance_valid(world) else null
	if is_instance_valid(journal) and journal.has_method("record_entrance_walk_completed"):
		journal.call("record_entrance_walk_completed",self,completion_serial)

# Only the newly tested segment holds progress on a local streaming interruption.
func _update_live(delta:float)->void:
	if broad_walk_id.is_empty() and not muddy_duck_pond_loop_mode and not farm_nature_side_loop_mode and not zoo_main_north_mode and not metropolis_west_mode and not aquarium_shortcut_mode and not metropolis_arrival_mode and not aquarium_east_mode and not aquarium_walk_mode and not inner_mode and not zoo_mode and not underpass_link_mode and not inner_west_mode:
		super._update_live(delta);return
	if not route_valid:
		phase="UNAVAILABLE";_update_hud();return
	var present:=_navigator_resident()
	_asset_present=present
	if not present:
		if phase!="STREAMING":
			prior_stream_phase=phase;streaming_pos=player.global_position
		phase="STREAMING";_update_hud();return
	if phase=="STREAMING":
		if streaming_pos.is_finite() and player.global_position.distance_to(streaming_pos)<=0.65 and prior_stream_phase in ["TRACKING","ARRIVED"]:
			phase=prior_stream_phase;last_pos=player.global_position
		else:_reset_tracking()
		streaming_pos=Vector3.INF;prior_stream_phase=""
	if is_instance_valid(player):update_position(player.global_position,delta)
	_update_hud()

func _update_hud()->void:
	if not broad_walk_id.is_empty():_update_broad_walk_hud();return
	if muddy_duck_pond_loop_mode:
		_update_muddy_duck_pond_hud();return
	if farm_nature_side_loop_mode:
		_update_farm_nature_side_loop_hud();return
	if zoo_main_north_mode:
		_update_zoo_main_north_hud();return
	if metropolis_west_mode:
		_update_metropolis_west_hud();return
	if aquarium_shortcut_mode:
		_update_aquarium_shortcut_hud();return
	if metropolis_arrival_mode:
		_update_metropolis_arrival_hud();return
	if aquarium_east_mode:
		_update_aquarium_east_hud();return
	if aquarium_walk_mode:
		_update_aquarium_hud();return
	if inner_west_mode:
		_update_inner_west_hud();return
	if underpass_link_mode:
		_update_underpass_link_hud();return
	if zoo_nature_mode:
		_update_zoo_nature_hud();return
	if zoo_branch_mode:
		_update_zoo_branch_hud();return
	if zoo_mode:
		_update_zoo_hud();return
	if inner_mode:
		_update_inner_hud();return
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

func _update_inner_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to approach endpoint" if toward_park else "Go to inner junction";detail_label.text="Game walk • not connected to Hub"
		"TRACKING":status_label.text="Return to walk line" if off_route else "Walk toward inner junction" if toward_park else "Walk toward approach";detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Junction walk complete";detail_label.text="63.67 m • no onward Hub route"
	arrow.queue_redraw()

func _update_zoo_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Mansion House vicinity" if toward_park else "Go to eastern zoo path";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward eastern zoo path" if toward_park else "Walk toward Mansion House vicinity");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Zoo paths walk complete";detail_label.text="528.92 m • this path only"
	arrow.queue_redraw()

func _update_zoo_branch_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source branch unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to existing zoo walk junction" if toward_park else "Go to north path endpoint";detail_label.text="On foot • no arrival connection"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward north path endpoint" if toward_park else "Walk back to zoo walk junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Zoo branch walk complete";detail_label.text="83.51 m • no onward arrival route"
	arrow.queue_redraw()

func _update_zoo_nature_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source branch unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to existing zoo walk junction" if toward_park else "Go to Nature Discovery-side path";detail_label.text="On foot • no attraction entry claim"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward Nature Discovery-side path" if toward_park else "Walk back to zoo walk junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Nature-side walk complete";detail_label.text="86.53 m • no attraction entry claim"
	arrow.queue_redraw()

func _update_underpass_link_hud()->void:
	var target:=target_point()
	# Enter the original underpass only voluntarily with its existing context control.
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source junction unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for underpass surroundings";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to inner park junction" if toward_park else "Go to underpass south entry";detail_label.text="On foot • no real access claim"
		"TRACKING":status_label.text="Return to link line" if off_route else ("Walk to underpass entry" if toward_park else "Walk to inner park junction");detail_label.text="%.2f / %.2f m • game walk" % [station_m,total_m]
		"ARRIVED":
			status_label.text="Underpass entry reached" if toward_park else "Inner park junction reached"
			detail_label.text="Step to entry • tap UNDERPASS" if toward_park else "3.57 m • inner walk available"
	arrow.queue_redraw()


func _update_inner_west_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to inner park junction" if toward_park else "Go to western junction";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk to western junction" if toward_park else "Walk to inner park junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Western junction reached" if toward_park else "Inner park junction reached";detail_label.text="20.74 m • this verified path ends here"
	arrow.queue_redraw()


func _update_aquarium_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Zoo north junction" if toward_park else "Go to Aquarium-side path";detail_label.text="On foot • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward Aquarium-side junction" if toward_park else "Walk back to Zoo north junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Aquarium-side walk complete";detail_label.text="281.83 m • no Aquarium entry claim"
	arrow.queue_redraw()


func _update_aquarium_east_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Zoo main junction" if toward_park else "Go to Aquarium-west junction";detail_label.text="On foot • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward Aquarium-west junction" if toward_park else "Walk back to Zoo main junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Aquarium east loop complete";detail_label.text="177.23 m • no Aquarium entry claim"
	arrow.queue_redraw()


func _update_metropolis_west_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source footway unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to western junction" if toward_park else "Go to western footway end";detail_label.text="On foot • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward footway end" if toward_park else "Walk toward western junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Western footway end reached" if toward_park else "Western junction reached";detail_label.text="20.61 m • this verified path ends here"
	arrow.queue_redraw()


func _update_aquarium_shortcut_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Zoo main junction" if toward_park else "Go to Aquarium East junction";detail_label.text="On foot • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward Aquarium East junction" if toward_park else "Walk back to Zoo main junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Aquarium shortcut complete";detail_label.text="103.69 m • no Aquarium entry claim"
	arrow.queue_redraw()



func _update_metropolis_arrival_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source footway unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to inner walk junction" if toward_park else "Go to picnic-plaza footway end";detail_label.text="On foot • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward picnic plaza" if toward_park else "Walk toward inner walk junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Picnic-plaza footway end reached" if toward_park else "Inner walk junction reached";detail_label.text="23.51 m • this verified path ends here"
	arrow.queue_redraw()


func _update_zoo_main_north_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Zoo main junction" if toward_park else "Go to Zoo north junction";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward Zoo north junction" if toward_park else "Walk toward Zoo main junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Zoo main–north link complete";detail_label.text="%.2f m • game walk only" % total_m
	arrow.queue_redraw()


func _update_farm_nature_side_loop_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to Nature Discovery north-west junction" if toward_park else "Go to Nature Discovery south-east junction";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward south-east junction" if toward_park else "Walk toward north-west junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Nature Discovery loop complete";detail_label.text="%.2f m • game walk only" % total_m
	arrow.queue_redraw()


func _update_muddy_duck_pond_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for zoo source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to first pond junction" if toward_park else "Go to second pond junction";detail_label.text="Game walk • real access unverified"
		"TRACKING":status_label.text="Return to walk line" if off_route else ("Walk toward second pond junction" if toward_park else "Walk toward first pond junction");detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Pond-side walk complete";detail_label.text="%.2f m • game walk only" % total_m
	arrow.queue_redraw()

func _update_broad_walk_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player) and phase!="STREAMING"
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Wait for local source models";detail_label.text="Stay here • game route only"
		"WAITING":status_label.text="Go to tested walk endpoint";detail_label.text="On foot • no attraction entry"
		"TRACKING":status_label.text="Return to walk line" if off_route else "Follow the tested route";detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Walk complete";detail_label.text="%.2f m • this game walk only" % total_m
	arrow.queue_redraw()
