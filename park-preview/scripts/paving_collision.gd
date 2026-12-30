extends Node3D
## Stream exact, accepted authored ground-paving faces only. The verified terrain
## remains physical ground beneath; raised decks, kerbs and unresolved features
## never gain a synthetic collision floor. Model activation follows visual owner.
const META := "res://actual_assets/paving_collision.json"
const DATA := "res://actual_assets/paving_collision.bin"
const MANIFEST := "res://actual_assets/manifest.json"
const TERRAIN_META := "res://data/terrain_meta.json"
const LOAD_M := 40.0
const UNLOAD_M := 64.0
var available := false
var records: Array[Dictionary] = []
var active: Dictionary = {}
var active_models: Dictionary = {}
var raw: PackedByteArray
var _last := Vector2.INF
var shape_cache:=preload("res://scripts/collision_shape_cache.gd").new()
var shape_builds:=0

func _ready() -> void:
	if not FileAccess.file_exists(META) or not FileAccess.file_exists(DATA): return
	var md: Variant = JSON.parse_string(FileAccess.get_file_as_string(META))
	var manifest: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var ground: Variant = JSON.parse_string(FileAccess.get_file_as_string(TERRAIN_META))
	if not md is Dictionary or not manifest is Dictionary or not ground is Dictionary: return
	if md.get("schema")!=1 or md.get("triangle_format")!="float32 little-endian world XYZ, Godot clockwise winding" or md.get("terrain_sha256")!=ground.get("data_sha256"): return
	if md.get("origin_bng_odn_m")!=ground.get("origin_bng_odn_m") or manifest.get("origin")!=ground.get("origin_bng_odn_m"):return
	var matches:Dictionary={}
	for row: Variant in manifest.get("models",[]):
		if not row is Dictionary or not md.get("source_hashes",{}).has(row.get("id")): continue
		var id: String=row["id"]
		if md["source_hashes"][id]==row.get("asset_sha256"): matches[id]=true
		elif md.get("visual_hashes",{}).get(id)==row.get("asset_sha256"):
			var remap: Dictionary=row.get("spatial_remap",{})
			if remap.get("source_sha256")==md["source_hashes"][id] and remap.get("verified_exact_topology_and_nonposition_attributes")==true and float(remap.get("world_roundtrip_max_m",1.0))<=0.000031: matches[id]=true
	if not matches.has("paving") or not matches.has("hub_context"):return
	raw=FileAccess.get_file_as_bytes(DATA)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(raw)
	if raw.size()!=int(md.get("byte_count",-1)) or sha.finish().hex_encode()!=md.get("sha256") or raw.is_empty():return
	var cursor:=0
	var valid:Array[Dictionary]=[]
	var seen:Dictionary={}
	for row:Variant in md.get("chunks",[]):
		if not row is Dictionary:return
		var model:=str(row.get("model",""))
		var count:=int(row.get("triangles",0));var offset:=int(row.get("float_offset",-1))*4
		var b:Variant=row.get("bounds_xz")
		if not matches.has(model) or count<=0 or offset!=cursor or int(row.get("float_count",-1))!=count*9 or offset+count*36>raw.size() or not b is Array or b.size()!=4:return
		var rect:=Rect2(float(b[0]),float(b[1]),float(b[2])-float(b[0]),float(b[3])-float(b[1]))
		var key: String="%s_%s_%s"%[model,row.get("cx"),row.get("cz")]
		if seen.has(key) or not rect.position.is_finite() or not rect.size.is_finite() or rect.size.x<0 or rect.size.y<0:return
		seen[key]=true
		valid.append({"key":key,"model":model,"rect":rect,"offset":offset,"count":count})
		cursor+=count*36
	if cursor!=raw.size() or cursor!=int(md.get("triangles",-1))*36:return
	records=valid;available=true
	print("PAVING_COLLISION_READY ",records.size()," chunks ",cursor/36," exact authored triangles (visual activation required)")

func set_model_active(model: String, enabled: bool) -> void:
	if model not in ["paving","hub_context"]:return
	if enabled:
		active_models[model]=true
		_last=Vector2.INF
	else:
		active_models.erase(model)
		shape_cache.purge_model(model)
		for row:Dictionary in records:
			if row["model"]==model and active.has(row["key"]):
				_remove_chunk(row["key"])
		_last=Vector2.INF

func _physics_process(_delta: float) -> void:
	if not available:return
	var player:=get_parent().get_node_or_null("Player") as Node3D
	if player==null:return
	var at:=Vector2(player.global_position.x,player.global_position.z)
	if not _last.is_finite() or at.distance_squared_to(_last)>4.0:update_near(at)

func update_near(at:Vector2) -> void:
	if not available or not at.is_finite():return
	_last=at
	for row:Dictionary in records:
		var id:String=row["key"]
		var r:Rect2=row["rect"]
		var dist:=at.distance_to(Vector2(clampf(at.x,r.position.x,r.end.x),clampf(at.y,r.position.y,r.end.y)))
		if active.has(id):
			if dist>UNLOAD_M or not active_models.has(row["model"]):_remove_chunk(id,row if active_models.has(row["model"]) else {})
		elif active_models.has(row["model"]) and dist<=LOAD_M:
			_add_chunk(row)

func _remove_chunk(key:String,cache_row:Dictionary={})->void:
	var body:StaticBody3D=active[key]
	body.collision_layer=0
	if not cache_row.is_empty():
		var collider:=body.get_child(0) as CollisionShape3D
		if collider!=null:shape_cache.store(key,str(cache_row["model"]),collider.shape as ConcavePolygonShape3D,int(cache_row["count"]))
	body.queue_free();active.erase(key)

func _add_chunk(row:Dictionary)->void:
	var shape:=shape_cache.take(row["key"])
	if shape==null:
		var start:int=row["offset"];var count:int=row["count"]
		var values:PackedFloat32Array=raw.slice(start,start+count*36).to_float32_array()
		var faces:=PackedVector3Array();faces.resize(count*3)
		for i:int in faces.size():
			var k:int=i*3
			faces[i]=Vector3(values[k],values[k+1],values[k+2])
		shape=ConcavePolygonShape3D.new()
		shape.backface_collision=false
		shape.set_faces(faces)
		shape_builds+=1
	var body:=StaticBody3D.new()
	body.name="AuthoredPaving_"+str(row["key"])
	body.set_meta("authored_paving",true)
	body.collision_layer=1;body.collision_mask=0
	var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider)
	add_child(body)
	active[row["key"]]=body
