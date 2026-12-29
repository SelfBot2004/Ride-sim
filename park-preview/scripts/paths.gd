extends Node3D
## Mapped route previews with estimated visual widths. Terrain owns all collision.
## Never interpret a visible ribbon as proof of real access or surveyed width.

const SOURCE = "res://data/paths.json"
const TILE_M = 64.0
const SAMPLE_M = 1.8
const DRAW_DISTANCE = 320.0

class Batch:
	var vertices := PackedVector3Array()

var _batches: Dictionary = {}
var _terrain: Node3D
var _materials: Dictionary = {}
var stats: Dictionary = {"source_records": 0, "rendered_records": 0, "triangles": 0, "skipped_triangles": 0, "batches": 0}
var _height_cache: Dictionary = {}

func _ready() -> void:
	build()

func build() -> void:
	_terrain = get_parent().get_node_or_null("Terrain") as Node3D
	if _terrain == null or not _terrain.has_method("height_at"):
		push_error("Paths preview requires Terrain.height_at(x,z)")
		return
	var f := FileAccess.open(SOURCE, FileAccess.READ)
	if f == null:
		push_error("Missing paths preview data")
		return
	var doc: Variant = JSON.parse_string(f.get_as_text())
	if not doc is Dictionary or not doc.has("records"):
		push_error("Invalid paths preview data")
		return
	for element: Dictionary in doc["records"]:
		stats["source_records"] += 1
		var previous := int(stats["triangles"])
		var kind := String(element.get("kind", "path_unverified"))
		if element.has("line_xy"):
			_ribbon(element["line_xy"], float(element["width_m_estimate"]), kind)
		elif element.has("polygon_cells"):
			for cell: Array in element["polygon_cells"]:
				_polygon(cell, kind)
		if int(stats["triangles"]) > previous:
			stats["rendered_records"] += 1
	for key: String in _batches:
		var batch: Batch = _batches[key]
		if batch.vertices.is_empty():
			continue
		var kind := key.get_slice(":", 2)
		var tile_origin := Vector3(float(key.get_slice(":",0))*TILE_M,0.0,float(key.get_slice(":",1))*TILE_M)
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = batch.vertices
		var normals := PackedVector3Array()
		normals.resize(batch.vertices.size())
		normals.fill(Vector3.UP)
		arrays[Mesh.ARRAY_NORMAL] = normals
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, _material(kind))
		var mi := MeshInstance3D.new()
		mi.name = "Surface_" + key.replace(":", "_").replace("-", "n")
		mi.mesh = mesh
		mi.position = tile_origin
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = DRAW_DISTANCE
		mi.visibility_range_end_margin = 32.0
		mi.set_meta("preview_estimate", true)
		add_child(mi)
		stats["batches"] += 1
	_batches.clear()
	_height_cache.clear()
	print("PATHS_PREVIEW ", JSON.stringify(stats))

func _material(kind: String) -> StandardMaterial3D:
	if _materials.has(kind):
		return _materials[kind]
	var colors := {
		"parking": Color(0.28, 0.29, 0.29),
		"parking_unpaved": Color(0.48, 0.43, 0.35),
		"customer_road": Color(0.25, 0.26, 0.27),
		"service_road": Color(0.34, 0.34, 0.30),
		"road": Color(0.26, 0.27, 0.28),
		"customer_path": Color(0.52, 0.50, 0.46),
		"path_unverified": Color(0.46, 0.43, 0.39),
		"plaza": Color(0.54, 0.52, 0.48)
	}
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colors.get(kind, Color(0.45, 0.43, 0.4))
	mat.roughness = 0.93
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[kind] = mat
	return mat

func _point(row: Array) -> Vector2:
	return Vector2(float(row[0]), -float(row[1]))

func _height(p: Vector2) -> float:
	var key := Vector2i(roundi(p.x * 1000.0), roundi(p.y * 1000.0))
	if not _height_cache.has(key):
		_height_cache[key] = _terrain.height_at(p.x, p.y)
	return float(_height_cache[key])

func _offset(kind: String) -> float:
	# Visual layer only: keep overlapping parking/roads/paths from z-fighting.
	if kind.begins_with("parking") or kind == "plaza":
		return 0.055
	if kind.ends_with("path") or kind.begins_with("path"):
		return 0.105
	return 0.08

func _triangle(a: Vector2, b: Vector2, c: Vector2, kind: String) -> void:
	if absf((b-a).cross(c-a)) < 0.00001:
		return
	var ha := _height(a)
	var hb := _height(b)
	var hc := _height(c)
	if not is_finite(ha) or not is_finite(hb) or not is_finite(hc):
		stats["skipped_triangles"] += 1
		return
	var mid := (a+b+c)/3.0
	var tile_x := floori(mid.x/TILE_M)
	var tile_z := floori(mid.y/TILE_M)
	var key := "%d:%d:%s" % [tile_x, tile_z, kind]
	var tile_origin := Vector3(tile_x*TILE_M,0.0,tile_z*TILE_M)
	if not _batches.has(key):
		_batches[key] = Batch.new()
	var batch: Batch = _batches[key]
	var off := _offset(kind)
	batch.vertices.append(Vector3(a.x,ha+off,a.y)-tile_origin)
	batch.vertices.append(Vector3(b.x,hb+off,b.y)-tile_origin)
	batch.vertices.append(Vector3(c.x,hc+off,c.y)-tile_origin)
	stats["triangles"] += 1

func _ribbon(raw: Array, width: float, kind: String) -> void:
	var points := PackedVector2Array()
	for row: Array in raw:
		var p := _point(row)
		if points.is_empty():
			points.append(p)
			continue
		var old := points[points.size()-1]
		var dist := old.distance_to(p)
		if dist < 0.005:
			continue
		var count := maxi(1, ceili(dist/SAMPLE_M))
		for i in range(1, count+1):
			points.append(old.lerp(p,float(i)/count))
	if points.size() < 2 or width <= 0.0:
		return
	var cross_count := maxi(1,ceili(width/SAMPLE_M))
	var prev := PackedVector2Array()
	for i in range(points.size()):
		var p := points[i]
		var d0 := (p-points[maxi(i-1,0)]).normalized()
		var d1 := (points[mini(i+1,points.size()-1)]-p).normalized()
		if d0.length_squared() == 0.0:
			d0 = d1
		if d1.length_squared() == 0.0:
			d1 = d0
		var n0 := Vector2(-d0.y,d0.x)
		var n1 := Vector2(-d1.y,d1.x)
		var miter := (n0+n1).normalized()
		if miter.length_squared() < 0.01:
			miter = n1
		var factor := minf(1.5,1.0/maxf(0.2,absf(miter.dot(n1))))
		var curr := PackedVector2Array()
		for j in range(cross_count+1):
			curr.append(p+miter*((float(j)/cross_count-0.5)*width*factor))
		if not prev.is_empty():
			for j in range(cross_count):
				_triangle(prev[j],curr[j],curr[j+1],kind)
				_triangle(prev[j],curr[j+1],prev[j+1],kind)
		prev = curr

func _polygon(raw: Array, kind: String) -> void:
	var ring := PackedVector2Array()
	for row: Array in raw:
		var p := _point(row)
		if ring.is_empty() or ring[ring.size()-1].distance_to(p)>0.001:
			ring.append(p)
	if ring.size()>2 and ring[0].distance_to(ring[ring.size()-1])<0.001:
		ring.remove_at(ring.size()-1)
	if ring.size()<3:
		return
	var tris := Geometry2D.triangulate_polygon(ring)
	for k in range(0,tris.size(),3):
		_triangle(ring[tris[k]],ring[tris[k+1]],ring[tris[k+2]],kind)
