extends SceneTree
const H=preload("res://scripts/exact_pack_source_pin.gd")
const Z=preload("res://scripts/zoo_main_north_link_data.gd")
const C=preload("res://scripts/cliff_facilities_loop_data.gd")
const MANIFEST_SHA="6d442a7a918f0034e2268c7afb62b59fa2107dc56d096c09c29d8e093855d0dc"
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func config()->ConfigFile:
 var c:=ConfigFile.new()
 c.set_value("remap","importer","scene");c.set_value("remap","importer_version",1);c.set_value("remap","type","PackedScene");c.set_value("remap","path",H.HUB_IMPORTED_SCENE);c.set_value("remap","uid",H.HUB_UID)
 return c
func run()->void:
 var expect_packed:bool="--expect-packed" in OS.get_cmdline_user_args()
 ck(FileAccess.file_exists(H.HUB_CONTEXT)!=expect_packed and FileAccess.file_exists(H.PAVING)!=expect_packed,"explicit actual source/pack environment")
 if failures>0:quit(1);return
 var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(H.MANIFEST))
 ck(FileAccess.get_sha256(H.MANIFEST)==MANIFEST_SHA,"exact source manifest")
 ck(H.hub_manifest_provenance_matches(m) and H.manifest_provenance_matches(m),"both unique raw/geometry manifest identities")
 ck(H.verified_imported_hub_context(MANIFEST_SHA) and H.verified_imported_paving(MANIFEST_SHA),"actual current approved fresh scene bindings")
 ck(H.exact_or_pack(H.HUB_CONTEXT,H.HUB_RAW_SHA,MANIFEST_SHA) and H.exact_or_pack("actual_assets/hub_context.glb",H.HUB_RAW_SHA,MANIFEST_SHA),"exact canonical hub pin")
 ck(not H.exact_or_pack(H.PAVING,H.HUB_RAW_SHA,MANIFEST_SHA) and not H.exact_or_pack(H.HUB_CONTEXT,H.RAW_SHA,MANIFEST_SHA),"cross-model raw hash rejection")
 ck(not H.exact_or_pack("actual_assets/unknown.glb",H.HUB_RAW_SHA,MANIFEST_SHA),"unknown raw absent rejected")
 ck(not H.exact_or_pack("res://../actual_assets/hub_context.glb",H.HUB_RAW_SHA,MANIFEST_SHA),"path traversal rejected")
 ck(not H.verified_imported_hub_context("0".repeat(64)),"wrong manifest rejected")
 if expect_packed:ck(not H.exact_or_pack(H.HUB_CONTEXT,H.HUB_RAW_SHA,"0".repeat(64)),"packed invalid caller manifest rejected")
 var c:=config()
 ck(H.hub_packed_binding_matches(c,m,H.HUB_IMPORTED_SHA,true,false),"compact exact native remap")
 ck(not H.packed_binding_matches(c,m,H.HUB_IMPORTED_SHA,true,false),"paving cannot use hub path")
 ck(not H.hub_packed_binding_matches(c,m,H.IMPORTED_SHA,true,false),"wrong scene hash")
 ck(not H.hub_packed_binding_matches(c,m,H.HUB_IMPORTED_SHA,false,false),"missing ResourceLoader scene")
 ck(not H.hub_packed_binding_matches(c,m,H.HUB_IMPORTED_SHA,true,true),"competing remap")
 c.set_value("deps","source_file",H.HUB_CONTEXT);c.set_value("deps","dest_files",[H.HUB_IMPORTED_SCENE]);ck(H.hub_remap_matches(c),"full exact dependency metadata")
 c.set_value("deps","source_file",H.PAVING);ck(not H.hub_remap_matches(c),"wrong source dependency")
 c=config();c.set_value("deps","dest_files",[H.HUB_IMPORTED_SCENE,H.IMPORTED_SCENE]);ck(not H.hub_remap_matches(c),"ambiguous destinations")
 c=config();c.set_value("remap","path.etc2",H.IMPORTED_SCENE);ck(not H.hub_remap_matches(c),"feature path override")
 c=config();c.set_value("remap","uid",H.UID);ck(not H.hub_remap_matches(c),"other-model UID")
 c=config();c.erase_section_key("remap","uid");ck(not H.hub_remap_matches(c),"missing UID")
 c=config();c.set_value("remap","importer_version",2);ck(not H.hub_remap_matches(c),"wrong importer version")
 c=config();c.erase_section_key("remap","importer_version");ck(not H.hub_remap_matches(c),"missing importer version")
 c=config();c.set_value("remap","type","Resource");ck(not H.hub_remap_matches(c),"wrong scene type")
 c=config();c.set_value("remap","importer","texture");ck(not H.hub_remap_matches(c),"wrong importer")
 ck(not H.raw_or_imported_matches(H.HUB_CONTEXT,H.HUB_RAW_SHA,true,"0".repeat(64),true),"present wrong raw cannot fall back")
 ck(H.raw_or_imported_matches(H.HUB_CONTEXT,H.HUB_RAW_SHA,false,"",true) and not H.raw_or_imported_matches(H.HUB_CONTEXT,H.HUB_RAW_SHA,false,"",false),"absent raw exact verified only")
 ck(not H.raw_or_imported_matches(H.PAVING,H.HUB_RAW_SHA,false,"",true),"absent raw cannot cross models")
 var wrong:Dictionary=m.duplicate(true);var hub:Dictionary={}
 for row:Dictionary in wrong.models:
  if row.id=="hub_context":hub=row
 hub.metrics.triangles=67384;ck(not H.hub_manifest_provenance_matches(wrong),"wrong triangle count")
 wrong=m.duplicate(true)
 for row:Dictionary in wrong.models:
  if row.id=="hub_context":hub=row
 hub.spatial_remap.source_sha256=H.ORIGINAL_PAVING;ck(not H.hub_manifest_provenance_matches(wrong),"wrong origin geometry source")
 wrong=m.duplicate(true)
 for row:Dictionary in wrong.models:
  if row.id=="hub_context":hub=row.duplicate(true)
 wrong.models.append(hub);ck(not H.hub_manifest_provenance_matches(wrong),"duplicate row")
 hub.id="unexpected_alias";ck(not H.hub_manifest_provenance_matches(wrong),"duplicate path alias")
 var z:=Z.verified();var l:=C.verified()
 ck(not z.is_empty() and not l.is_empty(),"two fresh actual route validators")
 if not z.is_empty() and not l.is_empty():
  ck(z.points.size()==150 and l.points.size()==258,"exact route points")
  ck(z.grounded_frames==1401 and l.grounded_frames==2449 and l.ground_contact_count==97,"fresh native current proof metrics")
 ck(Z.verified("res://data/unavailable.json").is_empty() and C.verified("res://data/unavailable.json").is_empty(),"missing map fails closed")
 var mp:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/park_map_data.json"))
 var temp:="user://p73_rebuilt_tamper_map.json"
 for row:Dictionary in mp.paths:
  if row.id=="way/1445241238":row.points[2][0]+=1.0
 var f:=FileAccess.open(temp,FileAccess.WRITE);f.store_string(JSON.stringify(mp));f.close()
 ck(C.verified(temp).is_empty(),"changed source way denied")
 DirAccess.remove_absolute(temp)
 print("P73_REBUILT_TWO_LINK_SOURCE_PIN_","PASS" if failures==0 else "FAIL"," checks=",checks," failures=",failures," expect_packed=",expect_packed)
 quit(1 if failures else 0)
