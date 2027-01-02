extends SceneTree
const S=preload("res://scripts/route_digest_scope.gd")
const H=preload("res://scripts/exact_pack_source_pin.gd")
const Z=preload("res://scripts/zoo_main_north_link_data.gd")
const C=preload("res://scripts/cliff_facilities_loop_data.gd")
const F=preload("res://scripts/farm_nature_side_loop_data.gd")
const POND=preload("res://scripts/muddy_duck_pond_loop_data.gd")
const BROAD=preload("res://scripts/broad_park_walk_data.gd")
const MH="2d74d0677f0695c6b3452deefa4c5f34623bd445d99f40c4df2c9b303bd7b2b2"
const ATTACH=["_attach_hub_west_route","_attach_hub_cliff_route","_attach_cliff_east_route","_attach_cliff_facilities_route","_attach_cliff_facilities_loop","_attach_splosh_east_route","_attach_entrance_approach_route","_attach_entrance_inner_route","_attach_metropolis_arrival_walk","_attach_inner_underpass_link","_attach_inner_west_walk","_attach_metropolis_west_walk","_attach_zoo_paths_route","_attach_zoo_north_branch","_attach_zoo_main_north_link","_attach_zoo_nature_walk","_attach_farm_nature_side_loop","_attach_aquarium_west_walk","_attach_aquarium_east_loop","_attach_aquarium_shortcut_walk","_attach_muddy_duck_pond_loop","_attach_broad_park_walk_group"]
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func run()->void:
 var expect_packed:bool="--expect-packed" in OS.get_cmdline_user_args()
 ck(FileAccess.file_exists(H.PAVING)!=expect_packed and FileAccess.file_exists(H.HUB_CONTEXT)!=expect_packed,"actual source/pack environment")
 if failures>0:quit(1);return
 ck(S.open_for_map("res://data/park_map_data.json")==null,"desktop production map scope disabled")
 var tmp:="user://p74r_digest_mutable_fixture"
 var f:=FileAccess.open(tmp,FileAccess.WRITE);f.store_string("AAAA");f.close()
 var a:=S.hash_file(tmp)
 f=FileAccess.open(tmp,FileAccess.WRITE);f.store_string("BBBB");f.close()
 ck(a!=S.hash_file(tmp),"null scope strictly rereads same-size mutable bytes")
 DirAccess.remove_absolute(tmp)
 if expect_packed:
  var scope:Variant=S.new() # external test only; no desktop live memo override
  ck(H.verified_imported_paving(MH,scope) and H.verified_imported_hub_context(MH,scope),"exact current mounted approved imported pair")
  var before:int=scope.physical_reads
  ck(S.hash_file("actual_assets/manifest.json",scope)==MH and S.hash_file(H.MANIFEST,scope)==MH,"canonical aliases same actual digest")
  ck(scope.physical_reads==before,"same immutable file physically read once")
  ck(not H.exact_or_pack(H.PAVING,H.RAW_SHA,"0".repeat(64),scope) and not H.exact_or_pack(H.HUB_CONTEXT,H.HUB_RAW_SHA,"0".repeat(64),scope),"wrong expected manifest still rejected, even from memoized actual digest")
  ck(not H.exact_or_pack(H.PAVING,H.HUB_RAW_SHA,MH,scope),"cross-model digest denied")
  ck(not H.raw_or_imported_matches(H.HUB_CONTEXT,H.HUB_RAW_SHA,true,"0".repeat(64),true),"present wrong raw rejects imported fallback")
  ck(not H.exact_or_pack("actual_assets/absent.glb",H.HUB_RAW_SHA,MH,scope),"unlisted missing raw never accepted")
  ck(S.hash_file("res://actual_assets/hub_context.glb.import.path.etc2",scope)=="","nonexistent feature-suffixed path denied")
  var cfg:=ConfigFile.new()
  cfg.set_value("remap","importer","scene");cfg.set_value("remap","importer_version",1);cfg.set_value("remap","type","PackedScene");cfg.set_value("remap","uid",H.HUB_UID);cfg.set_value("remap","path",H.HUB_IMPORTED_SCENE)
  var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(H.MANIFEST))
  ck(H.hub_packed_binding_matches(cfg,manifest,H.HUB_IMPORTED_SHA,true,false),"pure exact hub binding")
  cfg.set_value("remap","path.etc2",H.IMPORTED_SCENE)
  ck(not H.hub_packed_binding_matches(cfg,manifest,H.HUB_IMPORTED_SHA,true,false),"feature override denied")
  cfg.erase_section_key("remap","path.etc2");cfg.set_value("remap","uid",H.UID)
  ck(not H.hub_packed_binding_matches(cfg,manifest,H.HUB_IMPORTED_SHA,true,false),"foreign UID denied")
  cfg.set_value("remap","uid",H.HUB_UID)
  var wrong:Dictionary=manifest.duplicate(true);var alias:Dictionary={}
  for row:Dictionary in wrong.models:
   if row.id=="hub_context":alias=row.duplicate(true)
  alias.id="unexpected_alias";wrong.models.append(alias)
  ck(not H.hub_packed_binding_matches(cfg,wrong,H.HUB_IMPORTED_SHA,true,false),"duplicate alias denied")
  ck(S.hash_file("res://missing.bin",scope)=="" and S.hash_file("res://../invalid",scope)=="","missing/traversal fail closed")
  ck(Z.verified("res://data/missing-map.json",scope).is_empty() and C.verified("res://data/missing-map.json",scope).is_empty() and F.verified("res://data/missing-map.json",scope).is_empty() and POND.verified("res://data/missing-map.json",scope).is_empty(),"invalid map rejected under scope")
  scope.close()
  ck(F.verified("res://data/park_map_data.json",scope).is_empty(),"closed scope rejects new farm route")
  ck(POND.verified("res://data/park_map_data.json",scope).is_empty(),"closed scope rejects pond route")
  for id:String in BROAD.IDS:ck(BROAD.verified(id,"res://data/park_map_data.json",scope).is_empty(),"closed scope rejects broad source walk "+id)
  ck(S.hash_file(H.MANIFEST,scope)=="","closed scope cannot be reused")
  var again:Variant=S.new()
  ck(S.hash_file(H.MANIFEST,again)==MH and again.physical_reads==1,"new scope rereads actual bytes")
  again.close()
 var w:Node3D=(load("res://main.tscn") as PackedScene).instantiate();root.add_child(w);current_scene=w
 ck(w.boot_complete,"actual game boot")
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 for row:Dictionary in loader.records:loader._instantiate(row,load(row.path))
 w.visit_session.set_physics_process(false);w.visit_session.awaiting_continue=false;w.player.set_physics_process(false)
 for i:int in 30:await physics_frame
 var t:=Time.get_ticks_usec();ck(w.request_park_map(),"actual full map open")
 var m:Node=w.park_map_panel
 var full_ms:=float(Time.get_ticks_usec()-t)/1000.0
 var expected:Dictionary={}
 for row:Dictionary in m.route_rows:expected[row.id]=row.points
 ck(expected.has("zoo_main_north_link") and expected.has("cliff_facilities_loop") and expected.has("farm_nature_side_loop") and expected.has("muddy_duck_pond_loop"),"all prior routes and new pond route present")
 ck(expected.size()==25 and expected.has("navigator_queue") and expected.has("zoo_nature_walk"),"actual 25 authored rows including all previous routes and three actual source walks")
 for id:String in BROAD.IDS:
  ck(expected.has(id) and expected[id].size()==BROAD.ROUTES[id].count,"actual new source guide rows present "+id)
 var npoints:=0
 for id:String in expected:npoints+=expected[id].size()
 ck(npoints==11403,"all old11064 plus new339 native map coordinates")
 for id:String in BROAD.IDS:
  var d:Dictionary=BROAD.verified(id)
  ck(not d.is_empty() and d.get("points",[]).size()==BROAD.ROUTES[id].count,"new source route exact file, proof, parent and visual role bindings "+id)
  ck(BROAD.verified(id,"res://data/missing-map.json").is_empty(),"new route rejects wrong map source")
 ck(BROAD.verified("unlisted_route").is_empty(),"unlisted route denied")
 var binding:Dictionary=BROAD.BINDINGS.values()[0].duplicate(true)
 binding.scene_sha256="0".repeat(64)
 ck(not BROAD._binding(binding),"new exact role rejects wrong imported scene digest without loading corrupt data")
 var sample_rows:=[]
 if expect_packed:
  for round:int in 4:
   var ordering:=[0,1] if round%2==0 else [1,0]
   for mode:int in ordering:
    m.route_rows=m._load_geometry(m.map_data.get("authored_routes",[]))
    var scope:Variant=null
    t=Time.get_ticks_usec()
    if mode==1:
     scope=S.new()
     ck(H.verified_imported_paving(MH,scope) and H.verified_imported_hub_context(MH,scope),"exact scope pair gate")
    for fn:String in ATTACH:m.call(fn,scope)
    var ms:=float(Time.get_ticks_usec()-t)/1000.0
    var rows:Dictionary={}
    for row:Dictionary in m.route_rows:rows[row.id]=row.points
    ck(rows==expected,"all exact actual route IDs/points match fresh full map")
    var rec:Dictionary={"mode":"memo" if mode==1 else "fresh","ms":ms,"rows":rows.size()}
    if scope!=null:
     rec.logical_reads=scope.logical_reads;rec.physical_reads=scope.physical_reads
     ck(scope.physical_reads<scope.logical_reads,"repeated actual SHA calls deduplicated")
     scope.close()
    sample_rows.append(rec)
  ck(not Z.verified().is_empty() and not C.verified().is_empty() and not F.verified().is_empty() and not POND.verified().is_empty(),"standalone fresh guides after scope close")
 print("P74R_MAP_SCOPE_REVIEW_","PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," full_map_open_ms=",full_ms," actual_route_rows=",expected.size()," scoped_route_attach_samples=",JSON.stringify(sample_rows)," expect_packed=",expect_packed)
 quit(1 if failures else 0)
