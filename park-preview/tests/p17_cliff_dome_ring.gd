extends SceneTree
## Actual source-relative dome rail visual detail; no as-built or physical safety claim.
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
	var centers:Array[Vector3]=[
		Vector3(-21.3999996,8.2350000,-183.2500000),
		Vector3(-21.4682121,8.2350000,-183.9425659),
		Vector3(-21.6702271,8.2350000,-184.6085205),
		Vector3(-21.9982834,8.2350000,-185.2222595),
		Vector3(-22.4397717,8.2350000,-185.7602234),
		Vector3(-24.9500008,8.2350000,-186.7999878),
		Vector3(-25.6425705,8.2350000,-186.7317810),
		Vector3(-26.3085270,8.2350000,-186.5297546),
		Vector3(-26.9222736,8.2350000,-186.2017212),
		Vector3(-27.4602299,8.2350000,-185.7602234),
		Vector3(-27.9017162,8.2350000,-185.2222595),
		Vector3(-28.2297726,8.2350000,-184.6085205),
		Vector3(-28.4317875,8.2350000,-183.9425659),
		Vector3(-28.5000000,8.2350000,-183.2500000),
		Vector3(-28.4317875,8.2350000,-182.5574341),
		Vector3(-28.2297726,8.2350000,-181.8914795),
		Vector3(-27.9017162,8.2350000,-181.2777100),
		Vector3(-27.4602299,8.2350000,-180.7397766),
		Vector3(-26.9222736,8.2350000,-180.2982788),
		Vector3(-26.3085270,8.2350000,-179.9702148),
		Vector3(-25.6425705,8.2350000,-179.7682190),
		Vector3(-24.9500008,8.2350000,-179.6999817),
		Vector3(-24.2574291,8.2350000,-179.7682190),
		Vector3(-23.5914745,8.2350000,-179.9702148),
		Vector3(-22.9777260,8.2350000,-180.2982788),
		Vector3(-22.4397717,8.2350000,-180.7397766),
		Vector3(-21.9982834,8.2350000,-181.2777100),
		Vector3(-21.6702271,8.2350000,-181.8914795),
		Vector3(-21.4682121,8.2350000,-182.5574341)
	]
	var rails:Array[int]=[0,0,0]
	var caps:Array[int]=[]
	caps.resize(centers.size());caps.fill(0)
	var band_y:Array[float]=[7.66,7.91,8.16]
	var total:=0
	for i in range(mesh.get_surface_count()):
		var a:Array=mesh.surface_get_arrays(i)
		var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
		var vv:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		total+=ids.size()/3
		var m:Material=mesh.surface_get_material(i)
		if m.resource_name!="K28 Cliff white":continue
		for k in range(0,ids.size(),3):
			var v0:Vector3=vv[ids[k]]
			var v1:Vector3=vv[ids[k+1]]
			var v2:Vector3=vv[ids[k+2]]
			for n in range(3):
				var good:=true
				for v:Vector3 in [v0,v1,v2]:
					var r:=Vector2(v.x+24.95,v.z+183.25).length()
					good=good and abs(v.y-band_y[n])<=.020 and r>=3.5 and r<=3.6
				if good:rails[n]+=1
			if min(v0.y,v1.y,v2.y)<8.198:continue
			for n in range(centers.size()):
				var good:=true
				for v:Vector3 in [v0,v1,v2]:
					good=good and abs(v.distance_to(centers[n])-.035)<.001
				if good:caps[n]+=1
	assert(total==231904 and mesh.get_surface_count()==33)
	assert(rails==[812,812,812])
	assert(caps.size()==29)
	for count:int in caps:assert(count==120)
	var c:=model.get_node_or_null("CliffAuthoredStaticCollision") as StaticBody3D
	assert(c!=null)
	var shape:ConcavePolygonShape3D=(c.get_child(0) as CollisionShape3D).shape
	assert(shape.get_faces().size()==73404)
	assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
	print("P17_CLIFF_DOME_RING_PASS 3 source-profile bands, 29 spherical finials; collision unchanged")
	quit()
