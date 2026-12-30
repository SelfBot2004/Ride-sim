extends Node3D
## Measured barn exterior in mapped Giraffes enclosure, no interior/access claim.
const DATA: String="res://data/giraffe_enclosure_barn_mesh.json"
const META: String="res://data/giraffe_enclosure_barn_meta.json"
const DATA_SHA: String="ed8777b26fe64d48030984fbc0a4ac10062aa94efaf954f0613f4cc3f99077fb"
const META_SHA: String="83b6dacf411e582e7a3c26dbcace90b715f2fe661353716c154837a2c8b157a5"
const TEX:String="res://data/giraffe_barn_wood_color.bin"
var visual:MeshInstance3D
var triangles:int=0
func initialize(t:Node3D)->bool:
	if not FileAccess.file_exists(DATA) or not FileAccess.file_exists(META):return false
	if FileAccess.get_sha256(DATA)!=DATA_SHA or FileAccess.get_sha256(META)!=META_SHA:return false
	var doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	if not doc is Dictionary or not md is Dictionary:return false
	if doc.get("schema")!=1 or md.get("schema")!=1 or md.get("mesh_sha256")!=DATA_SHA:return false
	if md.get("source_os_id")!="5159E384-5F2F-44B5-BDE6-DFF0232F8E75" or doc.get("source_os_id")!=md.get("source_os_id"):return false
	if md.get("origin_bng_odn_m")!=[477811.6840217991,480005.8051896143,23.0] or doc.get("origin_bng_odn_m")!=md.get("origin_bng_odn_m"):return false
	if md.get("source_ea_epoch")!="2021-04-18" or md.get("source_ea_polygon_id")!="P_10747":return false
	if md.get("roof_raw_fit_concordant_cells")!=247 or md.get("source_os_edition")!="October 2026":return false
	for pair:Array in [["res://data/terrain_heights.bin","preserved_base_ground_sha256"],["res://data/zoo_terrain_detail.bin","preserved_zoo_detail_sha256"],["res://data/saki_lake_mesh.json","preserved_saki_lake_sha256"],["res://data/east_zoo_pond_mesh.json","preserved_east_zoo_pond_sha256"]]:
		if FileAccess.get_sha256(pair[0])!=md.get(pair[1]):return false
	if not FileAccess.file_exists("res://actual_assets/manifest.json"):return false
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary:return false
	var hashes:Dictionary={}
	for row:Dictionary in mf.get("models",[]):hashes[str(row.get("id"))]=str(row.get("asset_sha256"))
	for id:String in ["paving","water","vegetation","fences"]:
		if hashes.get(id)!=md.get("model_hashes",{}).get(id):return false
	var surfaces:Variant=doc.get("surfaces")
	if not surfaces is Array or surfaces.size()!=15 or int(doc.get("triangles",0))!=1363:return false
	if not FileAccess.file_exists(TEX) or FileAccess.get_sha256(TEX)!=md.get("wood_texture_sha256"):return false
	var im:=Image.new()
	if im.load_png_from_buffer(FileAccess.get_file_as_bytes(TEX))!=OK or im.get_size()!=Vector2i(2048,2048):return false
	im.generate_mipmaps()
	var wood_texture:=ImageTexture.create_from_image(im)
	var mesh:=ArrayMesh.new()
	for surf:Dictionary in surfaces:
		var ps:Variant=surf.get("positions");var ns:Variant=surf.get("normals");var iseq:Variant=surf.get("indices")
		if not ps is Array or not ns is Array or not iseq is Array or ps.size()!=ns.size() or iseq.size()%3!=0:return false
		var verts:=PackedVector3Array();var norms:=PackedVector3Array();var idx:=PackedInt32Array();var texcoords:=PackedVector2Array()
		var uvdata:Variant=surf.get("uv")
		if not uvdata is Array or uvdata.size()!=ps.size():return false
		for j:int in range(ps.size()):
			var p:Array=ps[j];var n:Array=ns[j]
			var x:Vector3=Vector3(float(p[0]),float(p[1]),float(p[2]));var normal:Vector3=Vector3(float(n[0]),float(n[1]),float(n[2]))
			if not x.is_finite() or not normal.is_finite() or x.x<314.0 or x.x>334.3 or x.y< -0.4 or x.y>9.2 or x.z<30.5 or x.z>59.0:return false
			verts.append(x);norms.append(normal)
			var uv:Array=uvdata[j]
			if uv.size()!=2:return false
			texcoords.append(Vector2(float(uv[0]),float(uv[1])))
		for item:Variant in iseq:
			var i:int=int(item)
			if i<0 or i>=verts.size() or float(i)!=float(item):return false
			idx.append(i)
		var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_INDEX]=idx;arrays[Mesh.ARRAY_TEX_UV]=texcoords
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		var mat:=StandardMaterial3D.new();var color:Array=surf.get("base_color_linear",[])
		if color.size()!=4:return false
		mat.albedo_color=Color(float(color[0]),float(color[1]),float(color[2]),float(color[3])).linear_to_srgb()
		mat.roughness=float(surf.get("roughness",.84));mat.metallic=float(surf.get("metallic",0.0))
		if bool(surf.get("wood_texture",false)):
			mat.albedo_texture=wood_texture
			mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mat.cull_mode=BaseMaterial3D.CULL_DISABLED
		mesh.surface_set_material(mesh.get_surface_count()-1,mat);triangles+=idx.size()/3
	if triangles!=1363:return false
	visual=MeshInstance3D.new();visual.name="MeasuredBarnExterior";visual.mesh=mesh
	visual.visibility_range_end=180.0;visual.visibility_range_end_margin=20.0
	visual.set_meta("source_os_id",md["source_os_id"]);visual.set_meta("scope",md["asset_scope"])
	add_child(visual)
	set_meta("attribution",str(md["source_os_licence"])+" "+str(md["source_ea_licence"]))
	print("GIRAFFE_BARN_SURVEY_READY triangles=",triangles," measured exterior only")
	return true
