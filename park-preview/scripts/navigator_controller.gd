extends Node
## UNOFFICIAL GAME-ONLY controller for the existing R46 authored visual clips.
## No real ride controls, interlocks, gates, loading sensors or hardware simulated.
## Combined runtime timeline uses only the two imported animation tracks.

signal state_changed(previous: int, current: int)
signal progress_changed(progress: float)
signal controller_error(message: String)

enum State { UNBOUND, IDLE, LOADING, READY, RUNNING, STOPPED, COMPLETE, ERROR }
const CARRIAGE_CLIP := "CARRIAGE_TRAVEL_ROOT — visual rail followingAction"
const DISC_CLIP := "DISC_ROTATION_ROOT — pivot centerAction"
const LIBRARY_NAME := &"navigator_game_visual"
const COMBINED_NAME := &"ride_cycle"
const COMBINED_PATH := &"navigator_game_visual/ride_cycle"
## A game UI delay only, NOT a real ride loading duration.
const LOAD_DELAY_SEC := 1.0

var state: State = State.UNBOUND
var elapsed_sec := 0.0
var cycle_duration_sec := 0.0
var load_elapsed_sec := 0.0
var last_error := ""
var auto_advance := true
var _player: AnimationPlayer

func _process(delta: float) -> void:
	if auto_advance:
		advance_simulation(delta)

func bind_to(ride_root: Node) -> bool:
	if state != State.UNBOUND:
		return _fail("Controller already bound; don't overwrite existing runtime animation library.")
	if ride_root == null:
		return _fail("No existing Navigator asset supplied.")
	var candidates: Array[AnimationPlayer] = []
	_find_players(ride_root, candidates)
	if candidates.size() != 1:
		return _fail("Expected exactly one AnimationPlayer with both Navigator authored clips.")
	_player = candidates[0]
	var carriage := _player.get_animation(CARRIAGE_CLIP)
	var disc := _player.get_animation(DISC_CLIP)
	if carriage == null or disc == null:
		return _fail("Expected original Navigator visual clips.")
	if absf(carriage.length - disc.length) > 0.001 or carriage.length <= 0.0:
		return _fail("Source clip durations differ or are invalid.")
	# Editor import may append constant initial-pose tracks for other animated nodes.
	# Accept only the exact 3 authored channels plus known, verified constant duplicates.
	var carriage_pos := _find_track(carriage, "CARRIAGE_TRAVEL_ROOT — visual rail following", Animation.TYPE_POSITION_3D)
	var carriage_rot := _find_track(carriage, "CARRIAGE_TRAVEL_ROOT — visual rail following", Animation.TYPE_ROTATION_3D)
	var disc_rot := _find_track(disc, "DISC_ROTATION_ROOT — pivot center", Animation.TYPE_ROTATION_3D)
	if carriage_pos < 0 or carriage_rot < 0 or disc_rot < 0:
		return _fail("Source animation channels changed.")
	var primary := [
		{"clip":carriage, "track":carriage_pos},
		{"clip":carriage, "track":carriage_rot},
		{"clip":disc, "track":disc_rot}
	]
	if not _validate_primary(carriage, [carriage_pos, carriage_rot]) or not _validate_primary(disc, [disc_rot]):
		return _fail("Primary Navigator source channels are missing actual movement.")
	if not _validate_redundant(carriage, [carriage_pos, carriage_rot], [primary[2]]) or not _validate_redundant(disc, [disc_rot], [primary[0], primary[1]]):
		return _fail("Unrecognized or non-constant imported source animation track.")
	if _player.has_animation_library(LIBRARY_NAME):
		return _fail("Controller animation library name already exists.")
	# Create exactly three copied original motion tracks, never copy idle reset duplicates.
	var combined := Animation.new()
	combined.length = carriage.length
	combined.step = carriage.step
	carriage.copy_track(carriage_pos, combined)
	carriage.copy_track(carriage_rot, combined)
	disc.copy_track(disc_rot, combined)
	combined.resource_name = "Navigator authored combined visual cycle (game only)"
	combined.loop_mode = Animation.LOOP_NONE
	var library := AnimationLibrary.new()
	if library.add_animation(COMBINED_NAME, combined) != OK:
		return _fail("Could not construct combined visual animation.")
	if _player.add_animation_library(LIBRARY_NAME, library) != OK:
		return _fail("Could not register game animation library.")
	cycle_duration_sec = combined.length
	_sample_pose(0.0)
	_set_state(State.IDLE)
	return true

func _find_players(node: Node, out: Array[AnimationPlayer]) -> void:
	if node is AnimationPlayer:
		var p := node as AnimationPlayer
		if p.has_animation(CARRIAGE_CLIP) and p.has_animation(DISC_CLIP):
			out.append(p)
	for child in node.get_children():
		_find_players(child, out)

func _find_track(clip: Animation, target_name: String, track_type: int) -> int:
	var found := -1
	for i in range(clip.get_track_count()):
		var path := clip.track_get_path(i)
		if path.get_name_count() > 0 and String(path.get_name(path.get_name_count()-1)) == target_name and clip.track_get_type(i) == track_type:
			if found != -1 or path.get_subname_count() != 0:
				return -1
			found = i
	return found

func _same_pose(a: Variant, b: Variant) -> bool:
	if a is Vector3 and b is Vector3:
		return a.distance_to(b) <= 0.00001
	if a is Quaternion and b is Quaternion:
		return absf(a.normalized().dot(b.normalized())) >= 0.999999
	return false

func _validate_primary(clip: Animation, selected: Array) -> bool:
	for i: int in selected:
		var count := clip.track_get_key_count(i)
		if count < 2:
			return false
		var initial: Variant = clip.track_get_key_value(i,0)
		var varies := false
		for j in range(1,count):
			if not _same_pose(initial,clip.track_get_key_value(i,j)):
				varies = true
				break
		if not varies:
			return false
	return true

func _validate_redundant(clip: Animation, selected: Array, permitted: Array) -> bool:
	var matched_paths: Dictionary = {}
	for i in range(clip.get_track_count()):
		if selected.has(i):
			continue
		var path := clip.track_get_path(i)
		var type := clip.track_get_type(i)
		var match_key := "%s:%d" % [String(path),type]
		if matched_paths.has(match_key):
			return false
		var found := false
		for allowed: Dictionary in permitted:
			var source: Animation = allowed["clip"]
			var track: int = allowed["track"]
			if path != source.track_get_path(track) or type != source.track_get_type(track):
				continue
			var count := clip.track_get_key_count(i)
			if count == 0:
				return false
			var expected: Variant = source.track_get_key_value(track,0)
			for j in range(count):
				if not _same_pose(expected,clip.track_get_key_value(i,j)):
					return false
			found = true
			break
		if not found:
			return false
		matched_paths[match_key] = true
	return true

func _fail(message: String) -> bool:
	last_error = message
	_set_state(State.ERROR)
	controller_error.emit(message)
	return false

func _set_state(new_state: State) -> void:
	if new_state == state:
		return
	var previous := state
	state = new_state
	state_changed.emit(previous, state)

func _sample_pose(t: float) -> void:
	# The authored player is paused and sampled explicitly; it cannot race frame delta.
	if _player.assigned_animation != COMBINED_PATH:
		_player.play(COMBINED_PATH)
		_player.advance(0.0)
		_player.pause()
	_player.seek(clampf(t, 0.0, cycle_duration_sec), true)
	progress_changed.emit(get_progress())

func request_load() -> bool:
	## Game UI loading phase only; no physical riders or gate movement.
	if state != State.IDLE:
		return false
	load_elapsed_sec = 0.0
	_set_state(State.LOADING)
	return true

func request_start() -> bool:
	## READY starts from beginning; STOPPED resumes previous authored pose.
	if state != State.READY and state != State.STOPPED:
		return false
	_set_state(State.RUNNING)
	return true

func request_stop() -> bool:
	## Freeze visual timeline immediately. This is not a real ride emergency stop.
	if state != State.RUNNING:
		return false
	_set_state(State.STOPPED)
	return true

func request_reset() -> bool:
	## Explicit visual reset; not permissible while the visual cycle is running.
	if state == State.UNBOUND or state == State.ERROR or state == State.RUNNING:
		return false
	elapsed_sec = 0.0
	load_elapsed_sec = 0.0
	_sample_pose(elapsed_sec)
	_set_state(State.IDLE)
	return true

func request_unload() -> bool:
	## End-of-cycle game UI acknowledgment. Reset actual visual pose for next cycle.
	if state != State.COMPLETE:
		return false
	return request_reset()

func advance_simulation(delta: float) -> void:
	## Deterministic entry point for UI / QA. No unbounded or negative delta.
	if not is_finite(delta) or delta < 0.0:
		return
	if state == State.LOADING:
		load_elapsed_sec = minf(LOAD_DELAY_SEC, load_elapsed_sec + delta)
		if load_elapsed_sec >= LOAD_DELAY_SEC:
			_set_state(State.READY)
		return
	if state != State.RUNNING:
		return
	elapsed_sec = minf(cycle_duration_sec, elapsed_sec + delta)
	_sample_pose(elapsed_sec)
	if elapsed_sec >= cycle_duration_sec:
		_set_state(State.COMPLETE)

func get_progress() -> float:
	return clampf(elapsed_sec / cycle_duration_sec, 0.0, 1.0) if cycle_duration_sec > 0.0 else 0.0

func get_snapshot() -> Dictionary:
	return {
		"state": State.keys()[state],
		"visual_elapsed_sec": elapsed_sec,
		"visual_duration_sec": cycle_duration_sec,
		"visual_progress": get_progress(),
		"load_progress": clampf(load_elapsed_sec/LOAD_DELAY_SEC,0.0,1.0),
		"can_load": state == State.IDLE,
		"can_start_or_resume": state == State.READY or state == State.STOPPED,
		"can_stop": state == State.RUNNING,
		"can_reset": state != State.UNBOUND and state != State.ERROR and state != State.RUNNING,
		"can_unload": state == State.COMPLETE,
		"game_only": true,
		"error": last_error
	}
