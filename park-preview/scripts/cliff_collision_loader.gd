extends RefCounted
## Adds only exact authored source collision to the merged visual asset.
## Does not activate, move, or enable controls. asset_root local frame matches GLB coordinates.
static func install(asset_root:Node3D, collision_path:String) -> Dictionary:
	if not is_instance_valid(asset_root) or not asset_root.is_inside_tree():
		return {"ok":false,"reason":"asset root must be in scene"}
	if asset_root.has_node("CliffAuthoredStaticCollision"):
		return {"ok":true,"already_installed":true}
	var file:=FileAccess.open(collision_path,FileAccess.READ)
	if file==null:
		return {"ok":false,"reason":"missing collision file"}
	var encoded:=file.get_buffer(file.get_length())
	if encoded.size()<13 or encoded.slice(0,4).get_string_from_ascii()!="CFCL":
		return {"ok":false,"reason":"invalid magic"}
	var count:=encoded.decode_u32(4)
	var size:=encoded.decode_u32(8)
	if count!=73404 or size!=count*12 or count%3!=0:
		return {"ok":false,"reason":"invalid face count"}
	var payload:=encoded.slice(12).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if payload.size()!=size:
		return {"ok":false,"reason":"invalid compressed payload"}
	var vertices:=PackedVector3Array()
	vertices.resize(count)
	for i in count:
		var v:=Vector3(payload.decode_float(i*12),payload.decode_float(i*12+4),payload.decode_float(i*12+8))
		if not v.is_finite() or v.x < -40.0 or v.x > -18.0 or v.y < -1.0 or v.y > 9.0 or v.z < -200.0 or v.z > -173.0:
			return {"ok":false,"reason":"invalid collision coordinate"}
		vertices[i]=v
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(vertices)
	var body:=StaticBody3D.new()
	body.name="CliffAuthoredStaticCollision"
	body.collision_layer=1
	body.collision_mask=0
	var child:=CollisionShape3D.new()
	child.shape=shape
	body.add_child(child)
	asset_root.add_child(body)
	return {"ok":true,"triangles":count/3,"motion_enabled":false}
