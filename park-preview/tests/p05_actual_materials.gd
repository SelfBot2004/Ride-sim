extends SceneTree
func _initialize()->void:call_deferred("run")
func gather(n:Node,out:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		out.meshes+=1
		for i in n.mesh.get_surface_count():
			var a:Array=n.mesh.surface_get_arrays(i)
			out.tris+=a[Mesh.ARRAY_INDEX].size()/3
			var mat:Material=n.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				out.materials[mat.resource_name]=mat
				if mat.vertex_color_use_as_albedo:out.vertex_colored+=1
	if n is AnimationPlayer:out.anims+=n.get_animation_list().size()
	for c in n.get_children():gather(c,out)
func run()->void:
	for id in ["navigator","velocity_station","cliff"]:
		var packed:PackedScene=load("res://actual_assets/"+id+".glb")
		assert(packed!=null)
		var n:=packed.instantiate();root.add_child(n)
		var out:Dictionary={"meshes":0,"tris":0,"anims":0,"materials":{},"vertex_colored":0}
		gather(n,out)
		if id=="navigator":
			assert(out.meshes==3 and out.tris==850963)
			var teal:StandardMaterial3D=out.materials.get("Painted teal steel / satin enamel")
			assert(teal!=null and teal.albedo_color.g>teal.albedo_color.r*1.8 and teal.albedo_color.b>teal.albedo_color.r*1.8)
			var glass:StandardMaterial3D=out.materials.get("Booth blue tinted transparent glazing")
			assert(glass!=null and glass.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED and absf(glass.albedo_color.a-0.22)<0.02)
		elif id=="velocity_station":
			assert(out.meshes==628 and out.tris==483325 and out.vertex_colored>=6)
		else:
			assert(out.meshes==1 and out.tris==227132)
		print("P05_ACTUAL_ART_PASS ",id," tris=",out.tris," vertex color uses=",out.vertex_colored," animations=",out.anims)
		n.queue_free();await process_frame
	quit()
