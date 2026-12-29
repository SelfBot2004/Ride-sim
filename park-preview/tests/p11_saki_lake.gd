extends SceneTree
var passed:int=0
var failed:int=0
func check(v:bool,msg:String)->void:
	if v:passed+=1
	else:failed+=1;push_error(msg)
func _initialize()->void:call_deferred("_run")

func _run()->void:
	var t:=Node3D.new();t.set_script(load("res://scripts/terrain.gd"));get_root().add_child(t)
	await physics_frame
	await physics_frame
	check(t.get("terrain_ready"),"Actual base terrain ready")
	check(t.get("chunk_count")==240 and t.get("near_triangles")==513024+(316 if t.get("_velocity_underpass")!=null else 0),"P10 terrain counts retained")
	check(t.get("_zoo_detail")!=null and t.get("_zoo_detail").get("chunk_count")==6,"P10 zoo detail pin retained")
	var lake:Node3D=t.get("_saki_lake")
	check(is_instance_valid(lake),"Mapped lake loaded")
	if not is_instance_valid(lake):quit(1);return
	var v:MeshInstance3D=lake.get_node_or_null("MappedLakeSurface") as MeshInstance3D
	check(v!=null and v.mesh!=null,"Actual visual mesh")
	check(lake.get_child_count()==1 and v.get_child_count()==0,"No new collision or physical behaviour")
	check(v.mesh.surface_get_array_len(0)==41 and v.mesh.surface_get_array_index_len(0)==123,"Exact constrained triangulation")
	check(absf(float(lake.get("source_area_m2"))-1836.8171)<0.01,"Mapped area including island hole")
	check(absf(float(lake.get("source_proxy_odn_m"))-27.73)<0.00001 and float(lake.get("display_bias_m"))==0.05,"Historical level + explicit visual bias")
	var arrays:Array=v.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var all_plane:bool=true
	var all_valid:bool=true
	for p:Vector3 in verts:
		all_plane=all_plane and absf(p.y-4.78)<0.000002
		all_valid=all_valid and p.is_finite() and p.x>216.0 and p.x<300.0 and p.z>415.0 and p.z<465.0
	check(all_plane and all_valid,"World-space measured elevation and bounds")
	var md:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/saki_lake_meta.json"))
	var rings:Array=md["rings_xz"]
	var hole:=PackedVector2Array()
	for p:Array in rings[1]:hole.append(Vector2(float(p[0]),float(p[1])))
	# Check actual loaded triangle centroids and no accidental fill of the hole at
	# 0.25m interior samples. Tolerance near float rounded boundary avoided.
	var bad:int=0
	for i:int in range(0,ids.size(),3):
		var a:Vector3=verts[ids[i]];var b:Vector3=verts[ids[i+1]];var c:Vector3=verts[ids[i+2]]
		var center:Vector3=(a+b+c)/3.0
		if Geometry2D.is_point_in_polygon(Vector2(center.x,center.z),hole):bad+=1
	check(bad==0,"Saki island hole not covered by triangle centroids")
	var mat:StandardMaterial3D=v.mesh.surface_get_material(0) as StandardMaterial3D
	var clr:Color=mat.albedo_color.srgb_to_linear()
	check(absf(clr.r-0.04)<0.00001 and absf(clr.g-0.16)<0.00001 and absf(clr.b-0.18)<0.00001 and absf(mat.roughness-.24)<0.00001,"Source pond material retained")
	# Actual physical terrain remains P10 across lake coordinates, no water collider.
	var state:PhysicsDirectSpaceState3D=t.get_world_3d().direct_space_state
	var tested:int=0;var maxerr:float=0;var missing:int=0
	for i:int in range(0,ids.size(),3):
		var p:Vector3=(verts[ids[i]]+verts[ids[i+1]]+verts[ids[i+2]])/3
		var h:float=float(t.call("height_at",p.x,p.z))
		var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,40,p.z),Vector3(p.x,-20,p.z),1)
		var hit:Dictionary=state.intersect_ray(q)
		if hit.is_empty():missing+=1;continue
		maxerr=maxf(maxerr,absf(float(hit.position.y)-h));tested+=1
	check(tested==41 and missing==0 and maxerr<0.002,"No collision change; actual terrain and height query match")
	check(v.visibility_range_end==180.0 and v.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Bounded mobile visual only")
	print("P11_SAKI_LAKE ",JSON.stringify({"passed":passed,"failed":failed,"ray_count":tested,"ray_max_error_m":maxerr,"area":lake.get("source_area_m2"),"plane_y":verts[0].y,"count":ids.size()/3}))
	quit(1 if failed else 0)
