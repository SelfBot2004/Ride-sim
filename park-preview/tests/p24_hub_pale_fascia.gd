extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pinned=row.asset_sha256=="461f624e8a8dd1651ceb3d6257d47cb2884470c2845cf6b8027117e256ac9621" and row.metrics.triangles==283659
 assert(pinned)
 var ps=load("res://actual_assets/hub_f1.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var pale=0;var gray=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="R13 shadowed silver fascia":gray+=count
   if mat.resource_name=="P24 Hub observed pale upper deck edge paint":
    pale+=count
    assert(mat.albedo_color.r>.65 and mat.albedo_color.g>.7 and mat.roughness>.6)
    for p in a[Mesh.ARRAY_VERTEX]:assert(p.is_finite())
 assert(meshes==12 and surfaces==138 and triangles==283659 and pale==184 and gray==1796)
 print("P24_HUB_PALE_FASCIA_PASS ",meshes," meshes ",triangles," exact source tris ",pale," pale fascia tris; ",gray," other fascia retained")
 n.free()
 quit()
