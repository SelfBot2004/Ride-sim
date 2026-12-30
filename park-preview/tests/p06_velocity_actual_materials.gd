extends SceneTree
func _initialize()->void:call_deferred("_run")
func load_glb(path:String)->Node3D:
	var packed:PackedScene=load(path);assert(packed!=null)
	var n:Node3D=packed.instantiate();root.add_child(n);return n
func walk(n:Node,out:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		out["meshes"]+=1
		for i:int in n.mesh.get_surface_count():
			var arr:Array=n.mesh.surface_get_arrays(i)
			out["triangles"]+=arr[Mesh.ARRAY_INDEX].size()/3
			out["surfaces"]+=1
			var mat:Material=n.mesh.surface_get_material(i)
			if mat!=null and ("P06 source baked roughness" in mat.resource_name or mat.resource_name.begins_with("P35 Velocity yellow fairing visual fastener details")):
				assert(mat is StandardMaterial3D and mat.roughness_texture!=null)
				assert(mat.roughness_texture.get_width()==2048 and arr[Mesh.ARRAY_TEX_UV2].size()==arr[Mesh.ARRAY_VERTEX].size())
				assert(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
				var image:Image=mat.roughness_texture.get_image()
				assert(image!=null and image.get_width()==2048)
				if image.is_compressed():assert(image.decompress()==OK)
				var uv:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
				var ids:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
				var limits:=Vector2(.20,.31)
				if "upholstery" in mat.resource_name:limits=Vector2(.37,.63)
				if "brushed alloy" in mat.resource_name:limits=Vector2(.27,.45)
				var minv:=1.0
				var maxv:=0.0
				for l:int in range(0,ids.size(),3):
					var c:Vector2=(uv[ids[l]]+uv[ids[l+1]]+uv[ids[l+2]])/3.0
					var col:Color=image.get_pixel(clampi(int(c.x*2047),0,2047),clampi(int(c.y*2047),0,2047))
					assert(col.g>=limits.x and col.g<=limits.y)
					minv=minf(minv,col.g);maxv=maxf(maxv,col.g)
				assert(maxv-minv>.015)
				print("UV0 source roughness samples ",minv,"..",maxv)
				# Godot has one UV2 selection per texture slot via texture flags; inspect actual roughness UV mapping.
				print("ROUGH ",mat.resource_name," ",mat.roughness_texture_channel," UV2 len=",arr[Mesh.ARRAY_TEX_UV2].size()," roughness=",mat.roughness)
				out["rough_surfaces"]+=1
				if mat.resource_name.begins_with("P35 Velocity yellow fairing visual fastener details"):out["p35_rough_surfaces"]+=1
				else:out["p06_named_rough_surfaces"]+=1
			if mat!=null and "P06 Compatibility alpha" in mat.resource_name:
				assert(mat is StandardMaterial3D and mat.transparency!=0 and absf(mat.albedo_color.a-.24)<.001 and absf(mat.roughness-.13)<.001)
				out["glass_surfaces"]+=1
			for v:Vector3 in arr[Mesh.ARRAY_VERTEX]:
				var p:Vector3=n.global_transform*v
				if not out["bounds_valid"]:
					out["bounds"]=AABB(p,Vector3.ZERO);out["bounds_valid"]=true
				else:out["bounds"]=out["bounds"].expand(p)
	for c:Node in n.get_children():walk(c,out)
func _run()->void:
	var new:=load_glb("res://actual_assets/velocity_train.glb")
	var a:Dictionary={"meshes":0,"triangles":0,"surfaces":0,"rough_surfaces":0,"p35_rough_surfaces":0,"p06_named_rough_surfaces":0,"glass_surfaces":0,"bounds_valid":false}
	var b:=a.duplicate()
	walk(new,b)
	assert(b.triangles==611420 and b.meshes==15 and b.surfaces==254)
	assert(b.rough_surfaces==32 and b.p06_named_rough_surfaces==24 and b.p35_rough_surfaces==8 and b.glass_surfaces==8)
	assert(b.bounds.position.distance_to(Vector3(-13.525160,2.536478,-2.180139))<.001 and b.bounds.end.distance_to(Vector3(3.422050,4.178655,1.431975))<.001)
	print("P06 PASS ",b)
	quit()
