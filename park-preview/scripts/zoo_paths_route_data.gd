extends RefCounted
## Independent zoo customer-footway game walk. No other path connection or actual public access claim.
const PATH:="res://data/zoo_paths_walk.json"
const SHA:="76619aa9d1fcf14397254742d683aa1e3ad1fb2f865f6402429ebafe8dca1f0e"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","water","vegetation"]
const POINT_COUNT:=2672
const LENGTH_M:=528.9171409609547

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="zoo_paths_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED:return {}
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

static func start_checkpoint(d:Dictionary)->Dictionary:
	if d.is_empty():return {}
	var a:Variant=d.points[0];var b:Variant=d.points[10]
	return {"id":"zoo_walk_start","name":"Zoo walk start (Mansion House vicinity)","point":Vector2(float(a[0]),float(a[1])),"look":Vector2(float(b[0]),float(b[1])),"required_models":REQUIRED,"source_id":"Verified game walk endpoint • OSM customer footway","source_access":"unverified","accuracy":"Game checkpoint only; no real access claim."}
