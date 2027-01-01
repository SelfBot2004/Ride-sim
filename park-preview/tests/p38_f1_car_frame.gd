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
 var meshes=0;var surfaces=0;var triangles=0;var frame=0;var old_rail=0;var wall=0;var roof=0
 for m in n.find_children("*","MeshInstance3D",true,false):
  meshes+=1
  for s in m.mesh.get_surface_count():
   surfaces+=1;var a=m.mesh.surface_get_arrays(s);var count=a[Mesh.ARRAY_INDEX].size()/3;triangles+=count;var mat=m.mesh.surface_get_material(s)
   if mat.resource_name=="P35 F1 queue observed muted galvanized rail PBR 2K":old_rail+=count
   if mat.resource_name=="P36 F1 underpass observed silver diamond plate 2K":wall+=count
   if mat.resource_name=="P36 F1 underpass existing concrete soffit visual 2K":roof+=count
   if mat.resource_name=="P38 F1 red number 10 observed black screen frame visual":
    frame+=count;var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var nn:PackedVector3Array=a[Mesh.ARRAY_NORMAL];var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
    for k in range(0,ix.size(),3):
     var A=v[ix[k]];var B=v[ix[k+1]];var C=v[ix[k+2]];assert((B-A).cross(C-A).length()>.000000001)
     for z in range(k,k+3):
      var w=v[ix[z]]+m.position;assert(w.x>=23.439 and w.x<=23.582 and w.y>=.536 and w.y<=.767 and w.z>=-93.852 and w.z<=-93.118)
      assert(nn[ix[z]].is_finite() and nn[ix[z]].length()>.99)
 assert(meshes==12 and surfaces==151 and triangles==283884 and frame==564 and old_rail==480 and wall==104 and roof==2155)
 print("P38_F1_CAR_FRAME_PASS ",meshes," meshes ",triangles," tris; 564 exact frame visual tris; exact packed asset pin; original underpass/rails retained")
 n.free();quit()
