extends "res://scripts/context_terrain.gd"
## P21 independently verified EA native DTM extension. Original context mesh LOD code reused.
const HOLIDAY_PINS:Dictionary={"north_west": {"bounds": [-640.0, -960.0, -70.0, -392.0], "width": 286, "depth": 285, "sha": "ef3a9591667511779ac0f09dad24381b3d93d311b9fe0f115b24e60229779105"}, "north_east": {"bounds": [-70.0, -960.0, 86.0, -502.0], "width": 79, "depth": 230, "sha": "fa1714c91ec839134da6d8a1081ac0f6a03ad6c52f0b19977802c3a0859ea85a"}, "west": {"bounds": [-640.0, -392.0, -460.0, 0.0], "width": 91, "depth": 197, "sha": "4ee3193992e3b56dffad07e94a92fe9d631314f65cb6adfe0ef79b084e4c42a4"}}
const META_SHA:String="63a675a25a3734631cc26f61813bfd23f1089fffcd16d6ba7216b5a28446b385"
func initialize(base:Node3D,id:String)->bool:
	if not HOLIDAY_PINS.has(id):return false
	var pin:Dictionary=HOLIDAY_PINS[id]
	var mp:="res://data/holiday_terrain_meta.json"
	var bp:="res://data/holiday_terrain_%s.bin"%id
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return false
	if FileAccess.get_sha256(mp)!=META_SHA or FileAccess.get_sha256(bp)!=pin.sha:return false
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not md is Dictionary or md.get("origin_bng_odn_m")!=[477811.6840217991,480005.8051896143,23.0] or md.get("spacing_m")!=2.0:return false
	var row:Dictionary={}
	for r:Variant in md.get("rects",[]):
		if r is Dictionary and r.get("id")==id:row=r;break
	if row.get("bounds_xz")!=pin.bounds or row.get("height_width")!=pin.width or row.get("height_depth")!=pin.depth or row.get("height_sha256")!=pin.sha:return false
	min_x=pin.bounds[0];min_z=pin.bounds[1];max_x=pin.bounds[2];max_z=pin.bounds[3];width=pin.width;depth=pin.depth
	var b:=FileAccess.get_file_as_bytes(bp)
	if b.size()!=width*depth*4:return false
	heights=b.to_float32_array()
	for h:float in heights:
		if not is_finite(h):heights.clear();return false
	# Validate all prior-grid bytes; prior geometry remains unchanged.
	var prior:Dictionary=md.get("prior_grid_sha256",{})
	for key:String in ["base","north","west"]:
		var path:String={"base":"terrain_heights.bin","north":"north_terrain_heights.bin","west":"context_terrain_west.bin"}[key]
		if not prior.has(key) or FileAccess.get_sha256("res://data/"+path)!=prior[key]:return false
	# Do not build until all rectangle joins independently validated by terrain owner.
	_material=preload("res://scripts/authored_ground.gd").fallback()
	return true

func build_verified()->void:
	if terrain_ready:return
	for z0:int in range(0,depth-1,CHUNK_CELLS):
		for x0:int in range(0,width-1,CHUNK_CELLS):
			_build_chunk(x0,z0,mini(CHUNK_CELLS,width-1-x0),mini(CHUNK_CELLS,depth-1-z0))
	terrain_ready=true
