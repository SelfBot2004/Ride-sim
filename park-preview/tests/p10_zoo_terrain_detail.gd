extends SceneTree
var passed:int=0
var failed:int=0
func check(v:bool,msg:String)->void:
	if not v:failed+=1;push_error(msg)
	else:passed+=1
func _initialize()->void:
	call_deferred("_run")

func _run()->void:
	var t:=Node3D.new()
	t.set_script(load("res://scripts/terrain.gd"))
	get_root().add_child(t)
	await physics_frame
	await physics_frame
	check(t.get("terrain_ready") and t.get("chunk_count")==240,"P09 terrain chunk count preserved")
	var d:RefCounted=t.get("_zoo_detail")
	if d==null:
		check(false,"Pinned detail failed closed unexpectedly")
		quit(1);return
	check(d.get("chunk_count")==6,"exact six replacement chunks")
	check(t.get("near_triangles")==513024+(316 if t.get("_velocity_underpass")!=null else 0),"near triangles exact")
	check(d.get("near_triangles")==49152,"detail near triangle count")
	check(t.get("_north_extension").get("chunk_count")==6,"north extension retained")
	check(t.get("_context_extensions").size()==3,"context strips retained")
	var hs:PackedFloat32Array=t.get("heights")
	var fine:PackedFloat32Array=d.get("heights")
	var max_seam:float=0.0;var max_coarse:float=0.0
	# Prove original grid vertices across the actual replacement rectangle.
	for j:int in range(0,129,2):
		for i:int in range(0,193,2):
			var h1:float=float(t.call("height_at",112.0+i,120.0+j))
			var h0:float=hs[(256+j/2)*481+256+i/2]
			max_coarse=maxf(max_coarse,absf(h1-h0))
	check(max_coarse==0,"All 6305 original coarse vertices exact")
	for edge:int in 4:
		var span:int=192 if edge<2 else 128
		for i:int in range(span*4+1):
			var p:=Vector2(112.0+i*0.25,120.0 if edge==0 else 248.0) if edge<2 else Vector2(112.0 if edge==2 else 304.0,120.0+i*0.25)
			max_seam=maxf(max_seam,absf(float(t.call("height_at",p.x,p.y))-float(t.call("_base_height_at",p.x,p.y))))
	check(max_seam<0.000002,"Exterior seams at quarter-metre samples")
	check(is_equal_approx(float(t.call("height_at",243.0,177.0)),2.471576690673828),"largest admitted native correction")
	check(absf(float(t.call("height_at",243.0,177.0))-float(t.call("_base_height_at",243.0,177.0)))>0.24,"native ground detail not ignored")
	for p:Vector2 in [Vector2(243,298),Vector2(-40,-35),Vector2(0,0),Vector2(111.8,176),Vector2(304.2,176),Vector2(243,119.8),Vector2(243,248.2)]:
		check(float(t.call("height_at",p.x,p.y))==float(t.call("_base_height_at",p.x,p.y)),"out-of-detail P09 point changed")
	# Each chunk has actual 65x65 mesh and collider, same coordinate system.
	for iz:int in [256,288]:
		for ix:int in [256,288,320]:
			var chunk:Node3D=t.get_node("Ground_%d_%d"%[ix,iz])
			var mi:MeshInstance3D=chunk.get_node("TerrainVisual")
			var cs:CollisionShape3D=chunk.get_node("TerrainCollision")
			check(mi.mesh.surface_get_array_len(0)==4225,"detailed visual mesh vertex count")
			check(cs.shape is HeightMapShape3D and cs.shape.map_width==65 and cs.shape.map_depth==65 and cs.scale==Vector3.ONE,"heightfield collision geometry")
			check(mi.mesh.surface_get_array_index_len(0)==24576,"detailed visual mesh index count")
			var map_data:PackedFloat32Array=cs.shape.map_data
			var verts:PackedVector3Array=mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			var maxerr:float=0.0
			for k:int in verts.size():maxerr=maxf(maxerr,absf(verts[k].y-map_data[k]))
			check(maxerr==0,"visual and collision sample parity")
	# Godot physics rays at off-grid samples and both sides of internal and external seams.
	var rng:=RandomNumberGenerator.new();rng.seed=1772091
	var pts:Array[Vector2]=[]
	for i:int in 256:pts.append(Vector2(rng.randf_range(111.75,304.25),rng.randf_range(119.75,248.25)))
	for xx:float in [112.0,176.0,240.0,304.0]:
		for j:int in range(0,129,4):
			for delta:float in [-0.01,0.0,0.01]:pts.append(Vector2(xx+delta,120+j+0.17))
	for zz:float in [120.0,184.0,248.0]:
		for i:int in range(0,193,4):
			for delta:float in [-0.01,0.0,0.01]:pts.append(Vector2(112+i+0.23,zz+delta))
	var max_ray:float=0;var missing:int=0
	var state:PhysicsDirectSpaceState3D=t.get_world_3d().direct_space_state
	for p:Vector2 in pts:
		var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,50,p.y),Vector3(p.x,-20,p.y),1)
		var hit:Dictionary=state.intersect_ray(q)
		if hit.is_empty():missing+=1;continue
		var h:float=float(t.call("height_at",p.x,p.y))
		max_ray=maxf(max_ray,absf(h-hit.position.y))
	check(missing==0,"no physical terrain ray gaps")
	check(max_ray<0.002,"height_at and actual physics ray parity")
	print("P10_ZOO_TERRAIN ",JSON.stringify({"passed":passed,"failed":failed,"rays":pts.size(),"ray_missing":missing,"ray_max_error_m":max_ray,"seam_max_error_m":max_seam,"coarse_max_error_m":max_coarse,"near_triangles":t.get("near_triangles"),"mid_triangles":t.get("mid_triangles"),"far_triangles":t.get("far_triangles")}))
	quit(1 if failed else 0)
