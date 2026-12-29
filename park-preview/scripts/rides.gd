extends Node3D
## TEMPORARY map-coverage visuals. Never as-built ride geometry or controls.
## Static ride forms have no collision bodies. All rails/supports/profile heights
## below are generated preview estimates; data retains mapped-source provenance.

const ZONE: float = 64.0
const EPS: float = 0.0001
var terrain: Node
var batches: Dictionary = {}
var materials: Dictionary = {}
var rendered_rides: int = 0
var skipped_rides: int = 0
var triangle_count: int = 0
var mesh_batch_count: int = 0

func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain")
	if terrain == null or not terrain.has_method("height_at"):
		push_error("Ride preview requires Terrain.height_at(x,z)")
		return
	var path := "res://data/rides.json"
	if not FileAccess.file_exists(path):
		push_error("Missing ride preview map data")
		return
	var record = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(record) != TYPE_DICTIONARY:
		push_error("Invalid ride preview map data")
		return
	for ride: Dictionary in record.get("rides", []):
		_build_ride(ride)
	_commit_batches()
	set_meta("ride_visuals_status", "TEMPORARY_PREVIEW_NO_COLLISION")
	set_meta("rendered_rides", rendered_rides)
	set_meta("triangle_count", triangle_count)
	set_meta("mesh_batch_count", mesh_batch_count)

func _height(x: float, z: float) -> float:
	return float(terrain.call("height_at", x, z))

func _map_position(pair: Array, rise: float = 0.0) -> Vector3:
	var x := float(pair[0])
	var z := -float(pair[1])
	var h := _height(x, z)
	return Vector3(x, h + rise, z)

func _finite(p: Vector3) -> bool:
	return is_finite(p.x) and is_finite(p.y) and is_finite(p.z)

func _get_batch(where: Vector3, color: Color, far: float = 250.0) -> Dictionary:
	var ix := int(floor(where.x / ZONE))
	var iz := int(floor(where.z / ZONE))
	var key := "%d,%d,%d" % [ix, iz, int(far)]
	if batches.has(key):
		var existing: Dictionary = batches[key]
		existing.color = color
		return existing
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b := {"builder": st, "origin": Vector3(ix * ZONE + ZONE / 2.0, 0, iz * ZONE + ZONE / 2.0), "color": color, "far": far, "count": 0}
	batches[key] = b
	return b

func _tri(batch: Dictionary, a: Vector3, b: Vector3, c: Vector3) -> void:
	if not _finite(a) or not _finite(b) or not _finite(c):
		return
	var normal := (c - a).cross(b - a).normalized()
	if normal.length_squared() < 0.01:
		return
	var st: SurfaceTool = batch.builder
	var origin: Vector3 = batch.origin
	for p: Vector3 in [a, b, c]:
		st.set_normal(normal)
		st.set_color(batch.color)
		st.add_vertex(p - origin)
	batch.count = int(batch.count) + 1
	triangle_count += 1

func _quad(batch: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_tri(batch, a, b, c)
	_tri(batch, a, c, d)

func _tube(a: Vector3, b: Vector3, radius: float, color: Color, sides: int = 6, far: float = 250.0, caps: bool = false) -> void:
	if not _finite(a) or not _finite(b):
		return
	var direction := b - a
	if direction.length_squared() < EPS:
		return
	direction = direction.normalized()
	var u := direction.cross(Vector3.UP)
	if u.length_squared() < 0.01:
		u = direction.cross(Vector3.RIGHT)
	u = u.normalized()
	var v := direction.cross(u).normalized()
	var batch := _get_batch((a + b) * 0.5, color, far)
	for j: int in range(sides):
		var alpha := TAU * j / sides
		var beta := TAU * (j + 1) / sides
		var p := radius * (cos(alpha) * u + sin(alpha) * v)
		var q := radius * (cos(beta) * u + sin(beta) * v)
		_quad(batch, a + p, a + q, b + q, b + p)
		if caps:
			_tri(batch, a, a + q, a + p)
			_tri(batch, b, b + p, b + q)

func _block(center: Vector3, dims: Vector3, axis: Vector3, color: Color, far: float = 250.0) -> void:
	if not _finite(center):
		return
	var u := axis.normalized() * dims.x * 0.5
	var w := Vector3(-axis.z, 0, axis.x).normalized() * dims.z * 0.5
	var v := Vector3.UP * dims.y * 0.5
	var p: Array[Vector3] = [center-u-v-w, center+u-v-w, center+u-v+w, center-u-v+w,
		center-u+v-w, center+u+v-w, center+u+v+w, center-u+v+w]
	var batch := _get_batch(center, color, far)
	for face: Array in [[0,1,2,3],[4,7,6,5],[0,4,5,1],[1,5,6,2],[2,6,7,3],[3,7,4,0]]:
		_quad(batch, p[face[0]], p[face[1]], p[face[2]], p[face[3]])

func _disc(center: Vector3, radius: float, depth: float, color: Color, sides: int = 12, far: float = 250.0) -> void:
	_tube(center - Vector3.UP * depth * 0.5, center + Vector3.UP * depth * 0.5, radius, color, sides, far, true)

func _support(top: Vector3, radius: float, color: Color, far: float = 250.0) -> void:
	var bottom := Vector3(top.x, _height(top.x, top.z), top.z)
	if _finite(bottom) and bottom.y < top.y:
		_tube(bottom, top, radius, color, 5, far)

func _outline(ride: Dictionary, color: Color) -> void:
	var points: Array = ride.footprint
	for i: int in range(points.size() - 1):
		var a := _map_position(points[i], 0.25)
		var b := _map_position(points[i+1], 0.25)
		_tube(a, b, 0.06, color, 4, 150.0)

func _label(ride: Dictionary, origin: Vector3) -> void:
	var label := Label3D.new()
	label.name = "TemporaryLabel_" + str(ride.id)
	label.text = str(ride.name) + "\nTEMPORARY"
	label.font_size = 52
	label.outline_size = 5
	label.pixel_size = 0.025
	label.modulate = Color(1.0, 0.96, 0.75, 1.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = origin + Vector3.UP * 2.2
	label.visibility_range_end = 125.0
	add_child(label)
	label.set_meta("preview_only", true)

func _resample(path: Array, spacing: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if path.size() < 2:
		return out
	var first := Vector2(float(path[0][0]), -float(path[0][1]))
	out.append(first)
	for i: int in range(1, path.size()):
		var end := Vector2(float(path[i][0]), -float(path[i][1]))
		var start := Vector2(float(path[i-1][0]), -float(path[i-1][1]))
		var count := int(ceil(start.distance_to(end) / spacing))
		for j: int in range(1, count + 1):
			out.append(start.lerp(end, float(j) / count))
	return out

func _coaster(ride: Dictionary, primary: Color, secondary: Color) -> void:
	var path: Array[Vector2] = _resample(ride.paths[0], 3.8)
	if path.size() < 3:
		return
	var chain: Array[float] = [0.0]
	for i: int in range(1, path.size()):
		chain.append(chain.back() + path[i].distance_to(path[i-1]))
	var length: float = chain.back()
	if length < EPS:
		return
	var profile: Array[Vector3] = []
	var max_height: float = float(ride.visual_height_m)
	# Artist-made smooth, continuous undulating placeholder, not derived from
	# chainage/elevation data. Nominal overall height is a visual scale hint.
	for i: int in range(path.size()):
		var t := chain[i] / length
		var rise := 2.0 + maxf(0.0, max_height-2.0) * pow(sin(PI * t), 2.0) * (0.55 + 0.45 * pow(sin(TAU * 2.0 * t + 0.9), 2.0))
		var q := path[i]
		profile.append(Vector3(q.x, _height(q.x,q.y) + rise, q.y))
	var prev_left := Vector3(NAN,NAN,NAN)
	var prev_right := prev_left
	var prev_mid := prev_left
	var next_support: float = 0.0
	for i: int in range(profile.size()):
		var p := profile[i]
		var along := path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]
		if not _finite(p) or along.length_squared() < EPS:
			prev_left = Vector3(NAN,NAN,NAN)
			prev_right = prev_left
			prev_mid = prev_left
			continue
		var side := Vector3(-along.y,0,along.x).normalized() * 0.58
		var left := p + side
		var right := p - side
		if _finite(prev_left):
			_tube(prev_left, left, 0.15, primary, 6, 300.0)
			_tube(prev_right, right, 0.15, primary, 6, 300.0)
			_tube(prev_mid - Vector3.UP * 0.28, p - Vector3.UP * 0.28, 0.19, primary.darkened(0.2), 6, 300.0)
		_tube(left, right, 0.075, secondary, 4, 300.0)
		if chain[i] >= next_support:
			_support(p - Vector3.UP * 0.3, 0.16, secondary, 300.0)
			next_support = chain[i] + 11.0
		prev_left = left
		prev_right = right
		prev_mid = p

func _track_strip(a: Vector3, b: Vector3, width: float, road: Color) -> void:
	if not _finite(a) or not _finite(b):
		return
	var delta := b-a
	var side := Vector3(-delta.z,0,delta.x)
	if side.length_squared() < EPS:
		return
	side = side.normalized()
	var batch := _get_batch((a+b)*0.5,road,180.0)
	_quad(batch, a+side*width*0.5, b+side*width*0.5, b-side*width*0.5, a-side*width*0.5)
	var lane: Color = Color(0.86,0.80,0.61)
	for offset: float in [-width/6.0,width/6.0]:
		_tube(a+side*offset+Vector3.UP*0.03,b+side*offset+Vector3.UP*0.03,0.035,lane,4,180.0)

func _kart(ride: Dictionary, primary: Color, secondary: Color) -> void:
	for r: int in range(ride.paths.size()):
		var pts: Array[Vector2] = _resample(ride.paths[r], 2.0)
		var bridge := r == 1
		var previous := Vector3(NAN,NAN,NAN)
		for i: int in range(pts.size()):
			var p := pts[i]
			# Mapped bridge is real; deck rise and lane width are visual estimates.
			var rise := 0.10 if not bridge else 0.1 + 3.5 * pow(sin(PI * float(i) / maxf(1,pts.size()-1)),2)
			var q := Vector3(p.x,_height(p.x,p.y)+rise,p.y)
			if _finite(previous):
				_track_strip(previous,q,4.8,primary)
			if bridge and i % 5 == 0:
				_support(q-Vector3.UP*0.15,0.11,secondary)
			previous=q

func _tower(origin: Vector3, height: float, rail: Color, frame: Color, swing: bool = false, junior: bool = false) -> void:
	var far := 220.0 if junior else 480.0
	var top := origin + Vector3.UP * height
	if swing or junior:
		_tube(origin,top,0.65 if swing else 0.28,frame,10,far)
		_disc(top-Vector3.UP*0.25,1.35 if swing else 0.65,0.75,rail,10,far)
		if swing:
			var carriage := origin + Vector3.UP * height * 0.76
			_disc(carriage,3.6,0.65,rail,12,far)
			for i: int in range(14):
				var theta := TAU*i/14.0
				var radial := Vector3(cos(theta),0,sin(theta))
				var root := carriage + radial*3.4
				var chair := carriage + radial*7.0 - Vector3.UP*3.7
				_tube(root,chair,0.035,frame,4,far)
				_block(chair,Vector3(0.75,0.2,0.55),radial,rail,far)
		else:
			_block(origin+Vector3.UP*1.6,Vector3(2.2,1.0,0.9),Vector3.RIGHT,rail,far)
		return
	# Four-column skeletal silhouette with alternating red/cream highlights.
	var w := 2.5
	var count := int(ceil(height/4.0))
	for a: Vector3 in [Vector3(-w,0,-w),Vector3(w,0,-w),Vector3(w,0,w),Vector3(-w,0,w)]:
		for j: int in range(count):
			var y0 := minf(height,j*4.0)
			var y1 := minf(height,(j+1)*4.0)
			_tube(origin+a+Vector3.UP*y0,origin+a+Vector3.UP*y1,0.15,rail if j < 4 and j%2==0 else frame,6,far)
	for j: int in range(count):
		var y0 := minf(height,j*4.0)
		var y1 := minf(height,(j+1)*4.0)
		var base := origin+Vector3.UP*y0
		var upper := origin+Vector3.UP*y1
		var corners: Array[Vector3] = [Vector3(-w,0,-w),Vector3(w,0,-w),Vector3(w,0,w),Vector3(-w,0,w)]
		for k: int in range(4):
			_tube(base+corners[k],base+corners[(k+1)%4],0.09,frame,4,far)
			_tube(base+corners[k],upper+corners[(k+1)%4],0.07,frame,4,far)
	_disc(origin+Vector3.UP*1.0,3.35,0.65,rail,12,far)
	_disc(top,3.3,0.5,frame,12,far)

func _disk(origin: Vector3, axis: Vector3, length: float, rise: float, rail: Color, support: Color, tug: bool = false) -> void:
	var side := Vector3(-axis.z,0,axis.x)
	var previous := Vector3(NAN,NAN,NAN)
	for i: int in range(33):
		var t := -1.0+2.0*i/32.0
		var p := origin + axis*t*length*0.5 + Vector3.UP*(0.7+rise*t*t)
		# Never fabricate a rail passing below the surveyed ground.
		p.y=maxf(p.y,_height(p.x,p.z)+0.7)
		if _finite(previous):
			for off: float in [-0.6,0.6]:
				_tube(previous + side*off,p+side*off,0.13,rail,6,280.0)
		_tube(p-side*0.75,p+side*0.75,0.07,support,4,280.0)
		if i % 4 == 0:
			_support(p-Vector3.UP*0.2,0.15,support,280.0)
		previous=p
	if tug:
		_block(origin+Vector3.UP*1.45,Vector3(4.0,0.8,2.0),axis,rail)
	else:
		_disc(origin+Vector3.UP*1.15,4.2,0.55,support,16,280.0)
		for j: int in range(20):
			var theta := TAU*j/20
			var radial := Vector3(cos(theta),0,sin(theta))
			_block(origin+radial*3.6+Vector3.UP*1.75,Vector3(0.55,0.72,0.45),radial,rail,280.0)

func _ship(origin: Vector3, axis: Vector3, h: float, rail: Color, frame: Color) -> void:
	var side := Vector3(-axis.z,0,axis.x)
	for q: float in [-1.0,1.0]:
		var apex := origin+side*q*1.3+Vector3.UP*h
		for x: float in [-1.0,1.0]:
			var p := origin+side*q*1.8+axis*x*3.4
			p.y=_height(p.x,p.z)
			_tube(p,apex,0.14,frame)
		_tube(apex,origin+side*q*1.1+Vector3.UP*1.5,0.08,frame)
	_block(origin+Vector3.UP*1.3,Vector3(5.4,0.75,1.8),axis,rail)
	for z: float in [-1.0,1.0]:
		_block(origin+side*z*0.75+Vector3.UP*1.9,Vector3(4.4,0.28,0.13),axis,frame)

func _carousel(origin: Vector3, height: float, rail: Color, frame: Color, radius: float) -> void:
	_disc(origin+Vector3.UP*0.18,radius,0.3,frame,16)
	_tube(origin,origin+Vector3.UP*height,0.22,frame)
	_disc(origin+Vector3.UP*height,radius*0.75,0.25,rail,12)
	for i: int in range(8):
		var a := TAU*i/8
		var radial := Vector3(cos(a),0,sin(a))
		var p := origin+radial*radius*0.7+Vector3.UP*1.1
		_tube(origin+Vector3.UP*height+radial*radius*0.65,p,0.04,frame,4)
		_block(p,Vector3(0.8,0.45,0.7),radial,rail)

func _hero_outline(origin: Vector3, axis: Vector3, height: float, rail: Color, frame: Color) -> void:
	# A clearly temporary spiral-lift landmark only; not a fabricated full track.
	var top := origin + Vector3.UP * height
	_tube(origin,top,0.48,frame,8,300.0)
	var previous := Vector3(NAN,NAN,NAN)
	var side := Vector3(-axis.z,0,axis.x)
	for i: int in range(73):
		var t := float(i)/72.0
		var v := cos(TAU*3*t)*axis + sin(TAU*3*t)*side
		var p := origin + Vector3.UP*(1.0+t*(height-1.0)) + v*3.0
		if _finite(previous):
			_tube(previous,p,0.21,rail,6,300.0)
		if i%12==0:
			_tube(origin+Vector3.UP*(p.y-origin.y),p,0.11,frame,5,300.0)
		previous=p

func _build_ride(ride: Dictionary) -> void:
	var origin := _map_position(ride.center)
	if not _finite(origin):
		skipped_rides += 1
		return
	var color := Color.from_string(str(ride.primary_color),Color.GRAY)
	var support := Color.from_string(str(ride.secondary_color),Color.DIM_GRAY)
	var axis := Vector3(float(ride.axis[0]),0,-float(ride.axis[1])).normalized()
	var h := float(ride.visual_height_m)
	_outline(ride,color)
	match str(ride.kind):
		"coaster": _coaster(ride,color,support)
		"kart": _kart(ride,color,support)
		"drop-tower": _tower(origin,h,color,support)
		"swing-tower": _tower(origin,h,color,support,true)
		"junior-tower": _tower(origin,h,color,support,false,true)
		"disk": _disk(origin,axis,32.0,h-0.7,color,support)
		"tug": _disk(origin,axis,8.0,h-0.7,color,support,true)
		"ship": _ship(origin,axis,h,color,support)
		"carousel": _carousel(origin,h,color,support,3.0)
		"hero-outline": _hero_outline(origin,axis,h,color,support)
		_: pass # footprint/water only; no invented structures.
	_label(ride,origin)
	rendered_rides += 1

func _commit_batches() -> void:
	for key: String in batches.keys():
		var batch: Dictionary = batches[key]
		if int(batch.count) == 0:
			continue
		var st: SurfaceTool = batch.builder
		var mat_key := "shared_ride_vertex_color"
		if not materials.has(mat_key):
			var m := StandardMaterial3D.new()
			m.albedo_color = Color.WHITE
			m.vertex_color_use_as_albedo = true
			m.roughness = 0.82
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			materials[mat_key] = m
		st.set_material(materials[mat_key])
		var mesh := st.commit()
		var instance := MeshInstance3D.new()
		instance.name = "PreviewRideBatch_" + str(mesh_batch_count)
		instance.mesh = mesh
		instance.position = batch.origin
		instance.visibility_range_end = float(batch.far)
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.set_meta("preview_only",true)
		add_child(instance)
		mesh_batch_count += 1
	batches.clear()
