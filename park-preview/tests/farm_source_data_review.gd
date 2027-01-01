extends SceneTree
const Farm=preload("res://scripts/farm_nature_side_loop_data.gd")
const Pin=preload("res://scripts/farm_nature_side_loop_pack_pin.gd")
const Digest=preload("res://scripts/route_digest_scope.gd")
var checks:=0
var fail:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:fail+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 var d:=Farm.verified()
 ck(not d.is_empty(),"raw exact farm candidate")
 if d.is_empty():quit(1);return
 ck(d.points.size()==82 and d.bidirectional_sections==164 and d.grounded_frames==749,"native proof counters")
 var scope:=Digest.new()
 var again:=Farm.verified("res://data/park_map_data.json",scope)
 ck(again==d,"memo transaction equals fresh raw decision")
 ck(scope.physical_reads<scope.logical_reads,"duplicate reads scoped")
 scope.close()
 ck(Farm.verified("res://data/park_map_data.json",scope).is_empty(),"closed scope fail closed")
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 for id:String in Pin.BINDINGS:
  var b:Dictionary=Pin.BINDINGS[id]
  var cfg:=ConfigFile.new()
  ck(cfg.load(b.path+".import")==OK,id+" current raw remap")
  ck(Pin.manifest_matches(b,manifest),id+" unique manifest")
  ck(Pin.remap_matches(b,cfg),id+" exact import semantics")
  ck(Pin.packed_binding_matches(b.path,b.raw_sha256,cfg,manifest,b.imported_sha256,true,false),id+" pure packed expected exact")
  ck(not Pin.packed_binding_matches(b.path,b.raw_sha256,cfg,manifest,"",true,false),id+" wrong scene SHA")
  ck(not Pin.packed_binding_matches(b.path,b.raw_sha256,cfg,manifest,b.imported_sha256,false,false),id+" missing resource")
  ck(not Pin.packed_binding_matches(b.path,b.raw_sha256,cfg,manifest,b.imported_sha256,true,true),id+" competing remap")
  ck(not Pin.packed_binding_matches(b.path,"0".repeat(64),cfg,manifest,b.imported_sha256,true,false),id+" stale raw SHA")
  ck(not Pin.raw_or_imported_matches(b.path,b.raw_sha256,true,"f".repeat(64),true),id+" wrong raw cannot fallback")
  ck(Pin.raw_or_imported_matches(b.path,b.raw_sha256,true,b.raw_sha256,false),id+" raw exact")
  ck(not Pin.raw_or_imported_matches("res://actual_assets/unknown.glb",b.raw_sha256,false,"",true),id+" unknown fallback refused")
  var bad:Dictionary=manifest.duplicate(true)
  for row:Variant in bad.models:
   if row.id==id:bad.models.append(row.duplicate(true));break
  ck(not Pin.manifest_matches(b,bad),id+" duplicate row fails")
  cfg.set_value("remap","uid","uid://wrong")
  ck(not Pin.remap_matches(b,cfg),id+" wrong UID fails")
  cfg.set_value("remap","uid",b.uid)
  cfg.set_value("remap","path.android",b.imported_scene)
  ck(not Pin.remap_matches(b,cfg),id+" feature remap fails")
  ck(Pin.binding_metadata_matches(id,d.source_imported_bindings[id]),id+" exact route binding metadata")
  var badbind:Dictionary=d.source_imported_bindings[id].duplicate(true)
  badbind.triangles+=1
  ck(not Pin.binding_metadata_matches(id,badbind),id+" malformed route binding metrics")
 ck(Farm.verified("res://data/missing.json").is_empty(),"missing alternate map rejected")
 ck(Farm.verified()==d,"fresh source remains valid")
 print("FARM_SOURCE_DATA_STAGE ",JSON.stringify({"pass":fail==0,"checks":checks,"failed":fail,"actual_source":FileAccess.get_sha256(Farm.PATH),"scope_logical":scope.logical_reads,"scope_physical":scope.physical_reads}))
 quit(1 if fail else 0)
