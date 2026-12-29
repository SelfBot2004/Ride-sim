extends Node3D
## Historical EA bare-earth preview grid; no unsupported extrapolation.
## Godot axes: x east, y ODN-23, z south. 2m grid, 64m chunks.
const META_PATH: String = "res://data/terrain_meta.json"
const HEIGHT_PATH: String = "res://data/terrain_heights.bin"
const CHUNK_CELLS: int = 32
var min_x: float = -400.0
var max_x: float = 560.0
var min_z: float = -392.0
var max_z: float = 600.0
var spacing: float = 2.0
var width: int = 0
var depth: int = 0
var heights: PackedFloat32Array = PackedFloat32Array()
var chunk_count: int = 0
var near_triangles: int = 0
var mid_triangles: int = 0
var far_triangles: int = 0
var terrain_ready: bool = false
var _material: Material
var _north_extension: Node3D
var _context_extensions: Array[Node3D]=[]
var _holiday_extensions: Array[Node3D]=[]
var _velocity_underpass: RefCounted
var _zoo_detail: RefCounted
var _saki_lake: Node3D
var _east_zoo_pond: Node3D
var _giraffe_barn: Node3D

func _ready() -> void:
	if terrain_ready:
		return
	if not _load_height_grid():
		push_error("Terrain: invalid or missing source height grid. No geometry created.")
		return
	_material = preload("res://scripts/authored_ground.gd").create_material()
	if FileAccess.file_exists("res://data/zoo_terrain_detail_meta.json") and ResourceLoader.exists("res://scripts/zoo_terrain_detail.gd"):
		var detail:RefCounted=load("res://scripts/zoo_terrain_detail.gd").new()
		if detail.call("initialize",self):
			_zoo_detail=detail
	if FileAccess.file_exists("res://data/velocity_underpass_meta.json"):
		var underpass:RefCounted=preload("res://scripts/velocity_underpass.gd").new()
		if underpass.initialize():
			_velocity_underpass=underpass
	for z0: int in range(0, depth - 1, CHUNK_CELLS):
		for x0: int in range(0, width - 1, CHUNK_CELLS):
			_build_chunk(x0, z0, mini(CHUNK_CELLS, width - 1 - x0), mini(CHUNK_CELLS, depth - 1 - z0))
	if _velocity_underpass!=null:_velocity_underpass.install_corridor(self)
	terrain_ready = true
	if _zoo_detail!=null:
		print("ZOO_SURVEY_DETAIL_READY: ",_zoo_detail.get("chunk_count")," historical native-detail chunks")
	# Independent surveyed lake visual. No collision or terrain edits.
	if FileAccess.file_exists("res://data/saki_lake_mesh.json") and ResourceLoader.exists("res://scripts/saki_lake.gd"):
		var lake:=Node3D.new()
		lake.name="SakiMonkeyIslandLake"
		lake.set_script(load("res://scripts/saki_lake.gd"))
		if lake.call("initialize",self):
			_saki_lake=lake
			add_child(lake)
		else:lake.free()
	# OS-mapped north-east pond, independently supported by historical survey.
	if FileAccess.file_exists("res://data/east_zoo_pond_mesh.json") and ResourceLoader.exists("res://scripts/east_zoo_pond.gd"):
		var pond:=Node3D.new()
		pond.name="NorthEastMappedZooPond"
		pond.set_script(load("res://scripts/east_zoo_pond.gd"))
		if pond.call("initialize",self):
			_east_zoo_pond=pond
			add_child(pond)
		else:pond.free()
	# Surveyed external barn at the mapped giraffe enclosure. No public access or interior.
	if FileAccess.file_exists("res://data/giraffe_enclosure_barn_mesh.json") and ResourceLoader.exists("res://scripts/giraffe_enclosure_barn.gd"):
		var barn:=Node3D.new()
		barn.name="MappedGiraffeEnclosureBarn"
		barn.set_script(load("res://scripts/giraffe_enclosure_barn.gd"))
		if barn.call("initialize",self):
			_giraffe_barn=barn
			add_child(barn)
		else:barn.free()
	# Optional evidence-only terrain; fail closed to original bounds when absent or invalid.
	if FileAccess.file_exists("res://data/north_terrain_meta.json") and ResourceLoader.exists("res://scripts/north_terrain.gd"):
		var candidate := Node3D.new()
		candidate.name="NorthTerrainExtension"
		candidate.set_script(load("res://scripts/north_terrain.gd"))
		if candidate.call("initialize",self):
			_north_extension=candidate
			add_child(candidate)
		else:
			candidate.free()


	# Three pinned, non-overlapping historical survey strips. Mount as one unit.
	if FileAccess.file_exists("res://data/context_terrain_meta.json") and ResourceLoader.exists("res://scripts/context_terrain.gd"):
		var candidates:Array[Node3D]=[]
		for id:String in ["west","east","south"]:
			var candidate:=Node3D.new()
			candidate.name="ContextTerrain_"+id
			candidate.set_script(load("res://scripts/context_terrain.gd"))
			if not candidate.call("initialize",self,id):
				candidate.free()
				break
			candidates.append(candidate)
		var valid:bool=candidates.size()==3
		if valid:
			for z:float in [600.0,602.0,604.0]:
				valid=valid and float(candidates[0].call("height_at",-400.0,z))==float(candidates[2].call("height_at",-400.0,z))
				valid=valid and float(candidates[1].call("height_at",560.0,z))==float(candidates[2].call("height_at",560.0,z))
		if valid:
			_context_extensions=candidates
			for candidate:Node3D in candidates:add_child(candidate)
		else:
			for candidate:Node3D in candidates:candidate.free()

	_attach_holiday_terrain()

func _attach_holiday_terrain()->void:
	if not is_instance_valid(_north_extension) or _context_extensions.size()!=3:return
	if not FileAccess.file_exists("res://data/holiday_terrain_meta.json") or not ResourceLoader.exists("res://scripts/holiday_terrain.gd"):return
	var candidates:Dictionary={}
	for id:String in ["north_west","north_east","west"]:
		var candidate:=Node3D.new()
		candidate.name="HolidayTerrain_"+id
		candidate.set_script(load("res://scripts/holiday_terrain.gd"))
		if not candidate.call("initialize",self,id):
			candidate.free()
			break
		candidates[id]=candidate
	var valid:=candidates.size()==3
	if valid:
		# Every current terrain seam, exact float32 equality at the common lattice.
		for x:int in range(-460,-69,2):
			valid=valid and float(candidates.north_west.call("height_at",x,-392))==height_at(x,-392)
		for z:int in range(-502,-391,2):
			valid=valid and float(candidates.north_west.call("height_at",-70,z))==height_at(-70,z)
		for x:int in range(-70,87,2):
			valid=valid and float(candidates.north_east.call("height_at",x,-502))==height_at(x,-502)
		for z:int in range(-392,1,2):
			valid=valid and float(candidates.west.call("height_at",-460,z))==height_at(-460,z)
		for z:int in range(-960,-501,2):
			valid=valid and float(candidates.north_east.call("height_at",-70,z))==float(candidates.north_west.call("height_at",-70,z))
		for x:int in range(-640,-459,2):
			valid=valid and float(candidates.west.call("height_at",x,-392))==float(candidates.north_west.call("height_at",x,-392))
	if valid:
		for candidate:Node3D in candidates.values():
			candidate.call("build_verified")
			_holiday_extensions.append(candidate)
			add_child(candidate)
		print("HOLIDAY_TERRAIN_READY 465768 m2 historical bare earth; no new public access or caravan models")
	else:
		for candidate:Node3D in candidates.values():candidate.free()

func _load_height_grid() -> bool:
	var document: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_PATH))
	if not document is Dictionary:
		return false
	var md: Dictionary = document
	if md.get("format") != "float32-le-row-major-x-fastest-z-south":
		return false
	if md.get("source_sha256") != "e6c7d5df8f5cba76b1cdee4a89b0fdd14292ed548be8b499dcbc35b615942302":
		return false
	var origin: Array = md.get("origin_bng_odn_m", [])
	if origin.size() != 3 or absf(float(origin[0])-477811.6840217991)>0.00001 or absf(float(origin[1])-480005.8051896143)>0.00001 or float(origin[2]) != 23.0:
		return false
	width = int(md["width"]); depth = int(md["depth"])
	min_x = float(md["min_x"]); max_x = float(md["max_x"])
	min_z = float(md["min_z"]); max_z = float(md["max_z"])
	spacing = float(md["spacing_m"])
	if width != 481 or depth != 497 or spacing != 2.0 or min_x != -400.0 or max_x != 560.0 or min_z != -392.0 or max_z != 600.0:
		return false
	var raw: PackedByteArray = FileAccess.get_file_as_bytes(HEIGHT_PATH)
	if raw.size() != width * depth * 4:
		return false
	var sha: HashingContext = HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(raw)
	if sha.finish().hex_encode() != str(md.get("data_sha256","")):
		return false
	heights = raw.to_float32_array()
	for h: float in heights:
		if not is_finite(h):
			heights.clear()
			return false
	return true

func _h(ix: int, iz: int) -> float:
	return heights[iz * width + ix]

func height_at(x: float, z: float) -> float:
	if heights.is_empty() or not is_finite(x) or not is_finite(z):
		return NAN
	if x<min_x or x>max_x or z<min_z or z>max_z:
		if is_instance_valid(_north_extension):
			var n:float=float(_north_extension.call("height_at",x,z))
			if is_finite(n):return n
		for context:Node3D in _context_extensions:
			var h:float=float(context.call("height_at",x,z))
			if is_finite(h):return h
		for holiday:Node3D in _holiday_extensions:
			var h:float=float(holiday.call("height_at",x,z))
			if is_finite(h):return h
		return NAN
	if _zoo_detail!=null and _zoo_detail.call("contains",x,z):
		return float(_zoo_detail.call("height_at",x,z))
	return _base_height_at(x,z)

func _base_height_at(x:float,z:float)->float:
	if heights.is_empty() or not is_finite(x) or not is_finite(z) or x<min_x or x>max_x or z<min_z or z>max_z:return NAN
	var gx: float = (x - min_x) / spacing
	var gz: float = (z - min_z) / spacing
	var ix: int = clampi(floori(gx), 0, width - 2)
	var iz: int = clampi(floori(gz), 0, depth - 2)
	var fx: float = gx - ix
	var fz: float = gz - iz
	var a: float = _h(ix, iz); var b: float = _h(ix+1, iz)
	var c: float = _h(ix, iz+1); var d: float = _h(ix+1, iz+1)
	# NE-SW diagonal, same two triangles as base visual indices.
	if fx+fz <= 1.0:
		return a + (b-a)*fx + (c-a)*fz
	return d + (c-d)*(1.0-fx) + (b-d)*(1.0-fz)

func _dense_indices(cw: int, cd: int) -> PackedInt32Array:
	var ids := PackedInt32Array()
	ids.resize(cw * cd * 6)
	var stride: int = cw + 1
	var k: int = 0
	for z: int in cd:
		for x: int in cw:
			var a: int = z*stride+x; var b: int = a+1
			var c: int = a+stride; var d: int = c+1
			ids[k]=a; ids[k+1]=b; ids[k+2]=c
			ids[k+3]=b; ids[k+4]=d; ids[k+5]=c
			k+=6
	return ids

func _cross2(a: Vector2i,b: Vector2i,c: Vector2i) -> int:
	return (b.x-a.x)*(c.y-a.y)-(b.y-a.y)*(c.x-a.x)

func _triangulate_boundary(poly: Array[Vector2i], stride: int, result: PackedInt32Array) -> void:
	# Ear clipping of a convex rectangle with collinear edge vertices. Keep all
	# shared chunk edge segments in every LOD, avoiding cracks between LODs.
	var twice_area: int = 0
	for i: int in poly.size():
		var a: Vector2i=poly[i];var b: Vector2i=poly[(i+1)%poly.size()]
		twice_area += a.x*b.y-a.y*b.x
	while poly.size()>3:
		var removed: bool=false
		for i: int in poly.size():
			var a: Vector2i=poly[posmod(i-1,poly.size())]
			var b: Vector2i=poly[i]
			var c: Vector2i=poly[(i+1)%poly.size()]
			var cross: int=_cross2(a,b,c)
			if cross>0 and twice_area-cross>0:
				result.append(a.y*stride+a.x);result.append(b.y*stride+b.x);result.append(c.y*stride+c.x)
				poly.remove_at(i)
				twice_area-=cross
				removed=true
				break
		if not removed:
			push_error("Terrain LOD polygon could not be triangulated.")
			return
	for p: Vector2i in poly:
		result.append(p.y*stride+p.x)

func _lod_indices(cw: int, cd: int, step: int) -> PackedInt32Array:
	var result := PackedInt32Array()
	var stride: int=cw+1
	for z0: int in range(0,cd,step):
		var z1: int=mini(z0+step,cd)
		for x0: int in range(0,cw,step):
			var x1: int=mini(x0+step,cw)
			if x0>0 and x1<cw and z0>0 and z1<cd:
				var a: int=z0*stride+x0;var b: int=z0*stride+x1
				var c: int=z1*stride+x0;var d: int=z1*stride+x1
				result.append_array(PackedInt32Array([a,b,c,b,d,c]))
				continue
			var poly: Array[Vector2i]=[Vector2i(x0,z0)]
			if z0==0:
				for xx: int in range(x0+1,x1):
					poly.append(Vector2i(xx,z0))
			poly.append(Vector2i(x1,z0))
			if x1==cw:
				for zz: int in range(z0+1,z1):
					poly.append(Vector2i(x1,zz))
			poly.append(Vector2i(x1,z1))
			if z1==cd:
				for xx: int in range(x1-1,x0,-1):
					poly.append(Vector2i(xx,z1))
			poly.append(Vector2i(x0,z1))
			if x0==0:
				for zz: int in range(z1-1,z0,-1):
					poly.append(Vector2i(x0,zz))
			_triangulate_boundary(poly,stride,result)
	return result

func _build_chunk(x0: int,z0: int,cw: int,cd: int) -> void:
	if _velocity_underpass!=null and _velocity_underpass.has_chunk(x0,z0):
		_velocity_underpass.build_chunk(self,x0,z0,_material)
		return
	if _zoo_detail!=null and _zoo_detail.call("has_chunk",self,x0,z0,cw,cd):
		_zoo_detail.call("build_chunk",self,x0,z0,_material)
		return
	var stride: int=cw+1
	var n: int=stride*(cd+1)
	var verts:=PackedVector3Array();verts.resize(n)
	var norms:=PackedVector3Array();norms.resize(n)
	var tangents:=PackedFloat32Array();tangents.resize(n*4)
	var collision_heights:=PackedFloat32Array();collision_heights.resize(n)
	for iz: int in range(cd+1):
		for ix: int in range(cw+1):
			var gx: int=x0+ix;var gz: int=z0+iz
			var k: int=iz*stride+ix
			var h: float=_h(gx,gz)
			verts[k]=Vector3(ix*spacing,h,iz*spacing)
			collision_heights[k]=h/spacing
			var dx: float=(_h(mini(gx+1,width-1),gz)-_h(maxi(gx-1,0),gz))/((mini(gx+1,width-1)-maxi(gx-1,0))*spacing)
			var dz: float=(_h(gx,mini(gz+1,depth-1))-_h(gx,maxi(gz-1,0)))/((mini(gz+1,depth-1)-maxi(gz-1,0))*spacing)
			norms[k]=Vector3(-dx,1.0,-dz).normalized()
			var tangent:Vector3=Vector3(1.0,dx,0.0).normalized()
			tangents[k*4]=tangent.x;tangents[k*4+1]=tangent.y;tangents[k*4+2]=tangent.z;tangents[k*4+3]=-1.0
	var near: PackedInt32Array=_dense_indices(cw,cd)
	var mid: PackedInt32Array=_lod_indices(cw,cd,2)
	var far: PackedInt32Array=_lod_indices(cw,cd,4)
	var arrays: Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts
	arrays[Mesh.ARRAY_NORMAL]=norms
	arrays[Mesh.ARRAY_TANGENT]=tangents
	arrays[Mesh.ARRAY_INDEX]=near
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{4.0:mid,12.0:far})
	mesh.surface_set_material(0,_material)
	var chunk:=StaticBody3D.new()
	chunk.name="Ground_%d_%d"%[x0,z0]
	chunk.position=Vector3(min_x+x0*spacing,0,min_z+z0*spacing)
	chunk.collision_layer=1
	chunk.collision_mask=0
	var mi:=MeshInstance3D.new()
	mi.name="TerrainVisual";mi.mesh=mesh
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(mi)
	var shape:=HeightMapShape3D.new()
	shape.map_width=cw+1;shape.map_depth=cd+1;shape.map_data=collision_heights
	var cs:=CollisionShape3D.new()
	cs.name="TerrainCollision";cs.shape=shape
	cs.position=Vector3(cw*spacing*0.5,0,cd*spacing*0.5)
	# Uniform scale; height values pre-divided by spacing in collision_heights.
	cs.scale=Vector3.ONE*spacing
	chunk.add_child(cs)
	add_child(chunk)
	chunk_count+=1
	near_triangles+=near.size()/3
	mid_triangles+=mid.size()/3
	far_triangles+=far.size()/3
