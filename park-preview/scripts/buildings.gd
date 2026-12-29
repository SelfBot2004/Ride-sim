extends Node3D
## Footprint-respecting preview shells. The actual buildings' appearance and
## heights remain unverified; no interiors, mechanisms or real safety claims.

const DATA_PATH := "res://data/buildings.json"
const ZONE_SIZE := 64.0
const MAX_VISIBILITY := 320.0
const PALETTES := {
	"arrival_cream": [Color(0.78,0.72,0.58),Color(0.20,0.28,0.27),Color(0.42,0.26,0.19)],
	"arrival_sand": [Color(0.70,0.53,0.32),Color(0.29,0.20,0.13),Color(0.53,0.35,0.16)],
	"hub_white": [Color(0.87,0.88,0.88),Color(0.10,0.32,0.68),Color(0.10,0.36,0.74)],
	"mischief_dark": [Color(0.38,0.32,0.37),Color(0.13,0.14,0.16),Color(0.47,0.29,0.39)],
	"heritage_stone": [Color(0.62,0.57,0.43),Color(0.22,0.25,0.25),Color(0.48,0.40,0.30)],
	"diner_cream": [Color(0.88,0.80,0.62),Color(0.31,0.29,0.23),Color(0.55,0.29,0.22)],
	"shop_sand": [Color(0.72,0.61,0.42),Color(0.31,0.37,0.22),Color(0.39,0.31,0.22)],
	"zoo_green": [Color(0.51,0.53,0.35),Color(0.22,0.33,0.23),Color(0.37,0.34,0.24)],
	"riverside_cream": [Color(0.81,0.76,0.63),Color(0.28,0.33,0.34),Color(0.52,0.39,0.25)]
}
var terrain: Node3D
var zones: Dictionary = {}
var build_stats := {"shells":0,"solid":0,"canopy":0,"upper":0,"skipped":0,"triangles":0,"collision_triangles":0,"zones":0}
var material: StandardMaterial3D

func _ready() -> void:
	terrain = get_parent().get_node_or_null("Terrain") as Node3D
	if terrain == null or not terrain.has_method("height_at"):
		push_error("Preview Buildings: Terrain.height_at unavailable")
		return
	var content: Variant = JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
	if not content is Dictionary or not content.has("buildings"):
		push_error("Preview Buildings: invalid geometry JSON")
		return
	material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 0.86
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	for raw in content["buildings"]:
		_build_shell(raw)
	_emit_zones()
	set_meta("preview_only", true)
	set_meta("stats", build_stats.duplicate())
	print("BUILDINGS PREVIEW ",build_stats)

func _zone(center: Vector2) -> Dictionary:
	var k := Vector2i(floori(center.x / ZONE_SIZE), floori(center.y / ZONE_SIZE))
	if not zones.has(k):
		zones[k] = {
			"origin":Vector3((k.x+0.5)*ZONE_SIZE,0,(k.y+0.5)*ZONE_SIZE),
			"vertices":PackedVector3Array(), "normals":PackedVector3Array(),
			"colors":PackedColorArray(), "collision":PackedVector3Array(),
			"source_way_ids":PackedStringArray()
		}
	return zones[k]

func _triangle(zone: Dictionary, p: Vector3, q: Vector3, r: Vector3, n: Vector3, c: Color, collides := false) -> void:
	var a: Vector3 = p
	var b: Vector3 = q
	var cc: Vector3 = r
	if (b-a).cross(cc-a).length_squared() < 0.0000001:
		return
	# Godot front face is clockwise; explicit normal points outwards.
	if (b-a).cross(cc-a).dot(n) > 0.0:
		var swap := b
		b = cc
		cc = swap
	var offset: Vector3 = zone["origin"]
	var vertices: PackedVector3Array = zone["vertices"]
	var normals: PackedVector3Array = zone["normals"]
	var colors: PackedColorArray = zone["colors"]
	for v in [a,b,cc]:
		vertices.append(v-offset)
		normals.append(n)
		colors.append(c)
	zone["vertices"] = vertices
	zone["normals"] = normals
	zone["colors"] = colors
	if collides:
		var collisions: PackedVector3Array = zone["collision"]
		collisions.append(a-offset)
		collisions.append(b-offset)
		collisions.append(cc-offset)
		zone["collision"] = collisions

func _quad(zone: Dictionary, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, color: Color, collides := false) -> void:
	_triangle(zone,a,b,c,n,color,collides)
	_triangle(zone,a,c,d,n,color,collides)

func _p(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x,y,p.y)

func _height(p: Vector2) -> float:
	return float(terrain.call("height_at",p.x,p.y))

func _wall_face(zone: Dictionary,a: Vector2,b: Vector2,ba: float,bb: float,top: float,n: Vector3,c: Color,collides:bool) -> void:
	_quad(zone,_p(a,ba),_p(b,bb),_p(b,top),_p(a,top),n,c,collides)

func _detail_band(zone: Dictionary,a: Vector2,b: Vector2,low:float,high:float,n:Vector3,c:Color,offset:=0.016) -> void:
	if high<=low:return
	var shift:=Vector2(n.x,n.z)*offset
	_quad(zone,_p(a+shift,low),_p(b+shift,low),_p(b+shift,high),_p(a+shift,high),n,c,false)

func _build_shell(raw: Dictionary) -> void:
	var p := PackedVector2Array()
	var ground := PackedFloat32Array()
	for xy in raw.get("local_polygon_m",[]):
		p.append(Vector2(float(xy[0]),-float(xy[1])))
	if p.size()<3:
		build_stats["skipped"]+=1
		return
	# Reject triangulation failures rather than fill broken outlines with boxes.
	var tri: PackedInt32Array = Geometry2D.triangulate_polygon(p)
	if tri.size()<3:
		build_stats["skipped"]+=1
		return
	var signed_area := 0.0
	var center := Vector2.ZERO
	for i in range(p.size()):
		var j := (i+1)%p.size()
		signed_area += p[i].cross(p[j])
		center += p[i]
		var h := _height(p[i])
		if not is_finite(h):
			build_stats["skipped"]+=1
			return
		ground.append(h)
		# Sample edge interiors too; don't bridge missing terrain.
		var n := maxi(1,ceili(p[i].distance_to(p[j])/2.0))
		for s in range(1,n):
			if not is_finite(_height(p[i].lerp(p[j],float(s)/float(n)))):
				build_stats["skipped"]+=1
				return
	center /= p.size()
	# Check each triangulated interior (mean position may be outside a concave footprint).
	for i in range(0,tri.size(),3):
		var c := (p[tri[i]]+p[tri[i+1]]+p[tri[i+2]])/3.0
		if not is_finite(_height(c)):
			build_stats["skipped"]+=1
			return
	var heights := Array(ground)
	heights.sort()
	var mean_ground := float(heights[heights.size()/2])
	var top := maxf(mean_ground + float(raw["height_m"]),float(heights.back()) + 0.9)
	var mode := str(raw["mode"])
	var collision := mode=="solid" and bool(raw["collision"])
	var bottom := top - 0.24 if mode=="canopy" else (maxf(mean_ground+3.1,top-3.1) if mode=="upper" else mean_ground)
	var style: Array = PALETTES.get(str(raw["palette"]),PALETTES["zoo_green"])
	var wall: Color = style[0]
	var roof: Color = style[1]
	var trim: Color = style[2]
	var zone := _zone(center)
	var ids: PackedStringArray = zone["source_way_ids"]
	ids.append(str(raw["osm_way"]))
	zone["source_way_ids"] = ids
	for i in range(0,tri.size(),3):
		var a := p[tri[i]]
		var b := p[tri[i+1]]
		var c := p[tri[i+2]]
		_triangle(zone,_p(a,top),_p(b,top),_p(c,top),Vector3.UP,roof,collision)
		if mode!="solid":
			_triangle(zone,_p(a,bottom),_p(b,bottom),_p(c,bottom),Vector3.DOWN,trim,false)
	for i in range(p.size()):
		var j := (i+1)%p.size()
		var a := p[i]
		var b := p[j]
		var edge := b-a
		var edge_len := edge.length()
		if edge_len<0.02:continue
		var right:=Vector2(edge.y,-edge.x).normalized()
		if signed_area<0.0:right=-right
		var n:=Vector3(right.x,0,right.y)
		var lower_a:=float(ground[i])-0.12 if mode=="solid" else bottom
		var lower_b:=float(ground[j])-0.12 if mode=="solid" else bottom
		var shade:Color=wall.lerp(trim,0.055) if i%2==1 else wall
		# Sample solid wall footings every 2m on the same rendered terrain;
		# roof remains the exact triangulated footprint. This prevents long
		# irregular walls visibly floating above local terrain depressions.
		if mode == "solid":
			var steps := maxi(1,ceili(edge_len/2.0))
			for segment in range(steps):
				var v0 := a.lerp(b,float(segment)/float(steps))
				var v1 := a.lerp(b,float(segment+1)/float(steps))
				_wall_face(zone,v0,v1,_height(v0)-0.12,_height(v1)-0.12,top,n,shade,collision)
		else:
			_wall_face(zone,a,b,lower_a,lower_b,top,n,roof if mode=="canopy" else shade,collision)
		if mode!="canopy":
			_detail_band(zone,a,b,maxf(lower_a,lower_b)+0.08,minf(maxf(lower_a,lower_b)+0.34,top),n,trim)
		_detail_band(zone,a,b,maxf(minf(lower_a,lower_b),top-0.18),top,n,trim)
		# Recessed-looking colored panel windows; generic decor, no actual opening.
		# Limit repeats on long edges and don't fake entry gates on open canopies.
		if mode != "canopy" and edge_len>3.2 and top-maxf(lower_a,lower_b)>1.9:
			var count:=mini(12,maxi(1,floori(edge_len/3.5)))
			for w in range(count):
				var t0 := (float(w)+0.20)/float(count)
				var t1 := (float(w)+0.80)/float(count)
				var low := maxf(lower_a,lower_b)+0.95
				var high := minf(top-0.45,low+1.10)
				if high>low+0.25:
					var l := a.lerp(b,t0)
					var r := a.lerp(b,t1)
					_detail_band(zone,l,r,low-0.07,high+0.07,n,trim,0.020)
					_detail_band(zone,l.lerp(r,0.07),l.lerp(r,0.93),low,high,n,Color(0.18,0.28,0.31),0.028)
	if mode=="canopy":
		# Generic small support posts just inside corners, non-solid. Never fill
		# the whole entrance or mapped shelter with a blocking volume.
		for i in range(p.size()):
			var prev := p[(i+p.size()-1)%p.size()]
			var v := p[i]
			var nex := p[(i+1)%p.size()]
			var inward := ((prev-v).normalized()+(nex-v).normalized()).normalized()
			var at := v+inward*0.18
			if not Geometry2D.is_point_in_polygon(at,p):at=v
			var h := _height(at)
			if is_finite(h) and bottom>h+0.2:
				_make_post(zone,at,h,bottom,0.16,trim)
	build_stats["shells"]+=1
	build_stats[mode]+=1

func _make_post(zone:Dictionary,p:Vector2,lo:float,hi:float,size:float,c:Color) -> void:
	var corners := [p+Vector2(-size,-size),p+Vector2(size,-size),p+Vector2(size,size),p+Vector2(-size,size)]
	for i in range(4):
		var a:Vector2=corners[i]
		var b:Vector2=corners[(i+1)%4]
		var e:=b-a
		var n:=Vector3(e.y,0,-e.x).normalized()
		_wall_face(zone,a,b,lo,lo,hi,n,c,false)

func _emit_zones() -> void:
	for key in zones:
		var z: Dictionary = zones[key]
		var holder := Node3D.new()
		holder.name="Buildings_%d_%d" % [key.x,key.y]
		holder.position=z["origin"]
		holder.set_meta("source_way_ids",z["source_way_ids"])
		holder.set_meta("preview_shell_batch",true)
		add_child(holder)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=z["vertices"]
		arrays[Mesh.ARRAY_NORMAL]=z["normals"]
		arrays[Mesh.ARRAY_COLOR]=z["colors"]
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		mesh.surface_set_material(0,material)
		var mi:=MeshInstance3D.new()
		mi.mesh=mesh
		mi.visibility_range_end=MAX_VISIBILITY
		mi.visibility_range_end_margin=32.0
		mi.visibility_range_fade_mode=GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		holder.add_child(mi)
		var c:PackedVector3Array=z["collision"]
		if not c.is_empty():
			var body:=StaticBody3D.new()
			body.name="SolidShells"
			var shape:=ConcavePolygonShape3D.new()
			shape.backface_collision=true
			shape.set_faces(c)
			var cs:=CollisionShape3D.new()
			cs.shape=shape
			body.add_child(cs)
			holder.add_child(body)
			build_stats["collision_triangles"]+=c.size()/3
		var vv:PackedVector3Array=z["vertices"]
		build_stats["triangles"]+=vv.size()/3
	build_stats["zones"]=zones.size()
	# Drop temporary arrays: ArrayMesh and shape own their data.
	zones.clear()
