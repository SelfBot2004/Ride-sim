extends SceneTree
## Actual main-scene static Velocity camera proof: source-model residence,
## source-confirmed static viewing poses, touch navigation and lifecycle only.
## Offline model-triangle clearance proof is recorded separately; no rider
## reachability, real access or track/vehicle motion claim is made here.
const MAP_PROFILE=preload("res://scripts/model_inspection_profiles.gd")
const VIEWS=preload("res://scripts/velocity_inspection_profile.gd").VIEWS
const DETAIL_IDS=["front_cowls","cockpit","rear_pads","wheel_face","connector","launch_line","station_rollers"]
const ORIGINAL_IDS=["boarding","booth","queue","tunnel"]
const SOURCE_HASHES={
	"velocity_train":"7ac0c35f9e3eeda5870d3ff6eb0e10712565dff2284bdc8e1dc00ea19a5caf9a",
	"velocity_track":"2df43f5cc21913e3193eb3a28b7d7991de6cd2fa496841d81a72cb4dc3055568",
	"velocity_station":"7d67e266ae5f7aaeb1b9e9670ffa2ccab03bc109971929dca99247f28ab22532"
}
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,what:String)->void:
	assert(ok,what)
	checks+=1
func run()->void:
	var scene:PackedScene=load("res://main.tscn")
	var w=scene.instantiate();root.add_child(w)
	await process_frame
	check(w.boot_complete,"actual main scene startup")
	var loader:Node=w.layers["ActualModels"];loader._test_mode=true
	var prof:Dictionary=MAP_PROFILE.get_profile("velocity")
	check(not w.model_inspection_available("velocity") and not w.request_model_inspection("velocity"),"fail closed before real geometry resident")
	for row:Dictionary in loader.records:
		if row.id in prof.models:
			check(row.asset_sha256==SOURCE_HASHES[row.id],"exact admitted source visual "+row.id)
			loader._instantiate(row,load(row.path))
	for id:String in prof.models:check(loader.model_nodes.has(id),"actual source model resident "+id)
	check(loader.model_mesh_counts["velocity_train"]==15,"actual train model retains 8 coaches and 7 connector meshes")
	check(loader.model_mesh_counts["velocity_track"]==1 and loader.model_mesh_counts["velocity_station"]==21,"actual surrounding model scene counts")
	var h:float=w.terrain.height_at(prof.point.x,prof.point.y)
	check(w.player.teleport_destination(Vector3(prof.point.x,h,prof.point.y)),"existing source checkpoint only")
	await physics_frame
	check(w.model_inspection_available("velocity"),"existing source gate")
	check(w.request_park_map(),"map source entry")
	var map:Node=w.park_map_panel;map.selected="velocity";map._update_selection()
	check(map.travel_button.text==prof.button and not map.travel_button.disabled,"map inspection enabled")
	var before:Transform3D=w.player.global_transform
	var journal:Dictionary=w.visit_session.state.duplicate(true)
	map._travel()
	var panel:Node=w.hub_inspection_panel
	check(panel.opened and w._inspection_area=="velocity" and not map.opened,"actual inspection panel")
	check(w.hub_inspection.inspection_count()==11,"nine previous plus two trackside detail views")
	check(w.player.operator_modal and not w.player.is_physics_processing() and not w.player.hud.visible,"player frozen, retained")
	for i in range(11):
		var row:Dictionary=VIEWS[i]
		var cam:Camera3D=root.get_camera_3d()
		check(w.hub_inspection.active_index()==i and cam!=w.player.camera,"active source view "+str(i))
		check(cam.global_position.distance_to(row.camera)<.00001 and absf(cam.fov-row.fov)<.0001,"camera source pose/FOV")
		check((-cam.global_transform.basis.z).distance_to((row.target-row.camera).normalized())<.00001,"exact target direction")
		check(absf(cam.near-.04)<.00001 and absf(cam.far-140.0)<.00001,"near clip preserved")
		if i<4:
			check(row.id==ORIGINAL_IDS[i],"previous view retained in original order")
		else:
			check(row.id==DETAIL_IDS[i-4] and row.source_clearance_m>=.22 and row.source_visible_fraction>=.30,"strict model-source detail proof")
			var ground:float=w.terrain.height_at(row.camera.x,row.camera.z)
			check(is_finite(ground) and row.camera.y-ground>.22,"camera above actual terrain (no walking/access claim)")
		check(w.player.global_transform==before and w.visit_session.state==journal,"camera-only no player or journal mutation")
		panel.next_button.pressed.emit()
	check(w.hub_inspection.active_index()==0,"eleven-view forward wrap")
	panel.prev_button.pressed.emit()
	check(w.hub_inspection.active_index()==10,"reverse wrap includes new station detail")
	# Exercise compact phone-like landscape safe margins, not physical device.
	var view:=Vector2(960,443);var safe:=Vector4(30,8,8,24)
	panel.layout_for(view,safe)
	for b:Button in panel.buttons:
		var rect:=b.get_global_rect()
		check(rect.position.x>=safe.x and rect.end.x<=view.x-safe.z and rect.position.y>=safe.y and rect.end.y<=view.y-safe.w and rect.size.y>=48.0,"safe touch navigation button")
	panel._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	check(not panel.opened and root.get_camera_3d()==w.player.camera and not w.player.operator_modal,"Android Back restores gameplay")
	check(w.player.global_transform==before and w.visit_session.state==journal,"no journal or player mutation after Back")
	check(w.request_model_inspection("velocity"),"reopen actual detailed inspection")
	for i in range(5):panel.next_button.pressed.emit()
	check(w.hub_inspection.active_index()==5,"detail active before real train unload")
	loader._unload("velocity_train")
	check(not panel.opened and root.get_camera_3d()==w.player.camera and not w.model_inspection_available("velocity"),"train unload closes static inspection before asset loss")
	check(not w.request_model_inspection("velocity"),"reentry fails without actual train")
	for id:String in prof.models:
		if loader.model_nodes.has(id):loader._unload(id)
	await process_frame
	print("P12_VELOCITY_DETAIL_VIEWS_MAIN_PASS ",checks," (11 actual source cameras; 7 detail source-triangle views; no operation/access)")
	quit()
