extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="paving":pinned=row.asset_sha256=="bc7001bcbd9d49c52b80858d5b05b51e1b76a517081dcb6c51cbeb2450bfa03c" and row.metrics.triangles==80929 and row.metrics.primitives==135
 assert(pinned)
 var ps=load("res://actual_assets/paving.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate();var total:=0;var selected:=0;var selected_count:=0;var meshes:=0;var surfaces:=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for i in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(i);var c=a[Mesh.ARRAY_INDEX].size()/3;total+=c
   var mat:StandardMaterial3D=m.mesh.surface_get_material(i)
   if mat.resource_name=="K10 Splosh! tarmac-like weathered aggregate":
    selected_count+=1;selected+=c
    assert(m.name in ["AuthoredTile_0_-2","AuthoredTile_0_-1"])
    assert(mat.normal_enabled and mat.normal_texture!=null and mat.albedo_texture==null)
    assert(mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
    assert(absf(mat.normal_scale-.65)<.001 and absf(mat.roughness-.94)<.001 and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
    var expected=Color(.1965728998184204,.17343705892562866,.1589440405368805,1.0).linear_to_srgb()
    assert(mat.albedo_color.is_equal_approx(expected))
 assert(total==80929 and selected==688 and selected_count==2 and meshes==37 and surfaces==135)
 print("P37_SPLOSH_AGGREGATE_PASS 80929 exact tris, 688 original aggregate promenade tris with unique 2K normal; 135 native surfaces (unchanged 688 aggregate faces), aggregate unchanged")
 n.free();quit()
