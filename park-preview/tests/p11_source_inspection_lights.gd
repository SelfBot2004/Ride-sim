extends SceneTree
## Actual main scene, existing model residence/access gates and original GLB
## geometry. Area lights are source-authored scene art; headless lifecycle
## and parameter verification does not report physical A15 GPU performance.
const PROFILE=preload("res://scripts/model_inspection_profiles.gd")
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	assert(ok,what);checks+=1
func area_check(g:Node3D,kind:String)->void:
	var expected:=3 if kind=="hub_f1" else 1
	check(g.get_child_count()==expected and not g.visible,"source count and initially inactive")
	check(g.get_meta("source_master_sha256")=="7fbb3cd6c8cde3de3be95afb8138a4d91030fe57e19dae094049c42a04d17c4e","source checkpoint identity")
	var positions:Array=[Vector3(-.684020996,7.800000191,-91.194808960),Vector3(8.315979004,7.69999981,-92.194808960),Vector3(2.315979004,7.800000191,-97.19480896)] if kind=="hub_f1" else [Vector3(-31.05,2.8,-184.9)]
	for i in range(expected):
		var l:AreaLight3D=g.get_child(i)
		check(l!=null and l.global_position.distance_to(positions[i])<.00001 and (-l.global_transform.basis.z).distance_to(Vector3.DOWN)<.000001,"actual source pose")
		check(not l.shadow_enabled and l.light_bake_mode==Light3D.BAKE_DISABLED and l.area_normalize_energy and absf(l.area_attenuation-2.0)<.000001,"compatibility parameters")
		check(absf(l.light_energy-float(l.get_meta("source_power_w"))/225.0)<.00001,"source-common art power conversion")
		if kind=="hub_f1":
			check(l.get_meta("source_shape")=="DISK" and absf(l.area_size.x*l.area_size.y-PI*2.5*2.5)<.0001 and l.light_color==Color.WHITE,"source disk equal-area shape and color")
		else:
			check(l.get_meta("source_shape")=="RECTANGLE" and l.area_size.distance_to(Vector2(.6,.35))<.000001 and l.light_color.is_equal_approx(Color(1,.86,.66)),"source booth exact rectangle and color")

func run()->void:
	var scene:PackedScene=load("res://main.tscn")
	var w=scene.instantiate();root.add_child(w)
	await process_frame
	check(w.boot_complete,"actual world boot")
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	# Controllers are instantiated only on actual inspection entry, not at
	# world boot. This is also the zero normal-walking lighting cost gate.
	check(not is_instance_valid(w.hub_inspection),"no source lighting controller before inspection")
	for area in ["hub_f1","cliff"]:
		var profile:Dictionary=PROFILE.get_profile(area)
		check(not w.model_inspection_available(area),"fail closed before actual assets")
		for row:Dictionary in loader.records:
			if row.id in profile.models:loader._instantiate(row,load(row.path))
		var height:float=w.terrain.height_at(profile.point.x,profile.point.y)
		check(w.player.teleport_destination(Vector3(profile.point.x,height,profile.point.y)),"existing map checkpoint")
		await physics_frame
		check(w.model_inspection_available(area),"source gate actual models admitted")
		var before:Transform3D=w.player.global_transform
		var journal:Dictionary=w.visit_session.state.duplicate(true)
		check(w.request_model_inspection(area),"actual inspection entry")
		var panel:Node=w.hub_inspection_panel
		var g:Node3D=w.hub_inspection.get_node("AuthoredK33InspectionAreaLights")
		area_check(g,area)
		for i in range(5 if area=="cliff" else 4):
			var source_view:bool=(area=="hub_f1" and i in [1,2]) or (area=="cliff" and i==2)
			check(g.visible==source_view,"only selected actual view illuminated")
			check(w.player.operator_modal and not w.player.is_physics_processing(),"player frozen")
			panel.next_button.pressed.emit()
		check(not g.visible,"wrap to first no light")
		# Advance to an illuminated view, then exercise Android Back.
		panel.next_button.pressed.emit()
		if area=="cliff":panel.next_button.pressed.emit()
		check(g.visible,"source illumination before back")
		panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		check(not g.visible and not panel.opened and root.get_camera_3d()==w.player.camera,"Android Back clears every source light")
		check(w.player.global_transform==before and w.visit_session.state==journal,"no teleport/save mutation")
		check(w.request_model_inspection(area),"actual inspection reentry")
		panel.next_button.pressed.emit()
		if area=="cliff":panel.next_button.pressed.emit()
		check(g.visible,"source illumination before unload")
		loader._unload(profile.models[0])
		check(not g.visible and not panel.opened and root.get_camera_3d()==w.player.camera,"actual model unload clears illumination")
		for id:String in profile.models:
			if loader.model_nodes.has(id):loader._unload(id)
		await process_frame
	print("P11_SOURCE_INSPECTION_LIGHTS_MAIN_PASS ",checks)
	quit()
