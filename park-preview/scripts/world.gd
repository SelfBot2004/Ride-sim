extends Node3D
## Instantiates distinct preview layers in strict terrain-first order.
## Source-derived authored visual integration, never generic stand-ins.
## This is not the K36 authoring master and not real park operating software.
const START_XZ := Vector2(-60.3, 154.0)

var terrain: Node3D
var player: CharacterBody3D
var layers: Dictionary = {}
var spawn: Vector3
var boot_complete := false
var navigator_controller: Node
var navigator_panel: Node
var park_map_panel: Node
var visual_quality: Node
var navigator_guide: Node
var hub_walk_guide: Node
var entrance_walk_guide: Node
var underpass_walk_guide: Node
const UNDERPASS_LINK=preload("res://scripts/inner_underpass_link_data.gd")
const UNDERPASS_GUIDE=preload("res://scripts/velocity_underpass_guide.gd")
var visit_session: Node
var visit_panel: CanvasLayer
var pause_menu: CanvasLayer
var _menu_back_guard_until := 0
# A real Android Back notification is broadcast to multiple nodes. Claim it once.
# The process-frame marker prevents a deeper layer reacting to the same broadcast;
# the time bound also permits independent delayed direct input/tests in that frame.
var _android_back_frame:=-1
var _android_back_msec:=-1
var hub_inspection: Node3D
var hub_inspection_panel: CanvasLayer
var _inspection_area := ""

func _ready() -> void:
	environment_setup()
	terrain = _add_layer("Terrain", "res://scripts/terrain.gd")
	if terrain == null or not terrain.has_method("height_at"):
		push_error("Terrain must provide height_at before preview can start.")
		return
	# User's latest direction: actual authored assets only. P01 generic layers are retained
	# as historical source, but are not instantiated in this build.
	var actual:=_add_layer("ActualModels", "res://scripts/actual_models.gd")
	if actual == null:
		push_error("Actual model loader failed")
		return
	visual_quality=Node.new()
	visual_quality.name="VisualQuality"
	visual_quality.set_script(preload("res://scripts/visual_quality.gd"))
	add_child(visual_quality)
	visual_quality.configure(self,get_node("SoftDaylight"))
	actual.model_loaded.connect(_model_loaded)
	actual.model_unloading.connect(_model_unloading)
	_add_layer("FenceCollision", "res://scripts/fence_collision.gd")
	_add_layer("PavingCollision", "res://scripts/paving_collision.gd")
	var h: float = terrain.call("height_at",START_XZ.x,START_XZ.y)
	if not is_finite(h):
		push_error("Spawn has no valid terrain")
		return
	spawn = Vector3(START_XZ.x,h+0.16,START_XZ.y)
	var player_script: Script = load("res://scripts/player.gd")
	if player_script == null:
		push_error("Player script missing")
		return
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(player_script)
	player.position = spawn
	add_child(player)
	var previews:=Node3D.new()
	previews.name="ApproximateScenery"
	previews.set_script(preload("res://scripts/scenic_preview_models.gd"))
	add_child(previews)
	# Separate source-pinned local gameplay collision; preserve four existing loader entries.
	var planter_collision:=Node3D.new()
	planter_collision.name="LostKingdomPlanterCollision"
	planter_collision.set_script(preload("res://scripts/p59_planter_collision_runtime.gd"))
	add_child(planter_collision)
	# Four separate historical source-relative timber cores; no new loader keys or guide changes.
	var mumbo_planter_collision:=Node3D.new()
	mumbo_planter_collision.name="MumboF1PlanterCoreBlockers"
	mumbo_planter_collision.set_script(preload("res://scripts/mumbo_f1_planter_blockers_runtime.gd"))
	add_child(mumbo_planter_collision)
	visit_session=Node.new()
	visit_session.name="VisitSession"
	visit_session.set_script(preload("res://scripts/visit_session.gd"))
	add_child(visit_session)
	visit_session.configure(self,player,actual,terrain,spawn)
	if DisplayServer.get_name()!="headless":
		call_deferred("request_pause_menu",false,true)
	boot_complete = true
	print("FLAMINGO_PREVIEW_READY ",spawn," layers=",layers.keys())

func _add_layer(layer_name: String, path: String) -> Node3D:
	if not ResourceLoader.exists(path):
		push_error("Missing preview layer: "+path)
		return null
	var script: Script = load(path)
	if script == null:
		push_error("Couldn't load "+path)
		return null
	var node := Node3D.new()
	node.name = layer_name
	node.set_script(script)
	add_child(node)
	layers[layer_name]=node
	return node

func environment_setup() -> void:
	var world_env := WorldEnvironment.new()
	world_env.name = "ParkSky"
	var e := Environment.new()
	var sky := Sky.new()
	sky.radiance_size=Sky.RADIANCE_SIZE_32
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color=Color(0.22,0.43,0.64)
	sky_mat.sky_horizon_color=Color(0.73,0.85,0.92)
	sky_mat.ground_bottom_color=Color(0.25,0.35,0.28)
	sky_mat.ground_horizon_color=Color(0.73,0.85,0.92)
	sky.sky_material=sky_mat
	e.background_mode=Environment.BG_SKY
	e.sky=sky
	e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color=Color(0.82,0.90,0.94)
	e.ambient_light_energy=0.70
	e.fog_enabled=true
	e.fog_light_color=Color(0.78,0.86,0.91)
	e.fog_density=0.0011
	world_env.environment=e
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.name="SoftDaylight"
	sun.rotation_degrees=Vector3(-42,-35,0)
	sun.light_color=Color(1.0,0.94,0.82)
	sun.light_energy=1.1
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=80.0
	add_child(sun)

## Actual authored Navigator visual controller, never real park operating logic.
func _model_loaded(id: String, node: Node3D) -> void:
	if is_instance_valid(visual_quality): visual_quality.track(id,node)
	var paving: Node=layers.get("PavingCollision")
	if is_instance_valid(paving): paving.set_model_active(id,true)
	if id=="fences": layers["FenceCollision"].set_model_active(true)
	if id=="cliff" and FileAccess.file_exists("res://actual_assets/cliff_collision.bin"):
		var cliff_result:=preload("res://scripts/cliff_collision_loader.gd").install(node,"res://actual_assets/cliff_collision.bin")
		print("CLIFF_STATIC_COLLISION ",cliff_result)
	if id=="hub_f1" and FileAccess.file_exists("res://actual_assets/hub_collision_default.json"):
		var hub_result:=preload("res://scripts/hub_collision.gd").build(node,"res://actual_assets/hub_collision_default.json")
		print("HUB_STATIC_COLLISION ",hub_result)
	if id!="navigator": return
	if FileAccess.file_exists("res://actual_assets/navigator_collision.bin"):
		var nav_result:=preload("res://scripts/navigator_collision_loader.gd").install(node,"res://actual_assets/navigator_collision.bin","res://actual_assets/navigator_collision.json")
		print("NAVIGATOR_STATIC_COLLISION ",nav_result.get("ok")," triangles=",nav_result.get("triangle_count",0))
	var controller:=Node.new()
	controller.set_script(preload("res://scripts/navigator_controller.gd"))
	node.add_child(controller)
	if not controller.bind_to(node):
		push_warning("Navigator visual operation unavailable: "+str(controller.get_snapshot().get("error")))
		controller.queue_free()
		return
	navigator_controller=controller
	if is_instance_valid(visit_session):visit_session.bind_navigator_controller(controller)
	print("NAVIGATOR_GAME_CONTROLLER_READY")

func _model_unloading(id: String, _node: Node3D) -> void:
	if id in UNDERPASS_GUIDE.WALK_MODELS: close_underpass_walk_guide()
	if is_instance_valid(visual_quality): visual_quality.untrack(id)
	var paving: Node=layers.get("PavingCollision")
	if is_instance_valid(paving): paving.set_model_active(id,false)
	if id=="fences": layers["FenceCollision"].set_model_active(false)
	var profile:=preload("res://scripts/model_inspection_profiles.gd").get_profile(_inspection_area)
	if id in profile.get("models",[]):close_hub_inspection()
	if id!="navigator": return
	if is_instance_valid(navigator_panel):
		navigator_panel.close_panel()
		navigator_panel.queue_free()
		navigator_panel=null
	if is_instance_valid(player) and not (is_instance_valid(hub_inspection_panel) and hub_inspection_panel.opened) and not (is_instance_valid(pause_menu) and pause_menu.opened) and not (is_instance_valid(visit_panel) and visit_panel.opened) and not player.park_map_modal: player.set_operator_modal(false)
	navigator_controller=null
	if is_instance_valid(visit_session):visit_session.bind_navigator_controller(null)

func operator_available() -> bool:
	if not is_instance_valid(navigator_controller) or not is_instance_valid(player): return false
	# Only enable the game visual controls from the actual authored upper
	# loading/booth level, reachable through the validated model queue. This
	# is game location gating, never real ride access or safety logic.
	var at:=Vector2(player.global_position.x,player.global_position.z)
	var booth:=Vector2(-34.080966,-52.944269) # actual authored booth base centre
	var height:=player.global_position.y
	return at.distance_to(booth)<=4.5 and height>=1.28 and height<=2.35

func request_operator() -> void:
	if not operator_available() or player.operator_modal or player.map_open or (is_instance_valid(hub_inspection_panel) and hub_inspection_panel.opened): return
	if not is_instance_valid(navigator_panel):
		navigator_panel=CanvasLayer.new()
		navigator_panel.set_script(preload("res://scripts/navigator_operator_panel.gd"))
		add_child(navigator_panel)
		navigator_panel.closed.connect(_refresh_guide_modal)
	# Aim at the centre of the existing artwork so the operator sees movement.
	# This is a game camera convenience, not a real booth sightline reconstruction.
	var target := Vector3(-26.509755,6.705104,-50.717229)
	var direction: Vector3 = target - player.camera.global_position
	if direction.length_squared()>0.01:
		player.rotation.y=atan2(-direction.x,-direction.z)-deg_to_rad(7.0)
		player.look_pitch=clampf(atan2(direction.y,Vector2(direction.x,direction.z).length()),-1.45,1.45)
		player.camera.rotation.x=player.look_pitch
	navigator_panel.open_panel(navigator_controller,player)
	_refresh_guide_modal()

func ground_spawn(xz: Vector2) -> Vector3:
	if terrain==null:
		return Vector3.INF
	var h: float=terrain.call("height_at",xz.x,xz.y)
	return Vector3(xz.x,h+0.16,xz.y) if is_finite(h) else Vector3.INF

func preview_destinations() -> Array[Dictionary]:
	# Each centre is on a preview ribbon derived from a mapped OSM path or road.
	# Game-only navigation, not a representation of actual public access.
	var points: Array[Dictionary] = [
		{"name":"Arrival / entrance", "xz": START_XZ},
		{"name":"Hub / Navigator", "xz": Vector2(-37.53,-49.53)},
		{"name":"Northern rides", "xz": Vector2(60.06,-207.71)},
		{"name":"Zoo paths", "xz": Vector2(193.78,37.43)},
		{"name":"Farm area", "xz": Vector2(96.60,321.38)},
		{"name":"Holiday village", "xz": Vector2(-134.15,-301.86)}
	]
	var result: Array[Dictionary] = []
	for entry in points:
		var p := ground_spawn(entry["xz"])
		if p.is_finite():
			result.append({"name":entry["name"],"position":p})
	return result


## The actual authored-source overview, not a visitor navigation claim.
func request_park_map() -> bool:
	if is_instance_valid(hub_inspection_panel) and hub_inspection_panel.opened:return false
	if not FileAccess.file_exists("res://data/park_map_data.json") or not is_instance_valid(player) or player.operator_modal: return false
	if not is_instance_valid(park_map_panel):
		var script:=load("res://scripts/park_map_panel.gd") as Script
		if script==null:return false
		park_map_panel=CanvasLayer.new()
		park_map_panel.set_script(script)
		add_child(park_map_panel)
		park_map_panel.closed.connect(_refresh_guide_modal)
	park_map_panel.open_panel(layers["ActualModels"],terrain,player,spawn)
	_refresh_guide_modal()
	return true

func close_park_map() -> void:
	if is_instance_valid(park_map_panel):
		park_map_panel.close_panel()


func quality_label() -> String:
	return visual_quality.quality_label() if is_instance_valid(visual_quality) else "FAST"

func cycle_graphics_quality() -> String:
	return visual_quality.cycle() if is_instance_valid(visual_quality) else "FAST"


func request_navigator_guide() -> bool:
	close_underpass_walk_guide()
	close_hub_walk_guide()
	close_entrance_walk_guide()
	if not is_instance_valid(player) or not FileAccess.file_exists("res://data/navigator_guide_data.json"): return false
	if not is_instance_valid(navigator_guide):
		var script:=load("res://scripts/navigator_queue_guide.gd") as Script
		if script==null:return false
		navigator_guide=CanvasLayer.new()
		navigator_guide.set_script(script)
		add_child(navigator_guide)
	navigator_guide.open_guide(player,layers["ActualModels"],self)
	return true

func close_navigator_guide() -> void:
	if is_instance_valid(navigator_guide):
		navigator_guide.close_guide()


func request_hub_cliff_walk_guide()->bool:
	return request_hub_walk_guide(true)

func request_cliff_east_walk_guide()->bool:
	return request_hub_walk_guide(true,true)

func request_cliff_facilities_walk_guide()->bool:
	return request_hub_walk_guide(true,false,true)

func request_splosh_east_walk_guide()->bool:
	return request_hub_walk_guide(true,false,false,true)

func request_cliff_facilities_loop_guide()->bool:
	return request_hub_walk_guide(true,false,false,false,true)

func request_hub_walk_guide(cliff_mode:bool=false,east_mode:bool=false,facilities_mode:bool=false,splosh_mode:bool=false,facilities_loop_mode:bool=false) -> bool:
	close_underpass_walk_guide()
	if not is_instance_valid(player) or player.operator_modal or player.park_map_modal or player.map_open:return false
	if not is_instance_valid(hub_walk_guide):
		var script:=load("res://scripts/hub_walk_guide.gd") as Script
		if script==null:return false
		hub_walk_guide=CanvasLayer.new()
		hub_walk_guide.set_script(script)
		add_child(hub_walk_guide)
		hub_walk_guide.closed.connect(_refresh_guide_modal)
	close_navigator_guide()
	close_entrance_walk_guide()
	hub_walk_guide.cliff_mode=cliff_mode
	hub_walk_guide.east_mode=east_mode
	hub_walk_guide.facilities_mode=facilities_mode
	hub_walk_guide.splosh_mode=splosh_mode
	hub_walk_guide.facilities_loop_mode=facilities_loop_mode
	hub_walk_guide.open_guide(player,layers["ActualModels"],self)
	if not hub_walk_guide.route_valid:
		hub_walk_guide.close_guide()
		return false
	return true

func close_hub_walk_guide()->void:
	if is_instance_valid(hub_walk_guide):hub_walk_guide.close_guide()

func request_entrance_inner_walk_guide()->bool:
	return request_entrance_walk_guide(true)

func request_zoo_paths_walk_guide()->bool:
	return request_entrance_walk_guide(false,true)

func request_zoo_north_branch_guide()->bool:
	return request_entrance_walk_guide(false,true,true)

func request_underpass_link_guide()->bool:
	return request_entrance_walk_guide(false,false,false,true)

func request_zoo_nature_walk_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,true)

func request_inner_west_walk_guide()->bool:
	return request_entrance_walk_guide(false,false,false,false,false,true)

func request_aquarium_shortcut_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,false,false,false,true)

func request_aquarium_east_loop_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,false,true)

func request_aquarium_west_walk_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,true)

func request_metropolis_west_walk_guide()->bool:
	return request_entrance_walk_guide(false,false,false,false,false,false,false,false,true)

func request_metropolis_arrival_walk_guide()->bool:
	return request_entrance_walk_guide(false,false,false,false,false,false,false,false,false,false,true)

func request_zoo_main_north_link_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,false,false,false,false,false,true)

func request_farm_nature_side_loop_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,false,false,false,false,false,false,true)

func request_muddy_duck_pond_loop_guide()->bool:
	return request_entrance_walk_guide(false,true,false,false,false,false,false,false,false,false,false,false,false,true)

func request_broad_park_walk_guide(route_id:String)->bool:
	if route_id not in ["arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:return false
	return request_entrance_walk_guide(false, false, false, false, false, false, false, false, false, false, false, false, false, false, route_id)

func request_entrance_walk_guide(inner_mode:bool=false,zoo_mode:bool=false,zoo_branch_mode:bool=false,underpass_link_mode:bool=false,zoo_nature_mode:bool=false,inner_west_mode:bool=false,aquarium_walk_mode:bool=false,aquarium_east_mode:bool=false,metropolis_west_mode:bool=false,aquarium_shortcut_mode:bool=false,metropolis_arrival_mode:bool=false,zoo_main_north_mode:bool=false,farm_nature_side_loop_mode:bool=false,muddy_duck_pond_loop_mode:bool=false,broad_walk_id:String="") -> bool:
	close_underpass_walk_guide()
	if not is_instance_valid(player) or player.operator_modal or player.park_map_modal or player.map_open:return false
	if not is_instance_valid(entrance_walk_guide):
		var script:=load("res://scripts/entrance_walk_guide.gd") as Script
		if script==null:return false
		entrance_walk_guide=CanvasLayer.new()
		entrance_walk_guide.set_script(script)
		add_child(entrance_walk_guide)
		entrance_walk_guide.closed.connect(_refresh_guide_modal)
	close_navigator_guide()
	close_hub_walk_guide()
	entrance_walk_guide.inner_mode=inner_mode
	entrance_walk_guide.zoo_mode=zoo_mode
	entrance_walk_guide.zoo_branch_mode=zoo_branch_mode
	entrance_walk_guide.zoo_nature_mode=zoo_nature_mode
	entrance_walk_guide.underpass_link_mode=underpass_link_mode
	entrance_walk_guide.inner_west_mode=inner_west_mode
	entrance_walk_guide.aquarium_walk_mode=aquarium_walk_mode
	entrance_walk_guide.metropolis_west_mode=metropolis_west_mode
	entrance_walk_guide.aquarium_east_mode=aquarium_east_mode
	entrance_walk_guide.metropolis_arrival_mode=metropolis_arrival_mode
	entrance_walk_guide.aquarium_shortcut_mode=aquarium_shortcut_mode
	entrance_walk_guide.zoo_main_north_mode=zoo_main_north_mode
	entrance_walk_guide.farm_nature_side_loop_mode=farm_nature_side_loop_mode
	entrance_walk_guide.muddy_duck_pond_loop_mode=muddy_duck_pond_loop_mode
	entrance_walk_guide.broad_walk_id=broad_walk_id
	entrance_walk_guide.open_guide(player,layers["ActualModels"],self)
	if not entrance_walk_guide.route_valid:
		entrance_walk_guide.close_guide()
		return false
	return true

func close_entrance_walk_guide()->void:
	if is_instance_valid(entrance_walk_guide):entrance_walk_guide.close_guide()

# Local contextual transition, never a checkpoint or automatic walk.
var _underpass_link_checked:=-1
func underpass_link_context()->String:
	if not is_instance_valid(player) or player.operator_modal or player.park_map_modal or player.map_open or not player.is_on_floor():return ""
	if is_instance_valid(entrance_walk_guide) and entrance_walk_guide.opened and entrance_walk_guide.underpass_link_mode:return ""
	var at:=Vector2(player.position.x,player.position.z)
	var forward:=at.distance_to(UNDERPASS_LINK.INNER_XZ)<=0.65
	var reverse:bool=at.distance_to(UNDERPASS_LINK.TUNNEL_XZ)<=0.65 and is_instance_valid(underpass_walk_guide) and underpass_walk_guide.opened and underpass_walk_guide.phase=="ARRIVED"
	if not forward and not reverse:return ""
	if not UNDERPASS_LINK.resident(self):return ""
	if _underpass_link_checked<0:_underpass_link_checked=0 if UNDERPASS_LINK.verified().is_empty() else 1
	if _underpass_link_checked!=1:return ""
	return "TO UNDERPASS" if forward else "TO JUNCTION"

func request_underpass_link_context()->bool:
	if underpass_link_context().is_empty():return false
	return request_underpass_link_guide()

func underpass_walk_available()->bool:
	return is_instance_valid(player) and not player.operator_modal and not player.map_open and not (is_instance_valid(underpass_walk_guide) and underpass_walk_guide.opened) and UNDERPASS_GUIDE.entry_near(player,self)

func request_underpass_walk_guide()->bool:
	if not underpass_walk_available():return false
	if not is_instance_valid(underpass_walk_guide):
		underpass_walk_guide=CanvasLayer.new()
		underpass_walk_guide.set_script(UNDERPASS_GUIDE)
		add_child(underpass_walk_guide)
		underpass_walk_guide.closed.connect(_refresh_guide_modal)
	close_navigator_guide()
	close_hub_walk_guide()
	close_entrance_walk_guide()
	underpass_walk_guide.open_guide(player,layers["ActualModels"],self)
	if not underpass_walk_guide.route_valid or not underpass_walk_guide.opened:
		close_underpass_walk_guide()
		return false
	return true

func close_underpass_walk_guide()->void:
	if is_instance_valid(underpass_walk_guide):underpass_walk_guide.close_guide()

func _refresh_guide_modal() -> void:
	if is_instance_valid(player) and not player.map_open and not player.operator_modal:
		_menu_back_guard_until=Time.get_ticks_msec()+220
	if is_instance_valid(navigator_guide):navigator_guide.refresh_modal_visibility()
	if is_instance_valid(hub_walk_guide):hub_walk_guide.refresh_modal_visibility()
	if is_instance_valid(entrance_walk_guide):entrance_walk_guide.refresh_modal_visibility()
	if is_instance_valid(underpass_walk_guide):underpass_walk_guide.refresh_modal_visibility()

## Visit Journal: local canonical gameplay checkpoints and observed progress.
func request_visit_journal() -> bool:
	if not is_instance_valid(visit_session) or not is_instance_valid(player):return false
	if is_instance_valid(visit_panel) and visit_panel.opened:return true
	if player.map_open or player.operator_modal:return false
	if not is_instance_valid(visit_panel):
		visit_panel=CanvasLayer.new()
		visit_panel.set_script(preload("res://scripts/visit_panel.gd"))
		add_child(visit_panel)
		visit_panel.closed.connect(_refresh_guide_modal)
	visit_panel.open_panel(visit_session,player)
	_refresh_guide_modal()
	return true

func record_visit_checkpoint(id:String)->void:
	if is_instance_valid(visit_session):visit_session.note_checkpoint_selected(id)


func model_inspection_title(area:String)->String:
	return str(preload("res://scripts/model_inspection_profiles.gd").get_profile(area).get("title","MODEL INSPECTION"))

func model_inspection_notice(area:String)->String:
	return str(preload("res://scripts/model_inspection_profiles.gd").get_profile(area).get("notice","Static model preview only"))

func model_inspection_button(area:String)->String:
	return str(preload("res://scripts/model_inspection_profiles.gd").get_profile(area).get("button","INSPECT"))

func model_inspection_available(area:String)->bool:
	if not is_instance_valid(player):return false
	var profile:=preload("res://scripts/model_inspection_profiles.gd").get_profile(area)
	if profile.is_empty() or not ResourceLoader.exists(str(profile.camera_script)):return false
	var loader:Node=layers.get("ActualModels")
	if not is_instance_valid(loader):return false
	for id:String in profile.models:
		if not loader.loaded_model_ids.has(id):return false
		var model:Node3D=loader.model_nodes.get(id)
		if not is_instance_valid(model) or not model.is_inside_tree():return false
		if profile.has("collision_node") and not model.has_node(str(profile.collision_node)):return false
	var at:=Vector2(player.global_position.x,player.global_position.z)
	return at.distance_to(profile.point)<=float(profile.range_m)

func hub_inspection_available()->bool:
	return model_inspection_available("hub_f1")

func request_hub_inspection()->bool:
	return request_model_inspection("hub_f1")

func request_model_inspection(area:String)->bool:
	if not model_inspection_available(area) or player.operator_modal:return false
	if is_instance_valid(visit_panel) and visit_panel.opened:return false
	var profile:=preload("res://scripts/model_inspection_profiles.gd").get_profile(area)
	if is_instance_valid(hub_inspection) and _inspection_area!=area:
		hub_inspection.queue_free()
		hub_inspection=null
	if not is_instance_valid(hub_inspection):
		hub_inspection=Node3D.new()
		hub_inspection.set_script(load(str(profile.camera_script)))
		add_child(hub_inspection)
	_inspection_area=area
	if hub_inspection.has_method("bind_model"):
		var loader:Node=layers["ActualModels"]
		if not hub_inspection.bind_model(loader.model_nodes[profile.models[0]]):return false
	if not is_instance_valid(hub_inspection_panel):
		hub_inspection_panel=CanvasLayer.new()
		hub_inspection_panel.set_script(preload("res://scripts/hub_inspection_panel.gd"))
		add_child(hub_inspection_panel)
		hub_inspection_panel.closed.connect(_refresh_guide_modal)
	close_park_map()
	var ok:bool=hub_inspection_panel.open_panel(self,player,hub_inspection,area)
	_refresh_guide_modal()
	return ok

func close_hub_inspection()->void:
	if is_instance_valid(hub_inspection_panel):hub_inspection_panel.close_panel()

## Offline game main/pause menu; never overlaps another active modal.
func android_back_consumed_this_frame()->bool:
	return _android_back_frame==Engine.get_process_frames() and Time.get_ticks_msec()-_android_back_msec<220

func claim_android_back()->bool:
	if android_back_consumed_this_frame():return false
	_android_back_frame=Engine.get_process_frames()
	_android_back_msec=Time.get_ticks_msec()
	_clear_android_back_claim.call_deferred(_android_back_frame,_android_back_msec)
	return true

func _clear_android_back_claim(frame:int,msec:int)->void:
	if _android_back_frame==frame and _android_back_msec==msec:
		_android_back_frame=-1
		_android_back_msec=-1

func request_pause_menu(from_back:bool=false,startup:bool=false)->bool:
	if not is_instance_valid(player) or not is_instance_valid(visit_session):return false
	# Android broadcasts Back to several nodes. A modal closing during the same
	# notification must not immediately reopen the main menu.
	if from_back and (android_back_consumed_this_frame() or Time.get_ticks_msec()<_menu_back_guard_until):return false
	if from_back and not player.operator_modal and not player.map_open:
		# Same non-modal priority as controller B, regardless of notification node order.
		for guide:Variant in [underpass_walk_guide,hub_walk_guide,entrance_walk_guide,navigator_guide]:
			if is_instance_valid(guide) and guide.opened:
				if not claim_android_back():return false
				guide.close_guide()
				return true
	if is_instance_valid(pause_menu) and pause_menu.opened:return true
	if player.map_open or player.operator_modal:return false
	if not is_instance_valid(pause_menu):
		if from_back:
			# Tree notification propagation cannot add a child synchronously.
			if not claim_android_back():return false
			request_pause_menu.call_deferred(false,startup)
			return true
		pause_menu=CanvasLayer.new()
		pause_menu.set_script(preload("res://scripts/park_pause_menu.gd"))
		add_child(pause_menu)
		pause_menu.closed.connect(_refresh_guide_modal)
	elif from_back and not claim_android_back():return false
	pause_menu.open_menu(self,player,visit_session,startup)
	_refresh_guide_modal()
	return true
