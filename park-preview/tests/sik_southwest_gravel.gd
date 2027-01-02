extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
const DIR="res://data/terrain_surface/"
func _initialize()->void:call_deferred("run")
func run()->void:
 var raw:=FileAccess.get_file_as_bytes(DIR+"sik_southwest_gravel_mask.bin")
 assert(raw.size()==60 and G._p49_sha(raw)==G.SIK_GRAVEL_RAW_SHA)
 var m:=G.create_material() as ShaderMaterial
 assert(m!=null and m.get_shader_parameter("west_plaza_exposed_enabled")==true)
 var ev:Texture2D=m.get_shader_parameter("evidence_mask")
 var derived:=ev.get_image().get_data()
 assert(G._p49_sha(derived)==G.SIK_GRAVEL_NEW_SHA)
 var old:=derived.duplicate();var n:=0
 for j:int in 4:
  for i:int in 15:
   if raw[j*15+i]!=255:continue
   var k:=((432+j)*961+224+i)*4
   assert(derived[k]==0 and derived[k+1]==255 and derived[k+2]==255)
   old[k+1]=0;old[k+2]=0;n+=1
 assert(n==46 and G._p49_sha(old)==G.SIK_GRAVEL_OLD_SHA and G._sik_gravel_candidate(old,raw)==derived)
 var bad:=raw.duplicate();bad[0]^=1
 assert(G._sik_gravel_candidate(old,bad).is_empty() and G._sik_gravel_candidate(old,raw.slice(0,59)).is_empty())
 bad=old.duplicate();bad[0]^=1;assert(G._sik_gravel_candidate(bad,raw).is_empty())
 var atlas:Texture2D=m.get_shader_parameter("swoosh_paving_mask")
 assert(atlas.get_width()==124 and atlas.get_height()==710 and G._p49_sha(atlas.get_image().get_data())=="f0f37c6272f7b4703ebb0a70fe0586b40c2ee93a7c97ce146a38cd3a306ed78d")
 var meta_path:=DIR+"sik_southwest_gravel_meta.json"
 assert(FileAccess.get_sha256(meta_path)==G.SIK_GRAVEL_META_SHA)
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(meta_path))
 assert(G.SHADER.code.sha256_text()==meta.shader_code_sha256)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 for row:Dictionary in meta.intersecting_visual_roles:
  var cfg:=ConfigFile.new();cfg.set_value("remap","importer","scene");cfg.set_value("remap","importer_version",1);cfg.set_value("remap","type","PackedScene");cfg.set_value("remap","uid",row.uid);cfg.set_value("remap","path",row.imported_path)
  assert(G._sik_gravel_scene_binding(true,row.raw_sha256,cfg,"",false,false,row))
  assert(not G._sik_gravel_scene_binding(true,"bad",cfg,"",false,false,row))
  assert(G._sik_gravel_scene_binding(false,"",cfg,row.imported_scene_sha256,true,false,row))
  assert(not G._sik_gravel_scene_binding(false,"",cfg,"bad",true,false,row))
  assert(not G._sik_gravel_scene_binding(false,"",cfg,row.imported_scene_sha256,true,true,row))
  cfg.set_value("remap","uid","uid://wrong");assert(not G._sik_gravel_scene_binding(false,"",cfg,row.imported_scene_sha256,true,false,row))
 print("SIK_GRAVEL_SCOPE_PASS 46 exact visual nodes, full previous RGBA reversed, exact prior atlas, three source/native binding negative guards; no geometry/collision")
 quit(0)
