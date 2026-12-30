extends SceneTree
const PANEL=preload("res://scripts/park_map_panel.gd")
class LoaderFixture extends Node:
	var records:Array[Dictionary]=[]
	var loaded_model_ids:Array[String]=[]
	var missing_model_ids:Array[String]=[]
class PlayerFixture extends Node3D:
	var modal:=false
	var teleport_count:=0
	func register_touch_exclusion(_c:Control)->void:pass
	func set_park_map_modal(v:bool)->void:modal=v
	func teleport_destination(v:Vector3)->bool:
		position=v;teleport_count+=1;return true
var checks:int=0
var failures:int=0
func check(t:bool,msg:String)->void:
	checks+=1
	if not t:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("_run")
func _run()->void:
	root.size=Vector2i(1280,720)
	var t:=Node3D.new();t.set_script(load("res://scripts/terrain.gd"));root.add_child(t)
	check(t.get("terrain_ready") and t.get_node_or_null("NorthTerrainExtension")!=null,"Actual base and north terrain")
	var context:Array=t.get("_context_extensions").duplicate()
	for n in context:t.remove_child(n)
	t.set("_context_extensions",[])
	var l:=LoaderFixture.new();root.add_child(l)
	var p:=PlayerFixture.new();root.add_child(p)
	var panel:=PANEL.new();root.add_child(panel)
	panel.open_panel(l,t,p,Vector3(-60.3,0.16,154.0))
	await process_frame
	var c:=panel.canvas
	check(c.valid and c.relief!=null and c.north_relief!=null,"Both exact relief layers loaded")
	check(c.base_bounds==Rect2(-400,-392,960,992),"Original relief rectangle unchanged")
	check(c.north_bounds==Rect2(-70,-502,156,110) and c.north_bounds.get_area()==17160,"Exact 17,160m² north rectangle")
	check(c.bounds==Rect2(-400,-502,960,1102),"Fit envelope only")
	check(c.relief.get_width()==121 and c.relief.get_height()==125 and c.north_relief.get_width()==78 and c.north_relief.get_height()==55,"Source texture dimensions")
	check(c.paths.size()==135 and c.buildings.size()==43 and c.rides.size()==20 and panel.candidates.size()==6 and panel.candidates.any(func(row:Dictionary)->bool:return row.get("id")=="zoo_walk_start"),"Original map geometry plus source-validated zoo game checkpoint")
	var paths:Array[String]=[]
	for r in c.paths:paths.append(r.id)
	check(paths.has("way/189057348") and paths.has("way/489165824"),"Existing north OSM map lines retained")
	for f in [[Vector2(1280,720),Vector4(32,18,24,20)],[Vector2(1560,720),Vector4(72,0,50,24)],[Vector2(390,844),Vector4(8,48,8,34)],[Vector2(640,360),Vector4(12,6,12,10)]]:
		panel.layout_for(f[0],f[1]);c.fit()
		await process_frame
		var safe:=Rect2(Vector2(f[1].x,f[1].y),f[0]-Vector2(f[1].x+f[1].z,f[1].y+f[1].w))
		check(safe.encloses(c.get_global_rect()),"Safe map window "+str(f[0]))
		check(Rect2(Vector2.ZERO,c.size).has_point(c.screen_from_world(Vector2(0,-501))),"North source fits "+str(f[0]))
		check(c.world_from_screen(c.screen_from_world(Vector2(-69,-501))).distance_to(Vector2(-69,-501))<.001,"Exact coordinate transform")
		check(c.screen_from_world(Vector2(0,-502)).y<c.screen_from_world(Vector2(0,-392)).y,"North-up")
		for b in panel.toolbar:check(safe.encloses(b.get_global_rect()) and b.size.y>=48,"Touch layout")
	panel.layout_for(Vector2(1280,720),Vector4.ZERO);c.fit()
	panel._select_at(c.screen_from_world(Vector2(0,-470)))
	check("Northern EA survey ground" in panel.status.text and panel.travel_button.disabled,"North ground info only; no invented teleport")
	panel._select_at(c.screen_from_world(Vector2(-250,-470)))
	check("Outside loaded survey" in panel.status.text and panel.travel_button.disabled,"Unsupported corner unclassified / no access")
	c.zoom_at(2.0,c.screen_from_world(Vector2(0,-450)))
	check(c.zoom>1.5,"Pinch/zoom north")
	panel.close_panel()
	# Real optional extension absent: map must remain original and old UI valid. Keep existing terrain as physical fixture but remove only isolated north child.
	var n:=t.get_node("NorthTerrainExtension");t.remove_child(n)
	panel.open_panel(l,t,p,Vector3(-60.3,0.16,154.0))
	check(c.valid and c.north_relief==null and c.bounds==c.base_bounds and c.bounds==Rect2(-400,-392,960,992),"No active north => no new coverage")
	panel.close_panel();t.add_child(n)
	for c0 in context:t.add_child(c0)
	t.set("_context_extensions",context)
	print("P08_NORTH_MAP_TEST ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
