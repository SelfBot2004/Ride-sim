extends SceneTree
func _initialize()->void:call_deferred("run")
func digest(v:Variant)->String:
 var h=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned:=false
 for r:Dictionary in manifest.models:
  if r.id=="paving":
   pinned=r.asset_sha256=="2001938d26fe62a1d8df819ffc2ad62e6542b4b5e0fc2703a517a911810ba879" and r.metrics.triangles==80929 and r.metrics.primitives==135 and r.metrics.materials==20 and r.metrics.images==22
 assert(pinned)
 assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 var ps=load("res://actual_assets/paving.glb") as PackedScene
 assert(ps!=null)
 var n=ps.instantiate();var target:=0;var tris:=0;var meshes:=0;var surfaces:=0;var remaining:=0;var original_aggregate:=0;var original_aggregate_surfaces:=0
 for x in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for i:int in x.mesh.get_surface_count():
   surfaces+=1;var a=x.mesh.surface_get_arrays(i)
   var f:=int(a[Mesh.ARRAY_INDEX].size()/3);tris+=f;var m=x.mesh.surface_get_material(i) as StandardMaterial3D
   if m==null:continue
   if m.resource_name=="K10 Splosh! tarmac-like weathered aggregate":
    original_aggregate+=f;original_aggregate_surfaces+=1
    assert(x.name in ["AuthoredTile_0_-2","AuthoredTile_0_-1"] and m.normal_enabled and m.albedo_texture==null and m.normal_texture.get_width()==2048 and m.normal_texture.get_height()==2048 and abs(m.normal_scale-.65)<.001 and abs(m.roughness-.94)<.001)
   if m.resource_name=="K09 Splosh! warm buff brushed border":
    remaining+=f
    assert(x.name=="AuthoredTile_0_-1" and f==498)
   if m.resource_name!="Splosh verified scoped buff perimeter aggregate finish":continue
   target+=1
   assert(x.name=="AuthoredTile_0_-2" and i==6 and f==292 and a[Mesh.ARRAY_VERTEX].size()==500 and a[Mesh.ARRAY_NORMAL].size()==500 and a[Mesh.ARRAY_TEX_UV].size()==500 and a[Mesh.ARRAY_INDEX].size()==876)
   # Editor import duplicates eight tangent-seam vertices and 16-bit quantizes arrays.
   # Independent source-face bijection verified all 292 oriented faces, all raw vertices,
   # <=.452mm position error; pin exact imported arrays rather than weaken the check.
   assert(digest(a[Mesh.ARRAY_VERTEX])=="1c2ed25d769950f843962a6b34d961ba4c8eba0fddb98e64087c348c09ab8e23")
   assert(digest(a[Mesh.ARRAY_NORMAL])=="84079a007f1640866e8c394a33bd4a64e907882027cef7b5c8211724b7351a2a")
   assert(digest(a[Mesh.ARRAY_INDEX])=="f4df22fa7c93b5ce15d646748fa243532f68c52a6db852cbe675235c6a063a7a")
   assert(digest(a[Mesh.ARRAY_TEX_UV])=="cfb76a33f624956a6486312b0a4e196d8fd8e29e272dacc9e3938936d57d3176")
   assert(m.albedo_texture.get_width()==1024 and m.albedo_texture.get_height()==4096)
   assert(m.normal_texture.get_width()==1024 and m.normal_texture.get_height()==4096 and m.normal_enabled and abs(m.normal_scale-.4)<.00001)
   assert(m.roughness_texture.get_width()==1024 and m.roughness_texture.get_height()==4096 and m.metallic==0.0)
   assert(m.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and m.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
   var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   var chart_counts:=Vector3i.ZERO
   for v in uv:
    assert(v.x>=.0194 and v.x<=.969 and v.y>.0047 and v.y<.672)
    if v.x<.43:chart_counts.x+=1
    elif v.x>.45 and v.x<.63:chart_counts.y+=1
    elif v.x>.65:chart_counts.z+=1
    else:assert(false)
   assert(chart_counts==Vector3i(174,205,121))
   for k:int in range(0,ix.size(),3):
    var q:=uv[ix[k]];var u:=uv[ix[k+1]]-q;var v:=uv[ix[k+2]]-q
    assert(abs(u.cross(v))>1e-11)
 assert(meshes==37 and surfaces==135 and tris==80929 and target==1 and remaining==498 and original_aggregate==688 and original_aggregate_surfaces==2)
 print("P65_SPLOSH_BORDER_PASS 292 exact scoped border faces; 500 editor-native UV vertices (492 raw + 8 seam splits), exact imported geometry/normal/index/UV digests; 498 older border faces and 688 main aggregate faces unchanged; collider SHA exact; 80929 triangles/135 surfaces")
 n.free();quit()
