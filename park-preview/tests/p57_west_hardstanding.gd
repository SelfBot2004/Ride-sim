extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material();assert(m is ShaderMaterial and m.get_shader_parameter("p57_west_hardstanding_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=301)
 var all:=t.get_image().get_data().slice(0,124*301);var old:=all.slice(0,124*237)
 assert(G._p49_sha(old)=="bc331ab74eb310ec6357f711788ce5206fb0d4056747799a68ade121cc0d3e99" and G._p49_sha(all)=="6c149b6aa17f9b112cbe46a1f678dd5962173b04f16f1b73328b363e72eb5a71")
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p57_west_hardstanding_mask.bin")
 assert(G._p57_atlas_candidate(old,raw)==all)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p57_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[0]=bad[0]^1;assert(G._p57_atlas_candidate(bad,raw).is_empty())
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
 var nz:=0;var weight:=0;var checks:=0
 for y:int in 64:
  for x:int in 124:
   var v:=raw[y*42+x] if x<42 else 0
   assert(all[(237+y)*124+x]==v)
   if v==0:continue
   nz+=1;weight+=v
   var ix:=int(floor(392.75+.5*x));var iz:=int(floor(404.25+.5*y))
   for dz:int in 2:
    for dx:int in 2:
     for k:int in 3:
      assert(base[((iz+dz)*961+ix+dx)*4+k]==0);checks+=1
 assert(nz==398 and weight==96725 and checks==4776)
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p57_west_hardstanding_meta.json"))
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 assert(G._p49_models_match(manifest.models,meta.model_pins))
 var stale:Array=manifest.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="velocity_station":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var prs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p50_preview_match(prs.models,meta.preview_pin) and G._p51_previews_disjoint(prs.models,meta.bounds_no_preview_overlap))
 var bad_preview:Array=prs.models.duplicate(true);bad_preview.append({"bounds_xz":[-5.0,19.0,-4.0,20.0]})
 assert(not G._p51_previews_disjoint(bad_preview,meta.bounds_no_preview_overlap))
 print("P57_WEST_HARDSTANDING_PASS 398 cells,4776 old base checks, complete old atlas prefix exact, stale sources rejected; visual only")
 quit()
