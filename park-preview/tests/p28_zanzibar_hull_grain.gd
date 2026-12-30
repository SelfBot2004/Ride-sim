extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="scenic":pinned=row.asset_sha256=="213aa0e0157e45807d3abcb5de2cb332ed18985794f15794afe35868b73f5032" and row.metrics.triangles==16631
 assert(pinned)
 var ps=load("res://actual_assets/scenic.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var wood=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="P28 Zanzibar evidenced weathered longitudinal hull timber 2K":
    wood+=count
    assert(mat.normal_enabled and mat.normal_texture!=null and mat.albedo_texture!=null)
    for tex:Texture2D in [mat.normal_texture,mat.albedo_texture]:assert(tex.get_width()==2048 and tex.get_height()==1024)
    assert(a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
 assert(meshes==1 and surfaces==14 and triangles==16631 and wood==152)
 print("P28_ZANZIBAR_HULL_GRAIN_PASS ",meshes," mesh ",triangles," tris; 152 existing hull tris with 2K PBR wood grain")
 n.free()
 quit()
