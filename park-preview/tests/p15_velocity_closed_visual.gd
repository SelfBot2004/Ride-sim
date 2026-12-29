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
	assert(row.asset_sha256=="f0e13aee91edac1d77b962f9de2344339fa7569774e1b0e237279ec06997ff9f")
	assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==row.asset_sha256)
	assert(row.metrics.triangles==588348 and row.metrics.primitives==230 and row.metrics.mesh_instances==15)
	assert(row.metrics.animations==0 and row.p15_visual_derivative.motion_admitted==false)
	var profile=preload("res://scripts/velocity_inspection_profile.gd")
	var views:Array=profile.VIEWS
	assert(views.size()==9)
	var measured:=0
	for i in range(4,9):
		var v:Dictionary=views[i]
		assert(v.source_clearance_m>=.22 and v.source_visible_fraction>=.30)
		measured+=1
	assert(absf(views[8].source_clearance_m-.239372551)<.00001)
	assert(absf(views[7].source_visible_fraction-.401875)<.00001)
	print("P15_VELOCITY_CLOSED_VISUAL_PASS ",measured," refreshed detail profile rows; exact signed-source train pin; no motion")
	quit()
