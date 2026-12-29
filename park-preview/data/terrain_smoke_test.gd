extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var terrain:=Node3D.new()
	terrain.set_script(load("res://scripts/terrain.gd"))
	root.add_child(terrain)
	if not terrain.get("terrain_ready"):
		push_error("FAIL terrain not ready")
		quit(1)
		return
	print("Terrain chunks:",terrain.get("chunk_count")," triangles near/mid/far:",terrain.get("near_triangles"),"/",terrain.get("mid_triangles"),"/",terrain.get("far_triangles"))
	if int(terrain.get("chunk_count"))!=240 or int(terrain.get("near_triangles"))!=476160 or not is_nan(float(terrain.call("height_at",-401.0,0.0))):
		push_error("FAIL coverage or bounds")
		quit(2)
		return
	# Validate each LOD geometry tile area, winding, triangle degeneracy and boundary edges.
	for dims: Vector2i in [Vector2i(32,32),Vector2i(32,16),Vector2i(13,7),Vector2i(1,3),Vector2i(33,31)]:
		for st: int in [2,4]:
			var w:int=dims.x;var d:int=dims.y;var stride:int=w+1
			var ids: PackedInt32Array=terrain.call("_lod_indices",w,d,st)
			var edge_counts:Dictionary={}
			var area2:int=0
			for i:int in range(0,ids.size(),3):
				var tri:PackedInt32Array=PackedInt32Array([ids[i],ids[i+1],ids[i+2]])
				var a:=Vector2i(tri[0]%stride,tri[0]/stride)
				var b:=Vector2i(tri[1]%stride,tri[1]/stride)
				var c:=Vector2i(tri[2]%stride,tri[2]/stride)
				var cross:int=(b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)
				if cross<=0:
					push_error("Degenerate/reversed LOD triangle")
					quit(3);return
				area2+=cross
				for j:int in 3:
					var p:int=tri[j];var q:int=tri[(j+1)%3];var key:=Vector2i(mini(p,q),maxi(p,q))
					edge_counts[key]=edge_counts.get(key,0)+1
			if area2!=w*d*2:
				push_error("LOD area missing or overlap")
				quit(4);return
			var border:int=0
			for e:Vector2i in edge_counts:
				if edge_counts[e]==1:
					border+=1
					var p:=Vector2i(e.x%stride,e.x/stride);var q:=Vector2i(e.y%stride,e.y/stride)
					if p.distance_to(q)!=1.0 or not ((p.x==q.x and (p.x==0 or p.x==w)) or (p.y==q.y and (p.y==0 or p.y==d))):
						push_error("Unmatched internal or coarse boundary edge")
						quit(5);return
				elif edge_counts[e]!=2:
					push_error("Nonmanifold LOD edge")
					quit(6);return
			if border!=2*(w+d):
				push_error("LOD omitted boundary edges")
				quit(7);return
	await physics_frame
	await physics_frame
	var maxerr:float=0.0
	var missed:int=0
	var ray_count:int=0
	for iz:int in range(17):
		for ix:int in range(17):
			var x:float=-399.89+float(ix)*59.98
			var z:float=-391.83+float(iz)*61.98
			var query:=PhysicsRayQueryParameters3D.create(Vector3(x,100,z),Vector3(x,-100,z),1)
			var hit:Dictionary=terrain.get_world_3d().direct_space_state.intersect_ray(query)
			if hit.is_empty():
				missed+=1
				continue
			var expected:float=terrain.call("height_at",x,z)
			var got:float=hit.position.y
			maxerr=maxf(maxerr,absf(got-expected))
			ray_count+=1
	print("Terrain rays=",ray_count," misses=",missed," max_error=",maxerr)
	if missed>0 or maxerr>0.025:
		push_error("FAIL physics vs height_at")
		quit(8);return
	print("TERRAIN_SMOKE_PASS")
	quit(0)
