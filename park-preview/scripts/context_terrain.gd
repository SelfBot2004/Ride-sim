extends Node3D
## EA 2021 1m native context crop; same global 2m sampler as base. Bare ground, no access claim.
const CHUNK_CELLS: int = 32
var min_x: float = -70.0
var max_x: float = 86.0
var min_z: float = -502.0
var max_z: float = -392.0
var spacing: float = 2.0
var width: int = 79
var depth: int = 56
var heights: PackedFloat32Array
var chunk_count: int = 0
var near_triangles: int = 0
var mid_triangles: int = 0
var far_triangles: int = 0
var terrain_ready: bool = false
var _material: Material

const PINNED: Dictionary = {
	"west": {"bounds": [-460.0, -392.0, -400.0, 604.0], "width": 31, "depth": 499, "sha": "0fe02ab01e8e7a2026e88295335a0d85fa2c72f25140653c5db57035e9e330a7"},
	"east": {"bounds": [560.0, -392.0, 636.0, 604.0], "width": 39, "depth": 499, "sha": "0511367b9e755883d5efacbba226b5f2466864f65b4cda32d18ecc9733053e9f"},
	"south": {"bounds": [-400.0, 600.0, 560.0, 604.0], "width": 481, "depth": 3, "sha": "f78453485ccf23da6a2e392184634dceda3640aa3552386968c72e8e8c9817e3"},
}

func initialize(base: Node3D, id: String) -> bool:
	if not PINNED.has(id):return false
	var pin:Dictionary=PINNED[id]
	var path := "res://data/context_terrain_meta.json"
	var data_path := "res://data/context_terrain_%s.bin"%id
	if not FileAccess.file_exists(path) or not FileAccess.file_exists(data_path):return false
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not m is Dictionary:return false
	if m.get("schema")!=1 or m.get("format")!="float32-le-row-major-x-fastest-z-south":return false
	if m.get("source_sha256")!="e6c7d5df8f5cba76b1cdee4a89b0fdd14292ed548be8b499dcbc35b615942302":return false
	if m.get("base_height_sha256")!="b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76":return false
	if m.get("origin_bng_odn_m")!=[477811.6840217991,480005.8051896143,23.0] or m.get("spacing_m")!=2.0:return false
	if FileAccess.get_sha256("res://data/terrain_heights.bin")!=m.get("base_height_sha256"):return false
	var row: Dictionary={}
	for r:Variant in m.get("rects",[]):
		if r is Dictionary and r.get("id")==id:row=r;break
	if row.get("bounds_xz")!=pin.bounds or row.get("height_width")!=pin.width or row.get("height_depth")!=pin.depth or row.get("height_sha256")!=pin.sha:return false
	min_x=pin.bounds[0];min_z=pin.bounds[1];max_x=pin.bounds[2];max_z=pin.bounds[3];width=pin.width;depth=pin.depth
	var b:=FileAccess.get_file_as_bytes(data_path)
	var sha:=HashingContext.new();sha.start(HashingContext.HASH_SHA256);sha.update(b)
	if b.size()!=width*depth*4 or sha.finish().hex_encode()!=pin.sha:return false
	heights=b.to_float32_array()
	for h:float in heights:
		if not is_finite(h):heights.clear();return false
	if id=="south":
		for ix:int in width:
			if float(base.call("height_at",min_x+ix*spacing,min_z))!=_h(ix,0):heights.clear();return false
	else:
		var seam_ix:int=width-1 if id=="west" else 0
		var seam_x:float=max_x if id=="west" else min_x
		for iz:int in range(497):
			if float(base.call("height_at",seam_x,min_z+iz*spacing))!=_h(seam_ix,iz):heights.clear();return false
	_material=base.get("_material") as Material
	if _material==null:_material=preload("res://scripts/authored_ground.gd").fallback()
	for z0:int in range(0,depth-1,CHUNK_CELLS):
		for x0:int in range(0,width-1,CHUNK_CELLS):
			_build_chunk(x0,z0,mini(CHUNK_CELLS,width-1-x0),mini(CHUNK_CELLS,depth-1-z0))
	terrain_ready=true
	print("CONTEXT_TERRAIN_READY ",id," ",chunk_count," chunks, ",near_triangles," triangles; historic DTM, no access claim")
	return true

func _h(ix: int, iz: int) -> float:
	return heights[iz * width + ix]

func height_at(x: float, z: float) -> float:
	if heights.is_empty() or not is_finite(x) or not is_finite(z) or x < min_x or x > max_x or z < min_z or z > max_z:
		return NAN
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
