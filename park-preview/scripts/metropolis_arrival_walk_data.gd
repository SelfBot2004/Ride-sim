extends RefCounted
## Exact tested customer footway branch from existing inner guide sample100 to mapped picnic-plaza node.
const PATH:="res://data/metropolis_arrival_walk.json"
const SHA:="5dabd542f4cd95c7060ac9a12cab7b4ca7c26eac3d004a619295eb0873900427"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const PARENT=preload("res://scripts/entrance_inner_route_data.gd")
const REQUIRED:=["cliff","paving","water","fences","scenic","hub_context","velocity_track","velocity_station","hub_f1","navigator","velocity_train","vegetation"]
const POINT_COUNT:=98
const LENGTH_M:=23.513079175280197
const SOURCE_MAP_SHA:="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const SOURCE_PROOF_SHA:="4c07c36e89f7a66ec4f76864adbc09b2063dd11b17eddd89ffd570193b10d39e"

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="metropolis_arrival_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("native_bidirectional_sections")!=POINT_COUNT*2 or d.get("native_grounded_frames")!=d.get("native_physics_frames") or d.get("exact_paving_samples")!=98 or d.get("route_proof_sha256")!=SOURCE_PROOF_SHA or d.get("required_models")!=REQUIRED:return {}
	if d.get("source_osm_way")!="875447367" or d.get("source_osm_way_version")!="4" or d.get("source_access_tag")!="customers" or d.get("source_osm_tags")!={"access":"customers","highway":"footway","motor_vehicle":"no"} or d.get("source_node_ids_reverse")!=["1996445707","8148611569","8148611570","8148611571","8148611572","8148611573"]:return {}
	if d.get("real_access_claim")!=false or d.get("new_collider")!=false or d.get("checkpoint_or_journal_changed")!=false:return {}
	if absf(float(d.get("route_length_m",0))-LENGTH_M)>.000001:return {}
	var parent:=PARENT.verified(map_path,scope)
	if parent.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file(PARENT.PATH,scope) or d.get("parent_point_index")!=100 or parent.points[100]!=d.points[0] or d.points[-1]!=[-16.231,117.678]:return {}
	if Vector2(d.points[0][0],d.points[0][1]).distance_to(Vector2(-31.87,100.958))>=.001:return {}
	if not FileAccess.file_exists(map_path) or preload("res://scripts/route_digest_scope.gd").hash_file(map_path,scope)!=SOURCE_MAP_SHA:return {}
	var map:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not map is Dictionary or map.get("origin")!=ORIGIN:return {}
	var expected_rows:Variant=d.get("source_map_rows")
	if not expected_rows is Array or expected_rows.size()!=1:return {}
	var matched:=false
	for row:Variant in map.get("paths",[]):
		if row is Dictionary and row.get("id")=="way/875447367" and row.get("kind")=="customer_path" and row.get("access")=="customers" and row.get("points")==expected_rows[0].points:
			if row.points.size()==12 and row.points[7]==[-31.87,100.958] and row.points[2]==[-16.231,117.678]:matched=true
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
