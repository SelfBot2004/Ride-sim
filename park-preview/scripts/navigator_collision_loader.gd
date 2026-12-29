extends RefCounted
## Exact authored triangles from the original K33 Navigator R46 art.
## Static only. Does not enable ride access or invent any hardware movement.
const SOURCE_SHA := "573b8dfb81535bc0d14999a573e5072f9e56d94a2c0b5013e6e6e3ec95b091c4"
const SOURCE_COLLECTION := "R17 Navigator R46 isolated scenic art"
const GROUPS := ["static_gates","booth_shell","entrance_queue_floor","queue_rails_and_walls","perimeter_fences","boarding_deck","exit_ramp_floor","plaza_floor_held"]
static func install(asset_root: Node3D, bin_path: String, meta_path: String, include_held: bool=false) -> Dictionary:
	if not is_instance_valid(asset_root) or not asset_root.is_inside_tree():
		return {"ok":false,"reason":"Existing Navigator asset root must be in scene."}
	if asset_root.has_node("NavigatorAuthoredStaticCollision"):
		return {"ok":true,"already_installed":true}
	var file := FileAccess.open(bin_path,FileAccess.READ)
	if file == null or not FileAccess.file_exists(meta_path):
		return {"ok":false,"reason":"Missing exact collision payload/metadata."}
	var data: Variant=JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if not data is Dictionary or data.get("schema")!=1 or data.get("source_glb_sha256")!=SOURCE_SHA or data.get("source_collection")!=SOURCE_COLLECTION:
		return {"ok":false,"reason":"Source identity mismatch."}
	if FileAccess.get_sha256(bin_path)!=str(data.get("binary_sha256","")):
		return {"ok":false,"reason":"Collision payload hash mismatch."}
	var encoded:=file.get_buffer(file.get_length())
	if encoded.size()<13 or encoded.slice(0,4).get_string_from_ascii()!="NAVC":
		return {"ok":false,"reason":"Invalid collision magic."}
	var size:=encoded.decode_u32(4)
	var group_count:=encoded.decode_u32(8)
	if size>6000000 or size<=0 or group_count!=GROUPS.size() or not data.get("blocks") is Array or data["blocks"].size()!=group_count:
		return {"ok":false,"reason":"Invalid collision lengths or blocks."}
	var payload:=encoded.slice(12).decompress(size,FileAccess.COMPRESSION_DEFLATE)
	if payload.size()!=size:
		return {"ok":false,"reason":"Invalid compressed payload."}
	var previous_end:=0
	var names:Dictionary={}
	var stored:Array=[]
	for record:Dictionary in data["blocks"]:
		var id:=str(record.get("id",""))
		var off:=int(record.get("offset_bytes",-1))
		var count:=int(record.get("vertex_count",-1))
		if not GROUPS.has(id) or names.has(id) or off!=previous_end or count<=0 or count%3!=0 or int(record.get("triangle_count",-1))*3!=count or off+count*12>size:
			return {"ok":false,"reason":"Invalid collision block."}
		previous_end=off+count*12
		names[id]=true
		var verts:=PackedVector3Array()
		verts.resize(count)
		for i in range(count):
			var v:=Vector3(payload.decode_float(off+i*12),payload.decode_float(off+i*12+4),payload.decode_float(off+i*12+8))
			if not v.is_finite() or v.x < -55.0 or v.x > -8.0 or v.y < -1.0 or v.y > 15.0 or v.z < -74.0 or v.z > -22.0:
				return {"ok":false,"reason":"Invalid Navigator collision coordinate."}
			verts[i]=v
		if bool(record.get("enabled_default",false)) == (id=="plaza_floor_held"):
			return {"ok":false,"reason":"Unexpected collision default admission."}
		if id=="plaza_floor_held" and not include_held:
			continue
		stored.append([record,verts])
	if previous_end!=size:
		return {"ok":false,"reason":"Unexpected trailing collision bytes."}
	var container:=Node3D.new()
	container.name="NavigatorAuthoredStaticCollision"
	container.set_meta("source_sha",SOURCE_SHA)
	container.set_meta("actual_ride_access_approved",false)
	asset_root.add_child(container)
	var triangle_count:=0
	for item:Array in stored:
		var record:Dictionary=item[0]
		var verts:PackedVector3Array=item[1]
		var body:=StaticBody3D.new()
		body.name=str(record["id"])
		body.collision_layer=1
		body.collision_mask=0
		body.set_meta("source_object_count",record["source_objects"].size())
		body.set_meta("actual_ride_access_approved",false)
		var shape:=ConcavePolygonShape3D.new()
		shape.backface_collision=true
		shape.set_faces(verts)
		var cs:=CollisionShape3D.new()
		cs.shape=shape
		body.add_child(cs)
		container.add_child(body)
		triangle_count+=int(record["triangle_count"])
	return {"ok":true,"container":container,"body_count":stored.size(),"triangle_count":triangle_count,"held_enabled":include_held,"anchors":data["anchors"],"terrain_overlap":data["terrain_overlap"]}
