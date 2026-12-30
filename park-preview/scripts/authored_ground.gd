extends RefCounted
## Optional visual-only surface extension, fail-closed to a neutral ground.
const DIR := "res://data/terrain_surface/"
const META := DIR+"authored_surface_meta.json"
const MASK := DIR+"authored_surface_mask.bin"
const SHADER := preload("res://scripts/authored_ground.gdshader")

static func fallback()->StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(0.38,0.38,0.36);m.roughness=0.98
	return m

static func create_material()->Material:
	if not FileAccess.file_exists(META) or not FileAccess.file_exists(MASK):return fallback()
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	var g:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_meta.json"))
	if not m is Dictionary or not g is Dictionary:return fallback()
	if m.get("schema")!=1 or m.get("terrain_sha256")!=g.get("data_sha256") or m.get("origin_bng_odn_m")!=g.get("origin_bng_odn_m"):return fallback()
	var w:=int(m.get("width",0));var h:=int(m.get("depth",0))
	if w!=961 or h!=993 or m.get("spacing_m")!=1:return fallback()
	var b:=FileAccess.get_file_as_bytes(MASK)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	if b.size()!=w*h*4 or sha.finish().hex_encode()!=m.get("mask_sha256"):return fallback()
	var out:=ShaderMaterial.new();out.shader=SHADER
	var tex:=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_RGBA8,b))
	out.set_shader_parameter("evidence_mask",tex)
	out.set_shader_parameter("mask_min",Vector2(-400,-392))
	out.set_shader_parameter("mask_size",Vector2(w,h))
	var sources:Dictionary={"grass":"Grass004","gravel":"Gravel025","paving":"Concrete030"}
	var kinds:Dictionary={"color":"Color","rough":"Roughness","normal":"NormalGL"}
	for slot:String in sources:
		for kind:String in kinds:
			var path:String=DIR+str(sources[slot])+"_2K-JPG_"+str(kinds[kind])+".jpg"
			if not ResourceLoader.exists(path,"Texture2D"):
				push_warning("Authored ground texture not available: "+path);return fallback()
			var t:=load(path) as Texture2D
			if t==null or t.get_width()!=2048 or t.get_height()!=2048:return fallback()
			out.set_shader_parameter(slot+"_"+kind,t)
	_attach_arrival(out,m,g)
	_attach_mapped_grass(out,m,g)
	_attach_zoo_rhino_grass(out,m,g)
	_attach_zoo_addax_grass(out,m,g)
	_attach_pterodactyl_paving(out,m,g)
	_attach_swoosh_paving(out,m,g)
	print("AUTHORED_GROUND_READY coverage=",m.get("covered_samples")," held=",m.get("unknown_samples"))
	return out


static func _attach_arrival(out: ShaderMaterial, base: Dictionary, terrain: Dictionary) -> void:
	# Optional reversible layer. Missing or mismatched bytes leave P04 unchanged.
	var meta_path:=DIR+"arrival_asphalt_meta.json"
	var data_path:=DIR+"arrival_asphalt_mask.bin"
	if not FileAccess.file_exists(meta_path) or not FileAccess.file_exists(data_path):return
	var candidate:Variant=JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not candidate is Dictionary:return
	if candidate.get("schema")!=1 or candidate.get("osm_id")!="way/188998168" or candidate.get("terrain_sha256")!=terrain.get("data_sha256") or candidate.get("base_mask_sha256")!=base.get("mask_sha256"):return
	if candidate.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m") or candidate.get("height_geometry_changed")!=false or candidate.get("collision_changed")!=false:return
	if candidate.get("handoff_osm_sha256")!="db70b43685e79336c4b053691c87c37f460bbfa2ff4c46304378b3b96c7968e1" or candidate.get("independent_osm_sha256")!="7153350520eb7981aa54de3ae4e0427512a38c2421078583a8e0ca85d5b4cacd":return
	var w:=int(candidate.get("width",0));var h:=int(candidate.get("depth",0))
	var lo:Variant=candidate.get("min_corner_xz");var hi:Variant=candidate.get("max_corner_xz")
	if w!=202 or h!=354 or candidate.get("spacing_m")!=0.5 or lo!=[-68.0,145.5] or hi!=[33.0,322.5]:return
	var b:=FileAccess.get_file_as_bytes(data_path)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	if b.size()!=w*h or sha.finish().hex_encode()!=candidate.get("sha256"):return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_R8,b))
	out.set_shader_parameter("arrival_asphalt_mask",tex)
	out.set_shader_parameter("arrival_min",Vector2(float(lo[0]),float(lo[1])))
	out.set_shader_parameter("arrival_span",Vector2(float(hi[0])-float(lo[0]),float(hi[1])-float(lo[1])))
	out.set_shader_parameter("arrival_asphalt_enabled",true)
	print("ARRIVAL_ASPHALT_READY ",candidate.get("corrected_area_m2")," m2 mapped material class, no geometry change")


static func _attach_mapped_grass(out: ShaderMaterial, base: Dictionary, terrain: Dictionary) -> void:
	var mp:=DIR+"mapped_grass_meta.json"
	var bp:=DIR+"mapped_grass_mask.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary:return
	if c.get("schema")!=1 or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("base_mask_sha256")!=base.get("mask_sha256"):return
	if c.get("source_osm_sha256")!="7153350520eb7981aa54de3ae4e0427512a38c2421078583a8e0ca85d5b4cacd" or c.get("handoff_osm_sha256")!="db70b43685e79336c4b053691c87c37f460bbfa2ff4c46304378b3b96c7968e1":return
	if c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m") or c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false:return
	var w:=int(c.get("width",0));var h:=int(c.get("depth",0))
	var lo:Variant=c.get("center_min_xz")
	if w!=20 or h!=119 or lo!=[18.0,-63.0] or c.get("spacing_m")!=1:return
	var b:=FileAccess.get_file_as_bytes(bp)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	if b.size()!=w*h or sha.finish().hex_encode()!=c.get("sha256"):return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_R8,b))
	out.set_shader_parameter("mapped_grass_mask",tex)
	out.set_shader_parameter("mapped_grass_min",Vector2(float(lo[0]),float(lo[1])))
	out.set_shader_parameter("mapped_grass_size",Vector2(w,h))
	out.set_shader_parameter("mapped_grass_enabled",true)
	print("MAPPED_GRASS_READY ",c.get("admitted_cells")," source cells; visual only")

# P13 exact mapped Pterodactyl paved enclosure; no inferred platform height.
# The OSM source polygon and on-ride views establish the paved material class.
static func _attach_pterodactyl_paving(out: ShaderMaterial, base: Dictionary, terrain: Dictionary) -> void:
	var mp := DIR + "pterodactyl_paving_meta.json"
	var bp := DIR + "pterodactyl_paving_mask.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary:return
	if c.get("schema")!=1 or c.get("osm_id")!="way/875447402" or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("base_mask_sha256")!=base.get("mask_sha256"):return
	if c.get("source_osm_sha256")!="7153350520eb7981aa54de3ae4e0427512a38c2421078583a8e0ca85d5b4cacd" or c.get("ostn15_sha256")!="5d6ed64d2119952c4c559fa1fccbc594b6520fc3ec3ef2fc10be13202c4384fa":return
	if c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m") or c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false:return
	var w:=int(c.get("width",0));var h:=int(c.get("depth",0))
	if w!=64 or h!=64 or c.get("spacing_m")!=0.5 or c.get("min_corner_xz")!=[80.0,78.0] or c.get("max_corner_xz")!=[112.0,110.0]:return
	var b:=FileAccess.get_file_as_bytes(bp)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	if b.size()!=4096 or sha.finish().hex_encode()!=c.get("sha256") or c.get("sha256")!="97338926b5dd0a5323596def126226da77eec6019cbea891ac414af029334891":return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(w,h,false,Image.FORMAT_R8,b))
	out.set_shader_parameter("pterodactyl_paving_mask",tex)
	out.set_shader_parameter("pterodactyl_min",Vector2(80.0,78.0))
	out.set_shader_parameter("pterodactyl_span",Vector2(32.0,32.0))
	out.set_shader_parameter("pterodactyl_paving_enabled",true)
	print("PTERODACTYL_PAVING_READY ",c.get("raster_area_m2")," m2 mapped concrete-class surface; existing terrain unchanged")

# P21 Swoosh Air photograph-supported mapped hardstanding. Visual-only; no new height, collision or public-access claim.
static func _attach_swoosh_paving(out:ShaderMaterial,base:Dictionary,terrain:Dictionary)->void:
	var mp:=DIR+"swoosh_paving_meta.json"
	var bp:=DIR+"swoosh_paving_mask.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	if FileAccess.get_sha256(mp)!="5d72c15f083fcd6c9960b561e2a0e734f5cc179ec633012869645b6b0627f294" or FileAccess.get_sha256(bp)!="5466c6657e1f2ef8d089a13aceedf88af961c218728d98cd2319a8125b03094a":return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary or c.get("schema")!=1:return
	if c.get("base_mask_sha256")!=base.get("mask_sha256") or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return
	if c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false:return
	if not FileAccess.file_exists("res://actual_assets/paving_collision.bin") or FileAccess.get_sha256("res://actual_assets/paving_collision.bin")!=c.get("authored_paving_sha256"):return
	var raw:=FileAccess.get_file_as_bytes(bp)
	if raw.size()!=3136 or c.get("width")!=56 or c.get("depth")!=56 or c.get("spacing_m")!=0.25:return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(56,56,false,Image.FORMAT_R8,raw))
	out.set_shader_parameter("swoosh_paving_mask",tex)
	out.set_shader_parameter("swoosh_paving_enabled",true)
	print("SWOOSH_PAVING_READY ",c.get("raster_area_m2")," m2 source-tagged visual hardstanding, no geometry changes")

# P32 historic open-grass interior, exact source and protected base masks.
static func _attach_zoo_rhino_grass(out:ShaderMaterial,base:Dictionary,terrain:Dictionary)->void:
	var mp:=DIR+"zoo_rhino_grass_meta.json"
	var bp:=DIR+"zoo_rhino_grass_mask.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	if FileAccess.get_sha256(mp)!="4c772d5268431a0a3dffbddd8fb9b9109acb0f41c06b158648abf0c157a2f3a2" or FileAccess.get_sha256(bp)!="093d681f3b81bf53c63dab85b6383f56c6fefb97ba38ef3e7f783bafcbb766bf":return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary or c.get("schema")!=1:return
	if c.get("base_mask_sha256")!=base.get("mask_sha256") or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return
	if c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false:return
	if FileAccess.get_sha256("res://actual_assets/paving_collision.bin")!=c.get("paving_collision_sha256"):return
	var raw:=FileAccess.get_file_as_bytes(bp)
	if raw.size()!=546 or c.get("width")!=26 or c.get("depth")!=21 or c.get("spacing_m")!=1:return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(26,21,false,Image.FORMAT_R8,raw))
	out.set_shader_parameter("zoo_rhino_grass_mask",tex)
	out.set_shader_parameter("zoo_rhino_grass_min",Vector2(434.0,233.0))
	out.set_shader_parameter("zoo_rhino_grass_size",Vector2(26.0,21.0))
	out.set_shader_parameter("zoo_rhino_grass_enabled",true)
	print("ZOO_RHINO_GRASS_READY ",c.get("admitted_cells")," source-backed visual-only grassland cells")

# P33 historic open-grass interior, exact source and protected base masks.
static func _attach_zoo_addax_grass(out:ShaderMaterial,base:Dictionary,terrain:Dictionary)->void:
	var mp:=DIR+"zoo_addax_grass_meta.json"
	var bp:=DIR+"zoo_addax_grass_mask.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	if FileAccess.get_sha256(mp)!="7172bea2befbe284653698e33f4d84991dc5cb8ec67a396b2e6e176d239e6f1e" or FileAccess.get_sha256(bp)!="5145302b29b645785cef1627eb31d410f84ae0280a6bf13c8bb12637b2814115":return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary or c.get("schema")!=1:return
	if c.get("base_mask_sha256")!=base.get("mask_sha256") or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return
	if c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false:return
	if FileAccess.get_sha256("res://actual_assets/paving_collision.bin")!=c.get("paving_collision_sha256"):return
	var raw:=FileAccess.get_file_as_bytes(bp)
	if raw.size()!=660 or c.get("width")!=20 or c.get("depth")!=33 or c.get("spacing_m")!=1:return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(20,33,false,Image.FORMAT_R8,raw))
	out.set_shader_parameter("zoo_addax_grass_mask",tex)
	out.set_shader_parameter("zoo_addax_grass_min",Vector2(429.0,375.0))
	out.set_shader_parameter("zoo_addax_grass_size",Vector2(20.0,33.0))
	out.set_shader_parameter("zoo_addax_grass_enabled",true)
	print("ZOO_ADDAX_GRASS_READY ",c.get("admitted_cells")," source-backed visual-only grassland cells")
