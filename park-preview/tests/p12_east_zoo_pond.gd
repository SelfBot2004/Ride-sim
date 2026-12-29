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
	check(t.get("terrain_ready"),"Actual terrain ready")
	check(t.get("chunk_count")==240 and t.get("near_triangles")==513024+(316 if t.get("_velocity_underpass")!=null else 0),"P10 terrain counts unchanged")
	check(t.get("_zoo_detail")!=null and t.get("_zoo_detail").get("chunk_count")==6,"P10 zoo detail retained")
	check(is_instance_valid(t.get("_saki_lake")) and absf(float(t.get("_saki_lake").get("source_area_m2"))-1836.817119)<0.01,"P11 Saki lake retained")
	var pond:Node3D=t.get("_east_zoo_pond")
	check(is_instance_valid(pond),"Mapped pond admission")
	if not is_instance_valid(pond):quit(1);return
	var v:MeshInstance3D=pond.get_node_or_null("MappedPondSurface") as MeshInstance3D
	check(v!=null and v.mesh!=null,"Actual native mapped polygon mesh")
	check(pond.get_child_count()==1 and v.get_child_count()==0,"No collider/new physical access")
	check(v.mesh.surface_get_array_len(0)==21 and v.mesh.surface_get_array_index_len(0)==57,"Exact triangulation")
	check(absf(float(pond.get("source_area_m2"))-597.772069)<0.01,"Exact mapped area")
	check(absf(float(pond.get("source_proxy_odn_m"))-21.9660015)<0.00001 and float(pond.get("display_bias_m"))==0.12,"Explicit historical measured proxy and display bias")
	var arrays:Array=v.mesh.surface_get_arrays(0)
	var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var ids:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
	var all_plane:bool=true;var all_valid:bool=true
	for p:Vector3 in verts:
		all_plane=all_plane and absf(p.y-(-0.913998489))<0.000002
		all_valid=all_valid and p.is_finite() and p.x>=294.0 and p.x<=331.0 and p.z>=-70.0 and p.z<=-36.0
	check(all_plane and all_valid,"Observed geographic footprint and elevation retained")
	var mat:StandardMaterial3D=v.mesh.surface_get_material(0) as StandardMaterial3D
	var clr:Color=mat.albedo_color.srgb_to_linear()
	check(absf(clr.r-.04)<.00001 and absf(clr.g-.16)<.00001 and absf(clr.b-.18)<.00001 and absf(mat.roughness-.24)<.00001,"Original nominal pond material")
	var state:PhysicsDirectSpaceState3D=t.get_world_3d().direct_space_state
	var tested:int=0;var maxerr:float=0;var missing:int=0
	for i:int in range(0,ids.size(),3):
		var p:Vector3=(verts[ids[i]]+verts[ids[i+1]]+verts[ids[i+2]])/3
		var h:float=float(t.call("height_at",p.x,p.z))
		var q:=PhysicsRayQueryParameters3D.create(Vector3(p.x,40,p.z),Vector3(p.x,-20,p.z),1)
		var hit:Dictionary=state.intersect_ray(q)
		if hit.is_empty():missing+=1;continue
		maxerr=maxf(maxerr,absf(float(hit.position.y)-h));tested+=1
	check(tested==19 and missing==0 and maxerr<.002,"Unchanged actual physical terrain ray/height parity")
	check(v.visibility_range_end==180.0 and v.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Bounded mobile visual")
	print("P12_EAST_ZOO_POND ",JSON.stringify({"passed":passed,"failed":failed,"ray_count":tested,"ray_max_error_m":maxerr,"area":pond.get("source_area_m2"),"plane_y":verts[0].y,"count":ids.size()/3}))
	quit(1 if failed else 0)
