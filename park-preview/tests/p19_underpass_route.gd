extends SceneTree
var player:CharacterBody3D
var contacts:Dictionary={}
var floor_contact:=0
var frames:=0
var passed:=0
var max_floor_error:=0.0
func _initialize()->void:call_deferred("run")
func _step(t:Vector3)->bool:
	for tick:int in 210:
		await physics_frame
		var delta:=Vector2(t.x-player.position.x,t.z-player.position.z)
		if delta.length()<.055:
			max_floor_error=maxf(max_floor_error,absf(t.y-player.position.y))
			return true
		var speed:=minf(1.8,delta.length()*60.)
		var u:=delta.normalized()*speed
		player.velocity.x=u.x;player.velocity.z=u.y
		player.velocity.y=player.velocity.y-19./60. if not player.is_on_floor() else -.10
		player.move_and_slide()
		frames+=1
		if player.is_on_floor():floor_contact+=1
		for i:int in player.get_slide_collision_count():
			var col:=player.get_slide_collision(i).get_collider() as Node
			if col!=null:contacts[str(col.name)]=int(contacts.get(str(col.name),0))+1
	return false
func run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w)
	assert(w.boot_complete)
	assert(w.terrain._velocity_underpass!=null)
	var loader:Node=w.layers["ActualModels"]
	loader._test_mode=true
	var required:=["velocity_station","velocity_train","velocity_track","paving","fences","hub_context","scenic"]
	for row:Dictionary in loader.records:
		if row.id in required:loader._instantiate(row,load(row.path))
	for id:String in required:assert(loader.model_nodes.has(id),"Missing "+id)
	player=w.player;player.set_physics_process(false);w.visit_session.set_physics_process(false)
	var data:Array=JSON.parse_string(FileAccess.get_file_as_string("res://tests/p19_underpass_route.json"))
	var pts:Array[Vector3]=[]
	for a:Array in data:pts.append(Vector3(float(a[0]),float(a[1]),float(a[2])))
	player.position=pts.front()+Vector3.UP*.12
	for i:int in 20:
		await physics_frame;player.velocity=Vector3(0,-.4,0);player.move_and_slide()
	var start:=player.position
	var ok:=true
	var blocked:=Vector3.INF
	for direction:int in [1,-1]:
		var seq:=pts.duplicate()
		if direction<0:seq.reverse()
		for t:Vector3 in seq:
			if not await _step(t):
				ok=false;blocked=t;break
			passed+=1
		if not ok:break
	var report:={"complete":ok and passed==pts.size()*2,"passed_sections":passed,"target_sections":pts.size()*2,"physics_frames":frames,"floor_contact_frames":floor_contact,"contact_counts":contacts,"start":str(start),"finish":str(player.position),"blocked_target":str(blocked),"max_floor_error_m":max_floor_error}
	print("P19_UNDERPASS_ROUTE ",JSON.stringify(report))
	quit(0 if report.complete else 1)
