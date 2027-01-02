extends Node3D
## Loads only allow-listed existing authored real-park model exports.
## Missing models remain absent. No placeholder generation.
signal model_loaded(id: String, node: Node3D)
signal model_unloading(id: String, node: Node3D)
const MANIFEST := "res://actual_assets/manifest.json"
const LOAD_DISTANCE := 115.0
const UNLOAD_DISTANCE := 165.0
var loaded_model_ids: Array[String] = []
var missing_model_ids: Array[String] = []
var mesh_instances := 0
var model_nodes: Dictionary = {}
var model_mesh_counts: Dictionary = {}
var vegetation_stats: Dictionary = {}
var records: Array[Dictionary] = []
var manifest_valid := false
var _elapsed := 0.0
var _pending: Dictionary = {}
var _test_mode := false
# One source-verified junction-specific prefetch, never a global draw/load-radius change.
const UNDERPASS_LINK=preload("res://scripts/inner_underpass_link_data.gd")
const VELOCITY_TUNNEL_VISUAL=preload("res://scripts/velocity_tunnel_visual.gd")
const VELOCITY_STATION_VISUAL_SHA="67842a16c0cb6463f81f1b08b0ff69508ce84f4fa8f40f5b12866585a8485907"
const LINK_PREFETCH_MODEL:="hub_context"
const LINK_PREFETCH_RADIUS:=6.0
var _link_source_verified:=-1
var _pending_link_prefetch:=false
var _link_prefetched:={}
func _link_prefetch_eligible(at:Vector2,id:String)->bool:
	if id!=LINK_PREFETCH_MODEL or (at.distance_to(UNDERPASS_LINK.INNER_XZ)>LINK_PREFETCH_RADIUS and at.distance_to(UNDERPASS_LINK.TUNNEL_XZ)>LINK_PREFETCH_RADIUS):return false
	if _link_source_verified<0:_link_source_verified=0 if UNDERPASS_LINK.verified().is_empty() else 1
	return _link_source_verified==1


func _ready() -> void:
	if not FileAccess.file_exists(MANIFEST):
		print("ACTUAL_MODELS: no private manifest; terrain-only public source")
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not data is Dictionary or data.get("schema") != 1 or data.get("origin") != [477811.6840217991,480005.8051896143,23.0] or not data.get("models") is Array:
		push_error("Invalid actual-model manifest. No model loaded.")
		return
	manifest_valid=true
	var seen: Dictionary={}
	for row: Variant in data["models"]:
		if not row is Dictionary:
			continue
		var id:=str(row.get("id",""))
		var path:=str(row.get("path",""))
		var bounds: Variant=row.get("bounds_xz")
		if id.is_empty() or seen.has(id) or not path.begins_with("res://actual_assets/") or not path.ends_with(".glb") or ".." in path or row.get("kind")!="authored_actual_recreation" or not bounds is Array or bounds.size()!=4:
			push_warning("Skipping invalid authored model record: "+id)
			continue
		var box:=Rect2(float(bounds[0]),float(bounds[1]),float(bounds[2])-float(bounds[0]),float(bounds[3])-float(bounds[1]))
		if box.size.x<0 or box.size.y<0 or not box.position.is_finite() or not box.size.is_finite():
			continue
		seen[id]=true
		row["bounds_rect"]=box
		if not ResourceLoader.exists(path,"PackedScene"):
			missing_model_ids.append(id)
			continue
		records.append(row)
	print("ACTUAL_MODELS manifest valid; records=",records.size()," absent=",missing_model_ids)

func _process(delta: float) -> void:
	if _test_mode or not manifest_valid: return
	# At most one asynchronous zone load at any time; don't stall player movement.
	if not _pending.is_empty():
		var path:=str(_pending["path"])
		var status:=ResourceLoader.load_threaded_get_status(path)
		if status==ResourceLoader.THREAD_LOAD_LOADED:
			var resource:=ResourceLoader.load_threaded_get(path)
			# A fast-travel target can change during an asynchronous import. Do not
			# instantiate an old zone after the player has left its actual bounds.
			var current:=get_parent().get_node_or_null("Player") as Node3D
			var still_near:=current!=null
			if current!=null:
				var at0:=Vector2(current.global_position.x,current.global_position.z)
				var current_dist:=distance_to_box(at0,_pending["bounds_rect"])
				still_near=current_dist<=UNLOAD_DISTANCE
				if _pending_link_prefetch and current_dist>LOAD_DISTANCE and not _link_prefetch_eligible(at0,str(_pending["id"])):still_near=false
			if still_near:
				_instantiate(_pending,resource)
				if _pending_link_prefetch and current!=null and model_nodes.has(str(_pending["id"])) and distance_to_box(Vector2(current.global_position.x,current.global_position.z),_pending["bounds_rect"])>LOAD_DISTANCE:
					_link_prefetched[str(_pending["id"])]=true
					print("ACTUAL_UNDERPASS_LINK_PREFETCH_LOADED ",_pending["id"])
			else: print("ACTUAL_MODEL_SKIPPED_STALE ",_pending["id"])
			_pending={};_pending_link_prefetch=false
		elif status==ResourceLoader.THREAD_LOAD_FAILED or status==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			missing_model_ids.append(str(_pending["id"]))
			_pending={};_pending_link_prefetch=false
	_elapsed+=delta
	if _elapsed<0.25:return
	_elapsed=0.0
	var player:=get_parent().get_node_or_null("Player") as Node3D
	if player==null:return
	var at:=Vector2(player.global_position.x,player.global_position.z)
	var best: Dictionary={}
	var best_distance:=INF
	var best_prefetch:=false
	for row in records:
		var id:=str(row["id"]); var box:Rect2=row["bounds_rect"]
		var dist:=distance_to_box(at,box)
		if model_nodes.has(id):
			# Once ordinary load radius is reached, normal hysteresis takes over.
			if _link_prefetched.has(id):
				if dist<=LOAD_DISTANCE:_link_prefetched.erase(id)
				elif not _link_prefetch_eligible(at,id):
					_unload(id)
					continue
			if dist>UNLOAD_DISTANCE:
				_unload(id)
			continue
		if missing_model_ids.has(id) or not _pending.is_empty():continue
		var prefetch:=dist>LOAD_DISTANCE and _link_prefetch_eligible(at,id)
		if (dist<=LOAD_DISTANCE or prefetch) and dist<best_distance:
			best_distance=dist
			best=row;best_prefetch=prefetch
	if not best.is_empty():
		# Shared single-flight lane: an existing scenic request must finish/drain first.
		# Both loaders run on the main thread; claiming pending is synchronous.
		var scenic:=get_parent().get_node_or_null("ApproximateScenery")
		if scenic!=null and scenic.get("pending") is Dictionary and not scenic.get("pending").is_empty():return
		var err:=ResourceLoader.load_threaded_request(str(best["path"]),"PackedScene",true)
		if err==OK:_pending=best;_pending_link_prefetch=best_prefetch
		else:missing_model_ids.append(str(best["id"]))

# Scenic must yield to an eligible actual request even between actual's .25s ticks.
# Do not hold the lane for unavailable, already resident, or test-disabled actuals.
func has_priority_candidate(at:Vector2)->bool:
	if _test_mode or not manifest_valid:return false
	if not _pending.is_empty():return true
	for row:Dictionary in records:
		var id:=str(row["id"])
		if model_nodes.has(id) or missing_model_ids.has(id):continue
		var d:=distance_to_box(at,row["bounds_rect"])
		if d<=LOAD_DISTANCE or _link_prefetch_eligible(at,id):return true
	return false

static func distance_to_box(at: Vector2, box: Rect2) -> float:
	return at.distance_to(Vector2(clampf(at.x,box.position.x,box.end.x),clampf(at.y,box.position.y,box.end.y)))

func _instantiate(row: Dictionary, res: Resource) -> void:
	var id:=str(row["id"])
	if model_nodes.has(id):return
	if not res is PackedScene:
		missing_model_ids.append(id)
		return
	var inst: Node=(res as PackedScene).instantiate()
	if not inst is Node3D:
		inst.free()
		missing_model_ids.append(id)
		return
	inst.name="Actual_"+id
	inst.set_meta("source_master_hash",row.get("source_master_hash",""))
	inst.set_meta("accuracy","Authored actual recreation candidate; dimensional verification pending")
	# World-space glTF already in Godot X east, Y up, Z south.
	add_child(inst)
	if id=="velocity_station" and row.get("asset_sha256")==VELOCITY_STATION_VISUAL_SHA:
		# In APK the original source GLB is an imported scene; raw source hash is checked on host.
		if not FileAccess.file_exists(str(row.path)) or FileAccess.get_sha256(str(row.path))==VELOCITY_STATION_VISUAL_SHA:
			if VELOCITY_TUNNEL_VISUAL.apply(inst):print("VELOCITY_TUNNEL_VISUAL_READY scoped exterior/fascia override, source/collider untouched")
	if id=="paving":
		_apply_buff_concrete_finish(inst)
	var distance:=clampf(float(row.get("visibility_end_m",240.0)),80.0,450.0)
	var n:=0
	if row.get("batch_kind")=="static_vegetation":
		n=_batch_vegetation(inst)
	else:
		n=_setup_visual(inst,distance)
	mesh_instances+=n
	model_mesh_counts[id]=n
	loaded_model_ids.append(id)
	model_nodes[id]=inst
	model_loaded.emit(id,inst)
	print("ACTUAL_MODEL_LOADED ",id," meshes=",n)

func _unload(id: String) -> void:
	if not model_nodes.has(id):return
	model_unloading.emit(id,model_nodes[id])
	model_nodes[id].queue_free()
	model_nodes.erase(id)
	_link_prefetched.erase(id)
	mesh_instances-=int(model_mesh_counts.get(id,0))
	model_mesh_counts.erase(id)
	loaded_model_ids.erase(id)

func _setup_visual(node: Node, distance: float) -> int:
	var n:=0
	if node is MeshInstance3D:
		var m:=node as MeshInstance3D
		if m.mesh!=null:
			n+=1
			m.visibility_range_end=distance
			m.visibility_range_end_margin=24.0
			# Matching geometry remains intact; expensive per-instance shadow passes
			# will be profiled before enabling on physical A15.
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		n+=_setup_visual(child,distance)
	return n


## Native Godot MultiMesh batching of the actual authored static trees/plantings.
## The glTF mesh instances and transforms remain identical, not replacement art.
func _batch_vegetation(inst: Node3D) -> int:
	var nodes: Array[MeshInstance3D]=[]
	_collect_meshes(inst,nodes)
	var groups: Dictionary={}
	var preserved:=0
	var original_count:=0
	for node in nodes:
		if node.mesh==null:continue
		original_count+=1
		var has_overrides:=node.material_override!=null
		for i in range(node.get_surface_override_material_count()):
			has_overrides=has_overrides or node.get_surface_override_material(i)!=null
		if has_overrides or not node.skin==null:
			preserved+=_setup_visual(node,125.0)
			continue
		var local:Transform3D=inst.global_transform.affine_inverse()*node.global_transform
		var tile:=Vector2i(floori(local.origin.x/64.0),floori(local.origin.z/64.0))
		var key:=str(node.mesh.get_instance_id())+":"+str(tile)
		if not groups.has(key): groups[key]={"mesh":node.mesh,"tile":tile,"transforms":[],"nodes":[]}
		groups[key]["transforms"].append(local)
		groups[key]["nodes"].append(node)
	var instanced:=0
	var released_empty_leaves:=0
	for key in groups:
		var group:Dictionary=groups[key]
		var tile:Vector2i=group["tile"]
		var centre:=Vector3(tile.x*64.0+32.0,0,tile.y*64.0+32.0)
		var transforms:Array=group["transforms"]
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=group["mesh"]
		m.instance_count=transforms.size()
		for j in range(transforms.size()):
			var t:Transform3D=transforms[j]
			t.origin-=centre
			m.set_instance_transform(j,t)
		var batch:=MultiMeshInstance3D.new()
		batch.multimesh=m
		batch.position=centre
		batch.visibility_range_end=125.0
		batch.visibility_range_end_margin=16.0
		batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		inst.add_child(batch)
		instanced+=transforms.size()
		# The new batch already owns the exact mesh and source transforms.
		# Unused imported static leaf nodes otherwise retain a rendering instance
		# RID for the entire residency period, even after mesh=null. Preserve
		# non-leaves, scripts/groups and other meaningful runtime node state.
		var source_records:Array[Dictionary]=[]
		for node:MeshInstance3D in group["nodes"]:
			node.mesh=null
			if node.get_child_count()==0 and node.get_script()==null and node.get_groups().is_empty() and (node.get_meta_list().is_empty() or node.get_meta_list()==[&"extras"]) and node.get_signal_connection_list("tree_exiting").is_empty() and node.get_signal_connection_list("tree_exited").is_empty():
				source_records.append({"source_name":str(node.name),"source_extras":node.get_meta("extras",{}),"released":true})
				node.free()
				released_empty_leaves+=1
			else:source_records.append({"source_name":str(node.name),"released":false})
		batch.set_meta("source_instance_records",source_records)
	vegetation_stats={"original_mesh_instances":original_count,"native_batches":groups.size(),"batched_instances":instanced,"preserved_meshes":preserved,"released_empty_leaves":released_empty_leaves}
	assert(instanced+preserved==original_count)
	print("ACTUAL_VEGETATION_BATCH ",JSON.stringify(vegetation_stats))
	return groups.size()+preserved

func _collect_meshes(node:Node,arr:Array[MeshInstance3D])->void:
	if node is MeshInstance3D:arr.append(node)
	for ch in node.get_children():_collect_meshes(ch,arr)

## Offline QA only: instantiates each available model sequentially, validates
## import and unload accounting without keeping every high-detail zone resident.
func validate_each_model_for_test() -> Dictionary:
	_test_mode=true
	var results:Dictionary={}
	for row in records:
		var id:=str(row["id"])
		_instantiate(row,ResourceLoader.load(str(row["path"]),"PackedScene",ResourceLoader.CACHE_MODE_IGNORE))
		results[id]=int(model_mesh_counts.get(id,0))
		_unload(id)
		await get_tree().process_frame
	assert(model_nodes.is_empty() and mesh_instances==0)
	return results

# Scope the user-video concrete finish to existing buff poured concrete only.
func _apply_buff_concrete_finish(inst:Node)->void:
	var meshes:Array[MeshInstance3D]=[]
	_collect_meshes(inst,meshes)
	var shared:Dictionary={}
	for node:MeshInstance3D in meshes:
		if node.mesh==null:continue
		for k:int in range(node.mesh.get_surface_count()):
			var mat:=node.mesh.surface_get_material(k) as StandardMaterial3D
			if mat==null or not mat.normal_enabled or mat.normal_texture==null:continue
			if not "buff" in mat.resource_name.to_lower() or not "concrete" in mat.resource_name.to_lower():continue
			if absf(mat.normal_scale-.37)>.001:continue
			var key:=mat.get_instance_id()
			if not shared.has(key):
				var finish:=mat.duplicate() as StandardMaterial3D
				finish.normal_scale=.25
				shared[key]=finish
			node.set_surface_override_material(k,shared[key])
	if not shared.is_empty():print("VIDEO_CONCRETE_FINISH_READY buff paving normal .25, source geometry unchanged")
