extends SceneTree
## Source-bound visible finish only, no actual ride operation/geometry claim.
const SHA="7ac0c35f9e3eeda5870d3ff6eb0e10712565dff2284bdc8e1dc00ea19a5caf9a"
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var row:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_train":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA)
 assert(row.metrics.triangles==611420 and row.metrics.primitives==278 and row.metrics.mesh_instances==15 and row.metrics.materials==32 and row.metrics.images==7)
 if FileAccess.file_exists("res://actual_assets/velocity_train.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_train.glb")==SHA)
 var source:PackedScene=load("res://actual_assets/velocity_train.glb");assert(source!=null)
 var n:Node=source.instantiate();root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==15)
 var tris:int=0;var surfaces:int=0;var found:int=0;var marked:int=0
 for mi:MeshInstance3D in meshes:
  for k:int in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(k)
   var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=ix.size()/3;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(k)
   if mat==null or not mat.resource_name.begins_with("P48 Velocity source-photo etched alloy broad face"):continue
   assert(mat is StandardMaterial3D and mat.albedo_texture!=null and absf(mat.metallic-.78)<.001 and absf(mat.roughness-.30)<.001)
   var im:Image=mat.albedo_texture.get_image();assert(im!=null and im.get_width()==2048 and im.get_height()==2048)
   if im.is_compressed():assert(im.decompress()==OK)
   var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var olduv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2]
   assert(ix.size()==48 and uv.size()==vs.size() and olduv.size()==vs.size())
   var planes:Dictionary={}
   var counts:Dictionary={}
   for id:int in ix:
    var v:Vector3=vs[id];var q:Vector2=uv[id]
    assert(v.x>.113 and v.x<.887 and v.y>.843 and v.y<1.172)
    var plane:int=roundi(v.z*10000)
    assert(plane in [-6985,-2415,2415,6985])
    planes[plane]=true
    assert(q.x>.02 and q.x<.98 and q.y>0 and q.y<1)
    var tile:int=clampi(int(q.y*4),0,3);counts[tile]=counts.get(tile,0)+1
   assert(planes.size()==4 and counts.size()==4)
   for co:int in counts.values():assert(co==12)
   # Texture must preserve pale alloy while containing original thin etched strokes in each tile.
   for tile:int in range(4):
    var dark:int=0;var light:int=0
    for y:int in range(tile*512+55,tile*512+455,4):
     for x:int in range(180,1880,4):
      var c:Color=im.get_pixel(x,y)
      if c.r<.82:dark+=1
      if c.r>.94:light+=1
    assert(dark>35 and light>1000)
   found+=1;marked+=ix.size()/3
 assert(tris==611420 and surfaces==278 and found==8 and marked==128)
 print("P48_VELOCITY_ALLOY_ETCH_PASS ",tris," tris ",surfaces," surfaces ",found," coaches ",marked," exact instanced faces; 2K etched visual finish")
 quit()
