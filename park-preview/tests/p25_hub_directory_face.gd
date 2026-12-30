extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pinned=row.asset_sha256=="c9de4d8f7967d26e32ae17901245955e4fd65d78dcc943187498eecfaae2ee81" and row.metrics.triangles==280837
 assert(pinned)
 var ps=load("res://actual_assets/hub_f1.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate()
 var meshes=0;var triangles=0;var surfaces=0;var red=0;var dark=0;var other_red=0;var other_dark=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3
   triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="Hub directory scarlet art":other_red+=count
   if mat.resource_name=="Hub dark opaque guest-facing artwork":other_dark+=count
   if mat.resource_name=="P25 Hub observed vivid scarlet directory outer frame":
    red+=count
    assert(absf(mat.albedo_color.r-.7611)<.02 and absf(mat.albedo_color.g-.1964)<.02)
   if mat.resource_name=="P25 Hub observed directory charcoal graduated fields visual":
    dark+=count
    assert(mat.albedo_texture!=null and mat.albedo_texture.get_width()==256 and mat.albedo_texture.get_height()==768)
    var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var faces:PackedInt32Array=a[Mesh.ARRAY_INDEX]
    var covered=0.0
    for k in range(0,faces.size(),3):
     covered+=absf((uv[faces[k+1]]-uv[faces[k]]).cross(uv[faces[k+2]]-uv[faces[k]]))*.5
    assert(absf(covered-1.0)<.01)
 assert(meshes==12 and surfaces==141 and triangles==280837 and red==12 and dark==2 and other_red==776 and other_dark==46)
 print("P25_HUB_DIRECTORY_FACE_PASS ",meshes," meshes ",triangles," exact source tris; 12 shell and 2 front tris; texture UV full board")
 n.free()
 quit()
