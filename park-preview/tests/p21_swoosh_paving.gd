extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var t:Node3D=load("res://scripts/terrain.gd").new();root.add_child(t)
	assert(t.terrain_ready)
	var mat:ShaderMaterial=t.get("_material") as ShaderMaterial
	assert(mat!=null)
	for name:String in ["arrival_asphalt_enabled","mapped_grass_enabled","pterodactyl_paving_enabled","swoosh_paving_enabled"]:
		assert(mat.get_shader_parameter(name)==true)
	var tex:Texture2D=mat.get_shader_parameter("swoosh_paving_mask")
	assert(tex.get_width()==56 and tex.get_height()==56)
	var b:=FileAccess.get_file_as_bytes("res://data/terrain_surface/swoosh_paving_mask.bin")
	assert(b.size()==3136)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	assert(sha.finish().hex_encode()=="5466c6657e1f2ef8d089a13aceedf88af961c218728d98cd2319a8125b03094a")
	var rejected:=ShaderMaterial.new();rejected.shader=mat.shader
	preload("res://scripts/authored_ground.gd")._attach_swoosh_paving(rejected,{}, {})
	assert(rejected.get_shader_parameter("swoosh_paving_enabled")!=true)
	await physics_frame;await physics_frame
	var total:=0;var rays:=0;var max_error:=0.0
	for iz:int in range(56):
		for ix:int in range(56):
			var n:int=b[iz*56+ix];total+=n
			if ix==0 or ix==55 or iz==0 or iz==55:assert(n==0)
			if n!=255 or (iz*56+ix)%13!=0:continue
			var x:float=91.0+(ix+.5)*.25
			var z:float=6.0+(iz+.5)*.25
			var y:float=t.height_at(x,z)
			var q:=PhysicsRayQueryParameters3D.create(Vector3(x,y+4,z),Vector3(x,y-4,z),1)
			var hit:=root.world_3d.direct_space_state.intersect_ray(q)
			assert(not hit.is_empty())
			max_error=maxf(max_error,absf(hit.position.y-y))
			rays+=1
	assert(absf(total/255.0*.0625-92.60882352941177)<0.0001)
	assert(rays>90 and max_error<.025)
	print("P21_SWOOSH_PAVING_PASS area=",total/255.0*.0625," rays=",rays," maxerr=",max_error,"; prior layers retained")
	quit()
