extends "res://scripts/hub_walk_guide.gd"
## Game-only walk over an unchanged, source-pinned local corridor. No movement
## command, real-world access or visit checkpoint is added.
const WALK_PATH := "res://data/velocity_underpass_walk.json"
const WALK_SHA := "59139a48be35c9fc642fd8f456e1e3672e1f5ceb84839e09dff5b50159ec778d"
const WALK_MODELS := ["velocity_station","velocity_train","velocity_track","paving","fences","hub_context","scenic"]
const SOUTH := Vector3(-35.5,0.305,55.31)
const NORTH := Vector3(-40.42,-0.365,-19.0)
const WALK_LENGTH := 80.93000415344233
var toward_north := true

static func entry_near(subject:CharacterBody3D,park:Node)->bool:
	if not is_instance_valid(subject) or not subject.is_on_floor():return false
	var near:=subject.global_position.distance_to(SOUTH)<=0.65 or subject.global_position.distance_to(NORTH)<=0.65
	return near and resident(park)

static func resident(park:Node)->bool:
	if not is_instance_valid(park):return false
	var t:Variant=park.get("terrain")
	if not is_instance_valid(t):return false
	var corridor:Variant=t.get("_velocity_underpass")
	if corridor==null or corridor.get("installed")!=true:return false
	var layers:Variant=park.get("layers")
	if not layers is Dictionary:return false
	var models:Variant=layers.get("ActualModels")
	if not is_instance_valid(models):return false
	for id:String in WALK_MODELS:
		if not models.loaded_model_ids.has(id):return false
	var p:Variant=layers.get("PavingCollision");var f:Variant=layers.get("FenceCollision")
	return is_instance_valid(p) and p.get("available")==true and p.active_models.has("paving") and is_instance_valid(f) and f.get("available")==true and f.get("model_active")==true

func _build()->void:
	super._build()
	title_label.text="UNDERPASS WALK"

func _read_route()->void:
	route_valid=false;points.clear();stations.clear();total_m=0;authored_m=0
	if FileAccess.get_sha256(WALK_PATH)!=WALK_SHA or not entry_near(player as CharacterBody3D,world):return
	var rows:Variant=JSON.parse_string(FileAccess.get_file_as_string(WALK_PATH))
	if not rows is Array or rows.size()!=151:return
	for row:Variant in rows:
		if not row is Array or row.size()!=3:return
		var p:=Vector3(float(row[0]),float(row[1]),float(row[2]))
		if not p.is_finite():return
		# P19 proof contains one repeated exact source sample at z=26. Retain
		# all raw records by hash; collapse only adjacent identical positions
		# for nonzero arc-length parameterization.
		if points.is_empty() or p!=points[-1]:points.append(p)
	if points.size()!=150:return
	if not points[0].is_equal_approx(SOUTH) or not points[-1].is_equal_approx(NORTH):return
	toward_north=player.global_position.distance_to(SOUTH)<player.global_position.distance_to(NORTH)
	if not toward_north:points.reverse()
	stations.append(0.0)
	for i:int in range(1,points.size()):
		var distance:=points[i].distance_to(points[i-1])
		if distance<=0.00001:return
		total_m+=distance;stations.append(total_m)
	if absf(total_m-WALK_LENGTH)>0.003:return
	authored_m=total_m
	route_valid=true

func _navigator_resident()->bool:
	return resident(world)

# No visit journal counter or checkpoint migration.
func _notify_completion()->void:pass

func _update_live(delta:float)->void:
	if opened and not resident(world):
		close_guide()
		return
	super._update_live(delta)

func _update_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player)
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source walk unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Surroundings unavailable";detail_label.text="Game walk only"
		"WAITING":status_label.text="Start at path end";detail_label.text="Game route • real access unverified"
		"TRACKING":status_label.text="Return to path" if off_route else "Follow underpass";detail_label.text="%.1f / %.1f m • game walk" % [station_m,total_m]
		"ARRIVED":status_label.text="Walk complete";detail_label.text="80.93 m • Close to reverse"
	arrow.queue_redraw()
