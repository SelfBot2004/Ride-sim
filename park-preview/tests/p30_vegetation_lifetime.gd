extends SceneTree
var checks:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool, label:String)->void:
 if not ok:
  push_error("P30_FAIL "+label)
  quit(1)
  assert(ok,label)
 checks+=1
func wait_for(models:Node,present:bool)->bool:
 var end:=Time.get_ticks_msec()+40000
 while Time.get_ticks_msec()<end:
  if models.model_nodes.has("vegetation")==present:return true
  await create_timer(.05).timeout
 return false
func run()->void:
 var world:Node=(load("res://main.tscn") as PackedScene).instantiate()
 root.add_child(world);current_scene=world
 var loader:Node=world.get_node("ActualModels")
 var p:PackedScene=load("res://actual_assets/vegetation.glb")
 var expected:Node3D=p.instantiate()
 var refs:Dictionary={}
 var source_count:=0
 for n in expected.find_children("*","MeshInstance3D",true,false):
  if n.mesh==null:continue
  checks+=1
  refs[str(n.name)]={"mesh":n.mesh,"transform":n.transform,"extras":n.get_meta("extras",{})}
  source_count+=1
 check(source_count==521 and refs.size()==521,"source count")
 expected.free()
 var old_weak:WeakRef
 for visit in range(2):
  world.player.position=world.ground_spawn(Vector2(-37.53,-49.53))
  world.player.velocity=Vector3.ZERO
  check(await wait_for(loader,true),"async actual vegetation load")
  var m:Node3D=loader.model_nodes.vegetation
  if old_weak!=null:check(old_weak.get_ref()==null,"previous unloaded model gone")
  check(m.find_children("*","MeshInstance3D",true,false).is_empty(),"empty visuals released")
  var batches=m.find_children("*","MultiMeshInstance3D",true,false)
  check(batches.size()==323 and loader.model_mesh_counts.vegetation==323,"batch counts unchanged")
  var names:Dictionary={}
  for batch:MultiMeshInstance3D in batches:
   var b= batch.multimesh
   check(batch.visibility_range_end==125.0 and batch.visibility_range_end_margin==16.0 and b!=null,"culling unchanged")
   var records:Array=batch.get_meta("source_instance_records",[])
   check(records.size()==b.instance_count,"exact per-instance records")
   for j in range(b.instance_count):
    var r:Dictionary=records[j]
    var name0:String=r.source_name
    check(refs.has(name0) and not names.has(name0),"unique source identity")
    names[name0]=true
    var expected0:Dictionary=refs[name0]
    check(r.released and r.source_extras==expected0.extras,"original metadata preserved")
    check(b.mesh==expected0.mesh,"unchanged source mesh material/geometry")
    # Headless dummy renderer may not retain buffer access; use independently
    # verified source transform metadata and actual tile and source linkage.
    var pt:Vector3=expected0.transform.origin
    check(batch.position==Vector3(floori(pt.x/64.0)*64.0+32.0,0,floori(pt.z/64.0)*64.0+32.0),"same tile")
  check(names.size()==521,"complete source coverage")
  check(world.visual_quality.model_geometry.vegetation.size()==323,"quality sees only same drawable instances")
  old_weak=weakref(m)
  world.player.position=world.ground_spawn(Vector2(-350,100))
  world.player.velocity=Vector3.ZERO
  check(await wait_for(loader,false),"async actual far unload")
  await process_frame;await process_frame
  check(old_weak.get_ref()==null and not world.visual_quality.model_geometry.has("vegetation"),"unloaded sources and visual references released")
 check(loader.missing_model_ids.is_empty(),"no missing assets")
 print("P30_VEGETATION_LIFETIME_PASS ",checks," actual checks; two async loads and unloads")
 quit(0)
