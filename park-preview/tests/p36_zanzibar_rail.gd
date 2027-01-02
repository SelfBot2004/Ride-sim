extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="scenic":pinned=row.asset_sha256=="bb024fe1708a81d2b20a9be77c843c89184bb05e470755b112f84bd456c79142" and row.metrics.triangles==16631 and row.metrics.primitives==18
 assert(pinned)
 var ps=load("res://actual_assets/scenic.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var total:=0;var selected:=0;var oldrail:=0;var front_posts:=0;var rigging:=0;var wood:=0;var meshes:=0;var surfaces:=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for i in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(i);var c=a[Mesh.ARRAY_INDEX].size()/3;total+=c
   var mat:StandardMaterial3D=m.mesh.surface_get_material(i)
   if mat.resource_name.begins_with("P36 Zanzibar"):
    selected+=c
    assert(mat.normal_enabled and mat.albedo_texture!=null and mat.normal_texture!=null)
    for tex:Texture2D in [mat.normal_texture,mat.albedo_texture]:assert(tex.get_width()==2048 and tex.get_height()==2048)
    assert(absf(mat.normal_scale-.7)<.001 and absf(mat.roughness-.76)<.001 and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
   elif mat.resource_name.begins_with("K10 worn rail timber"):oldrail+=c;assert(mat.albedo_texture==null)
   elif mat.resource_name.begins_with("P43 Zanzibar observed weathered front boundary timber posts"):front_posts+=c
   elif mat.resource_name.begins_with("P29 Zanzibar"):rigging+=c
   elif mat.resource_name.begins_with("P28 Zanzibar"):wood+=c
 assert(total==16631 and selected==560 and oldrail==6820 and front_posts==336 and rigging==1808 and wood==152 and meshes==1 and surfaces==18)
 print("P36_ZANZIBAR_RAIL_PASS 16631 exact triangles; 560 scoped textured rail tris, 6820 previous rail + 336 observed front posts, 1808 net, 152 hull")
 n.free();quit()
