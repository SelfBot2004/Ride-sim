extends SceneTree
func _initialize():
 var src=load("res://actual_assets/velocity_train.glb") as PackedScene
 assert(src!=null)
 var n=src.instantiate()
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D: meshes.push_back(n)
 var found=0
 var surfaces=0
 var tris=0
 for mi in meshes:
  var m=mi.mesh
  for j in range(m.get_surface_count()):
   var a=m.surface_get_arrays(j)
   tris+=a[Mesh.ARRAY_INDEX].size()/3
   surfaces+=1
   var mat=m.surface_get_material(j)
   if mat.resource_name.begins_with("P18 Velocity current"):
    assert(mat.vertex_color_use_as_albedo)
    var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
    var red_count=0
    var dark_count=0
    for c in colors:
     if c.r>c.g*3: red_count+=1
     elif abs(c.r-c.g)<.05: dark_count+=1
    assert(red_count==960 and dark_count==528)
    assert(red_count+dark_count==colors.size())
    assert(a[Mesh.ARRAY_INDEX].size()==8880)
    print("YOKE_SURFACE ",j," red=",red_count," dark=",dark_count," total=",colors.size())
    found+=1
 assert(meshes.size()==15 and surfaces==278 and tris==611420 and found==8)
 print("P18_CURRENT_YOKE_COLOR_PASS ",found," coated surfaces, ",surfaces," surfaces total ",tris," triangles")
 n.free()
 quit()
