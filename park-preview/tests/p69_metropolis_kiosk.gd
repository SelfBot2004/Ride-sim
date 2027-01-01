extends SceneTree
# Separate visual-only source-relative kiosk. Native importer + actual scenic loader
# dependency lifetime. This deliberately does not admit collision or a new route.
const KIOSK_ID:="metropolis_seating_kiosk"
const KIOSK_PATH:="res://scenic_previews/metropolis_seating_kiosk.glb"
const KIOSK_SHA:="c5efc973b8e8c192f3cf39cd50b6e26051bf1cb7b7bd7db266a22e02910bac98"
const SCENIC_SHA:="4937fda6c15da6f028fa11be0e7414c0c147e797c634235471ea86d2cc7adb59"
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
 if FileAccess.file_exists(KIOSK_PATH):assert(FileAccess.get_sha256(KIOSK_PATH)==KIOSK_SHA)
 var w:=Node3D.new();root.add_child(w)
 var p:=Node3D.new();p.name="Player";p.position=Vector3(-17.5,.4,69.4);w.add_child(p)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 assert(s.rows.size()==43)
 var keep:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if row.id==KIOSK_ID:keep.append(row)
 assert(keep.size()==1 and keep[0].requires_actual=="paving" and keep[0].group=="scenery" and keep[0].collision==false and keep[0].ride_admitted==false and keep[0].sha256==KIOSK_SHA)
 s.rows=keep
 for i:int in range(6):s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty(),"no kiosk while original paving absent")
 var paving:=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 s._process(.36);assert(not s.pending.is_empty())
 actual.model_nodes.erase("paving");paving.queue_free()
 assert(await pump(s,func():return s.pending.is_empty()))
 assert(s.loaded.is_empty(),"stale kiosk request must be dropped after parent removes")
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(KIOSK_ID)))
 var kiosk:Node3D=s.loaded[KIOSK_ID]
 assert(clean(kiosk) and kiosk.find_children("*","CollisionObject3D",true,false).is_empty())
 var mesh_nodes:=kiosk.find_children("*","MeshInstance3D",true,false)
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
 assert(mesh_nodes.size()==10 and surfaces==10 and faces==883 and maps==2)
 assert(box.position.distance_to(Vector3(-21.507686615,.389999628,65.461547852))<.002)
 assert(box.end.distance_to(Vector3(-13.624300003,4.531494141,73.560737610))<.002)
 assert(s.residency_report().mesh_instances==mesh_nodes.size() and s.residency_report().triangles==faces)
 paving.queue_free();s._process(.0)
 assert(not s.loaded.has(KIOSK_ID) and not kiosk.visible and s.residency_report().triangles==0)
 actual.model_nodes.clear();await process_frame
 assert(not is_instance_valid(kiosk))
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(KIOSK_ID)))
 p.position=Vector3(-10000,0,-10000)
 assert(await pump(s,func():return s.loaded.is_empty() and s.pending.is_empty()))
 await process_frame
 assert(s.get_child_count()==0 and s.residency_report().triangles==0 and s.resident_dependencies.is_empty())
 assert(FileAccess.get_sha256("res://actual_assets/manifest.json")==before and FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==collision)
 print("P69_METROPOLIS_KIOSK_PASS 43 scenic rows; kiosk parent-only residency/stale request/unload; 883 visual-only tris, 10 surfaces, 2 original 2K PBR surfaces, exact bounds; actual manifest and collision unchanged")
 quit()
