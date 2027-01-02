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
	_attach_p60_azur_south_gap(out)
	_attach_p61_west_link_hardstanding(out)
	_attach_p62_dino_apron(out)
	_attach_p63_west_exposed(out)
	_attach_p67_picnic_seam(out)
	_attach_p71_metropolis_hub(out)
	_attach_west_plaza_exposed(out)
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
	var sik_candidate:=_sik_gravel_current_candidate(derived,base,terrain)
	if not sik_candidate.is_empty():derived=sik_candidate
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
const P49_PROMENADE_META_SHA="6815ed96254f9f396b8749767475172e847c8f1a132c039c9829972cadeaf28b"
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
const P50_FORECOURT_META_SHA="643f035fa9c04be206e7869238fa5e39491e9828f21bee70d822642df1fc3332"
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
const P51_PATHS_META_SHA="259652d720cd2653ad1eaf28cce4ec017874ee06b30a543f1114c0670df22b1a"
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
const P57_WEST_META_SHA="2800ada511226204310c933fa04dabfa5d8f1c7b77862d5c8f05853079b31e7e"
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


# P60 conservative unobstructed south Azur approach hardstanding; exact finish/cutline HOLD.
# Reuses nearest atlas sampler, exact P57 prefix, independent 2021 walk/current aerial/native DTM.
const P60_AZUR_SOUTH_META_SHA="a61fa2974fe02b52f0bc3d51bb13af51a6d85243b00ea7f295d267dab5f7f82c"
static func _p60_azur_south_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*301 or _p49_sha(old)!="6c149b6aa17f9b112cbe46a1f678dd5962173b04f16f1b73328b363e72eb5a71":return PackedByteArray()
	if raw.size()!=20*10 or _p49_sha(raw)!="d57b6439a9c2ef23f99c67be675646ddf94df094eb8ba0cfcc2239aa31637454":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*311)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(10):
		for x:int in range(20):atlas[(301+y)*124+x]=raw[y*20+x]
	if _p49_sha(atlas)!="5ed41f2fb2b3c7198c95a1739241db147debe3d10305d8d009864065cde5b343":return PackedByteArray()
	return atlas
static func _attach_p60_azur_south_gap(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p57_west_hardstanding_enabled")!=true:return
	var mp:=DIR+"p60_azur_south_gap_meta.json"
	if FileAccess.get_sha256(mp)!=P60_AZUR_SOUTH_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_path_changed")!=false:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p50_preview_match(previews.models,meta.preview_pin) or not _p51_previews_disjoint(previews.models,meta.bounds_no_preview_overlap):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=301:return
	var raw:=FileAccess.get_file_as_bytes(DIR+"p60_azur_south_gap_mask.bin")
	var atlas:=_p60_azur_south_atlas_candidate(src.get_image().get_data(),raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,311,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,311))
	out.set_shader_parameter("p60_azur_south_gap_enabled",true)
	print("P60_AZUR_SOUTH_GAP_READY 37.3245 m2 visual-only buff hardstanding; no route or collision change")


# P61 visual-only source hardstanding at the western junction, no route admitted.
# Exact unchanged P60 atlas prefix, no new GPU sampler. Historic open ground,
# stop before unresolved Azur hut/shadow edge. Only exact current SIK preview
# may have an overlapping AABB because its transformed mesh has zero triangles
# in this padded ROI. Revalidate if any protected source changes.
const P61_WEST_LINK_META_SHA="ead3affac277f51f0bb1befe369ab16469be8139cb8dfe384d7542b236d77471"
static func _p61_west_link_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*311 or _p49_sha(old)!="5ed41f2fb2b3c7198c95a1739241db147debe3d10305d8d009864065cde5b343":return PackedByteArray()
	if raw.size()!=60*53 or _p49_sha(raw)!="6c3fbd48f4dac11acddc614fd54a08cf01becd15a2ec24d92dc60a64fdfb1679":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*364)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(53):
		for x:int in range(60):atlas[(311+y)*124+x]=raw[y*60+x]
	if _p49_sha(atlas)!="b24dcb29727b94d3abb6bc57d195438a94464355599ce067748e8cea35e09525":return PackedByteArray()
	return atlas

static func _p61_west_link_preview_guard(rows:Array,pin:Dictionary,box:Array)->bool:
	if pin.get("id")!="sik" or pin.get("triangles_in_padded_roi")!=0 or pin.get("projected_subpixels")!=0 or pin.get("proof_sha256")!="b9b008e428125240305cb4b6a835aac583a3009c91a3461c3335c3f53ed47fbe":return false
	if box!=[-12.85,50.15,-6.15,56.15]:return false
	var seen:=false
	for r:Variant in rows:
		if not r is Dictionary or not r.get("bounds_xz") is Array or r.bounds_xz.size()!=4:return false
		var b:Array=r.bounds_xz
		for v:Variant in b:
			if not (v is float or v is int) or not is_finite(float(v)):return false
		if b[0]>b[2] or b[1]>b[3]:return false
		if r.get("id")=="sik":
			if seen or r.get("sha256")!=pin.get("sha256") or r.get("bounds_xz")!=pin.get("bounds_xz") or r.get("path")!=pin.get("path") or r.get("status")!="approximate_visual_only" or r.get("collision")!=false or r.get("ride_admitted")!=false:return false
			if FileAccess.file_exists(str(r.path)) and FileAccess.get_sha256(str(r.path))!=pin.get("sha256"):return false
			seen=true
			continue # exact same zero-intersection geometry only
		if b[0]<box[2] and b[2]>box[0] and b[1]<box[3] and b[3]>box[1]:return false
	return seen

static func _attach_p61_west_link_hardstanding(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p60_azur_south_gap_enabled")!=true:return
	var mp:=DIR+"p61_west_link_hardstanding_meta.json"
	if FileAccess.get_sha256(mp)!=P61_WEST_LINK_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("schema")!=1 or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_path_changed")!=false or meta.get("physical_walk_admitted")!=false:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p61_west_link_preview_guard(previews.models,meta.allowed_intersecting_preview,meta.padded_bounds_xz):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=311:return
	var raw:=FileAccess.get_file_as_bytes(DIR+"p61_west_link_hardstanding_mask.bin")
	var atlas:=_p61_west_link_atlas_candidate(src.get_image().get_data(),raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,364,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,364))
	out.set_shader_parameter("p61_west_link_hardstanding_enabled",true)
	print("P61_WEST_LINK_HARDSTANDING_READY 12.68247 m2 exposed source visual only; onward route HOLD")

# P62 exact covered-base material correction (gravel -> locally confirmed concrete).
# Preserve source coverage B and untouched base bytes; no new texture sampler/collider/route.
const P62_DINO_META_SHA="0005867a6d8a09c7fd0b8e30a41c3c7d4715e7c6b88c527ea9aabf8b5884ccdd"
static func _p62_dino_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*364 or _p49_sha(old)!="b24dcb29727b94d3abb6bc57d195438a94464355599ce067748e8cea35e09525":return PackedByteArray()
	if raw.size()!=27*25 or _p49_sha(raw)!="529fddb797505c26e9c67e4f0db696b15dbd06052228b1f89b606df7a4d2dc35":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*389)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in range(25):
		for x:int in range(27):atlas[(364+y)*124+x]=raw[y*27+x]
	if _p49_sha(atlas)!="ad4b6e71bcb3da89ec245f72f104a90330f9d71fd120819f8405c7b29aa06e71":return PackedByteArray()
	return atlas

static func _p62_dino_preview_guard(rows:Array,pin:Dictionary,box:Array)->bool:
	if pin.get("id")!="cyclosoar" or pin.get("exact_projected_triangle_rect_intersections")!=0 or pin.get("proof_sha256")!="1d8a9058b3f693cef8c5d3895a5e8a0aab4cde94e09381bb1aba2ff38e0f9e76":return false
	if box!=[56.3,137.3,70.2,150.2]:return false
	var seen:=false
	for r:Variant in rows:
		if not r is Dictionary or not r.get("bounds_xz") is Array or r.bounds_xz.size()!=4:return false
		var b:Array=r.bounds_xz
		for v:Variant in b:
			if not (v is float or v is int) or not is_finite(float(v)):return false
		if b[0]>b[2] or b[1]>b[3]:return false
		if r.get("id")=="cyclosoar":
			if seen or r.get("sha256")!=pin.get("sha256") or r.get("bounds_xz")!=pin.get("bounds_xz") or r.get("path")!=pin.get("path") or r.get("status")!="approximate_visual_only" or r.get("collision")!=false or r.get("ride_admitted")!=false:return false
			if FileAccess.file_exists(str(r.path)) and FileAccess.get_sha256(str(r.path))!=pin.get("sha256"):return false
			seen=true
			continue
		if b[0]<box[2] and b[2]>box[0] and b[1]<box[3] and b[3]>box[1]:return false
	return seen

static func _p62_dino_base_class_guard(base:PackedByteArray,raw:PackedByteArray)->bool:
	if base.size()!=961*993*4 or raw.size()!=27*25:return false
	for y:int in 25:
		for x:int in 27:
			if raw[y*27+x]==0:continue
			var ix:=int(floor(456.75+.5*x));var iz:=int(floor(529.75+.5*y))
			for dy:int in 2:
				for dx:int in 2:
					var i:=((iz+dy)*961+ix+dx)*4
					if base[i]!=0 or base[i+1]<128 or base[i+2]!=255:return false
	return true

static func _attach_p62_dino_apron(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p61_west_link_hardstanding_enabled")!=true:return
	var mp:=DIR+"p62_dino_apron_meta.json"
	if FileAccess.get_sha256(mp)!=P62_DINO_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("schema")!=1 or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_path_changed")!=false or meta.get("physical_walk_admitted")!=false or meta.get("base_mask_changed")!=false:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or mf.models.size()!=meta.model_count or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p62_dino_preview_guard(previews.models,meta.allowed_intersecting_preview,meta.padded_bounds_xz):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=364:return
	var raw:=FileAccess.get_file_as_bytes(DIR+"p62_dino_apron_mask.bin")
	var base:=FileAccess.get_file_as_bytes(MASK)
	if not _p62_dino_base_class_guard(base,raw):return
	var atlas:=_p62_dino_atlas_candidate(src.get_image().get_data(),raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,389,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,389))
	out.set_shader_parameter("p62_dino_apron_enabled",true)
	print("P62_DINO_APRON_READY 42.1431 m2 covered gravel to source concrete; no geometry/collision/route change")

# P63 independent exposed source hardstanding, west walkway remains HOLD.
const P63_WEST_EXPOSED_META_SHA="a1a5b3e20b3170d31a6c59022e8885e556ed24d2987bd1097b5c168853f03ecd"
static func _p63_atlas_candidate(old:PackedByteArray,south:PackedByteArray,middle:PackedByteArray)->PackedByteArray:
	if old.size()!=124*389 or _p49_sha(old)!="ad4b6e71bcb3da89ec245f72f104a90330f9d71fd120819f8405c7b29aa06e71":return PackedByteArray()
	if south.size()!=33*70 or _p49_sha(south)!="b56ab17d7339ba2f04a91818dcea66c1e2ffe3d937a334016f8e5f6d0191756d" or middle.size()!=78*110 or _p49_sha(middle)!="b636ccc64ddbe506248b4963b44374b20dbd1c607d08d9e06f9512854ec0f079":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*499)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in 70:
		for x:int in 33:atlas[(389+y)*124+x]=south[y*33+x]
	for y:int in 110:
		for x:int in 78:atlas[(389+y)*124+33+x]=middle[y*78+x]
	if _p49_sha(atlas)!="f7ef738ffff4eae4a7cc3650d2df89c7b711b6b81a88002ab6ee0e304ac8d6c2":return PackedByteArray()
	return atlas

static func _p63_preview_guard(rows:Array,study:Dictionary)->bool:
	var box:Array=study.padded_bounds_xz
	if box.size()!=4:return false
	var allowed:Dictionary={}
	for p:Dictionary in study.allowed_previews:
		if p.get("triangles_in_padded_roi")!=0 or p.get("projected_subpixels")!=0 or allowed.has(p.get("id")):return false
		allowed[p.id]=p
	var seen:Dictionary={}
	for r:Variant in rows:
		if not r is Dictionary or not r.get("bounds_xz") is Array or r.bounds_xz.size()!=4:return false
		var v:Array=r.bounds_xz
		for n:Variant in v:
			if not (n is float or n is int) or not is_finite(float(n)):return false
		if v[0]>v[2] or v[1]>v[3]:return false
		if v[0]<box[2] and v[2]>box[0] and v[1]<box[3] and v[3]>box[1]:
			if not allowed.has(r.get("id")) or seen.has(r.id):return false
			var p:Dictionary=allowed[r.id]
			for k:String in ["sha256","bounds_xz","path","status","collision","ride_admitted"]:
				if p.get(k)!=r.get(k):return false
			if FileAccess.file_exists(str(r.path)) and FileAccess.get_sha256(str(r.path))!=r.sha256:return false
			seen[r.id]=true
	return seen.size()==allowed.size()

static func _attach_p63_west_exposed(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p62_dino_apron_enabled")!=true:return
	var mp:=DIR+"p63_west_exposed_meta.json"
	if FileAccess.get_sha256(mp)!=P63_WEST_EXPOSED_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("schema")!=1 or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_walk_admitted")!=false:return
	for path:String in meta.pins:
		if FileAccess.get_sha256("res://"+path)!=meta.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var pm:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not pm is Dictionary or not pm.get("models") is Array:return
	for study:Dictionary in meta.studies:
		if not _p63_preview_guard(pm.models,study):return
	var src:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if src==null or src.get_width()!=124 or src.get_height()!=389:return
	var atlas:=_p63_atlas_candidate(src.get_image().get_data(),FileAccess.get_file_as_bytes(DIR+"p63_south_exposed_mask.bin"),FileAccess.get_file_as_bytes(DIR+"p63_middle_exposed_mask.bin"))
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,499,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,499))
	out.set_shader_parameter("p63_west_exposed_enabled",true)
	print("P63_WEST_EXPOSED_READY 14.42957m2 visual only; west route HOLD")


# Source-only tiny buried actual path face material seam; no route admission.
const P67_PICNIC_META_SHA="5e64d407e6b913533cd498e78fe4360d75722604de5b0badab62dc4a6bc4fc5e"
static func _p67_picnic_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*499 or _p49_sha(old)!="f7ef738ffff4eae4a7cc3650d2df89c7b711b6b81a88002ab6ee0e304ac8d6c2":return PackedByteArray()
	if raw.size()!=41*41 or _p49_sha(raw)!="700bc068e037030fd570f6e903ab334a3c6a5069b46f3b10d267444347354e15":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*540)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in 41:
		for x:int in 41:atlas[(499+y)*124+x]=raw[y*41+x]
	if _p49_sha(atlas)!="1fff8df5451c7e498a3d4a0bda37efb0c1cd3e11f66edc41e220763c3f94ddbb":return PackedByteArray()
	return atlas

static func _attach_p67_picnic_seam(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p63_west_exposed_enabled")!=true:return
	var mp:=DIR+"p67_picnic_seam_meta.json"
	if FileAccess.get_sha256(mp)!=P67_PICNIC_META_SHA:return
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not meta is Dictionary or meta.get("schema")!=1 or meta.get("collision_changed")!=false or meta.get("height_geometry_changed")!=false or meta.get("physical_walk_admitted")!=false:return
	for path:String in meta.pins:
		if not preload("res://scripts/exact_pack_source_pin.gd").exact_or_pack(path,str(meta.pins[path]),str(meta.pins.get("actual_assets/manifest.json",""))):return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,meta.model_pins):return
	var previews:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not previews is Dictionary or not previews.get("models") is Array or not _p51_previews_disjoint(previews.models,[meta.padded_bounds_xz]):return
	var old:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if old==null or old.get_width()!=124 or old.get_height()!=499:return
	var atlas:=_p67_picnic_atlas_candidate(old.get_image().get_data(),FileAccess.get_file_as_bytes(DIR+"p67_picnic_seam_mask.bin"))
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,540,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,540))
	out.set_shader_parameter("p67_picnic_seam_enabled",true)
	print("P67_PICNIC_SEAM_READY 1.0725m2 visual-only source buried path; no walk admission")


# P71 source-exposed Metropolis-Hub visual hardstanding only; no route admission.
const P71_METROPOLIS_HUB_META_SHA="4d3a49b2f09942d652fac8137683783315ffda451a7384554b454528b671344a"
static func _p71_metropolis_hub_atlas_candidate(old:PackedByteArray,corner:PackedByteArray,shop:PackedByteArray)->PackedByteArray:
	if old.size()!=124*540 or _p49_sha(old)!="1fff8df5451c7e498a3d4a0bda37efb0c1cd3e11f66edc41e220763c3f94ddbb":return PackedByteArray()
	if corner.size()!=86*50 or _p49_sha(corner)!="c96448a38188f45e8e14c89155b94e8c55396f4cee1f3aa67f09af4aa83a48a4":return PackedByteArray()
	if shop.size()!=34*144 or _p49_sha(shop)!="3e7064c405ac3363e3e76dbb634332b573b964a111338eaac0622dfcc441b223":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*684)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in 50:
		for x:int in 86:atlas[(540+y)*124+x]=corner[y*86+x]
	for y:int in 144:
		for x:int in 34:atlas[(540+y)*124+86+x]=shop[y*34+x]
	if _p49_sha(atlas)!="85f7ae7cabde701169f90da1ecff35533e0d18228ea0f4bb2028f08c76a24c0c":return PackedByteArray()
	return atlas

static func _attach_p71_metropolis_hub(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p67_picnic_seam_enabled")!=true:return
	var mp:=DIR+"p71_metropolis_hub_meta.json"
	if FileAccess.get_sha256(mp)!=P71_METROPOLIS_HUB_META_SHA:return
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not m is Dictionary or m.get("schema")!=1 or m.get("collision_changed")!=false or m.get("height_geometry_changed")!=false or m.get("physical_walk_admitted")!=false:return
	for path:String in m.pins:
		if FileAccess.get_sha256("res://"+path)!=m.pins[path]:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array or not _p49_models_match(mf.models,m.model_pins):return
	var pm:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not pm is Dictionary or not pm.get("models") is Array or not _p51_previews_disjoint(pm.models,m.padded_active_component_bounds_xz):return
	var old:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	if old==null or old.get_width()!=124 or old.get_height()!=540:return
	var atlas:=_p71_metropolis_hub_atlas_candidate(old.get_image().get_data(),FileAccess.get_file_as_bytes(DIR+"p71_metropolis_hub_corner_mask.bin"),FileAccess.get_file_as_bytes(DIR+"p71_metropolis_hub_shop_mask.bin"))
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,684,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,684))
	out.set_shader_parameter("p71_metropolis_hub_enabled",true)
	print("P71_METROPOLIS_HUB_READY 60.4375m2 source-exposed hardstanding visual only; route HOLD")

# Source-relative exposed west plaza finish; no walk admission or surveyed boundary.
const WEST_PLAZA_META_SHA="cbdbd4e9863ebe32d032159add3d3faf2a88d1174c5d41adfe0bb988cc418d29"
const WEST_SIK_PATH="res://scenic_previews/sik.glb"
const WEST_SIK_RAW_SHA="f8d1f201deee5af8f4f72f6246f870195db93a1970bf253941d6c4124a2e7c30"
const WEST_SIK_IMPORTED="res://.godot/imported/sik.glb-10536fcd3401a2d7a4162549496b5f18.scn"
const WEST_SIK_IMPORTED_SHA="e1de64dd5ba247178df409b577a67196056dcce8f11f0b945129b964fd056ec8"
static func _west_plaza_atlas_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=124*684 or _p49_sha(old)!="85f7ae7cabde701169f90da1ecff35533e0d18228ea0f4bb2028f08c76a24c0c":return PackedByteArray()
	if raw.size()!=35*26 or _p49_sha(raw)!="0fa2ba16197e55b721fd812ba10c0651fe6b504543ad43a25fae1eef5ed432a6":return PackedByteArray()
	var atlas:=old.duplicate();atlas.resize(124*710)
	for i:int in range(old.size(),atlas.size()):atlas[i]=0
	for y:int in 26:
		for x:int in 35:atlas[(684+y)*124+x]=raw[y*35+x]
	if _p49_sha(atlas)!="f0f37c6272f7b4703ebb0a70fe0586b40c2ee93a7c97ce146a38cd3a306ed78d":return PackedByteArray()
	return atlas

static func _west_plaza_sik_remap(cfg:ConfigFile)->bool:
	if not cfg.has_section("remap"):return false
	if cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","uid","")!="uid://btsgpnq32uwv0" or cfg.get_value("remap","path","")!=WEST_SIK_IMPORTED:return false
	for key:String in cfg.get_section_keys("remap"):
		if key.begins_with("path."):return false
	if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=WEST_SIK_PATH:return false
	if cfg.has_section_key("deps","dest_files"):
		var dest:Variant=cfg.get_value("deps","dest_files")
		if not (dest is Array or dest is PackedStringArray) or dest.size()!=1 or str(dest[0])!=WEST_SIK_IMPORTED:return false
	return true

static func _west_plaza_sik_binding(raw_exists:bool,raw_sha:String,cfg:ConfigFile,scene_sha:String,resource_exists:bool,competing_remap:bool)->bool:
	if raw_exists:return raw_sha==WEST_SIK_RAW_SHA
	return resource_exists and not competing_remap and scene_sha==WEST_SIK_IMPORTED_SHA and _west_plaza_sik_remap(cfg)

static func _west_plaza_sik_current()->bool:
	var cfg:=ConfigFile.new()
	if FileAccess.file_exists(WEST_SIK_PATH):return _west_plaza_sik_binding(true,FileAccess.get_sha256(WEST_SIK_PATH),cfg,"",false,false)
	if not FileAccess.file_exists(WEST_SIK_PATH+".import") or cfg.load(WEST_SIK_PATH+".import")!=OK:return false
	return _west_plaza_sik_binding(false,"",cfg,FileAccess.get_sha256(WEST_SIK_IMPORTED),ResourceLoader.exists(WEST_SIK_PATH,"PackedScene"),FileAccess.file_exists(WEST_SIK_PATH+".remap"))

static func _west_plaza_preview_guard(rows:Array,meta:Dictionary)->bool:
	if rows.size()!=48 or meta.get("scenic_count")!=48 or meta.get("padded_roi_xz")!=[-21.875,37.375,-12.875,44.125]:return false
	var pin:Variant=meta.get("allowed_preview")
	if not pin is Dictionary or pin.get("id")!="sik" or pin.get("path")!=WEST_SIK_PATH or pin.get("sha256")!=WEST_SIK_RAW_SHA or pin.get("triangles_in_padded_roi")!=0 or pin.get("triangles")!=100296 or pin.get("source_proof_sha256")!="6be2ba80c0497989ce00f0f341115ea0cdd2a44de5d977821b5932aad0ca3455":return false
	var ids:Dictionary={};var paths:Dictionary={};var seen:=false
	var box:Array=meta.padded_roi_xz
	for r:Variant in rows:
		if not r is Dictionary or not r.get("id") is String or not r.get("path") is String or not r.get("bounds_xz") is Array or r.bounds_xz.size()!=4:return false
		if ids.has(r.id) or paths.has(r.path):return false
		ids[r.id]=true;paths[r.path]=true
		var b:Array=r.bounds_xz
		for n:Variant in b:
			if not (n is int or n is float) or not is_finite(float(n)):return false
		if b[0]>b[2] or b[1]>b[3]:return false
		var intersects:bool=b[0]<box[2] and b[2]>box[0] and b[1]<box[3] and b[3]>box[1]
		if r.id=="sik" or r.path==WEST_SIK_PATH:
			if seen or not intersects:return false
			for k:String in ["id","path","sha256","bounds_xz","status","collision","ride_admitted"]:
				if r.get(k)!=pin.get(k):return false
			seen=true
		elif intersects:return false
	return seen

static func _west_plaza_base_guard(base:PackedByteArray,raw:PackedByteArray)->bool:
	if base.size()!=961*993*4 or raw.size()!=35*26:return false
	var cells:=0
	for y:int in 26:
		for x:int in 35:
			var v:=raw[y*35+x]
			if v==0:continue
			if v!=255 or x==0 or x==34 or y==0 or y==25:return false
			cells+=1
			for dz:float in [0.,.125,.25]:
				for dx:float in [0.,.125,.25]:
					var gx:=int(floor(-21.75+x*.25+dx+400));var gz:=int(floor(37.5+y*.25+dz+392))
					for iy:int in 2:
						for ix:int in 2:
							if base[((gz+iy)*961+gx+ix)*4+2]!=0:return false
	return cells==505

static func _attach_west_plaza_exposed(out:ShaderMaterial)->void:
	if out.get_shader_parameter("p71_metropolis_hub_enabled")!=true:return
	var path:=DIR+"west_plaza_exposed_meta.json"
	if FileAccess.get_sha256(path)!=WEST_PLAZA_META_SHA:return
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not m is Dictionary or m.get("schema")!=1 or m.get("collision_changed")!=false or m.get("height_geometry_changed")!=false or m.get("physical_walk_admitted")!=false or m.get("physical_path_changed")!=false or m.get("base_mask_changed")!=false:return
	for p:String in m.pins:
		if FileAccess.get_sha256("res://"+p)!=m.pins[p]:return
	# P71 already verified exact all actual model IDs/raw when present and the parent atlas.
	# This new exception is only the uniquely pinned SIK preview, with zero source ROI triangles.
	var pm:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
	if not pm is Dictionary or not pm.get("models") is Array or not _west_plaza_preview_guard(pm.models,m) or not _west_plaza_sik_current():return
	var old:Texture2D=out.get_shader_parameter("swoosh_paving_mask")
	var ev:Texture2D=out.get_shader_parameter("evidence_mask")
	if old==null or old.get_width()!=124 or old.get_height()!=684 or ev==null or ev.get_width()!=961 or ev.get_height()!=993:return
	var raw:=FileAccess.get_file_as_bytes(DIR+"west_plaza_exposed_mask.bin")
	if not _west_plaza_base_guard(ev.get_image().get_data(),raw):return
	var atlas:=_west_plaza_atlas_candidate(old.get_image().get_data(),raw)
	if atlas.is_empty():return
	out.set_shader_parameter("swoosh_paving_mask",ImageTexture.create_from_image(Image.create_from_data(124,710,false,Image.FORMAT_R8,atlas)))
	out.set_shader_parameter("velocity_atlas_size",Vector2(124,710))
	out.set_shader_parameter("west_plaza_exposed_enabled",true)
	print("WEST_PLAZA_EXPOSED_READY 31.5625m2 approximate source-relative visual hardstanding; no walk admission")


# Source-backed SIK southwest interior gravel, exact current model/terrain scope.
# Reuses P41's existing in-memory RGBA texture; no extra texture/sampler/geometry.
const SIK_GRAVEL_META_SHA="1df9feb35e706f1e83c588f532ac0ed04de862cb6da4fbf822246e2190e4c38e"
const SIK_GRAVEL_RAW_SHA="e19a6c90e0916678c51fd02be98abb0315961ada255752503ca1bde12d5e6e84"
const SIK_GRAVEL_OLD_SHA="b0b930282d9dc8ebd6e990b20b5a76354689b6b0d58ddfe29000b33f2cef22ae"
const SIK_GRAVEL_NEW_SHA="5d5c6132d939bef056bc807b9b37bab8cccff01708a2216f888e3fb1cdc53112"

static func _sik_gravel_candidate(old:PackedByteArray,raw:PackedByteArray)->PackedByteArray:
	if old.size()!=961*993*4 or _p49_sha(old)!=SIK_GRAVEL_OLD_SHA:return PackedByteArray()
	if raw.size()!=60 or _p49_sha(raw)!=SIK_GRAVEL_RAW_SHA:return PackedByteArray()
	var derived:=old.duplicate()
	var n:=0
	for j:int in 4:
		for i:int in 15:
			var value:=int(raw[j*15+i])
			if value==0:continue
			if value!=255:return PackedByteArray()
			var x:=224+i;var z:=432+j
			for zz:int in range(z-2,z+3):
				for xx:int in range(x-2,x+3):
					var k:=(zz*961+xx)*4
					if old[k]!=0 or old[k+1]!=0 or old[k+2]!=0:return PackedByteArray()
			var k:=(z*961+x)*4
			derived[k+1]=255;derived[k+2]=255;n+=1
	if n!=46 or _p49_sha(derived)!=SIK_GRAVEL_NEW_SHA:return PackedByteArray()
	return derived

static func _sik_gravel_scene_binding(raw_exists:bool,raw_sha:String,cfg:ConfigFile,scene_sha:String,resource_exists:bool,competing_remap:bool,row:Dictionary)->bool:
	if raw_exists:return raw_sha==row.raw_sha256
	if not resource_exists or competing_remap or scene_sha!=row.imported_scene_sha256:return false
	if cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","uid","")!=row.uid or cfg.get_value("remap","path","")!=row.imported_path:return false
	for key:String in cfg.get_section_keys("remap"):
		if key.begins_with("path."):return false
	if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=row.path:return false
	if cfg.has_section_key("deps","dest_files"):
		var dest:Variant=cfg.get_value("deps","dest_files")
		if not (dest is Array or dest is PackedStringArray) or dest.size()!=1 or str(dest[0])!=row.imported_path:return false
	return true

static func _sik_gravel_current_candidate(old:PackedByteArray,base:Dictionary,terrain:Dictionary)->PackedByteArray:
	var path:=DIR+"sik_southwest_gravel_meta.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=SIK_GRAVEL_META_SHA:return PackedByteArray()
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not m is Dictionary or m.get("schema")!=1 or m.get("collision_changed")!=false or m.get("height_geometry_changed")!=false or m.get("physical_walk_admitted")!=false or m.get("base_mask_changed")!=false:return PackedByteArray()
	if m.get("base_mask_sha256")!=base.get("mask_sha256") or m.get("terrain_sha256")!=terrain.get("data_sha256") or m.get("origin_bng_odn_m")!=terrain.get("origin_bng_odn_m"):return PackedByteArray()
	var origin:Variant=m.get("origin_xz")
	if not origin is Array or origin.size()!=2:return PackedByteArray()
	for value:Variant in origin:
		if not (value is int or value is float) or not is_finite(float(value)):return PackedByteArray()
	if origin[0]!=-176 or origin[1]!=40 or m.get("width")!=15 or m.get("depth")!=4 or m.get("spacing_m")!=1 or m.get("nodes")!=46:return PackedByteArray()
	if SHADER.code.sha256_text()!=m.get("shader_code_sha256"):return PackedByteArray()
	for p:String in m.pins:
		if not FileAccess.file_exists("res://"+p) or FileAccess.get_sha256("res://"+p)!=m.pins[p]:return PackedByteArray()
	if m.intersecting_visual_roles.size()!=3:return PackedByteArray()
	for row:Dictionary in m.intersecting_visual_roles:
		var raw_path:=str(row.path);var cfg:=ConfigFile.new()
		if FileAccess.file_exists(raw_path):
			if not _sik_gravel_scene_binding(true,FileAccess.get_sha256(raw_path),cfg,"",false,false,row):return PackedByteArray()
		else:
			if not FileAccess.file_exists(raw_path+".import") or cfg.load(raw_path+".import")!=OK:return PackedByteArray()
			if not _sik_gravel_scene_binding(false,"",cfg,FileAccess.get_sha256(row.imported_path),ResourceLoader.exists(raw_path,"PackedScene"),FileAccess.file_exists(raw_path+".remap"),row):return PackedByteArray()
	var candidate:=_sik_gravel_candidate(old,FileAccess.get_file_as_bytes(DIR+"sik_southwest_gravel_mask.bin"))
	if not candidate.is_empty():print("SIK_SOUTHWEST_GRAVEL_READY 46 source-relative visual nodes; no walk admission")
	return candidate
