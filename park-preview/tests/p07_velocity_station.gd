extends SceneTree
func _initialize()->void:call_deferred("_run")
func load_glb(path:String)->Node3D:
	var packed:PackedScene=load(path);assert(packed!=null)
	var n:Node3D=packed.instantiate();root.add_child(n);return n
func walk(n:Node,out:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		out["meshes"]+=1
		for i:int in n.mesh.get_surface_count():
			var ar:Array=n.mesh.surface_get_arrays(i)
			out["triangles"]+=ar[Mesh.ARRAY_INDEX].size()/3;out["surfaces"]+=1
			var mat:Material=n.mesh.surface_get_material(i)
			if mat!=null and "P07 source-baked top" in mat.resource_name:
				assert(mat is StandardMaterial3D and mat.albedo_texture!=null and mat.normal_texture!=null and mat.normal_enabled)
				assert(mat.albedo_texture.get_width()==4096 and mat.normal_texture.get_width()==4096)
				assert(ar[Mesh.ARRAY_TEX_UV].size()==ar[Mesh.ARRAY_VERTEX].size())
				var tex:Image=mat.albedo_texture.get_image();var nor:Image=mat.normal_texture.get_image()
				if tex.is_compressed():assert(tex.decompress()==OK)
				if nor.is_compressed():assert(nor.decompress()==OK)
				var uv:PackedVector2Array=ar[Mesh.ARRAY_TEX_UV]
				var ids:PackedInt32Array=ar[Mesh.ARRAY_INDEX]
				var rough:Image=null
				if "station deck" in mat.resource_name:
					assert(mat.roughness_texture!=null and mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
					rough=mat.roughness_texture.get_image()
					if rough.is_compressed():assert(rough.decompress()==OK)
				var minbase:=1.;var maxbase:=0.
				for k:int in range(0,ids.size(),3):
					var q:Vector2=(uv[ids[k]]+uv[ids[k+1]]+uv[ids[k+2]])/3.0
					var x:int=clampi(int(q.x*(tex.get_width()-1)),0,tex.get_width()-1)
					var y:int=clampi(int(q.y*(tex.get_height()-1)),0,tex.get_height()-1)
					var c:Color=tex.get_pixel(x,y);var nn:Color=nor.get_pixel(x,y)
					var xy:=Vector2(nn.r*2.0-1.0,nn.g*2.0-1.0)
					assert(maxf(c.r,maxf(c.g,c.b))>.015 and xy.length_squared()<.88)  # GPU two-channel normal reconstructs positive Z
					minbase=minf(minbase,c.r);maxbase=maxf(maxbase,c.r)
					if rough!=null:
						var rr:float=rough.get_pixel(x,y).g
						assert(rr>.60 and rr<.88)
				assert(maxbase-minbase>.05)
				out["textured_surfaces"]+=1;out["top_triangles"]+=ids.size()/3
				print(mat.resource_name," base range ",minbase,"..",maxbase," tris=",ids.size()/3)
			if mat!=null and "R10 smoked transparent booth pane" in mat.resource_name:
				if "P07 Compatibility alpha" in mat.resource_name:
					assert(mat.transparency!=0 and absf(mat.albedo_color.a-.35)<.001);out["glass"]+=1
				else:
					assert(mat.transparency==0);out["opaque_original"]+=1
			for v:Vector3 in ar[Mesh.ARRAY_VERTEX]:
				var p:Vector3=n.global_transform*v
				if not out["bounds_valid"]:
					out["bounds"]=AABB(p,Vector3.ZERO);out["bounds_valid"]=true
				else:out["bounds"]=out["bounds"].expand(p)
	for c:Node in n.get_children():walk(c,out)
func _run()->void:
	var new:=load_glb("res://actual_assets/velocity_station.glb")
	var a={"meshes":0,"triangles":0,"surfaces":0,"textured_surfaces":0,"top_triangles":0,"glass":0,"opaque_original":0,"bounds_valid":false}
	var b:=a.duplicate()
	walk(new,b)
	assert(b.meshes==21 and b.triangles==497745 and b.surfaces==87)
	assert(b.textured_surfaces==4 and b.top_triangles==500 and b.glass==4)
	print("P07 PASS ",a," => ",b)
	quit()
