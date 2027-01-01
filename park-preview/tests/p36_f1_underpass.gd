extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pin=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pin=row.asset_sha256=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf" and row.metrics.triangles==283884 and row.metrics.primitives==151 and row.metrics.materials==138 and row.metrics.images==34
 assert(pin)
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")=="d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf")
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var n=(load("res://actual_assets/hub_f1.glb") as PackedScene).instantiate();assert(n!=null)
 var meshes=0;var triangles=0;var surfaces=0;var wall=0;var roof=0
 var prior_rail=0;var prior_crest=0;var prior_apron=0;var prior_mesh=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3;triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="P35 F1 queue observed muted galvanized rail PBR 2K":prior_rail+=count
   if mat.resource_name.begins_with("P33 Hub cafe totem estimated"):prior_crest+=count
   if mat.resource_name=="P34 F1 observed burgundy pit apron paint visual 2K":prior_apron+=count
   if mat.resource_name=="P21 F1 observed galvanised lower mesh visual":prior_mesh+=count
   if mat.resource_name.begins_with("P36 F1 underpass"):
    var is_wall=mat.resource_name.ends_with("diamond plate 2K")
    if is_wall:wall+=count
    else:roof+=count
    assert(mat.albedo_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null and mat.normal_texture!=null and mat.normal_enabled)
    for tex:Texture2D in [mat.albedo_texture,mat.roughness_texture,mat.metallic_texture,mat.normal_texture]:assert(tex.get_width()==2048 and tex.get_height()==2048)
    var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV];var nn:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var tan:PackedFloat32Array=a[Mesh.ARRAY_TANGENT]
    assert(tan.size()==v.size()*4)
    if is_wall:assert(absf(mat.normal_scale-.8)<.001 and absf(mat.metallic-.86)<.001 and mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN)
    for k in range(0,ix.size(),3):
     var A=v[ix[k]];var B=v[ix[k+1]];var C=v[ix[k+2]];assert((B-A).cross(C-A).length()>0.00000001)
     var uu=uv[ix[k]];var vv=uv[ix[k+1]];var ww=uv[ix[k+2]];assert(absf((vv-uu).cross(ww-uu))>0)
     for z in range(k,k+3):
      var w=v[ix[z]]+m.position;assert(w.x>=-7.741 and w.x<=.369 and w.z>=-140.440 and w.z<=-133.214)
      if is_wall:assert(w.y>=-.052 and w.y<=2.501 and absf(nn[ix[z]].y)<.0005)
      else:assert(w.y>=2.459 and w.y<=2.501 and nn[ix[z]].y<-.999)
 assert(meshes==12 and surfaces==151 and triangles==283884 and wall==104 and roof==2155 and prior_rail==480 and prior_crest==384 and prior_apron==4 and prior_mesh==7492)
 print("P36_F1_UNDERPASS_PASS ",meshes," meshes ",triangles," tris; 104 exact wall cladding and 2155 exact soffit tris, all prior rail/crest/apron/mesh retained; 2K PBR/Tangents")
 n.free();quit()
