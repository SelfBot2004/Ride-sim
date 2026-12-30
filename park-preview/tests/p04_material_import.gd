extends SceneTree
func _initialize()->void:call_deferred("run")
func walk(n:Node,result:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		result.meshes+=1
		for i in n.mesh.get_surface_count():
			var arrays:Array=n.mesh.surface_get_arrays(i)
			result.tris+=arrays[Mesh.ARRAY_INDEX].size()/3
			var mat:Material=n.mesh.surface_get_material(i)
			if mat is StandardMaterial3D:
				result.normal+=int(mat.normal_enabled and mat.normal_texture!=null)
				result.albedo+=int(mat.albedo_texture!=null)
				result.roughness+=int(mat.roughness_texture!=null)
		if str(n.name).to_lower().contains("connector") or str(n.name).to_lower().contains("coupler"):
			result.connector_names.append(str(n.name))
	for c in n.get_children():walk(c,result)
func run()->void:
	var specs:Dictionary={"cliff":[1,232348],"hub_f1":[12,283520],"velocity_train":[15,611420]}
	for id in specs:
		var s:PackedScene=load("res://actual_assets/"+id+".glb")
		assert(s!=null)
		var node:Node=s.instantiate()
		root.add_child(node)
		var result:Dictionary={"meshes":0,"tris":0,"normal":0,"albedo":0,"roughness":0,"connector_names":[]}
		walk(node,result)
		assert(result.meshes==specs[id][0] and result.tris==specs[id][1],str(result))
		if id=="cliff":assert(result.normal>=6 and result.albedo>=5)
		if id=="hub_f1":assert(result.normal>0 and result.roughness>0)
		print("P04_MATERIAL_IMPORT ",id," ",JSON.stringify(result))
		node.queue_free();await process_frame
	print("P04_ACTUAL_MATERIALS_PASS")
	quit()
