extends SceneTree
const GUARD=preload("res://scripts/fence_collision.gd")
const GLB="res://actual_assets/fences.glb"
const OLD="5626fcf402d8a783dc2f6526d2e97c13a90958626d22300f2c4cf435d0c5f7fc"
const NEW="98683c9402f496b7a1467587b3c4462b2637c509db29d5bbfb9eaff0c66834e6"
const COLLIDER="45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056"
const KEY="p68_scoped_kumali_fence_material_derivative"
const ABSENT="res://nonexistent-p68-raw-glb.gltf"
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));var md:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/fence_collision.json"));var row:Dictionary={}
 for r:Dictionary in mf.models:
  if r.id=="fences":row=r
 ck(row.asset_sha256==NEW and md.visual_sha256==NEW and GUARD.source_binding(row,md),"production exact approved source visual and raw if present")
 ck(GUARD.source_binding(row,md,ABSENT),"packed raw stripped exact narrow source binding")
 var x:=row.duplicate(true);x.erase(KEY);ck(not GUARD.source_binding(x,md,ABSENT),"known new without derivative fails")
 x=row.duplicate(true);x[KEY]["source_visual_sha256"]=NEW;ck(not GUARD.source_binding(x,md,ABSENT),"stale historical source proof fails")
 x=row.duplicate(true);x[KEY]["spatial_remap_certifies_source_visual_sha256"]=NEW;ck(not GUARD.source_binding(x,md,ABSENT),"old remap cannot certify newly added UV")
 x=row.duplicate(true);x[KEY]["derivative_visual_sha256"]=OLD;ck(not GUARD.source_binding(x,md,ABSENT),"stale derivative visual fails")
 x=row.duplicate(true);x[KEY]["source_geometry_exact"]=false;ck(not GUARD.source_binding(x,md,ABSENT),"geometry proof missing fails")
 x=row.duplicate(true);x[KEY]["original_position_normal_accessor_and_binary_prefix_exact"]=false;ck(not GUARD.source_binding(x,md,ABSENT),"source prefix proof missing fails")
 x=row.duplicate(true);x[KEY]["new_uv_attribute_only_on_material_partition"]=false;ck(not GUARD.source_binding(x,md,ABSENT),"UV scope false fails")
 x=row.duplicate(true);x[KEY]["material_partition_triangles"]=1237;ck(not GUARD.source_binding(x,md,ABSENT),"wrong face partition fails")
 x=row.duplicate(true);x[KEY]["source_triangle_count"]=70645;ck(not GUARD.source_binding(x,md,ABSENT),"wrong geometry count fails")
 x=row.duplicate(true);x[KEY]["default_native_position_quantization_max_m"]=.001;ck(not GUARD.source_binding(x,md,ABSENT),"native quantization limit fails")
 x=row.duplicate(true);x[KEY]["source_collision_sha256"]=NEW;ck(not GUARD.source_binding(x,md,ABSENT),"new source collider proof fails")
 var y:=md.duplicate(true);y["sha256"]=NEW;ck(not GUARD.source_binding(row,y,ABSENT),"stale/shared collider metadata fails")
 y=md.duplicate(true);y["source_sha256"]=NEW;ck(not GUARD.source_binding(row,y,ABSENT),"forged source master fails")
 y=md.duplicate(true);y["visual_sha256"]=OLD;ck(not GUARD.source_binding(row,y,ABSENT),"old visual metadata with new candidate fails")
 x=row.duplicate(true);x["asset_sha256"]="f".repeat(64);x[KEY]["derivative_visual_sha256"]=x.asset_sha256;y=md.duplicate(true);y.visual_sha256=x.asset_sha256;ck(not GUARD.source_binding(x,y,ABSENT),"unknown visual even matching forged metadata rejected")
 x.erase(KEY);ck(not GUARD.source_binding(x,y,ABSENT),"unknown visual cannot inherit historical remap")
 x=row.duplicate(true);x["asset_sha256"]=OLD;x.erase(KEY);y=md.duplicate(true);y.visual_sha256=OLD;ck(GUARD.source_binding(x,y,ABSENT),"exact legacy original visual without derivative remains admitted")
 x[KEY]=row[KEY];ck(not GUARD.source_binding(x,y,ABSENT),"legacy original with wrong derivative provenance rejected")
 ck(not GUARD.source_binding(row,md,"res://actual_assets/fence_collision.bin"),"wrong raw visual file bytes rejected")
 ck(FileAccess.get_sha256("res://actual_assets/fence_collision.bin")==COLLIDER,"original physical collision bytes exact")
 var fixture:=Node3D.new();root.add_child(fixture);var guard:=Node3D.new();guard.set_script(GUARD);fixture.add_child(guard)
 ck(guard.available and guard.records.size()==51,"native fence collision source exact 51 chunks")
 guard.set_model_active(true);guard.update_near(Vector2(110,-152));await physics_frame
 var active_tris:=0
 for t:Dictionary in guard.records:
  if guard.active.has(t.key):
   var body:StaticBody3D=guard.active[t.key];var shape:ConcavePolygonShape3D=body.get_child(0).shape
   ck(shape.get_faces().size()==int(t.count)*3,"exact resident original tile "+str(t.key));active_tris+=int(t.count)
 ck(active_tris>0,"actual south path existing physical fence populated")
 guard.set_model_active(false);ck(guard.active.is_empty(),"original collision stream unload intact")
 var s:=load(GLB) as PackedScene;ck(s!=null,"actual imported native visual")
 if s==null:quit(1);return
 var n:=s.instantiate();fixture.add_child(n);var meshes=n.find_children("*","MeshInstance3D",true,false);ck(meshes.size()==26,"unchanged actual 26 mesh instances");var tris:=0;var wood:=0;var surfaces:=0
 for item:MeshInstance3D in meshes:
  var mesh:=item.mesh
  for k in mesh.get_surface_count():
   var count:=int(mesh.surface_get_array_index_len(k)/3);tris+=count;surfaces+=1;var mat:StandardMaterial3D=mesh.surface_get_material(k)
   if mat.resource_name.contains("P67 Kumali south"):
    wood+=count;ck(mat.metallic==0 and absf(mat.roughness-.84)<.001 and mat.normal_enabled,"actual native timber PBR");ck(mat.albedo_texture.get_width()==2048 and mat.normal_texture.get_width()==2048,"actual native 2K original texture")
 ck(tris==70644 and wood==1236 and surfaces==27,"exact all 70644 visual triangles, partition only 1236, 27 surfaces")
 ck(n.find_children("*","CollisionObject3D",true,false).is_empty(),"visual asset creates no new collision")
 fixture.queue_free();await process_frame;print("P68_KUMALI_FENCE_MATERIAL_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," source_triangles=",tris," wood=",wood," resident_collision_triangles=",active_tris);quit(0 if failures==0 else 1)
