extends RefCounted
## Admission gate for the exact source-backed partial OSM entrance way.
## Revalidate the source row (not unrelated additions to the larger park map),
## existing collision bytes, historical ground and tested visual model identities.
const PATH:="res://data/entrance_approach_route.json"
const SHA:="a9e68964d681a428da4825374978cfc540595ce5d958bdc119fc32c1eb1bf210"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","fences","scenic","water","vegetation"]
const POINT_COUNT:=234
const LENGTH_M:=46.082602004173346

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
	if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("id")!="entrance_approach" or d.get("bidirectional_sections")!=468 or d.get("source_paving_covered_count")!=POINT_COUNT or d.get("required_models")!=REQUIRED or not d.get("points") is Array or d.points.size()!=POINT_COUNT:return {}
	if not FileAccess.file_exists(map_path):return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("schema")!=1 or m.get("origin")!=ORIGIN or not m.get("paths") is Array:return {}
	var source_ok:=false
	for row:Variant in m.paths:
		if row is Dictionary and row.get("id")==d.get("source_way") and row.get("kind")==d.get("source_kind") and row.get("points")==d.get("source_points"):source_ok=true
	if not source_ok:return {}
	for id:String in d.source_collision_sha256:
		var collision_path:="res://actual_assets/"+id+".bin"
		if not FileAccess.file_exists(collision_path) or preload("res://scripts/route_digest_scope.gd").hash_file(collision_path,scope)!=d.source_collision_sha256[id]:return {}
	const TERRAIN="res://data/terrain_heights.bin"
	if not FileAccess.file_exists(TERRAIN) or preload("res://scripts/route_digest_scope.gd").hash_file(TERRAIN,scope)!=d.terrain_sha256:return {}
	if not FileAccess.file_exists("res://actual_assets/manifest.json"):return {}
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
	var found:Array[String]=[]
	for r:Variant in manifest.get("models",[]):
		if r is Dictionary and r.get("id") in REQUIRED and r.get("kind")=="authored_actual_recreation" and r.get("asset_sha256")==d.source_visual_hashes.get(r.get("id")):
			if not found.has(r.id):found.append(r.id)
	for id:String in REQUIRED:
		if not found.has(id):return {}
	return d
