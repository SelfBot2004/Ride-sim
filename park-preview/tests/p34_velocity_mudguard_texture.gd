extends SceneTree
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var n:Node=load("res://actual_assets/velocity_train.glb").instantiate();assert(n!=null);root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D:meshes.push_back(n)
 var surfaces:int=0;var tris:int=0;var coaches:int=0
 for mi in meshes:
  var m:Mesh=mi.mesh
  for k:int in m.get_surface_count():
   var a=m.surface_get_arrays(k);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=idx.size()/3;surfaces+=1
   if k!=2:continue
   var mat:StandardMaterial3D=m.surface_get_material(k)
   if not mat.resource_name.begins_with("P34 Velocity scarlet fibreglass"):continue
   var im:Image=mat.albedo_texture.get_image();assert(im!=null and im.get_width()==2048 and im.get_height()==2048)
   if im.is_compressed():assert(im.decompress()==OK)
   var nearwhite=im.get_pixel(1946,1946);assert(nearwhite.r>.94 and nearwhite.g>.94 and nearwhite.b>.94)
   var center=im.get_pixel(1024,1024);assert(center.r<.23 and center.g>.65 and center.b>.75)
   # exact generated mask is continuous along the guard longitudinal extent, including both edges.
   for y in range(246,1393,31):
    assert(im.get_pixel(1024,y).r<.23)
    assert(im.get_pixel(830,y).r>.94 and im.get_pixel(1218,y).r>.94)
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var olduv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2];var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];assert(uv.size()==vs.size() and olduv.size()==vs.size())
   var selected:int=0
   for i in range(uv.size()):
    var v=vs[i];var q=uv[i]
    if q.x>.94 and q.y>.94:
     assert(abs(q.x-.95)<.002 and abs(q.y-.95)<.002)
     continue
    assert(v.x>.401 and v.x<.859 and v.y>.615 and v.y<.733 and abs(abs(v.z)-.47)<.145)
    assert(abs(q.x-(.5+(abs(v.z)-.47)/.288*.6))<.003)
    assert(abs(q.y-(.12+(v.x-.402)/.456*.56))<.003)
    selected+=1
   assert(selected>400)
   coaches+=1
   print("P34 coach ",coaches," selected ",selected," mask center ",center)
 assert(meshes.size()==15 and surfaces==254 and tris==611420 and coaches==8)
 print("P34_VELOCITY_MUDGUARD_TEXTURE_PASS ",tris," triangles ",surfaces," surfaces ",coaches," coaches")
 quit()
