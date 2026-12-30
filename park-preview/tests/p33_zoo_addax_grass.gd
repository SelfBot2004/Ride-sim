extends SceneTree
const Ground=preload("res://scripts/authored_ground.gd")
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var mat=Ground.create_material()
	assert(mat is ShaderMaterial)
	assert(mat.get_shader_parameter("mapped_grass_enabled"))
	assert(mat.get_shader_parameter("arrival_asphalt_enabled"))
	assert(mat.get_shader_parameter("pterodactyl_paving_enabled"))
	assert(mat.get_shader_parameter("swoosh_paving_enabled"))
	assert(mat.get_shader_parameter("zoo_rhino_grass_enabled"))
	assert(mat.get_shader_parameter("zoo_addax_grass_enabled"))
	var texture:Texture2D=mat.get_shader_parameter("zoo_addax_grass_mask")
	assert(texture!=null)
	assert(texture.get_width()==20 and texture.get_height()==33)
	assert(mat.get_shader_parameter("zoo_addax_grass_min")==Vector2(429,375))
	assert(mat.get_shader_parameter("zoo_addax_grass_size")==Vector2(20,33))
	var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/zoo_addax_grass_meta.json"))
	assert(FileAccess.get_sha256("res://data/terrain_surface/zoo_rhino_grass_mask.bin")==meta.prior_rhino_mask_sha256)
	assert(FileAccess.get_sha256("res://data/terrain_surface/zoo_rhino_grass_meta.json")==meta.prior_rhino_meta_sha256)
	var original=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
	var raw=FileAccess.get_file_as_bytes("res://data/terrain_surface/zoo_addax_grass_mask.bin")
	var count=0
	for z:int in 33:
		for x:int in 20:
			assert(raw[z*20+x] in [0,255])
			if raw[z*20+x]==0:continue
			count+=1
			for dz:int in range(-1,2):
				for dx:int in range(-1,2):
					var i=((375+z+dz+392)*961+429+x+dx+400)*4
					assert(original[i]==0 and original[i+1]==0 and original[i+2]==0 and original[i+3]==0)
	assert(count==232 and count==int(meta.get("admitted_cells")))
	assert(FileAccess.get_sha256("res://data/terrain_surface/authored_surface_mask.bin")==meta.base_mask_sha256)
	assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==meta.paving_collision_sha256)
	# Exact old masks remain enabled. Source mismatch leaves this optional layer disabled.
	var out=ShaderMaterial.new();out.shader=Ground.SHADER
	Ground._attach_zoo_addax_grass(out,{"mask_sha256":"wrong-source"},JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_meta.json")))
	assert(not out.get_shader_parameter("zoo_addax_grass_enabled"))
	print("P33_ZOO_ADDAX_GRASS_PASS 232 aerial corroborated mapped cells; all 3x3 base neighbors clear; five old masks retained; bad-source rejected")
	quit()
