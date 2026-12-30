extends SceneTree
func _initialize()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned=false
 for row:Dictionary in manifest.models:
  if row.id=="water":pinned=row.asset_sha256=="32a0f2032eb9a59819183c758a1d4faf01422392af312afa68e776efc6ba52d6" and row.metrics.triangles==14584
 assert(pinned)
 var n:Node=(load("res://actual_assets/water.glb") as PackedScene).instantiate();assert(n!=null);root.add_child(n)
 var total:=0;var selected:=0;var pad:=0;var other_pond:=0;var count:=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  count+=1
  for i in m.mesh.get_surface_count():
   var a=m.mesh.surface_get_arrays(i);var c=a[Mesh.ARRAY_INDEX].size()/3;total+=c
   var mat:StandardMaterial3D=m.mesh.surface_get_material(i)
   if mat.resource_name.begins_with("K05 P35"):
    selected+=c;assert(m.name=="AuthoredTile_-1_0")
    assert(mat.normal_enabled and mat.normal_texture!=null and mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
    assert(absf(mat.normal_scale-.75)<.001 and absf(mat.roughness-.205)<.001 and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size())
   elif mat.resource_name.begins_with("K05"):
    other_pond+=c;assert(not mat.normal_enabled and mat.albedo_texture==null)
   elif mat.resource_name.begins_with("K07 splash pad"):
    pad+=c;assert(mat.albedo_texture!=null and mat.roughness_texture!=null)
 assert(total==14584 and selected==680 and other_pond==11275 and pad==2629 and count==13)
 print("P35_SIK_POND_PASS 680 exact pond triangles; other pond/Splosh unchanged, 14584 total, 2K ripple normal")
 quit()
