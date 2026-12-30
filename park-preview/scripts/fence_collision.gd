extends Node3D
## Exact triangles from private authored fence GLB, not a proxy mesh.
const META := "res://actual_assets/fence_collision.json"
const DATA := "res://actual_assets/fence_collision.bin"
const MANIFEST := "res://actual_assets/manifest.json"
var available:=false
var model_active:=false
var records: Array[Dictionary]=[]
var active: Dictionary={}
var raw: PackedByteArray
var _last:=Vector2.INF
var shape_cache:=preload("res://scripts/collision_shape_cache.gd").new()
var shape_builds:=0

func _ready() -> void:
	if not FileAccess.file_exists(META): return
	var md: Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	var manifest: Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	if not md is Dictionary or not manifest is Dictionary: return
	if md.get("schema")!=1 or md.get("model_id")!="fences" or md.get("format")!="float32-le-world-triangle-xyz": return
	var matches:=false
	for row: Variant in manifest.get("models",[]):
		if not row is Dictionary or row.get("id")!="fences": continue
		if row.get("asset_sha256")==md.get("source_sha256"): matches=true
		elif md.get("visual_sha256")==row.get("asset_sha256"):
			var remap: Dictionary=row.get("spatial_remap",{})
			matches=remap.get("source_sha256")==md.get("source_sha256") and remap.get("verified_exact_topology_and_nonposition_attributes")==true and float(remap.get("world_roundtrip_max_m",1.0))<=0.000031
	if not matches or not FileAccess.file_exists(DATA): return
	raw=FileAccess.get_file_as_bytes(DATA)
	var sha:=HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(raw)
	if raw.size()!=int(md.get("bytes",-1)) or sha.finish().hex_encode()!=md.get("sha256") or raw.is_empty(): return
	var cursor:=0
	var parsed: Array[Dictionary]=[]
	var seen: Dictionary={}
	for row: Variant in md.get("tiles",[]):
		if not row is Dictionary: return
		var tile: Variant=row.get("tile")
		var b: Variant=row.get("bounds_xz")
		var count:=int(row.get("triangles",0))
		var start:=int(row.get("offset",-1))
		if not tile is Array or tile.size()!=2 or not b is Array or b.size()!=4 or count<=0 or start!=cursor or start+count*36>raw.size(): return
		var id:=Vector2i(int(tile[0]),int(tile[1]))
		var rect:=Rect2(float(b[0]),float(b[1]),float(b[2])-float(b[0]),float(b[3])-float(b[1]))
		if seen.has(id) or not rect.position.is_finite() or not rect.size.is_finite() or rect.size.x<0 or rect.size.y<0: return
		seen[id]=true
		parsed.append({"key":id,"rect":rect,"offset":start,"count":count})
		cursor+=count*36
	if cursor!=raw.size() or cursor!=int(md.get("triangle_count",-1))*36: return
	records=parsed
	available=true
	print("FENCE_COLLISION_READY ",records.size()," chunks, ",cursor/36," authored triangles")

func set_model_active(enabled: bool) -> void:
	model_active=enabled
	_last=Vector2.INF
	if not enabled:
		shape_cache.clear()
		for id in active.keys():
			var body: StaticBody3D=active[id]
			body.collision_layer=0
			body.queue_free()
		active.clear()

func _physics_process(_delta: float) -> void:
	if not available or not model_active: return
	var p:=get_parent().get_node_or_null("Player") as Node3D
	if p==null: return
	var at:=Vector2(p.global_position.x,p.global_position.z)
	if not _last.is_finite() or at.distance_squared_to(_last)>4.0: update_near(at)

func update_near(at: Vector2) -> void:
	if not available or not model_active or not at.is_finite(): return
	_last=at
	for row: Dictionary in records:
		var id: Vector2i=row["key"]
		var r: Rect2=row["rect"]
		var distance:=at.distance_to(Vector2(clampf(at.x,r.position.x,r.end.x),clampf(at.y,r.position.y,r.end.y)))
		if active.has(id):
			if distance>48.0:
				var body: StaticBody3D=active[id]
				body.collision_layer=0
				var collider:=body.get_child(0) as CollisionShape3D
				if collider!=null:shape_cache.store(id,"fences",collider.shape as ConcavePolygonShape3D,int(row["count"]))
				body.queue_free()
				active.erase(id)
		elif distance<=32.0: _add_chunk(row)

func _add_chunk(row: Dictionary) -> void:
	var shape:=shape_cache.take(row["key"])
	if shape==null:
		var offset: int=row["offset"]
		var count: int=row["count"]
		var values:=raw.slice(offset,offset+count*36).to_float32_array()
		var faces:=PackedVector3Array()
		faces.resize(count*3)
		for i: int in faces.size():
			var base:=i*3
			faces[i]=Vector3(values[base],values[base+1],values[base+2])
		shape=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(faces)
		shape_builds+=1
	var body:=StaticBody3D.new()
	body.name="AuthoredFence_%s_%s" % [row["key"].x,row["key"].y]
	body.collision_layer=2
	body.collision_mask=0
	var c:=CollisionShape3D.new()
	c.shape=shape
	body.add_child(c)
	add_child(body)
	active[row["key"]]=body
