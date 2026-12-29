extends SceneTree
var checks:=0
var failures:=0
var meshes:=0
var surfaces:=0
var triangles:=0
var animations:=0
var projected_surfaces:=0
var target_materials:Dictionary={}
var seen:Dictionary={}
func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)
func _initialize()->void:
	call_deferred("_run")
func _visit(n:Node)->void:
	if n is AnimationPlayer:
		animations+=n.get_animation_list().size()
	if n is MeshInstance3D and n.mesh!=null:
		meshes+=1
		for i in n.mesh.get_surface_count():
			surfaces+=1
			var a:Array=n.mesh.surface_get_arrays(i)
			triangles+=(a[Mesh.ARRAY_INDEX].size()/3 if a[Mesh.ARRAY_INDEX]!=null else a[Mesh.ARRAY_VERTEX].size()/3)
			var m:=n.get_active_material(i) as StandardMaterial3D
			if m!=null and target_materials.has(m.resource_name):
				projected_surfaces+=1
				seen[m.resource_name]=true
				check(a[Mesh.ARRAY_TEX_UV]!=null and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size(),"UV present "+m.resource_name)
				check(m.albedo_texture!=null and m.normal_texture!=null,"PBR maps present "+m.resource_name)
				var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
				var lo:=Vector2(INF,INF);var hi:=Vector2(-INF,-INF)
				for p in uv:
					lo=lo.min(p);hi=hi.max(p)
				check(lo.is_finite() and hi.is_finite() and ((hi-lo).length()>0.00001),"nonconstant finite UV "+m.resource_name)
			if m!=null and m.resource_name=="Mulched planting bed":
				check(m.albedo_texture!=null and m.normal_texture!=null,"actual baked mulch albedo+normal")
				check(m.albedo_texture.get_width()==2048 and m.normal_texture.get_width()==2048,"exact 2K maps imported")
				check(absf(m.roughness-0.93)<0.0001,"authored actual roughness")
				check(m.normal_enabled,"normal texture active")
				check(a[Mesh.ARRAY_TEX_UV]!=null and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size(),"atlas UV on all planting bed vertices")
				check(a[Mesh.ARRAY_INDEX].size()/3==344,"actual source mulch triangles preserved")
			if m!=null and m.resource_name=="Booth blue tinted transparent glazing":
				check(m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS or m.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA,"P05 glazing retained")
	for c in n.get_children():_visit(c)
func _run()->void:
	target_materials={"4K CC0 weathered concrete": 0.47999998927116394, "Painted teal steel / satin enamel": 0.7400000095367432, "Platform blue cladding": 0.699999988079071, "Dark teal underside": 0.7400000095367432, "Weathered light tan queue ramp": 0.47999998927116394, "Pale turquoise beam enamel": 0.7400000095367432, "Gold paint": 0.7400000095367432, "2K CC0 compacted gravel": 0.4000000059604645, "Rock 04 CC0 2K PBR": 0.699999988079071}
	var packed:PackedScene=load("res://actual_assets/navigator.glb")
	check(packed!=null,"actual packed glTF import")
	var model:=packed.instantiate()
	check(model!=null,"actual generated scene")
	if model==null:quit(1);return
	root.add_child(model)
	_visit(model)
	check(meshes==3,"three actual source assembly meshes")
	check(surfaces==73,"batched actual material surfaces")
	check(triangles==850963,"every source triangle")
	check(animations==2,"both original animations")
	check(seen.size()==9,"all nine source projected materials")
	print("NAV_PROJECTION_TEST ",JSON.stringify({"checks":checks,"failures":failures,"triangles":triangles,"meshes":meshes,"surfaces":surfaces,"animations":animations,"projected_surfaces":projected_surfaces,"projected_materials":seen.keys()}))
	quit(1 if failures else 0)
