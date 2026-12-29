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
var visit_session: Node
var visit_panel: CanvasLayer
var hub_inspection: Node3D
var hub_inspection_panel: CanvasLayer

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
	visit_session=Node.new()
	visit_session.name="VisitSession"
	visit_session.set_script(preload("res://scripts/visit_session.gd"))
	add_child(visit_session)
	visit_session.configure(self,player,actual,terrain,spawn)
	if visit_session.has_saved and DisplayServer.get_name()!="headless":
		call_deferred("request_visit_journal")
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
	if is_instance_valid(visual_quality): visual_quality.untrack(id)
	var paving: Node=layers.get("PavingCollision")
	if is_instance_valid(paving): paving.set_model_active(id,false)
	if id=="fences": layers["FenceCollision"].set_model_active(false)
	if id=="hub_f1":close_hub_inspection()
	if id!="navigator": return
	if is_instance_valid(navigator_panel):
		navigator_panel.close_panel()
		navigator_panel.queue_free()
		navigator_panel=null
	if is_instance_valid(player) and not (is_instance_valid(hub_inspection_panel) and hub_inspection_panel.opened): player.set_operator_modal(false)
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
	if not operator_available() or (is_instance_valid(hub_inspection_panel) and hub_inspection_panel.opened): return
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
	if not FileAccess.file_exists("res://data/park_map_data.json") or not is_instance_valid(player): return false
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


func _refresh_guide_modal() -> void:
	if is_instance_valid(navigator_guide):navigator_guide.refresh_modal_visibility()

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


func hub_inspection_available()->bool:
	if not is_instance_valid(player):return false
	var loader:Node=layers.get("ActualModels")
	if not is_instance_valid(loader) or not loader.loaded_model_ids.has("hub_f1"):return false
	var hub:Node3D=loader.model_nodes.get("hub_f1")
	if not is_instance_valid(hub) or not hub.is_inside_tree():return false
	# Only from the existing Hub game-map viewpoint vicinity (not measured public access).
	var at:=Vector2(player.global_position.x,player.global_position.z)
	return at.distance_to(Vector2(-21.237,-70.592))<=48.0

func request_hub_inspection()->bool:
	if not hub_inspection_available() or player.operator_modal:return false
	if is_instance_valid(visit_panel) and visit_panel.opened:return false
	if not is_instance_valid(hub_inspection):
		hub_inspection=Node3D.new()
		hub_inspection.set_script(preload("res://scripts/hub_inspection.gd"))
		add_child(hub_inspection)
	if not is_instance_valid(hub_inspection_panel):
		hub_inspection_panel=CanvasLayer.new()
		hub_inspection_panel.set_script(preload("res://scripts/hub_inspection_panel.gd"))
		add_child(hub_inspection_panel)
		hub_inspection_panel.closed.connect(_refresh_guide_modal)
	close_park_map()
	var ok:bool=hub_inspection_panel.open_panel(self,player,hub_inspection)
	_refresh_guide_modal()
	return ok

func close_hub_inspection()->void:
	if is_instance_valid(hub_inspection_panel):hub_inspection_panel.close_panel()
