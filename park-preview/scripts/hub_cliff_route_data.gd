extends RefCounted
## P24 proven actual game route. Every source geometry pin is fail-closed.
const PATH:="res://data/hub_cliff_walk.json"
const SHA:="592ea72f1b95ef8681ef4950e24e33fc946acdf163b649697d5a13d986fa8989"
const REQUIRED:=["paving","hub_context","fences","hub_f1","navigator","cliff","water","scenic","vegetation"]
const LENGTH_M:=140.74498141516713
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
static func verified(map_path:String="res://data/park_map_data.json")->Dictionary:
	if not FileAccess.file_exists(PATH) or FileAccess.get_sha256(PATH)!=SHA:return {}
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not d is Dictionary or d.get("schema")!=1 or d.get("id")!="hub_cliff_walk" or d.get("origin")!=ORIGIN or d.get("bidirectional_sections")!=1394 or d.get("grounded_frames")!=6748 or d.get("source_support_samples")!=5238 or d.get("required_models")!=REQUIRED or d.get("points",[]).size()!=697:return {}
	if FileAccess.get_sha256("res://data/hub_west_route.json")!=d.get("source_hub_prefix_sha256"):return {}
	if FileAccess.get_sha256("res://data/terrain_heights.bin")!=d.get("terrain_sha256") or FileAccess.get_sha256("res://data/terrain_surface/authored_surface_mask.bin")!=d.get("source_authored_surface_sha256"):return {}
	if not FileAccess.file_exists(map_path):return {}
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
	for source:Dictionary in d.source_map_rows:
		if not m.get("paths",[]).has(source):return {}
	for id:String in d.source_collision_sha256:
		var path:="res://actual_assets/"+id+".bin"
		if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=d.source_collision_sha256[id]:return {}
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or mf.get("origin")!=ORIGIN:return {}
	var found:Dictionary={}
	for row:Variant in mf.get("models",[]):
		if row is Dictionary and row.get("id") in REQUIRED and row.get("kind")=="authored_actual_recreation" and row.get("asset_sha256")==d.source_visual_hashes.get(row.get("id")) and ResourceLoader.exists(str(row.get("path",""))):found[row.id]=true
	if found.size()!=REQUIRED.size():return {}
	return d
