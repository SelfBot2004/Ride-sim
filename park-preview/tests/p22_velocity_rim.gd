extends SceneTree
func _initialize()->void:
 var row:Dictionary={}
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 for record:Dictionary in manifest.models:
  if record.id=="velocity_train":row=record
 assert(row.asset_sha256=="56ff722557ac9da79baf4ee459e0f90681ba26b26bb5454e398bf8b132d3bf70")
 var n:Node=(load("res://actual_assets/velocity_train.glb") as PackedScene).instantiate();assert(n!=null);root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D:meshes.push_back(n)
 var surfaces:int=0;var tris:int=0;var coaches:int=0
 for mi:MeshInstance3D in meshes:
  var m=mi.mesh
  for k:int in m.get_surface_count():
   var a=m.surface_get_arrays(k);var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=idx.size()/3;surfaces+=1
   if k not in [16,17,18,19]:continue
   var mat=m.surface_get_material(k)
   if not mat.resource_name.begins_with("K21"):continue
   assert(mat.vertex_color_use_as_albedo and mat.albedo_color.is_equal_approx(Color.WHITE))
   var colors:PackedColorArray=a[Mesh.ARRAY_COLOR];var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];assert(colors.size()==vs.size())
   var red:int=0;var tray:int=0
   for i in range(0,idx.size(),3):
    var isred:=true;var istray:=true
    for l in range(3):
     var v=vs[idx[i+l]];var c=colors[idx[i+l]]
     var sel=k in [17,19] and v.x>.45 and v.y>.30 and abs(v.z)>.50 and abs(v.z)<.61
     if sel:assert(c.r>.30 and c.g<.08 and c.b<.08)
     else:assert(abs(c.r-c.g)<.04 and abs(c.r-c.b)<.06)
     isred=isred and sel
     istray=istray and v.y<.27
    if isred:red+=1
    if istray:tray+=1
   assert(red==({16:0,17:1536,18:0,19:804}[k]))
   if k==19:assert(tray==80);coaches+=1
 assert(meshes.size()==15 and surfaces==246 and tris==611420 and coaches==8)
 print("P22_VELOCITY_RIM_PASS ",tris," triangles; ",coaches," coaches; red ring and subdued visual dimples, all tray marks neutral")
 quit()
