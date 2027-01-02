extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material()
 assert(m is ShaderMaterial and m.get_shader_parameter("p71_metropolis_hub_enabled")==true and m.get_shader_parameter("west_plaza_exposed_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()==710)
 var atlas:=t.get_image().get_data();var old:=atlas.slice(0,124*684);assert(G._p49_sha(old)=="85f7ae7cabde701169f90da1ecff35533e0d18228ea0f4bb2028f08c76a24c0c" and G._p49_sha(atlas)=="f0f37c6272f7b4703ebb0a70fe0586b40c2ee93a7c97ce146a38cd3a306ed78d")
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/west_plaza_exposed_mask.bin");assert(G._p49_sha(raw)=="0fa2ba16197e55b721fd812ba10c0651fe6b504543ad43a25fae1eef5ed432a6" and G._west_plaza_atlas_candidate(old,raw)==atlas)
 var bad:=old.duplicate();bad[0]^=1;assert(G._west_plaza_atlas_candidate(bad,raw).is_empty())
 bad=raw.duplicate();bad[0]^=1;assert(G._west_plaza_atlas_candidate(old,bad).is_empty() and G._west_plaza_atlas_candidate(old,raw.slice(0,909)).is_empty())
 var meta_path:="res://data/terrain_surface/west_plaza_exposed_meta.json";assert(FileAccess.get_sha256(meta_path)=="cbdbd4e9863ebe32d032159add3d3faf2a88d1174c5d41adfe0bb988cc418d29")
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(meta_path));assert(meta.cells==505 and meta.area_m2==31.5625 and meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_walk_admitted==false and meta.physical_path_changed==false and meta.base_mask_changed==false)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var pm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"));assert(G._west_plaza_preview_guard(pm.models,meta) and G._west_plaza_sik_current())
 assert(pm.models.size()==48 and meta.scenic_count==48)
 var old_rows:Array=pm.models.slice(0,43);assert(not G._west_plaza_preview_guard(old_rows,meta))
 var prior_rows:Array=pm.models.slice(0,45);assert(not G._west_plaza_preview_guard(prior_rows,meta))
 var prior_meta:=meta.duplicate(true);prior_meta.scenic_count=45;assert(not G._west_plaza_preview_guard(pm.models,prior_meta))
 var stale_meta:=meta.duplicate(true);stale_meta.scenic_count=43;assert(not G._west_plaza_preview_guard(pm.models,stale_meta))
 var stale:Array=pm.models.duplicate(true);stale[0].bounds_xz=meta.padded_roi_xz;assert(not G._west_plaza_preview_guard(stale,meta))
 for i:int in [43,44,45,46,47]:
  stale=pm.models.duplicate(true);stale[i].bounds_xz=meta.padded_roi_xz;assert(not G._west_plaza_preview_guard(stale,meta))
 stale=pm.models.duplicate(true);stale[1].path=stale[0].path;assert(not G._west_plaza_preview_guard(stale,meta))
 stale=pm.models.duplicate(true);forbidden_sik(stale);assert(not G._west_plaza_preview_guard(stale,meta))
 var cfg:=ConfigFile.new();cfg.set_value("remap","importer","scene");cfg.set_value("remap","importer_version",1);cfg.set_value("remap","type","PackedScene");cfg.set_value("remap","uid","uid://btsgpnq32uwv0");cfg.set_value("remap","path",G.WEST_SIK_IMPORTED)
 assert(G._west_plaza_sik_binding(false,"",cfg,G.WEST_SIK_IMPORTED_SHA,true,false))
 assert(not G._west_plaza_sik_binding(true,"wrong",cfg,G.WEST_SIK_IMPORTED_SHA,true,false) and not G._west_plaza_sik_binding(false,"",cfg,"wrong",true,false) and not G._west_plaza_sik_binding(false,"",cfg,G.WEST_SIK_IMPORTED_SHA,true,true))
 cfg.set_value("remap","path.etc2",G.WEST_SIK_IMPORTED);assert(not G._west_plaza_sik_remap(cfg));cfg.erase_section_key("remap","path.etc2");cfg.set_value("remap","uid","uid://wrong");assert(not G._west_plaza_sik_remap(cfg))
 var ev:Texture2D=m.get_shader_parameter("evidence_mask");var base:=ev.get_image().get_data();assert(G._p49_sha(base)=="5d5c6132d939bef056bc807b9b37bab8cccff01708a2216f888e3fb1cdc53112" and G._west_plaza_base_guard(base,raw))
 var cells:=0
 for y:int in 26:
  for x:int in 124:
   var v:=atlas[(684+y)*124+x];assert(v==(raw[y*35+x] if x<35 else 0))
   if v==0:continue
   assert(v==255 and x>0 and x<34 and y>0 and y<25);cells+=1
   var c:=Vector2(-21.75,37.5)+Vector2(x+.5,y+.5)*.25
   # Active exact cell vs old P49 and inner shader AABB boundaries.
   assert(c.x+.125<=-13.25 and c.y+.125<=43.75)
 assert(cells==505)
 bad=base.duplicate();var first:=raw.find(255);var gx:=int(floor(-21.75+(first%35)*.25+400));var gz:=int(floor(37.5+int(first/35)*.25+392));bad[(gz*961+gx)*4+2]=255;assert(not G._west_plaza_base_guard(bad,raw))
 print("WEST_PLAZA_EXPOSED_MASK_PASS 505 exact .25m cells, 31.5625m2 appearance only, exact 124x684 prefix, old base unchanged, scoped SIK and negative guards")
 quit(0)
func forbidden_sik(rows:Array)->void:
 for r:Dictionary in rows:
  if r.id=="sik":r.sha256="wrong";return
