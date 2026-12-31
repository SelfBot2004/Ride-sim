extends SceneTree
func _initialize()->void:
 var row:Dictionary={}
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 for record:Dictionary in manifest.models:
  if record.id=="velocity_train":row=record
 assert(row.asset_sha256=="7ac0c35f9e3eeda5870d3ff6eb0e10712565dff2284bdc8e1dc00ea19a5caf9a")
 var n:Node=(load("res://actual_assets/velocity_train.glb") as PackedScene).instantiate();assert(n!=null);root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D:meshes.push_back(n)
 var surfaces:int=0;var tris:int=0;var coaches:int=0
 for mi:MeshInstance3D in meshes:
  var m=mi.mesh
  for k:int in m.get_surface_count():
   var a=m.surface_get_arrays(k);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=idx.size()/3;surfaces+=1
   var mat=m.surface_get_material(k)
   if not mat.resource_name.begins_with("K18 satin alloy coach tray trim"):continue
   assert(k==15 and idx.size()==1296 and mat.albedo_texture!=null)
   assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   assert(uv.size()==vs.size())
   for i in range(0,idx.size(),3):
    var a0=uv[idx[i]];var a1=uv[idx[i+1]];var a2=uv[idx[i+2]]
    assert(abs((a1-a0).cross(a2-a0))>1e-10)
   coaches+=1
 assert(meshes.size()==15 and surfaces==278 and tris==611420 and coaches==8)
 print("P23_VELOCITY_TRIM_PASS ",tris," triangles; ",coaches," coaches; 432 remapped existing trim triangles each; 2K")
 quit()
