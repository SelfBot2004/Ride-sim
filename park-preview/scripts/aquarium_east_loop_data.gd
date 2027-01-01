extends RefCounted
## Exact source-connected Zoo main to Aquarium-side loop walk. Original source terrain/paving only.
const PATH:="res://data/aquarium_east_loop.json"
const SHA:="b22e0ee7360636df40e3508d97c6f4062f641f16e0acd05213a5a8ced7a0e76a"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","water","vegetation"]
const POINT_COUNT:=892
const LENGTH_M:=177.2291732077068

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="aquarium_east_loop" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=8523 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED or d.get("exact_paving_samples")!=1230 or d.get("exact_ground_transition_samples")!=548 or d.get("exact_source_visual_samples")!=1778 or d.get("gap_frames")!=2818 or d.get("gap_grounded_frames")!=d.get("gap_frames"):return {}
	var parent:=preload("res://scripts/zoo_paths_route_data.gd").verified(map_path,scope)
	if parent.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/zoo_paths_walk.json",scope) or d.get("parent_point_index")!=1661 or parent.points[1661]!=d.points[0]:return {}
	var west:=preload("res://scripts/aquarium_west_walk_data.gd").verified(map_path,scope)
	if west.is_empty() or d.get("aquarium_west_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/aquarium_west_walk.json",scope) or d.get("aquarium_west_point_index")!=west.points.size()-1 or west.points[-1]!=d.points[-1]:return {}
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
