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
	var texture:Texture2D=mat.get_shader_parameter("zoo_rhino_grass_mask")
	assert(texture!=null)
	assert(texture.get_width()==26 and texture.get_height()==21)
	assert(mat.get_shader_parameter("zoo_rhino_grass_min")==Vector2(434,233))
	assert(mat.get_shader_parameter("zoo_rhino_grass_size")==Vector2(26,21))
	var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/zoo_rhino_grass_meta.json"))
	var original=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
	var raw=FileAccess.get_file_as_bytes("res://data/terrain_surface/zoo_rhino_grass_mask.bin")
	var count=0
	for z:int in 21:
		for x:int in 26:
			assert(raw[z*26+x] in [0,255])
			if raw[z*26+x]==0:continue
			count+=1
			for dz:int in range(-1,2):
				for dx:int in range(-1,2):
					var i=((233+z+dz+392)*961+434+x+dx+400)*4
					assert(original[i]==0 and original[i+1]==0 and original[i+2]==0 and original[i+3]==0)
	assert(count==302 and count==int(meta.get("admitted_cells")))
	assert(FileAccess.get_sha256("res://data/terrain_surface/authored_surface_mask.bin")==meta.base_mask_sha256)
	assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==meta.paving_collision_sha256)
	# Exact old masks remain enabled. Source mismatch leaves this optional layer disabled.
	var out=ShaderMaterial.new();out.shader=Ground.SHADER
	Ground._attach_zoo_rhino_grass(out,{"mask_sha256":"wrong-source"},JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_meta.json")))
	assert(not out.get_shader_parameter("zoo_rhino_grass_enabled"))
	print("P32_ZOO_RHINO_GRASS_PASS 302 aerial corroborated mapped cells; all 3x3 base neighbors clear; four old masks retained; bad-source rejected")
	quit()
