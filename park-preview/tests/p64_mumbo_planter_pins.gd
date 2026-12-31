extends SceneTree
const RING=preload("res://scripts/mumbo_f1_planter_blockers_runtime.gd")
var failures:=0
var checks:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func fixture(path:String,body:String)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE);f.store_string(body);f.close()
func run()->void:
 var d:=RING.verified_sources()
 ck(not d.is_empty() and d.triangles==2936 and d.beds.size()==4 and d.get("packaged_imported_scene_pins")==RING.IMPORTED_MODEL_PINS,"exact P63 source + P59 imported production scene pins")
 if d.is_empty():quit(1);return
 var stale:="user://p64_mumbo_stale.bin";fixture(stale,"stale")
 for p:String in [RING.META,RING.DATA,RING.PLANTERS,RING.HUB,RING.IMPORTED_MODEL_PINS[RING.PLANTERS].path,RING.IMPORTED_MODEL_PINS[RING.HUB].path,"res://data/terrain_heights.bin","res://data/terrain_meta.json","res://actual_assets/paving_collision.bin","res://actual_assets/paving_collision.json","res://data/cliff_facilities_walk.json","res://scripts/player.gd"]:
  ck(RING.verified_sources({p:stale}).is_empty(),"stale exact pin fails "+p)
 var scn_bad:="user://p64_mumbo_bad_scenic.json";var actual_bad:="user://p64_mumbo_bad_actual.json"
 var sm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RING.SCENIC_MANIFEST));var am:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RING.ACTUAL_MANIFEST))
 var row:Dictionary={}
 for rec:Dictionary in sm.models:
  if rec.id==RING.VISUAL_ID:row=rec
 ck(not row.is_empty(),"exact visual row exists")
 var duplicate:=sm.duplicate(true);duplicate.models.append(row.duplicate(true));fixture(scn_bad,JSON.stringify(duplicate))
 ck(RING.verified_sources({RING.SCENIC_MANIFEST:scn_bad}).is_empty(),"duplicate scenic identity rejected")
 row.collision=true;fixture(scn_bad,JSON.stringify(sm));ck(RING.verified_sources({RING.SCENIC_MANIFEST:scn_bad}).is_empty(),"visual-only invariant preserved")
 row.collision=false;row.sha256="stale";fixture(scn_bad,JSON.stringify(sm));ck(RING.verified_sources({RING.SCENIC_MANIFEST:scn_bad}).is_empty(),"stale scenic asset row rejected")
 for rec:Dictionary in am.models:
  if rec.id=="hub_context":rec.asset_sha256="stale"
 fixture(actual_bad,JSON.stringify(am));ck(RING.verified_sources({RING.ACTUAL_MANIFEST:actual_bad}).is_empty(),"stale actual owner row rejected")
 for p:String in [stale,scn_bad,actual_bad]:DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
 print("P64_MUMBO_PLANTER_PINS_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
