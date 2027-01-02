extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="scenic":pinned=row.asset_sha256=="bb024fe1708a81d2b20a9be77c843c89184bb05e470755b112f84bd456c79142" and row.metrics.triangles==16631
 assert(pinned)
 var ps=load("res://actual_assets/scenic.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var rigging=0;var tan=0;var wood=0;var front_rope=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="P29 Zanzibar observed dark rigging net":
    rigging+=count
    var c=mat.albedo_color
    assert(c.r<.25 and c.g<.25 and c.b<.25)
   if mat.resource_name=="K10 brown-tan rope":tan+=count
   if mat.resource_name=="P43 Zanzibar observed dark front boundary rope":front_rope+=count
   if mat.resource_name=="P28 Zanzibar evidenced weathered longitudinal hull timber 2K":wood+=count
 assert(meshes==1 and surfaces==18 and triangles==16631 and rigging==1808 and tan==560 and front_rope==440 and wood==152)
 print("P29_ZANZIBAR_RIGGING_PASS ",meshes," mesh ",triangles," tris; 1808 dark net, 560 original tan rope + 440 observed dark front rope, 152 P28 textured hull triangles")
 n.free()
 quit()
