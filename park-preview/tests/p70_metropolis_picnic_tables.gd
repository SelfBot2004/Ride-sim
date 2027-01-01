extends SceneTree
## Exact static source-relative table group, no physical collision or access change.
const ID="metropolis_picnic_tables_11"
const PATH="res://scenic_previews/metropolis_picnic_tables_11.glb"
const SHA="9bf55170d16d4b12e1b9e8973011f76af4bdfea8f1aa3498cbb8345783c57a92"
const CENTERS=[Vector2(-26.446596657567895,78.93172379688572),Vector2(-23.18402179912664,78.85291781450277),Vector2(-19.581941576495442,78.90726983693182),Vector2(-16.18402179912664,78.89874639817587),Vector2(-16.18402179912664,82.6341064819619),Vector2(-26.18402179912664,85.88876446669534),Vector2(-26.184021799126645,89.7689658167008),Vector2(-22.62354706421855,100.83002696143164),Vector2(-22.669827283190245,104.30518961430063),Vector2(-22.657110302794764,107.3051896143006),Vector2(-15.686301914039462,107.30518961430062)]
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
func run()->void:
 assert(FileAccess.get_sha256("res://data/scenic_preview_manifest.json")=="4937fda6c15da6f028fa11be0e7414c0c147e797c634235471ea86d2cc7adb59")
 var mf:=FileAccess.get_sha256("res://actual_assets/manifest.json")
 var coll:=FileAccess.get_sha256("res://actual_assets/paving_collision.bin")
 assert(coll=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 if FileAccess.file_exists(PATH):assert(FileAccess.get_sha256(PATH)==SHA)
 var w:=Node3D.new();root.add_child(w)
 var player:=Node3D.new();player.name="Player";player.position=Vector3(-20,.4,90);w.add_child(player)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 assert(s.rows.size()==43)
 var keep:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if row.id==ID:keep.append(row)
 assert(keep.size()==1 and keep[0].sha256==SHA and keep[0].path==PATH and keep[0].collision==false and keep[0].ride_admitted==false and keep[0].requires_actual=="paving")
 s.rows=keep
 for k:int in 6:s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty())
 var paving:=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 s._process(.36);assert(not s.pending.is_empty());actual.model_nodes.clear();paving.queue_free()
 assert(await pump(s,func():return s.pending.is_empty()))
 assert(s.loaded.is_empty())
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(ID)))
 var node:Node3D=s.loaded[ID]
 assert(node.get_script()==null and node.find_children("*","CollisionObject3D",true,false).is_empty())
 var ms:=node.find_children("*","MeshInstance3D",true,false)
 assert(ms.size()==1 and ms[0].get_script()==null)
 var mesh_node:=ms[0] as MeshInstance3D
 var mesh:=mesh_node.mesh as ArrayMesh
 assert(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)==2112*3 and mesh_node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
 var box:AABB=mesh_node.global_transform*mesh.get_aabb()
 assert(box.position.distance_to(Vector3(-27.276596069335938,.33715569972991943,78.17041778564453))<.002)
 assert(box.end.distance_to(Vector3(-14.856302261352539,1.2896822690963745,107.98768615722656))<.002)
 var a:Array=mesh.surface_get_arrays(0);var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var ii:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var counts:=PackedInt32Array();counts.resize(11)
 for k:int in range(0,ii.size(),3):
  var center:=Vector3.ZERO
  for j:int in 3:center+=mesh_node.global_transform*v[ii[k+j]]
  center/=3.0;var xz=Vector2(center.x,center.z);var matched:=-1
  for j:int in CENTERS.size():
   var d:Vector2=(xz-CENTERS[j]).abs()
   if d.x<=.87+0.002 and d.y<=.76+0.002:
    assert(matched==-1);matched=j
  assert(matched>=0);counts[matched]+=1
 for n:int in counts:assert(n==192)
 var mat:=mesh.surface_get_material(0) as StandardMaterial3D
 assert(mat!=null and mat.albedo_texture!=null and mat.normal_texture!=null and mat.normal_enabled and absf(mat.normal_scale-.69)<.002)
 assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048 and mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
 assert(s.residency_report().triangles==2112 and s.residency_report().mesh_instances==1)
 paving.queue_free();s._process(.0);assert(not s.loaded.has(ID) and not node.visible);actual.model_nodes.clear();await process_frame
 assert(not is_instance_valid(node) and s.residency_report().triangles==0)
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(ID)))
 player.position=Vector3(-10000,0,-10000)
 assert(await pump(s,func():return s.loaded.is_empty() and s.pending.is_empty()))
 await process_frame
 assert(s.get_child_count()==0 and s.resident_dependencies.is_empty() and s.residency_report().triangles==0)
 assert(FileAccess.get_sha256("res://actual_assets/manifest.json")==mf and FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==coll)
 print("P70_METROPOLIS_PICNIC_TABLES_PASS one mesh, 2112 tris, 11 source-relative 192-triangle visual groups, two 2K PBR maps, parent residency and stale unload verified; no collider")
 quit()
