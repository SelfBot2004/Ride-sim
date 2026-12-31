extends SceneTree
## Strict imported station regression based on the pre-batch P09 source.
const EXPECTED := {"Car chassis metallic grey": 376, "Cream equipment panel": 108, "Dark rubber and upholstery": 108, "Dark steel mesh appearance": 45564, "Galvanised corrugated roof steel": 221840, "Grey painted structural steel": 29244, "K14 aged galvanised mount": 1296, "K14 floodlight housing charcoal": 432, "K14 frosted floodlight lens, unlit": 432, "K14 underpass weathered buff concrete": 1712, "K14 underpass weathered buff concrete | P05 source-baked base color": 672, "K14 weathered painted dark station cross-tie": 648, "K15 2022 smooth off-white retaining render": 1152, "K15 2022 smooth off-white retaining render | P05 source-baked base color": 1008, "K15 black painted pickets": 44352, "K15 dark grey coping concrete": 1152, "K15 dark grey coping concrete | P05 source-baked base color": 1008, "K15 dark linear drain grate": 1464, "K15 segmented bright metal fascia | P05 source-baked base color": 192, "K15 silver weathered galvanized exterior | P05 source-baked base color": 26496, "K15 weathered dark galvanised corrugated steel | P05 source-baked base color": 26496, "K17 charcoal planters": 512, "K17 dark plant foliage": 624, "K17 dark soil": 180, "K17 pale pink flowers": 360, "K17 pink red flowers": 576, "K17 weathered bin rim": 76, "K18 rubber gate buffers": 168, "K18 silver decorative visible fastener appearance": 168, "K20 Velocity red glossy weathered safety rail finish": 14488, "K20 Velocity weathered grey grooved station deck": 968, "K20 Velocity weathered grey grooved station deck | P07 source-baked top": 320, "K20 painted gray station support finish": 3168, "K20 weathered blue platform edge trim": 4480, "Modern red painted steel": 36852, "R10 booth interior grey": 188, "R10 pale light lens": 376, "R10 smoked transparent booth pane | P07 Compatibility alpha": 752, "R12 grey sheet steel fascia": 1188, "R13 outdoor charcoal bin": 108, "R13 warm white sign lettering": 1093, "R7 service door black": 108, "R7 sign lettering": 2325, "R7 teal signage": 216, "R7 yellow signage": 351, "R8 G01 buff concrete 2K PBR": 144, "R8 grated access walkway surface": 900, "R8 grated access walkway surface | P07 source-baked top": 180, "R8 grey galvanised walkway steel": 6400, "R8 narrow polished running band": 10420, "R8 painted concrete panel 2K PBR": 1744, "R8 scored weathered concrete joint": 2560}
const CLUSTER_NODES := 9
func _initialize()->void:call_deferred("run")
func walk(n:Node,d:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		d.meshes+=1
		if n.name.begins_with("P10 Velocity static source tile"):
			d.tiles+=1
			assert(is_equal_approx(fposmod(n.position.x+16.0,32.0),0.0))
			assert(is_equal_approx(fposmod(n.position.z+16.0,32.0),0.0))
		for i in n.mesh.get_surface_count():
			var ar:Array=n.mesh.surface_get_arrays(i)
			var m:Material=n.mesh.surface_get_material(i)
			assert(ar[Mesh.ARRAY_INDEX].size()%3==0 and m is StandardMaterial3D)
			var tri:int=ar[Mesh.ARRAY_INDEX].size()/3
			d.surfaces+=1;d.triangles+=tri
			d.materials[m.resource_name]=d.materials.get(m.resource_name,0)+tri
			if m.transparency!=0:
				d.glass+=1
				assert(not n.name.begins_with("P10 Velocity static source tile"))
				assert("P07 Compatibility alpha" in m.resource_name and absf(m.albedo_color.a-.35)<.001)
			if m.vertex_color_use_as_albedo:d.vertex_color+=1
			for v:Vector3 in ar[Mesh.ARRAY_VERTEX]:
				var p:Vector3=n.global_transform*v
				assert(p.is_finite())
				if not d.valid:d.bounds=AABB(p,Vector3.ZERO);d.valid=true
				else:d.bounds=d.bounds.expand(p)
	for c in n.get_children():walk(c,d)
func run()->void:
	var s:PackedScene=load("res://actual_assets/velocity_station.glb")
	assert(s!=null)
	var n:=s.instantiate();root.add_child(n)
	var d={"meshes":0,"surfaces":0,"triangles":0,"tiles":0,"materials":{},"glass":0,"vertex_color":0,"valid":false,"bounds":AABB()}
	walk(n,d)
	assert(d.meshes==21 and d.surfaces==87 and d.triangles==497745 and d.tiles==CLUSTER_NODES)
	assert(d.materials==EXPECTED)
	assert(d.glass==4 and d.vertex_color==6)
	assert(d.bounds.position.distance_to(Vector3(-194.4379578,-1.6409334,-28.4232674))<.003)
	assert(d.bounds.end.distance_to(Vector3(19.0000191,16.6523685,55.3053017))<.003)
	print("P10_VELOCITY_BATCH_PASS 21 static mesh instances / 87 surfaces / 497745 triangles (483325 source + 2952 crown + 8372 net finial refinement + 3096 net rack reprise; 504 stair faces material-only) / 9 tile nodes / 52 material triangle counts; four individually sorted transparent panes")
	n.queue_free()
	await process_frame
	quit()
