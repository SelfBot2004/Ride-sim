extends RefCounted
## First source-pinned game-only footway from admitted western junction to exact mapped node. No onward route/access claim.
const PATH:="res://data/metropolis_west_walk.json"
const SHA:="058397c064d79e1e0da219f28914332c84971c34b8174ab1fb2a94ed912ed3ec"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const PARENT=preload("res://scripts/inner_west_walk_data.gd")
const REQUIRED:=PARENT.REQUIRED
const POINT_COUNT:=84
const LENGTH_M:=20.61453848622375
const SOURCE_MAP_SHA:="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const SOURCE_PROOF_SHA:="48a85d5aada713a65e53079ebc11d6d43ea72ebd3d79e5653e152fd2b013da1c"

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("id")!="metropolis_west_walk" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or d.get("native_bidirectional_sections")!=POINT_COUNT*2 or d.get("native_grounded_frames")!=d.get("native_physics_frames") or d.get("exact_paving_samples")!=84 or d.get("route_proof_sha256")!=SOURCE_PROOF_SHA or d.get("required_models")!=REQUIRED:return {}
	if d.get("source_osm_way")!="1445241240" or d.get("source_osm_way_version")!="1" or d.get("source_access_tag")!="unverified" or d.get("source_osm_tags")!={"highway":"footway"} or d.get("source_node_ids_reverse")!=["1997295494","13259936930"]:return {}
	if d.get("real_access_claim")!=false or d.get("new_collider")!=false or d.get("checkpoint_or_journal_changed")!=false:return {}
	if absf(float(d.get("route_length_m",0))-LENGTH_M)>.000001:return {}
	var parent:=PARENT.verified(map_path,scope)
	if parent.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file(PARENT.PATH,scope) or parent.points[-1]!=d.points[0] or d.points[-1]!=[-11.862,77.316]:return {}
	if not FileAccess.file_exists(map_path) or preload("res://scripts/route_digest_scope.gd").hash_file(map_path,scope)!=SOURCE_MAP_SHA:return {}
	var map:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not map is Dictionary or map.get("origin")!=ORIGIN:return {}
	var expected_rows:Variant=d.get("source_map_rows")
	if not expected_rows is Array or expected_rows.size()!=1:return {}
	var matched:=false
	for row:Variant in map.get("paths",[]):
		if row is Dictionary and row.get("id")=="way/1445241240" and row.get("kind")=="path_unverified" and row.get("access")=="unverified" and row.get("points")==expected_rows[0].points:
			if row.points.size()==4 and row.points[3]==[-11.713,56.702] and row.points[2]==[-11.862,77.316]:matched=true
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
	return PARENT.resident(park)
