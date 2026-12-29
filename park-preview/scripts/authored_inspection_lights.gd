extends RefCounted
## P11 restores four lights authored in the preserved K33 Blender scene. They
## are scene-art illumination, NOT evidence of actual installed luminaires.
## Compatibility supports rectangular area lighting, not area shadows or
## disk projector textures. R15 source disks use an equal-area rectangle.
## The common power scaling is an art exposure adaptation, not calibrated lux.
## Lights exist only under a static source inspection controller and are
## hidden by default; they must never affect normal walking or ride operation.
const SOURCE_MASTER_SHA256 := "7fbb3cd6c8cde3de3be95afb8138a4d91030fe57e19dae094049c42a04d17c4e"
const SOURCE_POWER_SCALE := 1.0 / 225.0
const DISK_EQUAL_AREA_SIDE := 4.43113462726379 # 5m diameter * sqrt(pi)/2
const HUB_ROWS := [
	{"name":"R15_atrium_soft_light_art","position":Vector3(-0.68402099609375,7.80000019073486,-91.19480895996094)},
	{"name":"R15_atrium_soft_light_art_001","position":Vector3(8.31597900390625,7.69999980926514,-92.19480895996094)},
	{"name":"R15_atrium_soft_light_art_002","position":Vector3(2.31597900390625,7.80000019073486,-97.19480895996094)}
]

static func create(area: String) -> Node3D:
	var group := Node3D.new()
	group.name = "AuthoredK33InspectionAreaLights"
	group.visible = false
	group.set_meta("source_master_sha256", SOURCE_MASTER_SHA256)
	group.set_meta("scope", "Static inspection scene art only; no real ride-lighting or dimensional verification claim")
	if area == "hub_f1":
		for row: Dictionary in HUB_ROWS:
			_add_light(group, str(row.name), row.position, Color.WHITE, Vector2(5.0,5.0),
				"DISK", 450.0, Vector2(DISK_EQUAL_AREA_SIDE,DISK_EQUAL_AREA_SIDE), 9.0)
	elif area == "cliff":
		_add_light(group, "K33_booth_soft_interior_light",
			Vector3(-31.04999923706055,2.79999995231628,-184.8999938964844),
			Color(1.0,0.86000001430511,0.66000002622604), Vector2(0.6,0.35),
			"RECTANGLE", 13.0, Vector2(0.6,0.35), 3.5)
	return group

static func _add_light(group:Node3D, node_name:String, source_position:Vector3,
		source_color:Color, source_size:Vector2, source_shape:String, source_watts:float,
		game_size:Vector2, game_range:float) -> void:
	var light := AreaLight3D.new()
	light.name = node_name
	light.position = source_position
	# Source Blender lights have identity basis and point along Blender -Z.
	# In Godot X east/Y up/Z south that is global downward (-Y).
	light.rotation_degrees = Vector3(-90.0,0.0,0.0)
	light.light_color = source_color
	light.area_size = game_size
	light.area_normalize_energy = true
	light.light_energy = source_watts * SOURCE_POWER_SCALE
	light.area_range = game_range # local rendering budget, not source dimension
	light.area_attenuation = 2.0
	light.shadow_enabled = false # unsupported for area lights in Compatibility
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.light_specular = 0.45
	light.set_meta("source_shape", source_shape)
	light.set_meta("source_dimensions_m", source_size)
	light.set_meta("source_power_w", source_watts)
	light.set_meta("source_color_nominal", source_color)
	light.set_meta("render_adaptation", "Equal-area rectangle for disk; normalized artistic energy and bounded local range")
	group.add_child(light)

static func set_active(group:Node3D, active:bool)->void:
	if is_instance_valid(group):
		group.visible = active
