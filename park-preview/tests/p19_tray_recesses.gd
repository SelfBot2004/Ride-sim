extends SceneTree
func _initialize():
 var n=(load("res://actual_assets/velocity_train.glb") as PackedScene).instantiate()
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D: meshes.push_back(n)
 var surfaces=0
 var tris=0
 var checks=0
 for mi in meshes:
  var m=mi.mesh
  for j in range(m.get_surface_count()):
   var a=m.surface_get_arrays(j)
   surfaces+=1
   tris+=a[Mesh.ARRAY_INDEX].size()/3
   if j!=19:continue
   var mat=m.surface_get_material(j)
   if not mat.resource_name.begins_with("K21 small recessed"):continue
   assert(a[Mesh.ARRAY_INDEX].size()==4824+240)
   var counts=[0,0,0,0]
   var centers=[Vector3(.77750874,.249,-.695),Vector3(.714,.249,-.76799782),Vector3(.77708066,.249,.695),Vector3(.714,.249,.76826099)]
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   for i in range(0,ids.size(),3):
    for k in range(4):
     var good=true
     for z in range(3):good=good and vs[ids[i+z]].distance_to(centers[k])<.009
     if good:counts[k]+=1
   assert(counts==[20,20,20,20])
   print("P19 TRAY FOUR DECALS ",counts)
   checks+=1
 assert(meshes.size()==15 and surfaces==246 and tris==611420 and checks==8)
 print("P19_TRAY_RECESS_VISUAL_PASS ",checks," verified coach meshes 32 marks, ",tris," triangles")
 n.free()
 quit()
