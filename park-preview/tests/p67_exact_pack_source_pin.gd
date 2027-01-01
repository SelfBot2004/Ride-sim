extends SceneTree
const H=preload("res://scripts/exact_pack_source_pin.gd")
const G=preload("res://scripts/authored_ground.gd")
var checks:=0
var failures:=0
func ck(ok:bool,msg:String)->void:
 checks+=1
 if not ok:failures+=1;printerr("FAIL ",msg)
func _initialize()->void:call_deferred("run")
func config()->ConfigFile:
 var c:=ConfigFile.new()
 c.set_value("remap","importer","scene");c.set_value("remap","importer_version",1);c.set_value("remap","type","PackedScene");c.set_value("remap","path",H.IMPORTED_SCENE);c.set_value("remap","uid",H.UID)
 return c
func run()->void:
 var expect_packed:bool="--expect-packed" in OS.get_cmdline_user_args()
 var raw_present:=FileAccess.file_exists(H.PAVING)
 ck(raw_present!=expect_packed,"explicit source/packed environment, not simulated raw absence")
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(H.MANIFEST));var mh:=FileAccess.get_sha256(H.MANIFEST)
 ck(manifest is Dictionary and H.manifest_provenance_matches(manifest),"exact current unique paving manifest provenance")
 ck(H.exact_or_pack("actual_assets/paving.glb",H.RAW_SHA,mh) and H.exact_or_pack(H.PAVING,H.RAW_SHA,mh),"canonical relative and absolute source pin")
 ck(H.exact_or_pack(H.MANIFEST,mh,mh),"ordinary exact JSON unchanged")
 ck(not H.exact_or_pack(H.PAVING,"0".repeat(64),mh),"wrong raw digest rejected even with valid import")
 ck(not H.exact_or_pack("actual_assets/unlisted.glb",H.RAW_SHA,mh),"unknown missing GLB never accepted")
 ck(not H.exact_or_pack("res://../actual_assets/paving.glb",H.RAW_SHA,mh) and not H.exact_or_pack("user://actual_assets/paving.glb",H.RAW_SHA,mh),"traversal/unknown scheme denied")
 ck(not H.exact_or_pack("data/unavailable.json",mh,mh),"ordinary missing JSON denied")
 ck(H.verified_imported_paving(mh),"actual import path, exact imported bytes, provenance, ResourceLoader availability")
 ck(not H.verified_imported_paving("0".repeat(64)),"actual import binding wrong manifest hash denied")
 if expect_packed:ck(not H.exact_or_pack(H.PAVING,H.RAW_SHA,"0".repeat(64)),"raw absent fallback missing exact manifest denied")
 # Pure metadata-digest negatives; tests do not modify or override live packaged files.
 var c:=config();ck(H.packed_binding_matches(c,manifest,H.IMPORTED_SHA,true,false),"canonical exported compact remap accepted")
 c.set_value("deps","source_file",H.PAVING);c.set_value("deps","dest_files",[H.IMPORTED_SCENE]);ck(H.remap_matches(c),"native full remap same semantics")
 c.set_value("deps","source_file","res://wrong.glb");ck(not H.remap_matches(c),"stale source remap rejected")
 c=config();c.set_value("deps","dest_files",[H.IMPORTED_SCENE,"res://wrong.scn"]);ck(not H.remap_matches(c),"ambiguous dest rejected")
 c=config();c.set_value("remap","path","res://wrong.scn");ck(not H.packed_binding_matches(c,manifest,H.IMPORTED_SHA,true,false),"wrong remap path rejected even with exact hash input")
 c=config();c.set_value("remap","type","Resource");ck(not H.remap_matches(c),"wrong PackedScene type rejected")
 c=config();c.set_value("remap","importer","texture");ck(not H.remap_matches(c),"wrong importer rejected")
 c=config();c.set_value("remap","uid","uid://wrong");ck(not H.remap_matches(c),"stale UID rejected")
 c=config();c.erase_section_key("remap","uid");ck(not H.remap_matches(c),"missing UID rejected")
 c=config();c.set_value("remap","importer_version",2);ck(not H.remap_matches(c),"wrong importer version rejected")
 c=config();c.erase_section_key("remap","importer_version");ck(not H.remap_matches(c),"missing importer version rejected")
 ck(not H.raw_or_imported_matches(H.PAVING,H.RAW_SHA,true,"0".repeat(64),true),"present wrong raw bytes with right expected digest rejects even approved packed fallback")
 ck(H.raw_or_imported_matches(H.PAVING,H.RAW_SHA,true,H.RAW_SHA,false),"exact actual raw accepts independently")
 ck(H.raw_or_imported_matches(H.PAVING,H.RAW_SHA,false,"",true) and not H.raw_or_imported_matches(H.PAVING,H.RAW_SHA,false,"",false),"absent raw accepts only verified import")
 c=config();c.set_value("remap","path.etc2","res://wrong.scn");ck(not H.remap_matches(c),"feature-specific path override rejected")
 ck(not H.packed_binding_matches(config(),manifest,"0".repeat(64),true,false),"wrong imported scene SHA rejected")
 ck(not H.packed_binding_matches(config(),manifest,H.IMPORTED_SHA,false,false),"unloadable logical scene rejected")
 ck(not H.packed_binding_matches(config(),manifest,H.IMPORTED_SHA,true,true),"competing raw .remap rejected")
 var wrong:Dictionary=manifest.duplicate(true);var paving:Dictionary={}
 for row:Dictionary in wrong.models:
  if row.id=="paving":paving=row
 ck(not paving.is_empty(),"known actual paving row present")
 paving.asset_sha256="0".repeat(64);ck(not H.manifest_provenance_matches(wrong),"wrong raw provenance rejected")
 wrong=manifest.duplicate(true)
 for row:Dictionary in wrong.models:
  if row.id=="paving":row.metrics.triangles=80928
 ck(not H.manifest_provenance_matches(wrong),"wrong geometry count rejected")
 wrong=manifest.duplicate(true)
 for row:Dictionary in wrong.models:
  if row.id=="paving":paving=row.duplicate(true);break
 wrong.models.append(paving);ck(not H.manifest_provenance_matches(wrong),"duplicate paving ID/path rejected")
 wrong=manifest.duplicate(true);paving.id="unexpected";wrong.models.append(paving);ck(not H.manifest_provenance_matches(wrong),"competing alias path rejected")
 # Actual current runtime call sites (source or packed) must remain available.
 var splosh:=preload("res://scripts/splosh_east_walk_data.gd").verified()
 var west:=preload("res://scripts/aquarium_west_walk_data.gd").verified()
 var east:=preload("res://scripts/aquarium_east_loop_data.gd").verified()
 var shortcut:=preload("res://scripts/aquarium_shortcut_walk_data.gd").verified()
 ck(not splosh.is_empty() and not west.is_empty() and not east.is_empty() and not shortcut.is_empty(),"all four former raw GLB dependent guides resolve")
 if not west.is_empty() and not east.is_empty() and not shortcut.is_empty():ck(west.points[-1]==east.points[-1] and east.points[272]==shortcut.points[-1],"exact transitive parent joins retained")
 var ground:=G.create_material();ck(ground is ShaderMaterial and ground.get_shader_parameter("p67_picnic_seam_enabled")==true,"Picnic seam exact imported fallback applies")
 print("P67_EXACT_PACK_SOURCE_PIN_", "PASS" if failures==0 else "FAIL", " checks=",checks," failures=",failures," raw_present=",raw_present," expect_packed=",expect_packed)
 quit(1 if failures else 0)
