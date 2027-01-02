extends SceneTree
const EXPECTED_SHA:="2001938d26fe62a1d8df819ffc2ad62e6542b4b5e0fc2703a517a911810ba879"
const COLLIDER_SHA:="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83"
const ASSET:="res://actual_assets/paving.glb"
func _initialize()->void:
 call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var admitted:=false
 for row:Dictionary in manifest.models:
  if row.id=="paving":
   admitted=row.asset_sha256==EXPECTED_SHA and row.bytes==71832776 and row.metrics.sha256==EXPECTED_SHA and row.metrics.bytes==71832776 and row.metrics.images==22 and row.metrics.materials==20 and row.metrics.triangles==80929 and row.metrics.primitives==135
 assert(admitted)
 if FileAccess.file_exists(ASSET):assert(FileAccess.get_sha256(ASSET)==EXPECTED_SHA)
 assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==COLLIDER_SHA)
 var ps:=load(ASSET) as PackedScene
 assert(ps!=null)
 var scene:=ps.instantiate()
 var total:=0
 var meshes:=0
 var surfaces:=0
 var fan_triangles:=0
 var fan_surfaces:=0
 var max_uv_error:=0.0
 var stack=[scene]
 while not stack.is_empty():
  var node:Node=stack.pop_back()
  assert(node.get_script()==null and not node is CollisionObject3D and not node is CollisionShape3D and not node is AnimationPlayer and not node is AnimationTree)
  if node is MeshInstance3D:
   meshes+=1
   for i in node.mesh.get_surface_count():
    surfaces+=1
    var arrays:Array=node.mesh.surface_get_arrays(i)
    var count:=int(arrays[Mesh.ARRAY_INDEX].size()/3)
    total+=count
    var mat:=node.mesh.surface_get_material(i) as StandardMaterial3D
    assert(mat!=null)
    if not mat.resource_name.contains("scoped original buff fan-stamp art"):continue
    fan_triangles+=count
    fan_surfaces+=1
    assert(node.name=="AuthoredTile_-1_1" and i==4 and count==1296)
    assert(mat.albedo_texture!=null and mat.normal_enabled and mat.normal_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null)
    for tx:Texture2D in [mat.albedo_texture,mat.normal_texture,mat.roughness_texture,mat.metallic_texture]:
     assert(tx.get_width()==2048 and tx.get_height()==2048)
    assert(absf(mat.normal_scale-.85)<.001 and absf(mat.roughness-1)<.001 and absf(mat.metallic)<.001)
    assert(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and mat.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
    var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
    assert(v.size()==uv.size())
    for k in v.size():
     var w:Vector3=node.transform*v[k]
     max_uv_error=maxf(max_uv_error,uv[k].distance_to(Vector2(w.x/6.0,w.z/6.0+1.0)))
  for child:Node in node.get_children():stack.append(child)
 # Native compression bounded; raw GLB byte-exact UV proof is independent.
 assert(max_uv_error<.004)
 assert(total==80929 and meshes==37 and surfaces==135 and fan_triangles==1296 and fan_surfaces==1)
 print("P58_FAN_STAMP_PASS 80929 tris / 135 surfaces, 1296 existing entrance fan tris, 2K PBR, 6m UV max native error=",max_uv_error,"; paving collider unchanged")
 scene.free()
 quit()
