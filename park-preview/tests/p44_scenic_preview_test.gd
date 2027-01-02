extends SceneTree
var failures=0
func ck(ok:bool,label:String)->void:
 if not ok:
  failures+=1; push_error(label)
func _initialize()->void:call_deferred("run")
func clean(n:Node)->bool:
 if n.get_script()!=null or not (n.get_class() in ["Node3D","MeshInstance3D"]):return false
 for c in n.get_children():
  if not clean(c):return false
 return true
func tri(n:Node)->int:
 var count=0
 if n is MeshInstance3D and n.mesh!=null:
  for i in n.mesh.get_surface_count():count+=int(n.mesh.surface_get_array_index_len(i)/3)
 for c in n.get_children():count+=tri(c)
 return count
func pump(preview:Node,pred:Callable)->bool:
 for i in range(600):
  preview._process(.36)
  if pred.call():return true
  await create_timer(.02).timeout
 return false
func run()->void:
 var before=FileAccess.get_sha256("res://actual_assets/manifest.json")
 var w=Node3D.new();root.add_child(w)
 var p=Node3D.new();p.name="Player";p.position=Vector3(-10000,0,-10000);w.add_child(p)
 var s=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 ck(s.rows.size()>=3 and s.rows.any(func(row):return row.id=="mumbo") and s.rows.any(func(row):return row.id=="kumali") and s.rows.any(func(row):return row.id=="gallopers"),"original three ride records present")
 p.position=Vector3(25,10,-192)
 ck(await pump(s,func():return s.loaded.has("mumbo") and s.loaded.has("kumali")),"north previews actually load")
 ck(not s.loaded.has("gallopers"),"south preview stays absent")
 var stats:Dictionary=s.residency_report()
 var count:int=0
 for id:Variant in s.loaded:count+=tri(s.loaded[id])
 ck(stats.available==s.rows.size() and stats.loaded==s.loaded.size() and stats.triangles==count and stats.mesh_instances>0,"scenic residue is independently counted from admitted native meshes")
 for id in ["mumbo","kumali"]:
  if s.loaded.has(id):
   ck(clean(s.loaded[id]),id+" mesh-only subtree")
   ck(tri(s.loaded[id])==({"mumbo":172060,"kumali":130996}[id]),id+" exact tris")
 p.position=Vector3(157.687,7,416.115);s._process(.36)
 p.position=Vector3(-10000,0,-10000)
 ck(await pump(s,func():return s.pending.is_empty() and s.loaded.is_empty()),"stale load discarded and north unload")
 await process_frame
 p.position=Vector3(157.687,7,416.115)
 ck(await pump(s,func():return s.loaded.has("gallopers")),"south preview loads after stale request")
 ck(not s.loaded.has("mumbo") and not s.loaded.has("kumali"),"north absent")
 if s.loaded.has("gallopers"):
  ck(clean(s.loaded.gallopers),"gallopers visual-only subtree");ck(tri(s.loaded.gallopers)==90036,"gallopers exact tris")
 p.position=Vector3(-10000,0,-10000)
 ck(await pump(s,func():return s.loaded.is_empty() and s.pending.is_empty()),"all unload")
 await process_frame
 ck(s.get_child_count()==0,"no lingering scenic nodes")
 var end_stats:Dictionary=s.residency_report()
 ck(end_stats.loaded==0 and end_stats.triangles==0 and end_stats.mesh_instances==0 and not end_stats.pending and s.resident_counts.is_empty(),"all native scenic counts released on unload; no stale load metrics")
 ck(FileAccess.get_sha256("res://actual_assets/manifest.json")==before,"actual manifest untouched")
 print("SCENIC_PREVIEW_TEST ","PASS" if failures==0 else "FAIL "+str(failures));quit(failures)
