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
	check(t.get("chunk_count")==240 and t.get("near_triangles")==513024+(316 if t.get("_velocity_underpass")!=null else 0),"P10 terrain unchanged")
	check(t.get("_zoo_detail")!=null and t.get("_zoo_detail").get("chunk_count")==6,"P10 zoo detail retained")
	check(is_instance_valid(t.get("_saki_lake")),"P11 Saki lake retained")
	check(is_instance_valid(t.get("_east_zoo_pond")),"P12 East pond retained")
	var barn:Node3D=t.get("_giraffe_barn")
	check(is_instance_valid(barn),"Measured barn admission")
	if not is_instance_valid(barn):quit(1);return
	var v:=barn.get_node_or_null("MeasuredBarnExterior") as MeshInstance3D
	check(v!=null and v.mesh!=null and v.mesh.get_surface_count()==15 and barn.get("triangles")==1363,"Actual 15-surface 1363-triangle exterior")
	check(barn.get_child_count()==1 and v.get_child_count()==0,"No collider or new access")
	var b:AABB=v.mesh.get_aabb()
	check(absf(b.position.x-314.12597656)<.002 and absf(b.end.x-334.17596436)<.002 and absf(b.position.z-30.715189)<.002 and absf(b.end.z-58.83519)<.002,"Exact native footprint bounds")
	check(absf(b.end.y-9.0346403)<.001 and absf(b.position.y-(-.27194777))<.001,"Measured ridge and grounded foundation")
	check(v.visibility_range_end==180.0,"Bounded mobile visual")
	var texture_count:int=0
	for i:int in range(v.mesh.get_surface_count()):
		var mat:=v.mesh.surface_get_material(i) as StandardMaterial3D
		if mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048:texture_count+=1
	check(texture_count==9,"Original shared 2K unique wood texture on nine surfaces")
	var state:PhysicsDirectSpaceState3D=t.get_world_3d().direct_space_state
	var count:int=0;var maxerr:float=0
	for x:float in [315.0,320.0,325.0,330.0,334.0]:
		for z:float in [31.0,36.0,42.0,48.0,54.0,58.0]:
			var h:float=float(t.call("height_at",x,z))
			var q:=PhysicsRayQueryParameters3D.create(Vector3(x,40,z),Vector3(x,-20,z),1)
			var hit:Dictionary=state.intersect_ray(q)
			if hit.is_empty():continue
			maxerr=maxf(maxerr,absf(float(hit.position.y)-h));count+=1
	check(count==30 and maxerr<.002,"Unchanged actual terrain physics rays")
	print("P14_GIRAFFE_BARN ",JSON.stringify({"passed":passed,"failed":failed,"rays":count,"max_error":maxerr,"triangles":barn.get("triangles"),"surfaces":v.mesh.get_surface_count()}))
	quit(1 if failed else 0)
