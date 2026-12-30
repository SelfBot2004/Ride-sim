extends SceneTree
## Check private authored visual and existing collision only; this is not a real ride certification.
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	assert(w.boot_complete)
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	for row:Dictionary in loader.records:
		if row.id=="cliff":loader._instantiate(row,load(row.path))
	assert(loader.model_nodes.has("cliff"))
	var model:Node3D=loader.model_nodes["cliff"]
	var meshes:Array[Node]=model.find_children("*","MeshInstance3D",true,false)
	assert(meshes.size()==1)
	var mesh:ArrayMesh=(meshes[0] as MeshInstance3D).mesh
	var total:=0;var target_counts:Dictionary={}
	for i in range(mesh.get_surface_count()):
		var arrays:Array=mesh.surface_get_arrays(i)
		var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX];var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
		total+=ids.size()/3
		var m:Material=mesh.surface_get_material(i)
		if m.resource_name not in ["K28 Cliff red","K28 Cliff white"]:continue
		var low:float=8.01 if m.resource_name=="K28 Cliff red" else 12.26
		var high:float=12.24 if m.resource_name=="K28 Cliff red" else 16.14
		var hit:=0
		for k in range(0,ids.size(),3):
			var in_band:=true
			for q in range(k,k+3):
				var v:=verts[ids[q]]
				in_band=in_band and v.y>=low-.001 and v.y<=high+.001 and v.x>=-26.253 and v.x<=-23.647 and v.z>=-184.553 and v.z<=-181.947
			if in_band:hit+=1
		target_counts[m.resource_name]=hit
	assert(total==232348 and mesh.get_surface_count()==35)
	assert(target_counts["K28 Cliff red"]==384 and target_counts["K28 Cliff white"]==384)
	var c:=model.get_node_or_null("CliffAuthoredStaticCollision") as StaticBody3D
	assert(c!=null)
	var shape:ConcavePolygonShape3D=(c.get_child(0) as CollisionShape3D).shape
	assert(shape.get_faces().size()==73404)
	assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
	print("P13_CLIFF_PANEL_PASS 64 source-relative panels, 768 panel triangles, 232348 total, original collision")
	quit()
