extends RefCounted
## Exact 20.738m source customer footway between existing inner junction and western junction.
## Game walking only. Beyond the mapped endpoint, the observed western corridor is still HOLD.
const PATH:="res://data/inner_to_west_junction.json"
const SHA:="2973f5873e795477628731ff7c9fe9a2796f9807eb246aee7752d2e7104d9324"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","scenic","water","vegetation","velocity_station","velocity_track","velocity_train","hub_context","hub_f1","navigator"]
const POINT_COUNT:=86
const LENGTH_M:=20.738205401568106
const INNER_XZ:=Vector2(-32.44468567613512,57.13999836327275)
const WEST_XZ:=Vector2(-11.713,56.702)
const SOURCE_MAP_SHA:="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const SOURCE_PROOF_SHA:="ef649f32163626c0460e047df2624d89895d4e2217a87faac0970192f54c878a"
const PARENT_LINK=preload("res://scripts/inner_underpass_link_data.gd")
const PARENT_INNER=preload("res://scripts/entrance_inner_route_data.gd")

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="inner_to_west_junction" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("native_bidirectional_sections")!=POINT_COUNT*2 or d.get("native_grounded_frames")!=d.get("native_physics_frames") or int(d.get("exact_paving_samples",0))!=85 or d.get("route_proof_sha256")!=SOURCE_PROOF_SHA or d.get("required_models")!=REQUIRED:return {}
	if d.get("source_osm_way")!="875447367" or d.get("source_osm_way_version")!="4" or d.get("source_access_tag")!="customers":return {}
	if absf(float(d.get("route_length_m",0))-LENGTH_M)>.000001:return {}
	var link:=PARENT_LINK.verified(map_path,scope)
	var inner:=PARENT_INNER.verified(map_path,scope)
	if link.is_empty() or inner.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file(PARENT_LINK.PATH,scope) or link.points[0]!=d.points[0] or inner.points[-1]!=d.points[0] or d.points[-1]!=[-11.713,56.702]:return {}
	if not FileAccess.file_exists(map_path) or preload("res://scripts/route_digest_scope.gd").hash_file(map_path,scope)!=SOURCE_MAP_SHA:return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
	var expected_rows:Variant=d.get("source_map_rows")
	if not expected_rows is Array or expected_rows.size()!=1:return {}
	var expected:Dictionary=expected_rows[0]
	var matched:=false
	for row:Variant in m.get("paths",[]):
		if row is Dictionary and row.get("id")=="way/875447367" and row.get("kind")=="customer_path" and row.get("access")=="customers" and row.get("points")==expected.points:
			if row.points.size()==12 and row.points[8]==[-32.445,57.14] and row.points[9]==[-19.136,56.749] and row.points[10]==[-11.713,56.702]:matched=true
	if not matched:return {}
	for path:String in d.source_file_hashes:
		if not FileAccess.file_exists(path) or preload("res://scripts/route_digest_scope.gd").hash_file(path,scope)!=d.source_file_hashes[path]:return {}
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
	for id:String in REQUIRED:
		var found:=false
		for row:Variant in manifest.get("models",[]):
			if row is Dictionary and row.get("id")==id and row.get("kind")=="authored_actual_recreation" and row.get("asset_sha256")==d.source_visual_hashes[id]:
				if FileAccess.file_exists(str(row.path)) and preload("res://scripts/route_digest_scope.gd").hash_file(str(row.path),scope)!=row.get("asset_sha256"):return {}
				found=true
		if not found:return {}
	return d

static func resident(park:Node)->bool:
	if not is_instance_valid(park):return false
	var player:Variant=park.get("player")
	if not is_instance_valid(player):return false
	var layers:Variant=park.get("layers")
	if not layers is Dictionary:return false
	var loader:Variant=layers.get("ActualModels")
	var paving:Variant=layers.get("PavingCollision")
	var fences:Variant=layers.get("FenceCollision")
	if not is_instance_valid(loader) or not is_instance_valid(paving) or not is_instance_valid(fences) or paving.get("available")!=true or fences.get("available")!=true or fences.get("model_active")!=true:return false
	var active:Variant=paving.get("active_models")
	if not active is Dictionary or not active.has("paving") or not loader.loaded_model_ids.has("paving") or not loader.loaded_model_ids.has("fences"):return false
	var at:=Vector2(player.global_position.x,player.global_position.z)
	# Same local model residency rule as existing cliff branches. Far Hub models
	# must not stop this path (they may naturally unload after leaving junction).
	var seen:Dictionary={}
	for row:Dictionary in loader.get("records"):
		if row.id not in REQUIRED:continue
		seen[row.id]=true
		var box:Rect2=row.bounds_rect
		var distance:=at.distance_to(Vector2(clampf(at.x,box.position.x,box.end.x),clampf(at.y,box.position.y,box.end.y)))
		if distance<=40.0 and not loader.loaded_model_ids.has(row.id):return false
	for id:String in REQUIRED:
		if not seen.has(id):return false
	return true
