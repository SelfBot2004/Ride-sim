extends SceneTree
var triangles:=0
var surfaces:=0
var glazing:=0
func _initialize()->void:call_deferred("_run")
func visit(n:Node)->void:
	if n is MeshInstance3D and n.mesh!=null:
		for i in n.mesh.get_surface_count():
			surfaces+=1
			var a:Array=n.mesh.surface_get_arrays(i)
			triangles+=a[Mesh.ARRAY_INDEX].size()/3
			var m:=n.mesh.surface_get_material(i) as StandardMaterial3D
			if m!=null and m.resource_name=="K30 lightly tinted booth glazing":
				assert(m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED)
				assert(absf(m.albedo_color.a-.08)<.002 and absf(m.roughness-.09)<.002)
				var tint:=Color(.75,.88,.9).linear_to_srgb()
				assert(absf(m.albedo_color.r-tint.r)<.002 and absf(m.albedo_color.g-tint.g)<.002 and absf(m.albedo_color.b-tint.b)<.002)
				glazing+=1
	for c in n.get_children():visit(c)
func _run()->void:
	var scene:PackedScene=load("res://actual_assets/cliff.glb")
	assert(scene!=null)
	var n:=scene.instantiate();root.add_child(n);visit(n)
	assert(triangles==232300 and surfaces==33 and glazing==1)
	print("P07_CLIFF_GLAZING_PASS ",triangles," triangles, ",surfaces," surfaces, source tint, transparent booth")
	quit()
