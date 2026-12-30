extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pin=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":pin=row.asset_sha256=="6ce6e80e92355ac4d0355134888de4916957070c789d6b2aa87e0da09c4a50f8" and row.metrics.triangles==284084 and row.metrics.primitives==149 and row.metrics.materials==136 and row.metrics.images==33
 assert(pin)
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")=="6ce6e80e92355ac4d0355134888de4916957070c789d6b2aa87e0da09c4a50f8")
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 var n=(load("res://actual_assets/hub_f1.glb") as PackedScene).instantiate();assert(n!=null)
 var meshes=0;var triangles=0;var surfaces=0;var finish=0;var old=0;var crest=0;var apron=0;var wire=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1
   var a=m.mesh.surface_get_arrays(s)
   var count=a[Mesh.ARRAY_INDEX].size()/3;triangles+=count
   var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="R14 portal silver trim":old+=count
   if mat.resource_name=="P21 F1 observed galvanised lower mesh visual":wire+=count
   if mat.resource_name.begins_with("P33 Hub cafe totem estimated"):crest+=count
   if mat.resource_name=="P34 F1 observed burgundy pit apron paint visual 2K":apron+=count
   if mat.resource_name=="P35 F1 queue observed muted galvanized rail PBR 2K":
    finish+=count
    assert(mat.albedo_texture!=null and mat.roughness_texture!=null and mat.metallic_texture!=null)
    assert(mat.roughness_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_GREEN and mat.metallic_texture_channel==BaseMaterial3D.TEXTURE_CHANNEL_BLUE and absf(mat.metallic-.65)<.0001)
    for tex:Texture2D in [mat.albedo_texture,mat.roughness_texture,mat.metallic_texture]:assert(tex.get_width()==2048 and tex.get_height()==2048)
    var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
    var nn:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var uv2:PackedVector2Array=a[Mesh.ARRAY_TEX_UV2];var unique:Dictionary={}
    assert(nn.size()==v.size() and uv2.size()==v.size())
    for k in range(0,ix.size(),3):
     var A=uv[ix[k]];var B=uv[ix[k+1]];var C=uv[ix[k+2]]
     assert(absf((B-A).cross(C-A))>.0001)
     var tokens:Array[String]=[]
     for z in range(k,k+3):
      var vi=ix[z];tokens.append(str(v[vi])+"|"+str(nn[vi])+"|"+str(uv[vi])+"|"+str(uv2[vi]))
      var w=v[ix[z]]+m.position
      assert(w.x>1.5 and w.x<18.5 and w.y>=-.141 and w.y<=.941 and w.z>-98.7 and w.z<-89.7)
     tokens.sort();var key=";".join(tokens);assert(not unique.has(key));unique[key]=true
    assert(unique.size()==480)
 assert(meshes==12 and surfaces==149 and triangles==284084 and finish==480 and old==1032 and crest==384 and apron==4 and wire==7492)
 print("P35_F1_QUEUE_RAIL_PASS ",meshes," meshes ",triangles," tris after exact duplicate-only removal; 480 unique original rail triangles; 144 exact coincident occurrences removed; unique nondegenerate UV; P21 mesh/P33 crest/P34 paint retained")
 n.free();quit()
