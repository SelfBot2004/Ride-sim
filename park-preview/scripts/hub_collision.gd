extends RefCounted
## K33 source-face collision loader. No visual geometry is created. The caller
## supplies the manifest path; the binary must be beside it. Parent must have
## identity transform in the registered world. Held batches default disabled.
const SOURCE_SHA := "7fbb3cd6c8cde3de3be95afb8138a4d91030fe57e19dae094049c42a04d17c4e"
static func build(parent: Node3D, manifest_path: String, include_held: bool=false) -> Dictionary:
	var doc: Variant = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
	if not doc is Dictionary:
		return {"ok":false,"error":"Manifest missing or malformed"}
	var md: Dictionary=doc
	if md.get("schema")!="k33-godot-collision-triangles-v1" or md.get("source_blend_sha256")!=SOURCE_SHA:
		return {"ok":false,"error":"Unrecognized schema or source master"}
	var frame: Dictionary=md.get("coordinate_frame",{})
	if frame.get("axis_order")!=["east","up","south"] or frame.get("units")!="m":
		return {"ok":false,"error":"Coordinate frame mismatch"}
	var origin: Array=frame.get("origin_bng_odn_m",[])
	if origin.size()!=3 or absf(float(origin[0])-477811.6840217991)>.00001 or absf(float(origin[1])-480005.8051896143)>.00001 or float(origin[2])!=23.0:
		return {"ok":false,"error":"Registered park origin mismatch"}
	if not parent.global_transform.is_equal_approx(Transform3D.IDENTITY):
		return {"ok":false,"error":"Collision parent must retain identity registered world frame"}
	var path:=manifest_path.get_base_dir().path_join(str(md.get("binary_path","")))
	var raw:=FileAccess.get_file_as_bytes(path)
	var sha:=HashingContext.new()
	sha.start(HashingContext.HASH_SHA256)
	sha.update(raw)
	if raw.size()!=int(md.get("bytes",-1)) or sha.finish().hex_encode()!=str(md.get("sha256","")):
		return {"ok":false,"error":"Collision data checksum/size mismatch"}
	var stored:Array=[]
	var previous_end:=0
	var names:Dictionary={}
	for b in md.get("batches",[]):
		if not b is Dictionary:return {"ok":false,"error":"Invalid batch record"}
		var count:=int(b.get("vertex_count",-1))
		var off:=int(b.get("offset_bytes",-1))
		var id:=str(b.get("id",""))
		if id.is_empty() or names.has(id) or off!=previous_end or count<=0 or count%3!=0 or count/3!=int(b.get("triangle_count",-1)) or off+count*12>raw.size():
			return {"ok":false,"error":"Invalid collision block"}
		previous_end=off+count*12
		names[id]=true
		var coords:PackedFloat32Array=raw.slice(off,previous_end).to_float32_array()
		var faces:=PackedVector3Array()
		faces.resize(count)
		for i in range(count):
			var v:=Vector3(coords[i*3],coords[i*3+1],coords[i*3+2])
			if not v.is_finite():return {"ok":false,"error":"Non-finite vertices"}
			faces[i]=v
		if not bool(b.get("enabled_default",false)) and not include_held:continue
		stored.append([b,faces])
	if previous_end!=raw.size():return {"ok":false,"error":"Trailing unexpected binary bytes"}
	var container:=Node3D.new()
	container.name="HubAuthoredCollision"
	container.set_meta("source_master",SOURCE_SHA)
	container.set_meta("access_approved",false)
	parent.add_child(container)
	var count_tri:=0
	var count_bodies:=0
	for record in stored:
		var b:Dictionary=record[0]
		var faces:PackedVector3Array=record[1]
		var body:=StaticBody3D.new()
		body.name=str(b["id"])
		body.collision_layer=1
		body.collision_mask=0
		body.set_meta("source_objects",b["source_objects"])
		body.set_meta("default_candidate",b["enabled_default"])
		body.set_meta("actual_ride_access_approved",false)
		container.add_child(body)
		var cs:=CollisionShape3D.new()
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(faces)
		cs.shape=shape
		body.add_child(cs)
		count_tri+=faces.size()/3
		count_bodies+=1
	return {"ok":true,"container":container,"body_count":count_bodies,"triangle_count":count_tri,"held_enabled":include_held}
