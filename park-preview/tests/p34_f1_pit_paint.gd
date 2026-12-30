extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pin=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pin=row.asset_sha256=="b8bb6a17b406b1aa3037d18c66a47b87ae0b22a893896aa1c4e57ae249a4a24f" and row.metrics.triangles==281405 and row.metrics.primitives==145 and row.metrics.materials==132 and row.metrics.images==25
 assert(pin)
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")=="b8bb6a17b406b1aa3037d18c66a47b87ae0b22a893896aa1c4e57ae249a4a24f")
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var n=(load("res://actual_assets/hub_f1.glb") as PackedScene).instantiate();assert(n!=null)
 var meshes=0;var triangles=0;var surfaces=0;var floor_count=0;var old=0;var crest=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3;triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="R14 pit charcoal concrete":old+=count
   if mat.resource_name.begins_with("P33 Hub cafe totem estimated"):crest+=count
   if mat.resource_name=="P34 F1 observed burgundy pit apron paint visual 2K":
    floor_count+=count
    assert(mat.albedo_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null)
    assert(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and mat.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE and absf(mat.metallic)<.0001)
    for tex:Texture2D in [mat.albedo_texture,mat.roughness_texture,mat.metallic_texture]:assert(tex.get_width()==2048 and tex.get_height()==2048)
    var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
    for k in ix:
     assert(absf(v[k].y+m.position.y+.15)<.0001 and uv[k].x>=-.0001 and uv[k].x<=1.0001 and uv[k].y>=-.0001 and uv[k].y<=1.0001)
 assert(meshes==12 and surfaces==145 and triangles==281405 and floor_count==4 and old==60 and crest==384)
 print("P34_F1_PIT_PAINT_PASS ",meshes," meshes ",triangles," tris unchanged; 4 original floor triangles, 2K PBR maps, P33 crest and collider retained")
 n.free();quit()
