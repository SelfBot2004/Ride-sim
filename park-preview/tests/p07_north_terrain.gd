extends SceneTree
func _initialize()->void:call_deferred("_run")
func fail(s:String)->void:push_error(s);quit(1)
func _run()->void:
	var t:=Node3D.new();t.set_script(load("res://scripts/terrain.gd"));root.add_child(t)
	if not t.get("terrain_ready"):fail("Base terrain failed");return
	var n:Node3D=t.get("_north_extension")
	if not is_instance_valid(n) or not n.get("terrain_ready"):fail("North terrain failed");return
	if t.get("chunk_count")!=240 or n.get("chunk_count")!=6 or n.get("near_triangles")!=8580:fail("Primary/extension mesh counts unexpected");return
	# All exact shared seam vertices agree; both heights and collision are preserved.
	for i:int in 79:
		var x:float=-70.0+i*2.0
		var a:float=t.call("height_at",x,-392.0)
		var b:float=n.call("height_at",x,-392.0)
		if a!=b:fail("Seam discrepancy");return
	var z_out:float=-962.0 if t.get("_holiday_extensions").size()==3 else -503.0
	if is_finite(float(t.call("height_at",88.0,-450.0))) or is_finite(float(t.call("height_at",0.0,z_out))):fail("Outside measured region accepted");return
	var m:Material=t.get("_material")
	if not m is ShaderMaterial or not bool(m.get_shader_parameter("arrival_asphalt_enabled")) or not bool(m.get_shader_parameter("mapped_grass_enabled")):fail("P05/P06 surface regression");return
	await physics_frame;await physics_frame
	var err:float=0.0;var rays:int=0
	for z:float in range(-501,-391,5):
		for x:float in range(-69,86,7):
			var h:float=t.call("height_at",x,z)
			var q:=PhysicsRayQueryParameters3D.create(Vector3(x,h+4,z),Vector3(x,h-4,z),1)
			var hit:Dictionary=root.get_world_3d().direct_space_state.intersect_ray(q)
			if hit.is_empty():fail("Missing physical north ground");return
			err=maxf(err,absf(hit.position.y-h));rays+=1
	if rays<500 or err>.025:fail("Physical north grid discrepancy");return
	# Cross original north boundary on the continuous measured sample seam.
	var start:=Vector3(0.0,float(t.call("height_at",0.,-389.)), -389.)
	var player:=CharacterBody3D.new();player.floor_snap_length=.30;player.floor_max_angle=deg_to_rad(48.0)
	var cap:=CapsuleShape3D.new();cap.radius=.32;cap.height=1.72
	var cs:=CollisionShape3D.new();cs.shape=cap;cs.position.y=.875;player.add_child(cs);root.add_child(player)
	player.position=start+Vector3.UP*.3
	for i:int in 60:
		await physics_frame
		player.velocity.y-=9.8/60;player.move_and_slide()
	if not player.is_on_floor():fail("Stand failed");return
	var grounded:int=0
	for i:int in 240:
		await physics_frame
		player.velocity.z=-2;player.velocity.y-=9.8/60;player.move_and_slide()
		if player.is_on_floor():grounded+=1
	if player.position.z>=-395.0 or grounded<230:fail("Seam walk failed");return
	print("NORTH_TERRAIN_SMOKE_PASS ", rays, " rays max error=",err,"; seam 79/79 exact; traversal ",start.z-player.position.z,"m grounded=",grounded,"/240; extents fail closed; P05/P06 preserved")
	quit(0)
