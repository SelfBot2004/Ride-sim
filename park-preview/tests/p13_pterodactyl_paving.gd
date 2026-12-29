extends SceneTree
func _initialize()->void:call_deferred("_run")
func fail(s:String)->void:push_error(s);quit(1)
func _run()->void:
	var t:=Node3D.new();t.set_script(load("res://scripts/terrain.gd"));root.add_child(t)
	if not t.get("terrain_ready"):fail("Terrain failed");return
	var m:=t.get("_material") as ShaderMaterial
	if m==null or not bool(m.get_shader_parameter("pterodactyl_paving_enabled")):fail("Ptero material failed");return
	if not bool(m.get_shader_parameter("mapped_grass_enabled")) or not bool(m.get_shader_parameter("arrival_asphalt_enabled")):fail("Old masks lost");return
	var tex:=m.get_shader_parameter("pterodactyl_paving_mask") as Texture2D
	if tex==null or tex.get_width()!=64 or tex.get_height()!=64:fail("Ptero mask size");return
	var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/pterodactyl_paving_mask.bin")
	var base:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/authored_surface_meta.json"))
	var ground:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_meta.json"))
	var other:=ShaderMaterial.new();other.shader=m.shader
	preload("res://scripts/authored_ground.gd")._attach_pterodactyl_paving(other,{},ground)
	if other.get_shader_parameter("pterodactyl_paving_enabled")==true:fail("Bad base pin accepted");return
	await physics_frame;await physics_frame
	var ray_count:=0;var cell_sum:=0;var max_err:=0.0
	for iz:int in 64:
		for ix:int in 64:
			var sample:int=raw[iz*64+ix]
			cell_sum+=sample
			if (ix==0 or ix==63 or iz==0 or iz==63) and sample!=0:fail("Mask border leaks");return
			if sample<255 or (ix+iz*64)%13!=0:continue
			var x:float=80.0+(ix+0.5)*0.5;var z:float=78.0+(iz+0.5)*0.5
			var h:float=t.call("height_at",x,z)
			var q:=PhysicsRayQueryParameters3D.create(Vector3(x,h+4,z),Vector3(x,h-4,z),1)
			var hit:Dictionary=root.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():fail("Ground absent");return
			max_err=maxf(max_err,absf(hit.position.y-h));ray_count+=1
	if absf(cell_sum/255.0*0.25-677.7627)>.001 or ray_count<190 or max_err>.025:fail("Mask or physics mismatch "+str(ray_count)+" "+str(max_err));return
	print("P13_PTERODACTYL_PAVING_PASS cells=",cell_sum/255.0," area_m2=",cell_sum/255.0*0.25," rays=",ray_count," max_error=",max_err,"; existing P05/P06 masks active")
	quit(0)
