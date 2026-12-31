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
	_attach_arrival_markings(out,m,g)
	_attach_mapped_grass(out,m,g)
	_attach_zoo_rhino_grass(out,m,g)
	_attach_zoo_addax_grass(out,m,g)
	_attach_pterodactyl_paving(out,m,g)
	_attach_swoosh_paving(out,m,g)
	_attach_velocity_surfaces(out,b,m,g)
	_attach_broad_paths(out)
	_attach_p49_east_walk(out)
	_attach_p50_forecourt(out)
	_attach_p51_path_patches(out)
	_attach_p57_west_hardstanding(out)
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

# 2023 georeferenced aerial parking stripe reconstruction, optional visual mask only.
# Shares arrival sampler, retaining original asphalt texels exactly and no extra texture units.
static func _attach_arrival_markings(out:ShaderMaterial,base:Dictionary,terrain:Dictionary)->void:
	if out.get_shader_parameter("arrival_asphalt_enabled")!=true:return
	var mp:=DIR+"arrival_markings_meta.json"
	var bp:=DIR+"arrival_markings_atlas.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(bp):return
	if FileAccess.get_sha256(mp)!="423045c912f6942e924934b5ca624c1400922b85595e992ecaa32508e9466674" or FileAccess.get_sha256(bp)!="b210ffe62d171dd2e0d3bda2ac1a7dfe38d3b3dc2d6a92e50e459c821482c5b3":return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary or c.get("schema")!=1 or c.get("osm_id")!="way/188998168":return
	if c.get("base_mask_sha256")!=base.get("mask_sha256") or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return
	if c.get("height_geometry_changed")!=false or c.get("collision_changed")!=false or c.get("paving_geometry_changed")!=false:return
	if c.get("atlas_width")!=1014 or c.get("atlas_depth")!=1418 or c.get("paint_spacing_m")!=0.125 or c.get("min_corner_xz")!=[-68.0,145.5] or c.get("max_corner_xz")!=[33.0,322.5]:return
	var source:=FileAccess.get_file_as_bytes(DIR+"arrival_asphalt_mask.bin")
	if source.size()!=202*354 or FileAccess.get_sha256(DIR+"arrival_asphalt_mask.bin")!="4835e57c46f8211ba92a7ab2e1f5afdeabed66e00b4aa3a370960c3e58e0e469":return
	var raw:=FileAccess.get_file_as_bytes(bp)
	if raw.size()!=1014*1418:return
	# Validate original slot and gutters at runtime before replacing old sampler.
	for y:int in 356:
		for x:int in 204:
			if raw[y*1014+x]!=source[clampi(y-1,0,353)*202+clampi(x-1,0,201)]:return
	var tex:=ImageTexture.create_from_image(Image.create_from_data(1014,1418,false,Image.FORMAT_R8,raw))
	out.set_shader_parameter("arrival_asphalt_mask",tex)
	out.set_shader_parameter("arrival_markings_atlas_enabled",true)
	print("ARRIVAL_MARKINGS_READY ",c.get("segments")," visual source-fit and partially occluded paint segments, no geometry change")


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

# Source-evidenced Velocity visual materials. The immutable source mask and colliders
# remain on disk byte-exact. Use the same terrain shader and sampler count.
static func _attach_velocity_surfaces(out:ShaderMaterial,base_raw:PackedByteArray,base:Dictionary,terrain:Dictionary)->void:
	var mp:=DIR+"velocity_surfaces_meta.json"
	if not FileAccess.file_exists(mp) or FileAccess.get_sha256(mp)!="2758d55b7f9cda00625c9c7cce55c1887cc2fc9be547efd276c21cfbc3660dbd":return
	var c:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not c is Dictionary or c.get("schema")!=1:return
	if c.get("base_mask_sha256")!=base.get("mask_sha256") or c.get("terrain_sha256")!=terrain.get("data_sha256") or c.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return
	if c.get("collision_changed")!=false or c.get("height_geometry_changed")!=false:return
	for path:String in c.pins:
		var res_path:="res://"+path
		if not FileAccess.file_exists(res_path) or FileAccess.get_sha256(res_path)!=c.pins[path]:return
	var derived:=base_raw.duplicate()
	var changes:=0
	var validated:Dictionary={}
	for id:String in ["velocity_gravel","velocity_grass","velocity_north_link"]:
		var spec:Dictionary=c.masks[id]
		var p:=DIR+id+"_mask.bin"
		if not FileAccess.file_exists(p) or FileAccess.get_sha256(p)!=spec.sha256:return
		var raw:=FileAccess.get_file_as_bytes(p)
		var w:=int(spec.width);var h:=int(spec.depth)
		if raw.size()!=w*h:return
		var n:=0
		for q:int in raw:
			if q>0:n+=1
		if n!=int(spec.admitted_nonzero):return
		validated[id]=raw
		if id=="velocity_north_link":continue
		if spec.spacing_m!=1:return
		var x0:=int(spec.min_xz[0])+400;var z0:=int(spec.min_xz[1])+392
		for j:int in range(h):
			for i:int in range(w):
				var value:=int(raw[j*w+i])
				if value==0:continue
				if value!=255:return
				var x:=x0+i;var z:=z0+j
				if x<2 or x>958 or z<2 or z>990:return
				# Agent's source validation includes two-node zero apron on original mask.
				for zz:int in range(z-2,z+3):
					for xx:int in range(x-2,x+3):
						var k:=(zz*961+xx)*4
						if base_raw[k]!=0 or base_raw[k+1]!=0 or base_raw[k+2]!=0:return
				var k:=(z*961+x)*4
				if derived[k]!=0 or derived[k+1]!=0 or derived[k+2]!=0:return
				derived[k+1]=255 if id=="velocity_gravel" else 0
				derived[k+2]=255
				changes+=1
	if changes!=914:return
	var north:PackedByteArray=validated["velocity_north_link"]
	if north.size()!=2240:return
	# 56x56 existing Swoosh +40x56 Velocity north. Existing shader sampler retained.
	var atlas:=PackedByteArray();atlas.resize(96*56);atlas.fill(0)
	if bool(out.get_shader_parameter("swoosh_paving_enabled")):
		var old_path:=DIR+"swoosh_paving_mask.bin"
		if FileAccess.get_sha256(old_path)!="5466c6657e1f2ef8d089a13aceedf88af961c218728d98cd2319a8125b03094a":return
		var old:=FileAccess.get_file_as_bytes(old_path)
		if old.size()!=3136:return
		for y:int in range(56):
			for x:int in range(56):atlas[y*96+x]=old[y*56+x]
	for y:int in range(56):
		for x:int in range(40):atlas[y*96+56+x]=north[y*40+x]
	out.set_shader_parameter("evidence_mask",ImageTexture.create_from_image(Image.create_from_data(961,993,false,Image.FORMAT_RGBA8,derived)))
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(96,56,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_surface_atlas_enabled",true)
	out.set_shader_parameter("velocity_north_enabled",true)
	print("VELOCITY_SURFACE_VISUAL_READY 694 gravel nodes + 220 grass nodes + 364 north link mask samples; no geometry/collision/route change")

# Reuse the existing sampler; exact original atlas data remains top-left.
static func _attach_broad_paths(out:ShaderMaterial)->void:
	if out.get_shader_parameter("velocity_surface_atlas_enabled")!=true:return
	var mp:=DIR+"broad_paths_meta.json"
	if FileAccess.get_sha256(mp)!="464153bf3ba4569e677627d6581ea3dc94bbc536dd1600afa737576cfd5a3056":return
	var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(mp))
	for path:String in m.pins:
		if FileAccess.get_sha256("res://"+path)!=m.pins[path]:return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=96 or src.get_height()!=56:return
	var old:=src.get_image().get_data()
	var atlas:=PackedByteArray();atlas.resize(124*120);atlas.fill(0)
	for y:int in range(56):
		for x:int in range(96):atlas[y*124+x]=old[y*96+x]
	var offsets:Dictionary={"navigator_apron":0,"velocity_east_plaza":28,"inner_plaza":56}
	for name:String in offsets:
		var spec:Dictionary=m.masks[name]
		var file:=DIR+name+"_mask.bin"
		if FileAccess.get_sha256(file)!=spec.sha256:return
		var raw:=FileAccess.get_file_as_bytes(file)
		var w:=int(spec.width);var h:=int(spec.depth)
		if raw.size()!=w*h:return
		var n:=0
		for y:int in range(h):
			for x:int in range(w):
				var v:=raw[y*w+x]
				if v>0:n+=1
				atlas[(y+56)*124+int(offsets[name])+x]=v
		if n!=int(spec.admitted_nonzero):return
	# Source-observed mulched ornamental bed, existing free atlas slot.
	var bed_path:=DIR+"ornamental_bed_mask.bin"
	if FileAccess.get_sha256(bed_path)=="b477e476842246afb62feaae132724469e0420197d00a07183cea85f482aed7b":
		var bed:=FileAccess.get_file_as_bytes(bed_path)
		if bed.size()==630:
			for y:int in range(18):
				for x:int in range(35):atlas[(78+y)*124+56+x]=bed[y*35+x]
			out.set_shader_parameter("ornamental_bed_enabled",true)
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,120,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,120))
	out.set_shader_parameter("broad_paths_enabled",true)
	print("BROAD_PATHS_READY 627.87 m2 weighted source-traced hardstanding; visual only")


# P49 exact source-backed SIK east/south promenade; extend existing nearest sampler only.
const P49_PROMENADE_META_SHA="64bf3bac4281f561529a4e2787ac59713fcfbdaac6ec16449ad4744c85a3dd42"
static func _p49_sha(b:PackedByteArray)->String:
	var c:=HashingContext.new();c.start(HashingContext.HASH_SHA256);c.update(b)
	return c.finish().hex_encode()
static func _p49_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*120 or _p49_sha(old)!="30dd75fbcdd662a563f442ff5adbdd602f7347b524f8cd904a0aade502a832c2":return PackedByteArray()
	if raw.size()!=62*57 or _p49_sha(raw)!="76e439dfc1f0c3ea90969ab17c99cfd2075d5c430c3e1175875a50583cf5f783":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*177)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(57):
		for x:int in range(62):atlas[(120+y)*124+x]=raw[y*62+x]
	if _p49_sha(atlas)!="5af43d5cc5f6cf533b4d8044086bc96d584458b4f9ddab4dadafcbfc62b583b4":return PackedByteArray()
	return atlas
static func _p49_models_match(rows:Array,pins:Dictionary)->bool:
	var found:Dictionary={}
	for row:Variant in rows:
		if not row is Dictionary:continue
		var id:=str(row.get("id",""))
		if not pins.has(id):continue
		if found.has(id) or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=pins[id] or row.get("path")!="res://actual_assets/"+id+".glb":return false
		var path:=str(row.path)
		if FileAccess.file_exists(path) and FileAccess.get_sha256(path)!=pins[id]:return false
		found[id]=true
	return found.size()==pins.size()
static func _attach_p49_east_walk(out:ShaderMaterial)->void:
	if out.get_shader_parameter("broad_paths_enabled")!=true:return
	var mp:=DIR+"p49_sik_promenade_meta.json"
	if FileAccess.get_sha256(mp)!=P49_PROMENADE_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=120:return
	var old:=src.get_image().get_data();var raw:=FileAccess.get_file_as_bytes(DIR+"p49_sik_promenade_mask.bin")
	var atlas:=_p49_atlas_candidate(old,raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,177,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,177))
	out.set_shader_parameter("p49_promenade_enabled",true)
	print("P49_SIK_PROMENADE_READY 311.9304 m2 source-supported hardstanding appearance; no geometry/collision/route change")


# Separate exact source-backed Navigator south / Velocity north forecourt.
const P50_FORECOURT_META_SHA="c290f817b43ce80f307353eb42f1e1e882159e09c96ded2216f795dbcc233dda"
static func _p50_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*177 or _p49_sha(old)!="5af43d5cc5f6cf533b4d8044086bc96d584458b4f9ddab4dadafcbfc62b583b4":return PackedByteArray()
	if raw.size()!=103*34 or _p49_sha(raw)!="5593ac5b000bbd053d1a995bbf2712d3c6160a7942d8fc0c99df35687dd64c40":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*211)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(34):
		for x:int in range(103):atlas[(177+y)*124+x]=raw[y*103+x]
	if _p49_sha(atlas)!="d0fa35e4704daab556f836f1bfbaa80a0c18523969e55102c16721e8f25b7a8a":return PackedByteArray()
	return atlas
static func _p50_preview_match(rows:Array,pin:Dictionary)->bool:
	var found:=false
	for row:Variant in rows:
		if not row is Dictionary or row.get("id")!=pin.id:continue
		if found or row.get("path")!=pin.path or row.get("sha256")!=pin.sha256 or row.get("status")!="approximate_visual_only" or row.get("collision")!=false or row.get("ride_admitted")!=false:return false
		if FileAccess.file_exists(pin.path) and FileAccess.get_sha256(pin.path)!=pin.sha256:return false
		found=true
	return found
static func _attach_p50_forecourt(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p49_promenade_enabled")!=true:return
	var mp:=DIR+"p50_velocity_navigator_forecourt_meta.json"
	if FileAccess.get_sha256(mp)!=P50_FORECOURT_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p50_preview_match(previews.models,meta.preview_pin):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=177:return
	var old:=src.get_image().get_data();var raw:=FileAccess.get_file_as_bytes(DIR+"p50_velocity_navigator_forecourt_mask.bin")
	var atlas:=_p50_atlas_candidate(old,raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,211,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,211))
	out.set_shader_parameter("p50_forecourt_enabled",true)
	print("P50_FORECOURT_READY 247.3716 m2 source-supported hardstanding appearance; no geometry/collision/route change")


# Two small, independently traced source-supported hardstanding gaps (P51).
const P51_PATHS_META_SHA="da5208d4ca0e3fa2da8dd1ac9c56ade0338768fec45c69df21e39a2f3204f3d1"
static func _p51_atlas_candidate(old:PackedByteArray,a:PackedByteArray,b:PackedByteArray)->PackedByteArray:
	if old.size()!=124*211 or _p49_sha(old)!="d0fa35e4704daab556f836f1bfbaa80a0c18523969e55102c16721e8f25b7a8a":return PackedByteArray()
	if a.size()!=17*26 or _p49_sha(a)!="8754f5b7e9bac2acb35d2ec48d53f4ce604bddb891ab9bbb0165dfefc676e9e8":return PackedByteArray()
	if b.size()!=15*24 or _p49_sha(b)!="543309f7b71ebe15e8a38e9444f250d929e76c1acfd0ced5afd7cf8293c0e204":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*237)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(26):
		for x:int in range(17):atlas[(211+y)*124+x]=a[y*17+x]
	for y:int in range(24):
		for x:int in range(15):atlas[(211+y)*124+17+x]=b[y*15+x]
	if _p49_sha(atlas)!="bc331ab74eb310ec6357f711788ce5206fb0d4056747799a68ade121cc0d3e99":return PackedByteArray()
	return atlas
static func _p51_previews_disjoint(rows:Array,boxes:Array)->bool:
	for r:Variant in rows:
		if not r is Dictionary or not r.get("bounds_xz") is Array or r.bounds_xz.size()!=4:return false
		var z:Array=r.bounds_xz
		for b:Array in boxes:
			if z[0]<b[2] and z[2]>b[0] and z[1]<b[3] and z[3]>b[1]:return false
	return true
static func _attach_p51_path_patches(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p50_forecourt_enabled")!=true:return
	var mp:=DIR+"p51_path_patches_meta.json"
	if FileAccess.get_sha256(mp)!=P51_PATHS_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p50_preview_match(previews.models,meta.preview_pin) or not _p51_previews_disjoint(previews.models,meta.bounds_no_preview_overlap):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=211:return
	var old:=src.get_image().get_data();var a:=FileAccess.get_file_as_bytes(DIR+"p51_navigator_north_mask.bin");var b:=FileAccess.get_file_as_bytes(DIR+"p51_metropolis_corner_mask.bin")
	var atlas:=_p51_atlas_candidate(old,a,b)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,237,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,237))
	out.set_shader_parameter("p51_path_patches_enabled",true)
	print("P51_PATH_PATCHES_READY 81.72549 m2 source-supported hardstanding appearance; no geometry/collision/route change")

# P57 west Azur Games public-side visual hardstanding, independent 2021 walk and 2023 georeferenced aerial.
# Exact old atlas retained; no added mobile sampler, no collision or route changes.
const P57_WEST_META_SHA="4af22a1866e8268858b4812340a00c69f22c2a76205ae42af8eb92b97d8372e9"
static func _p57_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*237 or _p49_sha(old)!="bc331ab74eb310ec6357f711788ce5206fb0d4056747799a68ade121cc0d3e99":return PackedByteArray()
	if raw.size()!=42*64 or _p49_sha(raw)!="dc9c8d768285616df4b4ab6cc5f4f23077722f3687bce1138f9ca075261a8d9d":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*301)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(64):
		for x:int in range(42):atlas[(237+y)*124+x]=raw[y*42+x]
	if _p49_sha(atlas)!="6c149b6aa17f9b112cbe46a1f678dd5962173b04f16f1b73328b363e72eb5a71":return PackedByteArray()
	return atlas
static func _attach_p57_west_hardstanding(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p51_path_patches_enabled")!=true:return
	var mp:=DIR+"p57_west_hardstanding_meta.json"
	if FileAccess.get_sha256(mp)!=P57_WEST_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_path_changed")!=false:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p50_preview_match(previews.models,meta.preview_pin) or not _p51_previews_disjoint(previews.models,meta.bounds_no_preview_overlap):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=237:return
	var raw:=FileAccess.get_file_as_bytes(DIR+"p57_west_hardstanding_mask.bin")
	var atlas:=_p57_atlas_candidate(src.get_image().get_data(),raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,301,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,301))
	out.set_shader_parameter("p57_west_hardstanding_enabled",true)
	print("P57_WEST_HARDSTANDING_READY 94.8284 m2 visual only; no route or collision admission")
