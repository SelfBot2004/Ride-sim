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
   if k!=22:continue
   var mat:StandardMaterial3D=m.surface_get_material(k)
   assert(mat.resource_name.begins_with("P35 Velocity yellow fairing visual fastener details"))
   assert(mat.roughness_texture!=null and mat.roughness_texture.get_width()==2048)
   assert(mat.albedo_texture!=null and mat.albedo_texture.get_width()==2048)
   var im:Image=mat.albedo_texture.get_image()
   if im.is_compressed():assert(im.decompress()==OK)
   for p in [Vector2i(482,1273),Vector2i(445,1248),Vector2i(479,1714),Vector2i(517,1691)]:
    var center=im.get_pixelv(p);assert(center.r<.65 and center.g<.7 and center.b>.8)
    var count:int=0
    for y in range(p.y-4,p.y+5):
     for x in range(p.x-4,p.x+5):
      if im.get_pixel(x,y).r<.36:count+=1
    assert(count>=5)
   var white=im.get_pixel(100,100);assert(white.r>.94 and white.g>.94 and white.b>.94)
   coaches+=1
 assert(meshes.size()==15 and surfaces==278 and tris==611420 and coaches==8)
 print("P35_VELOCITY_FAIRING_FASTENERS_PASS ",tris," triangles ",surfaces," surfaces ",coaches," coaches, four atlas marks each, old roughness preserved")
 quit()
