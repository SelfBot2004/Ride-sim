extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
	var scene:PackedScene=load("res://actual_assets/hub_f1.glb")
	assert(scene!=null)
	var rootnode:Node3D=scene.instantiate();root.add_child(rootnode)
	var mesh_count:=0;var triangles:=0
	var materials:Dictionary={}
	var checked_roof:=false
	for item:Node in rootnode.find_children("*","MeshInstance3D",true,false):
		var mi:=item as MeshInstance3D
		mesh_count+=1
		for i:int in mi.mesh.get_surface_count():
			var arr:Array=mi.mesh.surface_get_arrays(i)
			var inds:PackedInt32Array=arr[Mesh.ARRAY_INDEX]
			var v:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
			var count:=inds.size()/3 if not inds.is_empty() else v.size()/3
			triangles+=count
			var mat:Material=mi.mesh.surface_get_material(i)
			if mat!=null and mat.resource_name.begins_with("P20 F1"):
				materials[mat.resource_name]=count
				if mat.resource_name=="P20 F1 actual corrugated ceiling visual 2K":
					assert(count==4 and mat is StandardMaterial3D)
					assert(mat.normal_enabled and mat.normal_texture!=null and mat.albedo_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null)
					for tex:Texture2D in [mat.normal_texture,mat.albedo_texture,mat.roughness_texture,mat.metallic_texture]:
						assert(tex.get_width()==2048 and tex.get_height()==2048)
					checked_roof=true
				for a:Vector3 in v:assert(a.is_finite())
	assert(mesh_count==12)
	assert(triangles==283259)
	assert(materials.size()==6 and checked_roof)
	print("P20_F1_PORTAL_ROOF_PASS ",triangles," tris; ",materials)
	quit(0)
