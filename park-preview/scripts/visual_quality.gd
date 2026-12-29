extends Node
## Optional visual-only quality modes. Never change authored meshes, collision,
## paths, ride controls, materials, model admission, or source coordinates.
signal quality_changed(mode: int)
const CONFIG := "user://flamingo_visual_quality.cfg"
const MODE_LABELS := ["FAST","DETAIL","HIGH"]
const DETAIL_RADIUS := 45.0
const HIGH_RADIUS := 85.0
const HYSTERESIS := 12.0
const DETAIL_GROUPS := ["navigator","cliff","hub_f1","velocity_station","scenic","hub_context"]
const HIGH_GROUPS := ["navigator","cliff","hub_f1","velocity_station","velocity_track","scenic","hub_context","fences","vegetation","velocity_train"]
var mode:=0
var model_geometry: Dictionary={}
var _sun: DirectionalLight3D
var _world: Node
var _clock:=0.0
var _persist:=true
var shadowed_instances:=0

func configure(world: Node, sun: DirectionalLight3D, persist: bool=true) -> void:
	_world=world
	_sun=sun
	_persist=persist
	if persist:
		var config:=ConfigFile.new()
		if config.load(CONFIG)==OK:
			var value: Variant=config.get_value("graphics","mode",0)
			if value is int and int(value)>=0 and int(value)<MODE_LABELS.size():mode=int(value)
	_apply_mode()

func quality_label()->String:return MODE_LABELS[mode]

func set_mode(value:int)->bool:
	if value<0 or value>=MODE_LABELS.size():return false
	mode=value
	_apply_mode()
	if _persist:
		var config:=ConfigFile.new()
		config.set_value("graphics","mode",mode)
		var err:=config.save(CONFIG)
		if err!=OK:push_warning("Could not save graphics preference")
	quality_changed.emit(mode)
	return true

func cycle()->String:
	set_mode((mode+1)%MODE_LABELS.size())
	return quality_label()

func _apply_mode()->void:
	if is_instance_valid(_sun):
		# FAST preserves the P04 directional shadow budget, authored models don't
		# cast expensive passes. DETAIL/HIGH use optional nearby actual structures.
		_sun.directional_shadow_max_distance=80.0 if mode==0 else (DETAIL_RADIUS+HYSTERESIS if mode==1 else HIGH_RADIUS+HYSTERESIS)
		_sun.shadow_enabled=true
	if is_inside_tree():
		get_viewport().msaa_3d=Viewport.MSAA_2X if mode==2 else Viewport.MSAA_DISABLED
	refresh_shadows()

func _process(delta:float)->void:
	_clock+=delta
	if _clock<0.4:return
	_clock=0
	if mode!=0:refresh_shadows()

func track(id:String, node:Node)->void:
	if model_geometry.has(id):untrack(id)
	var geom:Array[GeometryInstance3D]=[]
	_collect(node,geom)
	model_geometry[id]=geom
	refresh_shadows()

func untrack(id:String)->void:
	model_geometry.erase(id)
	refresh_shadows()

func _collect(node:Node, out:Array[GeometryInstance3D])->void:
	if node is MeshInstance3D and (node as MeshInstance3D).mesh!=null:out.append(node as GeometryInstance3D)
	elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh!=null:out.append(node as GeometryInstance3D)
	for ch in node.get_children():_collect(ch,out)

func refresh_shadows(at_override: Vector3=Vector3.INF)->void:
	var at:=at_override
	if not at.is_finite() and is_instance_valid(_world):
		var player:=_world.get_node_or_null("Player") as Node3D
		if player!=null:at=player.global_position
	shadowed_instances=0
	var allowed:Array=DETAIL_GROUPS if mode==1 else HIGH_GROUPS
	var radius:=DETAIL_RADIUS if mode==1 else HIGH_RADIUS
	for id in model_geometry:
		for g:GeometryInstance3D in model_geometry[id]:
			if not is_instance_valid(g):continue
			var should_cast:=false
			if mode>0 and at.is_finite() and allowed.has(id):
				var bbox: AABB=g.global_transform*g.get_aabb()
				var closest:=Vector3(clampf(at.x,bbox.position.x,bbox.end.x),clampf(at.y,bbox.position.y,bbox.end.y),clampf(at.z,bbox.position.z,bbox.end.z))
				var was_casting:=g.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				should_cast=at.distance_to(closest)<=radius+(HYSTERESIS if was_casting else 0.0)
			var target:=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if should_cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if g.cast_shadow!=target:g.cast_shadow=target
			if should_cast:shadowed_instances+=1
