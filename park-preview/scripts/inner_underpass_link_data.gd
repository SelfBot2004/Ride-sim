extends RefCounted
## Exact link between existing inner park junction and existing underpass SOUTH endpoint.
const PATH:="res://data/inner_underpass_link.json"
const SHA:="049c9c54d8f83be8ec9be52e1372f71f71b10d6d537652fdffbeed19118ddbde"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","scenic","water","vegetation","velocity_station","velocity_track","velocity_train","hub_context"]
const POINT_COUNT:=20
const LENGTH_M:=3.5675381055516606

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="inner_underpass_link" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED:return {}
	var main:=preload("res://scripts/entrance_inner_route_data.gd").verified(map_path,scope)
	if main.is_empty() or d.get("parent_inner_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/entrance_inner_walk.json",scope) or main.points[-1]!=d.points[0]:return {}
	var pass_path:="res://data/velocity_underpass_walk.json"
	if not FileAccess.file_exists(pass_path) or d.get("parent_underpass_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file(pass_path,scope):return {}
	var prior:Variant=JSON.parse_string(FileAccess.get_file_as_string(pass_path))
	if not prior is Array or prior.size()!=151 or [prior[0][0],prior[0][2]]!=d.points[-1]:return {}
	if not FileAccess.file_exists(map_path):return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
	for expected:Dictionary in d.source_map_rows:
		var match_row:=false
		for row:Variant in m.get("paths",[]):
			if row is Dictionary and row.get("id")==expected.id and row.get("kind")==expected.kind and row.get("points")==expected.points:match_row=true
		if not match_row:return {}
	for path:String in d.source_file_hashes:
		if not FileAccess.file_exists(path) or preload("res://scripts/route_digest_scope.gd").hash_file(path,scope)!=d.source_file_hashes[path]:return {}
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
	for id:String in REQUIRED:
		var found:=false
		for row:Variant in manifest.get("models",[]):
			if row is Dictionary and row.get("id")==id and row.get("kind")=="authored_actual_recreation" and row.get("asset_sha256")==d.source_visual_hashes[id]:found=true
		if not found:return {}
	return d


const INNER_XZ:=Vector2(-32.44468567613512,57.13999836327275)
const TUNNEL_XZ:=Vector2(-35.5,55.31)

static func resident(park:Node)->bool:
	if not is_instance_valid(park) or not preload("res://scripts/velocity_underpass_guide.gd").resident(park):return false
	var layers:Dictionary=park.get("layers")
	var loader:Variant=layers.get("ActualModels")
	if not is_instance_valid(loader):return false
	for id:String in REQUIRED:
		if not loader.loaded_model_ids.has(id):return false
	return true
