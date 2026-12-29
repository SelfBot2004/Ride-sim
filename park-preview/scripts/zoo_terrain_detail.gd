extends RefCounted
## Optional locally refined historical EA ground for the zoo incline.
## No terrain displacement beyond native 1m bilinear DTM samples; shared
## outer edges and original coarse vertices stay exactly on P09 terrain.
const MIN_X:float=112.0
const MAX_X:float=304.0
const MIN_Z:float=120.0
const MAX_Z:float=248.0
const W:int=193
const D:int=129
const SHA:String="09a4f4c81c1312be866498c3cab17701a9fde617a19224d922d069fefb8a7667"
const META:String="res://data/zoo_terrain_detail_meta.json"
const DATA:String="res://data/zoo_terrain_detail.bin"
var heights:PackedFloat32Array=PackedFloat32Array()
var chunk_count:int=0
var near_triangles:int=0
var mid_triangles:int=0
var far_triangles:int=0

func initialize(t:Node3D)->bool:
	if not FileAccess.file_exists(META) or not FileAccess.file_exists(DATA):return false
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	if not parsed is Dictionary:return false
	var d:Dictionary=parsed
	if d.get("schema")!=1 or d.get("format")!="float32-le-row-major-x-fastest-z-south":return false
	if d.get("bounds_xz")!=[112.0,120.0,304.0,248.0] or d.get("width")!=W or d.get("depth")!=D or d.get("spacing_m")!=1:return false
	if d.get("source_sha256")!="e6c7d5df8f5cba76b1cdee4a89b0fdd14292ed548be8b499dcbc35b615942302" or d.get("source_survey_date")!="2021-04-18":return false
	if d.get("origin_bng_odn_m")!=[477811.6840217991,480005.8051896143,23.0] or d.get("terrain_sha256")!="b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76":return false
	# Protected source meshes were checked against these exact P09 hashes.
	# A later incompatible geometry change leaves the fine grid disabled.
	if not FileAccess.file_exists("res://actual_assets/manifest.json"):return false
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not m is Dictionary or not d.get("model_hashes") is Dictionary:return false
	var hashes:Dictionary={}
	for row:Dictionary in m.get("models",[]):hashes[str(row.get("id"))]=str(row.get("asset_sha256"))
	for id:String in d["model_hashes"]:
		if hashes.get(id)!=d["model_hashes"][id]:return false
	if d["model_hashes"].size()!=4:return false
	if FileAccess.get_sha256("res://data/park_map_data.json")!=str(d.get("map_data_sha256")):return false
	if FileAccess.get_sha256("res://data/terrain_surface/authored_surface_mask.bin")!=str(d.get("surface_mask_sha256")):return false
	var raw:PackedByteArray=FileAccess.get_file_as_bytes(DATA)
	if raw.size()!=W*D*4 or d.get("data_sha256")!=SHA or FileAccess.get_sha256(DATA)!=SHA:return false
	heights=raw.to_float32_array()
	for h:float in heights:
		if not is_finite(h):heights.clear();return false
	# Verify each original 2m vertex and outer seam against the loaded primary
	# grid, before the terrain dispatch begins referring to this detail object.
	for iz:int in D:
		for ix:int in W:
			if (ix%2==0 and iz%2==0) or ix==0 or ix==W-1 or iz==0 or iz==D-1:
				var old:float=float(t.call("_base_height_at",MIN_X+ix,MIN_Z+iz))
				# Godot computes intermediate seam floats with a different
				# float32 round-off; exact stored coarse floats and <1e-6m edges.
				if not is_finite(old) or absf(old-_h(ix,iz))>0.000001:heights.clear();return false
	return true

func _h(ix:int,iz:int)->float:
	return heights[iz*W+ix]

func contains(x:float,z:float)->bool:
	return not heights.is_empty() and x>=MIN_X and x<=MAX_X and z>=MIN_Z and z<=MAX_Z

func height_at(x:float,z:float)->float:
	if not contains(x,z):return NAN
	var gx:float=x-MIN_X;var gz:float=z-MIN_Z
	var ix:int=clampi(floori(gx),0,W-2);var iz:int=clampi(floori(gz),0,D-2)
	var fx:float=gx-ix;var fz:float=gz-iz
	var a:float=_h(ix,iz);var b:float=_h(ix+1,iz);var c:float=_h(ix,iz+1);var d:float=_h(ix+1,iz+1)
	if fx+fz<=1.0:return a+(b-a)*fx+(c-a)*fz
	return d+(c-d)*(1.0-fx)+(b-d)*(1.0-fz)

func has_chunk(t:Node3D,x0:int,z0:int,cw:int,cd:int)->bool:
	var x:float=float(t.get("min_x"))+x0*2.0
	var z:float=float(t.get("min_z"))+z0*2.0
	return cw==32 and cd==32 and contains(x,z) and contains(x+64,z+64)

func _coarse_slope(t:Node3D,x:float,z:float)->Vector2:
	# Evaluate the original P09 finite differences at a 2m coarse node.
	var xa:float=float(t.call("_base_height_at",x-2,z));var xb:float=float(t.call("_base_height_at",x+2,z))
	var za:float=float(t.call("_base_height_at",x,z-2));var zb:float=float(t.call("_base_height_at",x,z+2))
	return Vector2((xb-xa)*0.25,(zb-za)*0.25)

func _slopes(t:Node3D,ix:int,iz:int)->Vector2:
	# Shared perimeter normals use the original gradients; interpolate between
	# original edge endpoints at odd nodes to avoid a hard shading seam.
	if ix==0 or ix==W-1 or iz==0 or iz==D-1:
		var x:float=MIN_X+ix;var z:float=MIN_Z+iz
		if ix%2==0 and iz%2==0:return _coarse_slope(t,x,z)
		if ix%2==1:return (_coarse_slope(t,x-1,z)+_coarse_slope(t,x+1,z))*0.5
		return (_coarse_slope(t,x,z-1)+_coarse_slope(t,x,z+1))*0.5
	return Vector2((_h(ix+1,iz)-_h(ix-1,iz))*0.5,(_h(ix,iz+1)-_h(ix,iz-1))*0.5)

func build_chunk(t:Node3D,x0:int,z0:int,mat:Material)->void:
	# A single 64m chunk replaces its old counterpart (not stacked over it).
	# Interior 1m near mesh, original 4m/8m LOD sampling with all edge nodes.
	const CELLS:int=64
	const STRIDE:int=65
	const COUNT:int=4225
	var x:float=float(t.get("min_x"))+x0*2.0
	var z:float=float(t.get("min_z"))+z0*2.0
	var gx0:int=int(x-MIN_X);var gz0:int=int(z-MIN_Z)
	var verts:=PackedVector3Array();verts.resize(COUNT)
	var norms:=PackedVector3Array();norms.resize(COUNT)
	var tangents:=PackedFloat32Array();tangents.resize(COUNT*4)
	var collision:=PackedFloat32Array();collision.resize(COUNT)
	for iz:int in STRIDE:
		for ix:int in STRIDE:
			var gx:int=gx0+ix;var gz:int=gz0+iz
			var k:int=iz*STRIDE+ix
			var h:float=_h(gx,gz)
			verts[k]=Vector3(ix,h,iz);collision[k]=h
			var slope:Vector2=_slopes(t,gx,gz)
			norms[k]=Vector3(-slope.x,1,-slope.y).normalized()
			var tangent:Vector3=Vector3(1,slope.x,0).normalized()
			tangents[k*4]=tangent.x;tangents[k*4+1]=tangent.y;tangents[k*4+2]=tangent.z;tangents[k*4+3]=-1.0
	var near:PackedInt32Array=t.call("_dense_indices",CELLS,CELLS)
	var mid:PackedInt32Array=t.call("_lod_indices",CELLS,CELLS,4)
	var far:PackedInt32Array=t.call("_lod_indices",CELLS,CELLS,8)
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_TANGENT]=tangents;arrays[Mesh.ARRAY_INDEX]=near
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{4.0:mid,12.0:far})
	mesh.surface_set_material(0,mat)
	var chunk:=StaticBody3D.new();chunk.name="Ground_%d_%d"%[x0,z0]
	chunk.position=Vector3(x,0,z);chunk.collision_layer=1;chunk.collision_mask=0
	var visual:=MeshInstance3D.new();visual.name="TerrainVisual";visual.mesh=mesh
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.add_child(visual)
	var shape:=HeightMapShape3D.new();shape.map_width=STRIDE;shape.map_depth=STRIDE;shape.map_data=collision
	var cs:=CollisionShape3D.new();cs.name="TerrainCollision";cs.shape=shape
	cs.position=Vector3(32,0,32)
	chunk.add_child(cs);t.add_child(chunk)
	chunk_count+=1;near_triangles+=near.size()/3;mid_triangles+=mid.size()/3;far_triangles+=far.size()/3
	t.set("chunk_count",int(t.get("chunk_count"))+1)
	t.set("near_triangles",int(t.get("near_triangles"))+near.size()/3)
	t.set("mid_triangles",int(t.get("mid_triangles"))+mid.size()/3)
	t.set("far_triangles",int(t.get("far_triangles"))+far.size()/3)
