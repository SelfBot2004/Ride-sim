extends Node3D
## Visual-only OSM context props, never collision/navigation or a measured water surface.
## © OpenStreetMap contributors, ODbL; https://www.openstreetmap.org/copyright
const DATA_PATH := "res://data/environment_props.json"
const CHUNK := 64.0
const VIS_RANGE := 195.0
var terrain: Node3D
var batches: Dictionary = {}
var materials: Dictionary = {}
var stats: Dictionary = {"caravan": 0, "boundary": 0, "water": 0, "omitted": 0, "mesh_batches": 0, "triangles": 0}
func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain") as Node3D
	if terrain == null or not terrain.has_method("height_at"):
		push_error("Environment preview requires Terrain.height_at")
		return
	build()

func build() -> void:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not doc is Dictionary or not doc.has("features"):
		push_error("Missing mapped environment data")
		return
	# Simple matte materials are deliberate stand-ins, never assertions about real finish.
	for pair in [
		["caravan_wall", Color("#b7b7a5")],
		["caravan_roof", Color("#6c7775")],
		["caravan_glass", Color("#40565e")],
		["caravan_trim", Color("#d6cec0")],
		["boundary", Color("#666e62")],
		["water", Color("#397d85")]
	]:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = pair[1]
		mat.roughness = 0.86
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		materials[pair[0]] = mat
	for row: Dictionary in doc["features"]:
		var pts := PackedVector2Array()
		for p: Array in row["xz"]:
			pts.append(Vector2(float(p[0]), float(p[1])))
		var drawn := false
		match row["kind"]:
			"caravan": drawn = _caravan(pts)
			"boundary": drawn = _boundary(pts, row["geometry"] == "polygon")
			"water": drawn = _water(pts)
		if drawn:
			stats[row["kind"]] += 1
		else:
			stats["omitted"] += 1
	_flush()
	print("EnvironmentProps: ", stats)

func _height(p: Vector2) -> float:
	return terrain.call("height_at", p.x, p.y)

func _tri(a: Vector3,b: Vector3,c: Vector3,style: String) -> void:
	var center := (a+b+c)/3.0
	var tile := Vector2i(floori(center.x/CHUNK), floori(center.z/CHUNK))
	var key := "%s:%d:%d" % [style,tile.x,tile.y]
	if not batches.has(key):
		batches[key] = {"style":style, "origin":Vector3(float(tile.x)*CHUNK,0.0,float(tile.y)*CHUNK), "verts":[]}
	var entry: Dictionary = batches[key]
	var arr: Array = entry["verts"]
	var origin: Vector3 = entry["origin"]
	arr.append_array([a-origin,b-origin,c-origin])

func _quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,style:String) -> void:
	_tri(a,b,c,style)
	_tri(a,c,d,style)

func _caravan(pts: PackedVector2Array) -> bool:
	if pts.size() < 3:
		return false
	var indices := Geometry2D.triangulate_polygon(pts)
	if indices.is_empty():
		return false
	var heights := PackedFloat32Array()
	var peak := -INF
	for p: Vector2 in pts:
		var h := _height(p)
		if is_nan(h) or is_inf(h):
			return false
		heights.append(h)
		peak = maxf(peak,h)
	# Generic low mobile-home roof volume (not measured), no extra footprint beyond map.
	var roof := peak + 2.45
	var long_edge := -1
	var edge_len := 0.0
	for i in range(pts.size()):
		var j := (i+1)%pts.size()
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[j]
		var bot_a := Vector3(a.x,heights[i]-0.03,a.y)
		var bot_b := Vector3(b.x,heights[j]-0.03,b.y)
		var top_a := Vector3(a.x,roof-0.08,a.y)
		var top_b := Vector3(b.x,roof-0.08,b.y)
		_quad(bot_a,bot_b,top_b,top_a,"caravan_wall")
		_quad(top_a,top_b,Vector3(b.x,roof,b.y),Vector3(a.x,roof,a.y),"caravan_trim")
		if a.distance_to(b)>edge_len:
			long_edge=i
			edge_len=a.distance_to(b)
	for i in range(0,indices.size(),3):
		var a: Vector2 = pts[indices[i]]
		var b: Vector2 = pts[indices[i+1]]
		var c: Vector2 = pts[indices[i+2]]
		# Ensure upward-facing top (Godot clockwise front-face; X/Z winding may be reversed).
		_tri(Vector3(a.x,roof,a.y),Vector3(b.x,roof,b.y),Vector3(c.x,roof,c.y),"caravan_roof")
	if long_edge >= 0 and edge_len > 3.0:
		var a: Vector2 = pts[long_edge]
		var b: Vector2 = pts[(long_edge+1)%pts.size()]
		var mid := (a+b)*0.5
		var normal := Vector2(-(b-a).y,(b-a).x).normalized()
		# Choose the outside of the ring, then offset slightly to avoid z-fighting.
		if Geometry2D.is_point_in_polygon(mid+normal*0.08,pts):
			normal = -normal
		for center: float in [0.30,0.70]:
			var p := a.lerp(b,center-0.075)+normal*0.012
			var q := a.lerp(b,center+0.075)+normal*0.012
			_quad(Vector3(p.x,roof-1.24,p.y),Vector3(q.x,roof-1.24,q.y),Vector3(q.x,roof-0.48,q.y),Vector3(p.x,roof-0.48,p.y),"caravan_glass")
	return true

func _boundary(pts: PackedVector2Array, closed: bool) -> bool:
	var count := pts.size() if closed else pts.size()-1
	var drawn := false
	for i in range(count):
		var a := pts[i]
		var b := pts[(i+1)%pts.size()]
		var length := a.distance_to(b)
		if length < 0.08:
			continue
		var n := maxi(1,ceili(length/3.0))
		for k in range(n):
			var p := a.lerp(b,float(k)/float(n))
			var q := a.lerp(b,float(k+1)/float(n))
			var hp := _height(p)
			var hq := _height(q)
			if is_nan(hp) or is_nan(hq) or is_inf(hp) or is_inf(hq):
				continue
			drawn=true
			# Open rails represent boundaries only, NOT a claim that this actual fence exists.
			for height: float in [0.43,0.95]:
				_quad(Vector3(p.x,hp+height,p.y),Vector3(q.x,hq+height,q.y),
					Vector3(q.x,hq+height+0.045,q.y),Vector3(p.x,hp+height+0.045,p.y),"boundary")
			var tangent := (q-p).normalized()*0.031
			var t := Vector2(-tangent.y,tangent.x)
			_quad(Vector3(p.x-t.x,hp,p.y-t.y),Vector3(p.x+t.x,hp,p.y+t.y),
				Vector3(p.x+t.x,hp+1.10,p.y+t.y),Vector3(p.x-t.x,hp+1.10,p.y-t.y),"boundary")
			_quad(Vector3(p.x-tangent.x,hp,p.y-tangent.y),Vector3(p.x+tangent.x,hp,p.y+tangent.y),
				Vector3(p.x+tangent.x,hp+1.10,p.y+tangent.y),Vector3(p.x-tangent.x,hp+1.10,p.y-tangent.y),"boundary")
	return drawn

func _water(pts: PackedVector2Array) -> bool:
	var indices := Geometry2D.triangulate_polygon(pts)
	var drawn := false
	for i in range(0,indices.size(),3):
		if _water_tri(pts[indices[i]],pts[indices[i+1]],pts[indices[i+2]],0):
			drawn = true
	return drawn

func _water_tri(a: Vector2,b: Vector2,c: Vector2,depth:int) -> bool:
	# Split inside triangles only; never grow or invent shorelines.
	var ab := a.distance_squared_to(b)
	var bc := b.distance_squared_to(c)
	var ca := c.distance_squared_to(a)
	if maxf(ab,maxf(bc,ca))>9.0 and depth<12:
		var first: bool
		var second: bool
		if ab >= bc and ab >= ca:
			var m := (a+b)*0.5
			first = _water_tri(a,m,c,depth+1)
			second = _water_tri(m,b,c,depth+1)
		elif bc >= ca:
			var m := (b+c)*0.5
			first = _water_tri(a,b,m,depth+1)
			second = _water_tri(a,m,c,depth+1)
		else:
			var m := (c+a)*0.5
			first = _water_tri(a,b,m,depth+1)
			second = _water_tri(m,b,c,depth+1)
		return first or second
	var ha:=_height(a)
	var hb:=_height(b)
	var hc:=_height(c)
	if is_nan(ha) or is_nan(hb) or is_nan(hc) or is_inf(ha) or is_inf(hb) or is_inf(hc):
		return false
	# Blue terrain drape is a visual marker of mapped water, not real hydrology.
	_tri(Vector3(a.x,ha+0.10,a.y),Vector3(b.x,hb+0.10,b.y),Vector3(c.x,hc+0.10,c.y),"water")
	return true

func _flush() -> void:
	for key: String in batches:
		var entry: Dictionary = batches[key]
		var style: String = entry["style"]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in entry["verts"]:
			st.add_vertex(v)
		st.generate_normals()
		var mesh := st.commit()
		if mesh == null:
			continue
		var instance := MeshInstance3D.new()
		instance.name = "MappedPreview_" + key.replace(":","_")
		instance.mesh = mesh
		instance.material_override = materials[style]
		instance.position = entry["origin"]
		instance.visibility_range_end = VIS_RANGE
		instance.visibility_range_end_margin = 20.0
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)
		stats["mesh_batches"] += 1
		stats["triangles"] += entry["verts"].size()/3
	batches.clear()
