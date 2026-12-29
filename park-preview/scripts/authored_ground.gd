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
	print("AUTHORED_GROUND_READY coverage=",m.get("covered_samples")," held=",m.get("unknown_samples"))
	return out
