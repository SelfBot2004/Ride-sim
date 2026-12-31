extends SceneTree
const RING=preload("res://scripts/p59_planter_collision_runtime.gd")
var checks:=0
var failures:=0
func ck(ok:bool,label:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",label)
func _initialize()->void:call_deferred("run")
func write_fixture(path:String,value:Variant)->void:
 var f:=FileAccess.open(path,FileAccess.WRITE)
 f.store_string(str(value))
 f.close()
func run()->void:
 var d:=RING.verified_sources()
 ck(not d.is_empty() and d.schema==2 and d.triangles==1508,"exact P58 source+imported pins and row keys")
 var stale:="user://p59_bad_pin.bin"
 write_fixture(stale,"stale")
 for path:String in [RING.META,RING.DATA,"res://data/terrain_heights.bin","res://data/terrain_meta.json","res://actual_assets/paving_collision.bin","res://actual_assets/paving_collision.json","res://data/cliff_east_walk.json",RING.PLANTER,RING.PAVING,RING.MODEL_PINS[RING.PLANTER].imported_path,RING.MODEL_PINS[RING.PAVING].imported_path]:
  ck(RING.verified_sources({path:stale}).is_empty(),"stale pin fails "+path)
 # Per-row actual/scenic manifest validation does not prohibit unrelated approved models.
 var scenic:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RING.SCENIC_MANIFEST))
 var actual:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(RING.ACTUAL_MANIFEST))
 var scenic_bad:="user://p59_scenic_stale.json";var actual_bad:="user://p59_actual_stale.json"
 var row:Dictionary={}
 for node:Dictionary in scenic.models:
  if node.id==RING.VISUAL_ID:row=node
 ck(not row.is_empty(),"exact scenic row present")
 var dup=scenic.duplicate(true)
 dup.models.append(row.duplicate(true))
 write_fixture(scenic_bad,JSON.stringify(dup))
 ck(RING.verified_sources({RING.SCENIC_MANIFEST:scenic_bad}).is_empty(),"duplicate scenic row closed")
 row.collision=true;write_fixture(scenic_bad,JSON.stringify(scenic))
 ck(RING.verified_sources({RING.SCENIC_MANIFEST:scenic_bad}).is_empty(),"scenic collision invariant closed")
 row.collision=false;row.sha256="stale";write_fixture(scenic_bad,JSON.stringify(scenic))
 ck(RING.verified_sources({RING.SCENIC_MANIFEST:scenic_bad}).is_empty(),"stale scenic hash closed")
 for r:Dictionary in actual.models:
  if r.id=="paving":r.asset_sha256="stale"
 write_fixture(actual_bad,JSON.stringify(actual))
 ck(RING.verified_sources({RING.ACTUAL_MANIFEST:actual_bad}).is_empty(),"stale actual-paving visual manifest closed")
 for p:String in [stale,scenic_bad,actual_bad]:DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
 print("P59_PLANTER_PINS_", "PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures)
 quit(0 if failures==0 else 1)
