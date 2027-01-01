extends RefCounted
## Existing paved inner park junction segment; does not connect to Hub.
const PATH:="res://data/entrance_inner_walk.json"
const SHA:="c5d63e9ca6e5e247034ac84fc895d0b5d4c50de7783be4135ac4fad0c969dbbf"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","scenic","water","vegetation","velocity_station","velocity_track"]
const CORE:=["paving","fences","scenic","water","vegetation"]
const POINT_COUNT:=321
const LENGTH_M:=63.672989644969505

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="entrance_inner_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED:return {}
	if preload("res://scripts/entrance_route_data.gd").verified(map_path,scope).is_empty():return {}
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
