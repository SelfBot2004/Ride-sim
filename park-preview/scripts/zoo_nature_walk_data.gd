extends RefCounted
## Connected Nature Discovery-side zoo footway from exact parent junction. Game route only.
const PATH:="res://data/zoo_nature_walk.json"
const SHA:="fdd2c036758c7a27843bd06019af0f0b980bb4849cd5794b4f7d5f2acb67d25c"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","water","vegetation"]
const POINT_COUNT:=444
const LENGTH_M:=86.52510468894664

static func verified(map_path:String="res://data/park_map_data.json")->Dictionary:
	if not FileAccess.file_exists(PATH) or FileAccess.get_sha256(PATH)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="zoo_nature_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED or d.get("exact_paving_samples")!=3996 or d.get("source_mask_only_samples")!=0 or d.get("source_support_samples")!=3996:return {}
	var main:=preload("res://scripts/zoo_paths_route_data.gd").verified(map_path)
	if main.is_empty() or d.get("parent_route_sha256")!=FileAccess.get_sha256("res://data/zoo_paths_walk.json") or d.get("parent_point_index")!=1008 or main.points[1008]!=d.points[0]:return {}
	if not FileAccess.file_exists(map_path):return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
	for expected:Dictionary in d.source_map_rows:
		var match_row:=false
		for row:Variant in m.get("paths",[]):
			if row is Dictionary and row.get("id")==expected.id and row.get("kind")==expected.kind and row.get("points")==expected.points:match_row=true
		if not match_row:return {}
	for path:String in d.source_file_hashes:
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=d.source_file_hashes[path]:return {}
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
	for id:String in REQUIRED:
		var found:=false
		for row:Variant in manifest.get("models",[]):
			if row is Dictionary and row.get("id")==id and row.get("kind")=="authored_actual_recreation" and row.get("asset_sha256")==d.source_visual_hashes[id]:found=true
		if not found:return {}
	return d
