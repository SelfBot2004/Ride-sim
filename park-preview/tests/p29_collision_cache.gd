extends SceneTree
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;printerr("FAIL ",msg)
func sha(b:PackedByteArray)->String:
	var ctx:=HashingContext.new();ctx.start(HashingContext.HASH_SHA256);ctx.update(b);return ctx.finish().hex_encode()
func _initialize()->void:call_deferred("_run")
func _run()->void:
	var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w;assert(w.boot_complete)
	var l:Node=w.layers["ActualModels"];l._test_mode=true
	w.player.set_physics_process(false);w.visit_session.set_physics_process(false)
	var layers:=[w.layers["FenceCollision"],w.layers["PavingCollision"]]
	for col:Node in layers:
		assert(col.available);col.set_physics_process(false)
	for row:Dictionary in l.records:
		if row.id in ["paving","hub_context","fences"]:l._instantiate(row,load(row.path))
	var positions:Array[Vector2]=[]
	for group:Array in [["res://data/hub_cliff_walk.json"],["res://data/entrance_approach_route.json","res://data/entrance_inner_walk.json"]]:
		var pts:Array[Vector2]=[]
		for path:String in group:
			var raw:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
			for i:int in range(0,raw.points.size(),10):
				var q:Variant=raw.points[i];pts.append(Vector2(float(q[0]),float(q[1])))
			var q:Array=raw.points[-1]
			pts.append(Vector2(float(q[0]),float(q[1])))
		positions.append_array(pts);pts.reverse();positions.append_array(pts)
	# Existing exact route xz positions in a deterministic test-only stream replay;
	# no player teleports or changes in production gameplay.
	var active_keys:=[{},{}];var ids_seen:=[{},{}]
	var active_added:=[0,0];var repeated_key_adds:=[0,0];var rebuilt:=[0,0];var usec:=[0,0]
	var peak:=[0,0];var route_trace:Array=[]
	var max_cache_entries:=[0,0];var max_cache_triangles:=[0,0]
	var exact_shape_faces:=0
	var row_lookup:Array[Dictionary]=[{},{}]
	for idx:int in range(layers.size()):
		for rec:Dictionary in layers[idx].records:row_lookup[idx][rec.key]=rec
	for at:Vector2 in positions:
		var row:Array=[]
		for idx:int in range(layers.size()):
			var col:Node=layers[idx]
			var t:=Time.get_ticks_usec();col.update_near(at);usec[idx]+=Time.get_ticks_usec()-t
			var keys:Dictionary={}
			for key:Variant in col.active:
				var body:StaticBody3D=col.active[key]
				var shape:Shape3D=(body.get_child(0) as CollisionShape3D).shape
				keys[key]=shape.get_instance_id()
				if not active_keys[idx].has(key):
					active_added[idx]+=1
					var rec:Dictionary=row_lookup[idx][key]
					var source_slice:PackedByteArray=col.raw.slice(int(rec.offset),int(rec.offset)+int(rec.count)*36)
					var concave:=shape as ConcavePolygonShape3D
					ck(is_instance_valid(concave) and sha(concave.get_faces().to_byte_array())==sha(source_slice),"cached/native shape exact source triangle bytes "+str(key))
					ck(concave.backface_collision==(idx==0),"original backface mode "+str(key))
					exact_shape_faces+=1
					if ids_seen[idx].has(key):repeated_key_adds[idx]+=1
					if not ids_seen[idx].has(key) or ids_seen[idx][key]!=shape.get_instance_id():rebuilt[idx]+=1
					ids_seen[idx][key]=shape.get_instance_id()
			active_keys[idx]=keys;peak[idx]=maxi(peak[idx],keys.size())
			var cache:RefCounted=col.shape_cache
			max_cache_entries[idx]=maxi(max_cache_entries[idx],cache.entries.size())
			max_cache_triangles[idx]=maxi(max_cache_triangles[idx],cache.triangles)
			ck(cache.entries.size()<=cache.MAX_ENTRIES and cache.triangles<=cache.MAX_TRIANGLES,"strict inactive retention cap")
			for k:Variant in cache.entries:ck(not col.active.has(k),"inactive cache never contains active body key")
			var as_strings:Array[String]=[]
			for key:Variant in keys:as_strings.append(str(key))
			as_strings.sort();row.append(as_strings)
		route_trace.append(row)
		await process_frame
	var trace_hash:=JSON.stringify(route_trace).sha256_text()
	ck(trace_hash=="32cce2ab3675a4d4626d9f1f2deeb1a0370ad11804c445da5ff7ac587561d8c9","exact P28 active chunk trace at all 260 route positions")
	ck(active_added==[3,20] and peak==[2,7],"exact original add counts and peak active bodies")
	var builds:=[layers[0].shape_builds,layers[1].shape_builds]
	var hits:=[layers[0].shape_cache.hits,layers[1].shape_cache.hits]
	ck(builds[0]+builds[1]<23 and hits[0]+hits[1]>0,"actual native shape rebuild count reduced")
	for i:int in range(2):
		ck(builds[i]+hits[i]==active_added[i],"every add either exact new shape or exact cached shape")
	# Both owners deactivated through real visual loader and world signal; no
	# inactive source shape stays alive in layer cache, no active collision body.
	for id:String in ["fences","paving","hub_context"]:l._unload(id)
	await process_frame
	for col:Node in layers:
		ck(col.active.is_empty() and col.shape_cache.entries.is_empty() and col.shape_cache.triangles==0,"matching visual owner unload purges body and inactive shape cache")
	print("P29_COLLISION_CACHE_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," result=",JSON.stringify({"positions":positions.size(),"active_adds":active_added,"repeated_key_adds":repeated_key_adds,"native_shapes_rebuilt":builds,"cache_hits":hits,"shape_faces_verified_exact":exact_shape_faces,"cpu_usec":usec,"peak_active":peak,"max_inactive_entries":max_cache_entries,"max_inactive_triangles":max_cache_triangles,"active_trace_sha256":trace_hash}))
	quit(1 if failures else 0)
