extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pinned=row.asset_sha256=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf" and row.metrics.triangles==283884
 assert(pinned)
 var ps=load("res://actual_assets/hub_f1.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var soffit=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="P27 Hub observed corrugated under-deck visual soffit 2K":
    soffit+=count
    assert(mat.normal_enabled and mat.normal_texture!=null and mat.albedo_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null)
    for tex:Texture2D in [mat.normal_texture,mat.albedo_texture,mat.roughness_texture,mat.metallic_texture]:assert(tex.get_width()==2048 and tex.get_height()==2048)
    var normals:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
    var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
    for p in normals:assert(p.y<-.999)
    assert(uv.size()==a[Mesh.ARRAY_VERTEX].size())
 assert(meshes==12 and surfaces==151 and triangles==283884 and soffit==184)
 print("P27_HUB_UNDERDECK_SOFFIT_PASS ",meshes," meshes ",triangles," tris; 184 downward visual soffit tris with reused 2K PBR channels")
 n.free()
 quit()
