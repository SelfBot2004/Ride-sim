extends Node3D
## Separate user-authorized scenic mockups. Never enter actual-model or ride admissions.
const MANIFEST="res://data/scenic_preview_manifest.json"
const LOAD_DISTANCE:=125.0
const UNLOAD_DISTANCE:=175.0
var rows:Array[Dictionary]=[]
var loaded:Dictionary={}
var pending:Dictionary={}
var resident_counts:Dictionary={}
var resident_dependencies:Dictionary={}
var elapsed:=0.0
func _ready()->void:
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=[477811.6840217991,480005.8051896143,23.0] or not d.get("models") is Array:return
 var seen:Dictionary={}
 for row:Variant in d.get("models",[]):
  if not row is Dictionary:continue
  var id:=str(row.get("id",""));var p:=str(row.get("path",""));var a:Variant=row.get("bounds_xz")
  if id.is_empty() or seen.has(id) or seen.has(p) or not p.begins_with("res://scenic_previews/") or not p.ends_with(".glb") or ".." in p:continue
  if row.get("status")!="approximate_visual_only" or row.get("collision")!=false or row.get("ride_admitted")!=false or not a is Array or a.size()!=4:continue
  var dep:Variant=row.get("requires_actual","")
  if not dep is String or (dep!="" and (row.get("group")!="scenery" or not dep in ["velocity_station","fences","paving"])):continue
  if not ResourceLoader.exists(p,"PackedScene"):continue
  if FileAccess.file_exists(p) and FileAccess.get_sha256(p)!=row.get("sha256"):continue
  var box:=Rect2(float(a[0]),float(a[1]),float(a[2])-float(a[0]),float(a[3])-float(a[1]))
  if not box.position.is_finite() or not box.size.is_finite() or box.size.x<0 or box.size.y<0:continue
  seen[id]=true;seen[p]=true;row["box"]=box;rows.append(row)
 print("SCENIC_PREVIEWS_READY ",rows.size()," approximate visual studies; no ride admission")
func distance(at:Vector2,box:Rect2)->float:
 return at.distance_to(at.clamp(box.position,box.end))
func safe_static(node:Node)->bool:
 if node.get_script()!=null or not (node.get_class() in ["Node3D","MeshInstance3D"]):return false
 if node is MeshInstance3D:
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for child:Node in node.get_children():
  if not safe_static(child):return false
 return true
# Count imported resident instances once on admission, not every diagnostic refresh.
# These counts describe asset residency, never actual GPU draw or frame throughput.
func _count_geometry(node:Node)->Vector2i:
 var result:=Vector2i.ZERO
 if node is MeshInstance3D and node.mesh is ArrayMesh:
  result.x+=1
  var mesh:ArrayMesh=node.mesh
  for i:int in mesh.get_surface_count():
   if mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
   var n:=mesh.surface_get_array_index_len(i)
   result.y+=int((n if n>0 else mesh.surface_get_array_len(i))/3)
 for child:Node in node.get_children():result+=_count_geometry(child)
 return result
func residency_report()->Dictionary:
 var count:=Vector2i.ZERO
 for id:Variant in loaded:
  if resident_counts.has(id):count+=resident_counts[id]
 return {"available":rows.size(),"loaded":loaded.size(),"pending":not pending.is_empty(),"mesh_instances":count.x,"triangles":count.y}
# Small source-relative details must never float before/after their actual parent
# scene. The dependency is a residency guard only; no access or collision changes.
func dependency_ready(id:String)->bool:
 if id.is_empty():return true
 var actual:=get_parent().get_node_or_null("ActualModels")
 if not is_instance_valid(actual):return false
 var models:Variant=actual.get("model_nodes")
 if not models is Dictionary or not models.has(id):return false
 var parent:Variant=models[id]
 return is_instance_valid(parent) and parent is Node3D and parent.is_inside_tree() and not parent.is_queued_for_deletion()
func _forget(id:String)->void:
 if loaded.has(id):
  if is_instance_valid(loaded[id]):loaded[id].hide();loaded[id].queue_free()
  loaded.erase(id)
 resident_counts.erase(id);resident_dependencies.erase(id)
func _process(delta:float)->void:
 var player:=get_parent().get_node_or_null("Player") as Node3D
 # Drain a pending request even if Player disappeared; never instantiate a stale result.
 var at:=Vector2.ZERO if player==null else Vector2(player.global_position.x,player.global_position.z)
 for id:Variant in resident_dependencies.keys():
  if not dependency_ready(str(resident_dependencies[id])):_forget(str(id))
 if not pending.is_empty():
  var p:=str(pending.path);var state:=ResourceLoader.load_threaded_get_status(p)
  if state==ResourceLoader.THREAD_LOAD_LOADED:
   var scene:=ResourceLoader.load_threaded_get(p) as PackedScene
   if player!=null and scene!=null and distance(at,pending.box)<=UNLOAD_DISTANCE and dependency_ready(str(pending.get("requires_actual",""))):
    var node:=scene.instantiate()
    if node is Node3D and safe_static(node):
     node.name="Approximate_"+str(pending.id);add_child(node);loaded[pending.id]=node
     resident_counts[pending.id]=_count_geometry(node)
     resident_dependencies[pending.id]=str(pending.get("requires_actual",""))
    else:
     node.free();rows.erase(pending)
   pending={}
  elif state==ResourceLoader.THREAD_LOAD_FAILED or state==ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
   rows.erase(pending);pending={}
 if player==null:return
 elapsed+=delta
 if elapsed<0.35:return
 elapsed=0
 var best:Dictionary={};var near:=INF
 for row:Dictionary in rows:
  var d:=distance(at,row.box);var id:=str(row.id)
  if loaded.has(id):
   if d>UNLOAD_DISTANCE:
    _forget(id)
  elif d<near and d<=LOAD_DISTANCE and dependency_ready(str(row.get("requires_actual",""))):best=row;near=d
 if pending.is_empty() and not best.is_empty():
  var actual:=get_parent().get_node_or_null("ActualModels")
  if actual!=null and actual.get("_pending") is Dictionary and not actual.get("_pending").is_empty():return
  if actual!=null and actual.has_method("has_priority_candidate") and actual.call("has_priority_candidate",at):return
  if ResourceLoader.load_threaded_request(str(best.path),"PackedScene")==OK:pending=best
  else:rows.erase(best)
