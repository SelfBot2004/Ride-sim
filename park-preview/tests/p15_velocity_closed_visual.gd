extends SceneTree
## Game-only static visual derivative; no real restraint or ride-control certification.
func _initialize()->void:call_deferred("run")
func run()->void:
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	assert(manifest is Dictionary)
	var row:Dictionary={}
	for item:Dictionary in manifest.models:
		if item.id=="velocity_train":row=item
	assert(not row.is_empty())
	assert(row.asset_sha256=="7ac0c35f9e3eeda5870d3ff6eb0e10712565dff2284bdc8e1dc00ea19a5caf9a")
	# Godot exports the imported Scene rather than raw GLB to the APK. Raw source
	# bytes are independently pinned during host validation; packaged check must
	# validate the actual imported scene geometry, not require an absent source file.
	if FileAccess.file_exists("res://actual_assets/velocity_train.glb"):
		assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==row.asset_sha256)
	var source_scene:PackedScene=load("res://actual_assets/velocity_train.glb")
	assert(source_scene!=null)
	var instance:Node=source_scene.instantiate()
	var meshes:Array[Node]=instance.find_children("*","MeshInstance3D",true,false)
	var triangles:=0
	var surfaces:=0
	for n:Node in meshes:
		var mesh:Mesh=(n as MeshInstance3D).mesh
		for s:int in range(mesh.get_surface_count()):
			var arrays:Array=mesh.surface_get_arrays(s)
			var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			triangles+=indices.size()/3
			surfaces+=1
	assert(meshes.size()==15 and triangles==611420 and surfaces==278)
	instance.free()
	assert(row.metrics.triangles==611420 and row.metrics.primitives==278 and row.metrics.mesh_instances==15)
	assert(row.metrics.animations==0 and row.p16_visual_derivative.motion_admitted==false)
	var profile=preload("res://scripts/velocity_inspection_profile.gd")
	var views:Array=profile.VIEWS
	assert(views.size()==11)
	var measured:=0
	for i in range(4,9):
		var v:Dictionary=views[i]
		assert(v.source_clearance_m>=.22 and v.source_visible_fraction>=.30)
		measured+=1
	assert(absf(views[8].source_clearance_m-.239372551)<.00001)
	assert(absf(views[7].source_visible_fraction-.403125)<.00001)
	print("P16_VELOCITY_CLOSED_VISUAL_PASS ",measured," refreshed detail profile rows; exact signed-source train pin; no motion")
	quit()
