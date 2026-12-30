extends SceneTree
func _initialize()->void:
	call_deferred("run")
func run()->void:
	var packed:PackedScene=load("res://actual_assets/hub_f1.glb")
	assert(packed!=null)
	var n:=packed.instantiate()
	assert(n!=null)
	root.add_child(n)
	await process_frame
	var nodes:Array[Node]=[n]
	var count:=0
	var tris:=0
	var target_count:=0
	var target_tris:=0
	var target_names:=["Off-white ribbed wall","Off-white ribbed wall.001","R14 pale ribbed powdercoat"]
	var mural_count:=0
	var bounds:=AABB()
	while not nodes.is_empty():
		var p:Node=nodes.pop_back()
		for child in p.get_children():
			nodes.append(child)
		if p is MeshInstance3D or p is ImporterMeshInstance3D:
			var mesh:Mesh
			if p is ImporterMeshInstance3D:
				mesh=(p as ImporterMeshInstance3D).mesh.get_mesh()
			else:
				mesh=(p as MeshInstance3D).mesh
			if mesh==null:continue
			var mi:=p as MeshInstance3D
			var box:=mi.global_transform*mi.get_aabb()
			bounds=box if count==0 else bounds.merge(box)
			count+=1
			for s in range(mesh.get_surface_count()):
				var arr:=mesh.surface_get_arrays(s)
				var idx:PackedInt32Array=arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX]!=null else PackedInt32Array()
				var t:int=(idx.size() if not idx.is_empty() else arr[Mesh.ARRAY_VERTEX].size())/3
				tris+=t
				var m:=mesh.surface_get_material(s)
				if m==null:continue
				var name:=m.resource_name
				if "ribbed" in name:print("RIB_NAME ",name)
				if name=="R14 original waving checker mural":
					var sm:=m as StandardMaterial3D
					assert(sm.albedo_texture!=null and sm.albedo_texture.get_width()==2048)
					mural_count+=1
					print("P06_MURAL_2K_PASS ",name)
				if name not in target_names:continue
				var sm:=m as StandardMaterial3D
				assert(sm!=null and sm.normal_enabled and sm.normal_texture!=null)
				assert(sm.normal_texture.get_width()==1024 and sm.roughness_texture!=null and sm.roughness_texture.get_width()==1024)
				assert(absf(sm.normal_scale-.15)<.00001)
				var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
				var ta:PackedFloat32Array=arr[Mesh.ARRAY_TANGENT]
				assert(uv.size()==arr[Mesh.ARRAY_VERTEX].size() and ta.size()==uv.size()*4)
				var uvdeg:=0
				for k in range(0,idx.size(),3):
					var u0:=uv[idx[k]]
					var u1:=uv[idx[k+1]]
					var u2:=uv[idx[k+2]]
					if absf((u1-u0).cross(u2-u0))<.00000001:uvdeg+=1
				print("UV_DEG ",uvdeg," / ",t)
				assert(uvdeg==0)
				target_count+=1
				target_tris+=t
				print("P06_PBR_SURFACE_PASS ",name," triangles=",t," tangents=",ta.size()/4)
	print("DEBUG_COUNTS ",count," ",tris," ",target_count," ",target_tris," ",mural_count)
	assert(count==12 and tris==284084 and target_count==3 and target_tris==13236 and mural_count==1)
	assert((bounds.position-Vector3(-71.04936,-0.365,-167.696)).length()<.03)
	assert((bounds.end-Vector3(46.28856,9.921,-23.7509)).length()<.03)
	print("P06_GODOT_IMPORT_PASS meshes=",count," triangles=",tris," target_tris=",target_tris," mural=",mural_count," bounds=",bounds)
	quit()
