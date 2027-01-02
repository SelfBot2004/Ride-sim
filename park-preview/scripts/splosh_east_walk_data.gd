extends RefCounted
## Exact connected Splosh-side game walk, using existing source ground and paving only.
const PATH:="res://data/splosh_east_walk.json"
const SHA:="93e5657ba7b45bd455fe48aa794fdf4a3d96ed1672a99e6370d59e41aa3585c0"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","hub_context","fences","hub_f1","navigator","cliff","water","scenic","vegetation"]
const POINT_COUNT:=446
const LENGTH_M:=86.78591678636067

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="splosh_east_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=4163 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED or d.get("exact_paving_samples")!=1712 or d.get("exact_ground_transition_samples")!=37 or d.get("exact_source_visual_samples")!=1749 or d.get("gap_frames")!=103 or d.get("gap_grounded_frames")!=d.get("gap_frames"):return {}
	var parent:=preload("res://scripts/cliff_east_walk_data.gd").verified(map_path,scope)
	if parent.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/cliff_east_walk.json",scope) or d.get("parent_point_index")!=703 or parent.points[703]!=d.points[0]:return {}
	if not FileAccess.file_exists(map_path):return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
	for expected:Dictionary in d.source_map_rows:
		var match_row:=false
		for row:Variant in m.get("paths",[]):
			if row is Dictionary and row.get("id")==expected.id and row.get("kind")==expected.kind and row.get("points")==expected.points:match_row=true
		if not match_row:return {}
	for path:String in d.source_file_hashes:
		if not preload("res://scripts/exact_pack_source_pin.gd").exact_or_pack(path,str(d.source_file_hashes[path]),str(d.source_file_hashes.get("actual_assets/manifest.json","")),scope):return {}
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
	for id:String in REQUIRED:
		var found:=false
		for row:Variant in manifest.get("models",[]):
			if row is Dictionary and row.get("id")==id and row.get("kind")=="authored_actual_recreation" and row.get("asset_sha256")==d.source_visual_hashes[id]:found=true
		if not found:return {}
	return d
