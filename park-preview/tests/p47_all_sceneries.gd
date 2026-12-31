extends SceneTree
func _initialize()->void:call_deferred("run")
func clean(n:Node)->bool:
 if n.get_script()!=null or not (n.get_class() in ["Node3D","MeshInstance3D"]):return false
 for child:Node in n.get_children():
  if not clean(child):return false
 return true
func tris(n:Node)->int:
 var count:=0
 if n is MeshInstance3D and n.mesh!=null:
  for i:int in range(n.mesh.get_surface_count()):count+=int(n.mesh.surface_get_array_index_len(i)/3)
 for child:Node in n.get_children():count+=tris(child)
 return count
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var total:=0
 for row:Dictionary in m.models:
  assert(row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
  if row.has("requires_actual"):assert(row.group=="scenery" and row.requires_actual in ["velocity_station","fences","paving"])
  if FileAccess.file_exists(row.path):assert(FileAccess.get_sha256(row.path)==row.sha256)
  var scene:=load(row.path) as PackedScene;assert(scene!=null)
  var node:=scene.instantiate();assert(clean(node),row.id+" not mesh-only")
  var count:=tris(node);assert(count>0);print("SCENIC_NATIVE ",row.id," ",count," tris")
  total+=count;node.free();await process_frame
 print("P47_ALL_SCENIC_PASS ",m.models.size()," illustrative models ",total," total triangles; none admitted as rides")
 quit()
