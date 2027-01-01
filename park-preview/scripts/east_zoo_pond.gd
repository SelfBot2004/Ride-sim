extends Node3D
## Independently mapped North-east mapped zoo pond. Visual-only historical
## water surface proxy; no depth, swim, access, or other physical behaviour.
const META:String="res://data/east_zoo_pond_meta.json"
const DATA:String="res://data/east_zoo_pond_mesh.json"
const SHA:String="df88a90a9d19ae05c9c5d7bf81152e99fff9be3bc4f39219d67606f4b4d00bdc"
const META_SHA:String="9f0041f38d24be23ec31fda1a49393c2c0d6f097f23e48061f5d828f24c2d802"
var source_area_m2:float=0.0
var source_proxy_odn_m:float=0.0
var display_bias_m:float=0.0
var visual:MeshInstance3D
var terrain_ref:Node3D

func initialize(t:Node3D)->bool:
	if not FileAccess.file_exists(META) or not FileAccess.file_exists(DATA):return false
	if FileAccess.get_sha256(META)!=META_SHA or FileAccess.get_sha256(DATA)!=SHA:return false
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string(META))
	var mesh_doc:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA))
	if not md is Dictionary or not mesh_doc is Dictionary:return false
	if md.get("schema")!=1 or mesh_doc.get("schema")!=1:return false
	var origin:Array=[477811.6840217991,480005.8051896143,23.0]
	if md.get("origin_bng_odn_m")!=origin or mesh_doc.get("origin_bng_odn_m")!=origin:return false
	if md.get("source_os_id")!="3978E5CE-72B8-4CD6-86AA-BB25D714FC4F" or mesh_doc.get("source_water_id")!=md.get("source_os_id"):return false
	if absf(float(md.get("historic_no_return_iou",0.0))-0.7927710843373494)>0.00000001 or int(md.get("historic_interior_valid_dsm_cells",-1))!=0:return false
	if md.get("source_ea_epoch")!="2021-04-18" or md.get("source_ea_polygon_id")!="P_10747":return false
	if md.get("source_os_edition")!="October 2026" or md.get("mesh_sha256")!=SHA:return false
	if md.get("source_dtm_sha256")!="e6c7d5df8f5cba76b1cdee4a89b0fdd14292ed548be8b499dcbc35b615942302":return false
	if FileAccess.get_sha256("res://data/terrain_heights.bin")!=md.get("preserved_base_ground_sha256"):return false
	if FileAccess.get_sha256("res://data/zoo_terrain_detail.bin")!=md.get("preserved_p10_detail_sha256"):return false
	if FileAccess.get_sha256("res://data/saki_lake_mesh.json")!=md.get("preserved_saki_lake_mesh_sha256"):return false
	# The source geometry overlap proof pins the actual admitted P10 models.
	# Their geometry must be re-audited if these records change later.
	if not FileAccess.file_exists("res://actual_assets/manifest.json"):return false
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary:return false
	var source_hashes:Dictionary={}
	for row:Dictionary in mf.get("models",[]):source_hashes[str(row.get("id"))]=str(row.get("asset_sha256"))
	for id:String in ["paving","water","vegetation","fences"]:
		if source_hashes.get(id)!=md.get("model_hashes",{}).get(id):return false
	var px:Variant=mesh_doc.get("vertices_xz");var inds:Variant=mesh_doc.get("indices")
	if not px is Array or not inds is Array or px.size()!=21 or inds.size()!=57:return false
	source_proxy_odn_m=float(mesh_doc.get("observed_median_proxy_odn_m",NAN))
	display_bias_m=float(mesh_doc.get("display_bias_m",NAN))
	var y:float=float(mesh_doc.get("render_level_local_y_m",NAN))
	if not is_finite(y) or absf(source_proxy_odn_m-21.966001510620117)>0.000002 or display_bias_m!=0.12 or absf(y-(source_proxy_odn_m+display_bias_m-23.0))>0.000001:return false
	if md.get("concordant_cells",0)!=272 or float(md.get("P10_water_plane_above_terrain_fraction",0.0))<0.90:return false
	var verts:=PackedVector3Array();var norms:=PackedVector3Array()
	for p:Variant in px:
		if not p is Array or p.size()!=2:return false
		var x:float=float(p[0]);var z:float=float(p[1])
		if not is_finite(x) or not is_finite(z) or x<294.0 or x>331.0 or z< -70.0 or z> -36.0:return false
		verts.append(Vector3(x,y,z));norms.append(Vector3.UP)
	var idx:=PackedInt32Array()
	for i:Variant in inds:
		var k:int=int(i)
		if k<0 or k>=verts.size() or float(k)!=float(i):return false
		idx.append(k)
	var area:float=0.0
	for i:int in range(0,idx.size(),3):
		var a:Vector3=verts[idx[i]];var b:Vector3=verts[idx[i+1]];var c:Vector3=verts[idx[i+2]]
		var twice:float=(b.x-a.x)*(c.z-a.z)-(b.z-a.z)*(c.x-a.x)
		if twice<=0.000001:return false
		area+=twice*0.5
	if absf(area-597.7720690826536)>0.01:return false
	source_area_m2=area
	var arrays:Array=[];arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=verts;arrays[Mesh.ARRAY_NORMAL]=norms;arrays[Mesh.ARRAY_INDEX]=idx
	var am:=ArrayMesh.new();am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	var mat:=StandardMaterial3D.new()
	# Original K33/P09 authored pond appearance, exact nominal GLTF values
	# converted from linear to sRGB for Godot StandardMaterial3D.
	mat.albedo_color=Color(0.04,0.16,0.18,1.0).linear_to_srgb()
	mat.metallic=0.03;mat.roughness=0.24
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	am.surface_set_material(0,mat)
	visual=MeshInstance3D.new();visual.name="MappedPondSurface"
	visual.mesh=am
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.visibility_range_end=180.0
	visual.visibility_range_end_margin=20.0
	visual.set_meta("source_water_id",md.get("source_os_id"))
	visual.set_meta("scope","Visual historical surface, estimated level; no collider or public access claim")
	add_child(visual)
	terrain_ref=t
	set_meta("attribution",str(md.get("source_os_licence"))+" "+str(md.get("source_ea_licence")))
	print("EAST_ZOO_POND_READY area=",source_area_m2," historical_Odn=",source_proxy_odn_m," visual bias=",display_bias_m)
	return true
