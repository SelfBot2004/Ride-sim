extends SceneTree
# Rebuilt R3 source-relative pirate skull landmark, not lost V5. Native importer + actual scenic loader
# dependency lifetime. This deliberately does not admit collision or a new route.
const SKULL_ID:="metropolis_pirate_skull_landmark"
const SKULL_PATH:="res://scenic_previews/metropolis_pirate_skull_landmark.glb"
const SKULL_SHA:="2f501e2ba028ce603b96d16ff004cd4aebc3aa40d604fdb78eafbc4d4cc60d87"
const SCENIC_SHA:="252499aabfe7d7aa74f900a3c4e8be8775f27425e9b2d1c8e286c53e15d31feb"
class ActualStub extends Node3D:
 var model_nodes:Dictionary={}
 var _pending:Dictionary={}
func _initialize()->void:call_deferred("run")
func pump(s:Node,pred:Callable)->bool:
 # Fixed-FPS SceneTree timers advance simulation time, not threaded loader wall time.
 var deadline:=Time.get_ticks_msec()+15000
 while Time.get_ticks_msec()<deadline:
  s._process(.36)
  if pred.call():return true
  OS.delay_msec(5)
  await process_frame
 return false
func clean(n:Node)->bool:
 if n.get_script()!=null or not (n.get_class() in ["Node3D","MeshInstance3D"]):return false
 for c:Node in n.get_children():
  if not clean(c):return false
 return true
func run()->void:
 var before:=FileAccess.get_sha256("res://actual_assets/manifest.json")
 var collision:=FileAccess.get_sha256("res://actual_assets/paving_collision.bin")
 assert(collision=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 assert(FileAccess.get_sha256("res://data/scenic_preview_manifest.json")==SCENIC_SHA)
 if FileAccess.file_exists(SKULL_PATH):assert(FileAccess.get_sha256(SKULL_PATH)==SKULL_SHA)
 var w:=Node3D.new();root.add_child(w)
 var p:=Node3D.new();p.name="Player";p.position=Vector3(-20.1,.46,94.0);w.add_child(p)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 assert(s.rows.size()==45)
 var keep:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if row.id==SKULL_ID:keep.append(row)
 assert(keep.size()==1 and keep[0].requires_actual=="paving" and keep[0].group=="scenery" and keep[0].collision==false and keep[0].ride_admitted==false and keep[0].sha256==SKULL_SHA)
 s.rows=keep
 for i:int in range(6):s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty(),"no skull while original paving absent")
 var paving:=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 s._process(.36);assert(not s.pending.is_empty())
 actual.model_nodes.erase("paving");paving.queue_free()
 assert(await pump(s,func():return s.pending.is_empty()))
 assert(s.loaded.is_empty(),"stale skull request must be dropped after parent removes")
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(SKULL_ID)))
 var skull:Node3D=s.loaded[SKULL_ID]
 assert(clean(skull) and skull.find_children("*","CollisionObject3D",true,false).is_empty())
 var mesh_nodes:=skull.find_children("*","MeshInstance3D",true,false)
 var faces:=0;var surfaces:=0;var maps:=0;var box:=AABB();var first:=true
 for obj:Node in mesh_nodes:
  var mesh_node:=obj as MeshInstance3D
  assert(mesh_node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
  var mesh:=mesh_node.mesh as ArrayMesh;assert(mesh!=null)
  var b:AABB=mesh_node.global_transform*mesh.get_aabb();box=b if first else box.merge(b);first=false
  surfaces+=mesh.get_surface_count()
  for k:int in mesh.get_surface_count():
   assert(mesh.surface_get_primitive_type(k)==Mesh.PRIMITIVE_TRIANGLES)
   faces+=int(mesh.surface_get_array_index_len(k)/3)
   var mat:=mesh.surface_get_material(k) as StandardMaterial3D;assert(mat!=null)
   if mat.albedo_texture!=null:
    maps+=1;assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
    assert(mat.normal_enabled and mat.normal_texture!=null and mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
 assert(mesh_nodes.size()==10 and surfaces==10 and faces==29369 and maps==3)
 assert(box.position.distance_to(Vector3(-22.040000916,.327277988,92.580001831))<.002)
 assert(box.end.distance_to(Vector3(-18.159999847,5.655000210,95.432502747))<.002)
 assert(s.residency_report().mesh_instances==mesh_nodes.size() and s.residency_report().triangles==faces)
 paving.queue_free();s._process(.0)
 assert(not s.loaded.has(SKULL_ID) and not skull.visible and s.residency_report().triangles==0)
 actual.model_nodes.clear();await process_frame
 assert(not is_instance_valid(skull))
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(SKULL_ID)))
 p.position=Vector3(-10000,0,-10000)
 assert(await pump(s,func():return s.loaded.is_empty() and s.pending.is_empty()))
 await process_frame
 assert(s.get_child_count()==0 and s.residency_report().triangles==0 and s.resident_dependencies.is_empty())
 assert(FileAccess.get_sha256("res://actual_assets/manifest.json")==before and FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==collision)
 print("P72R_METROPOLIS_SKULL_PASS 45 scenic rows; new rebuilt R3 not lost V5; parent-only residency/stale request/unload; 29369 visual-only tris, 10 surfaces, 3 original 2K PBR surfaces, exact bounds; actual manifest and collision unchanged")
 quit()
