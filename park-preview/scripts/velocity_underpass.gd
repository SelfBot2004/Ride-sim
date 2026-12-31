extends RefCounted
## Local game-only correction. Terrain triangles are clipped against the exact
## authored footway surface, not arbitrary cut-and-fill. Original survey and
## its height_at query remain untouched; no actual-world access claim.
const META := "res://data/velocity_underpass_meta.json"
const STATION_SHA := "67842a16c0cb6463f81f1b08b0ff69508ce84f4fa8f40f5b12866585a8485907"
const TERRAIN_SHA := "b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76"
const FLOOR_SHA := "b7827aed8a4218c94af1b1ad37b96d1581f4d49b5e310f3058e7f55f0870cbbc"
const SHELL_SHA := "f7ee277f3c0ba6c3a9476507317506ee5a4710cb9c3c86c4dec795a3078ad9bf"
const CHUNKS := {"160_160":"84ca20019a20865537e162b8101f19e96e920244db24cf279904124c0db01b07","160_192":"1406ba4ba309030505e4876fad38cc88525864391652698b6e6ae5aea7c11c60"}
var chunks:Dictionary={}
var floor_faces:PackedVector3Array
var shell_faces:PackedVector3Array
var installed:=false

func _read(path:String, expected:String, components:int)->PackedFloat32Array:
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=expected:return PackedFloat32Array()
	var buf:=FileAccess.get_file_as_bytes(path)
	if buf.is_empty() or buf.size()%(4*components)!=0:return PackedFloat32Array()
	var vals:=buf.to_float32_array()
	for f:float in vals:
		if not is_finite(f):return PackedFloat32Array()
	return vals

func _faces(vals:PackedFloat32Array)->PackedVector3Array:
	var a:=PackedVector3Array()
	a.resize(vals.size()/3)
	for i:int in a.size():a[i]=Vector3(vals[i*3],vals[i*3+1],vals[i*3+2])
	return a

func initialize()->bool:
	var meta:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not meta is Dictionary or not manifest is Dictionary:return false
	if meta.get("schema")!=1 or meta.get("source_station_sha256")!=STATION_SHA or meta.get("terrain_sha256")!=TERRAIN_SHA:return false
	if FileAccess.get_sha256("res://data/terrain_heights.bin")!=TERRAIN_SHA:return false
	var matched:=false
	for row:Dictionary in manifest.get("models",[]):
		if row.get("id")=="velocity_station" and row.get("asset_sha256")==STATION_SHA and ResourceLoader.exists(row.get("path",""),"PackedScene"):matched=true
	if not matched:return false
	var floorvals:=_read("res://data/velocity_underpass_floor.bin",FLOOR_SHA,9)
	var shellvals:=_read("res://data/velocity_underpass_shell.bin",SHELL_SHA,9)
	if floorvals.size()!=2384*9 or shellvals.size()!=80852*9:return false
	for key:String in CHUNKS:
		var vals:=_read("res://data/velocity_underpass_terrain_"+key+".bin",CHUNKS[key],18)
		if vals.is_empty():chunks.clear();return false
		chunks[key]=vals
	floor_faces=_faces(floorvals);shell_faces=_faces(shellvals)
	return true

func has_chunk(x0:int,z0:int)->bool:return chunks.has("%d_%d"%[x0,z0])

func _body(parent:Node3D,name:String,faces:PackedVector3Array,back:bool)->StaticBody3D:
	var body:=StaticBody3D.new()
	body.name=name;body.collision_layer=1;body.collision_mask=0
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=back;shape.set_faces(faces)
	var cs:=CollisionShape3D.new();cs.shape=shape;body.add_child(cs)
	parent.add_child(body)
	return body

func build_chunk(t:Node3D,x0:int,z0:int,mat:Material)->void:
	var vals:PackedFloat32Array=chunks["%d_%d"%[x0,z0]]
	var v:=PackedVector3Array();var n:=PackedVector3Array();var tangents:=PackedFloat32Array()
	v.resize(vals.size()/6);n.resize(v.size());tangents.resize(v.size()*4)
	for i:int in v.size():
		var j:=i*6
		v[i]=Vector3(vals[j],vals[j+1],vals[j+2])
		n[i]=Vector3(vals[j+3],vals[j+4],vals[j+5])
		var tangent:=Vector3(1.0,-n[i].x/n[i].y,0.0).normalized()
		tangents[4*i]=tangent.x;tangents[4*i+1]=tangent.y;tangents[4*i+2]=tangent.z;tangents[4*i+3]=-1
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v;arrays[Mesh.ARRAY_NORMAL]=n;arrays[Mesh.ARRAY_TANGENT]=tangents
	var mesh:=ArrayMesh.new();mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays);mesh.surface_set_material(0,mat)
	var body:=_body(t,"Ground_%d_%d"%[x0,z0],v,false)
	var visual:=MeshInstance3D.new();visual.name="TerrainVisual";visual.mesh=mesh;visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;body.add_child(visual)
	t.set("chunk_count",int(t.get("chunk_count"))+1)
	t.set("near_triangles",int(t.get("near_triangles"))+v.size()/3)
	t.set("mid_triangles",int(t.get("mid_triangles"))+v.size()/3)
	t.set("far_triangles",int(t.get("far_triangles"))+v.size()/3)

func install_corridor(t:Node3D)->void:
	_body(t,"VelocityAuthoredUnderpassFloor",floor_faces,false)
	_body(t,"VelocityAuthoredUnderpassShell",shell_faces,true)
	installed=true
	print("VELOCITY_UNDERPASS_EXACT_SOURCE",chunks.size()," terrain chunks, ",floor_faces.size()/3," floor triangles")
