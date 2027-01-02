extends SceneTree
func _p87_digest(v:Variant)->String:
 var h:=HashingContext.new();h.start(HashingContext.HASH_SHA256);h.update(var_to_bytes(v));return h.finish().hex_encode()
const EXPECTED_SHA:="2001938d26fe62a1d8df819ffc2ad62e6542b4b5e0fc2703a517a911810ba879"
const COLLIDER_SHA:="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83"
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned:=false
 for row:Dictionary in manifest.models:
  if row.id=="paving":pinned=row.asset_sha256==EXPECTED_SHA and row.metrics.sha256==EXPECTED_SHA and row.bytes==71832776 and row.metrics.bytes==71832776 and row.metrics.triangles==80929 and row.metrics.primitives==135 and row.metrics.mesh_instances==37 and row.metrics.materials==20 and row.metrics.images==22
 assert(pinned)
 if FileAccess.file_exists("res://actual_assets/paving.glb"):assert(FileAccess.get_sha256("res://actual_assets/paving.glb")==EXPECTED_SHA)
 assert(FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==COLLIDER_SHA)
 var p=load("res://actual_assets/paving.glb") as PackedScene;assert(p!=null)
 var scene=p.instantiate();var stack=[scene];var mesh_count:=0;var surfaces:=0;var faces:=0;var found:Dictionary={};var err_fan:=0.0;var err_edge:=0.0;var err_main:=0.0
 while not stack.is_empty():
  var n:Node=stack.pop_back()
  assert(n.get_script()==null and not n is CollisionObject3D and not n is CollisionShape3D and not n is AnimationPlayer and not n is AnimationTree)
  if n is MeshInstance3D:
   mesh_count+=1
   for i in n.mesh.get_surface_count():
    surfaces+=1
    var a:Array=n.mesh.surface_get_arrays(i);var count:=int(a[Mesh.ARRAY_INDEX].size()/3);faces+=count
    var m:StandardMaterial3D=n.mesh.surface_get_material(i);var name:=m.resource_name
    var fan:=name.contains("scoped original grey fan-stamp art")
    var farm:=name.contains("neutral grey farm rectangular")
    if not fan and not farm:continue
    assert(m.albedo_texture!=null and m.normal_enabled and m.normal_texture!=null)
    for tx:Texture2D in [m.albedo_texture,m.normal_texture]:assert(tx.get_width()==2048 and tx.get_height()==2048)
    assert(m.metallic==0)
    if fan:
     assert(n.name=="AuthoredTile_0_2" and i==0 and count==594 and not found.has("fan"))
     found["fan"]=count
     assert(absf(m.normal_scale-.85)<.001 and m.roughness_texture!=null and m.metallic_texture!=null)
     assert(m.roughness_texture.get_width()==2048 and m.metallic_texture.get_width()==2048)
     assert(m.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and m.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE)
    else:
     assert(n.name=="AuthoredTile_0_4" and absf(m.normal_scale-.68)<.001 and absf(m.roughness-.8)<.001)
     if name.ends_with("edge"):
      assert(i==4 and count==86 and not found.has("edge"));found["edge"]=count
     else:
      assert(name.ends_with("main") and i==5 and count==162 and not found.has("main"));found["main"]=count
      assert(_p87_digest(a[Mesh.ARRAY_VERTEX])=="a8e340be935ce5ac43f88b2965064c8318473a29d3109bca574a7da923493cf2" and _p87_digest(a[Mesh.ARRAY_NORMAL])=="829473f509ce0bf937cab81d0496106cc50bc4a1fb7133a4444bee2ec4926397" and _p87_digest(a[Mesh.ARRAY_INDEX])=="a937ca9f867b1d11dbd1914dc89ac34bf6595a4e29fbb959bda8eb4ecba737c5" and _p87_digest(a[Mesh.ARRAY_TEX_UV])=="e4d7a5393a8eceb651cf69b8ed62d96d1ff21942d2233386039d8b09862890b6")
    var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];assert(v.size()==uv.size())
    for k in a[Mesh.ARRAY_INDEX]:
     var w:Vector3=n.transform*v[k]
     if fan:
      err_fan=maxf(err_fan,uv[k].distance_to(Vector2(w.x/6.0,(w.z+1.0)/6.0)))
     elif name.ends_with("edge"):
      assert(w.x>=53.198 and w.x<=64.202 and w.z>=384.998 and w.z<=397.802)
      err_edge=maxf(err_edge,uv[k].distance_to(Vector2(w.x,w.z+1.0)))
     else:
      assert((w.x>=53.198 and w.x<=64.202 and w.z>=384.998 and w.z<=397.802) or (w.x>=50.971 and w.x<=61.002 and w.z>=396.998 and w.z<=411.002))
      err_main=maxf(err_main,uv[k].distance_to(Vector2(w.x/6.0,w.z/6.0+1.0)))
  for c:Node in n.get_children():stack.append(c)
 assert(mesh_count==37 and surfaces==135 and faces==80929 and found=={"fan":594,"edge":86,"main":162})
 assert(err_fan<.005 and err_edge<.018 and err_main<.004)
 print("P65_DUAL_GREY_PASS fan594 farm248 2K surface classes, max_native_UV=",Vector3(err_fan,err_edge,err_main),"; 80929 tris 135 surfaces 37 meshes unchanged collision")
 scene.free();quit()
