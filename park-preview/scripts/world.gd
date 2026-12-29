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

func _ready() -> void:
	environment_setup()
	terrain = _add_layer("Terrain", "res://scripts/terrain.gd")
	if terrain == null or not terrain.has_method("height_at"):
		push_error("Terrain must provide height_at before preview can start.")
		return
	# User's latest direction: actual authored assets only. P01 generic layers are retained
	# as historical source, but are not instantiated in this build.
	if _add_layer("ActualModels", "res://scripts/actual_models.gd") == null:
		push_error("Actual model loader failed")
		return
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

## Game-only exploration helper: actual mapped ground, not real pedestrian access.
# No operating ride is enabled in this art-integration build.
func operator_available() -> bool:
	return false

func request_operator() -> void:
	pass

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
