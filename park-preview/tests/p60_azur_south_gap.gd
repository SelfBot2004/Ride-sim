extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material();assert(m is ShaderMaterial and m.get_shader_parameter("p60_azur_south_gap_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=311)
 var atlas:=t.get_image().get_data().slice(0,124*311);var old:=atlas.slice(0,124*301)
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p60_azur_south_gap_mask.bin")
 assert(raw.size()==20*10 and G._p49_sha(raw)=="d57b6439a9c2ef23f99c67be675646ddf94df094eb8ba0cfcc2239aa31637454")
 assert(G._p49_sha(old)=="6c149b6aa17f9b112cbe46a1f678dd5962173b04f16f1b73328b363e72eb5a71")
 assert(G._p49_sha(atlas)=="5ed41f2fb2b3c7198c95a1739241db147debe3d10305d8d009864065cde5b343" and G._p60_azur_south_atlas_candidate(old,raw)==atlas)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p60_azur_south_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[1]=bad[1]^1;assert(G._p60_azur_south_atlas_candidate(bad,raw).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p60_azur_south_gap_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_path_changed==false and meta.way.physical_walk_admitted==false)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));assert(G._p49_models_match(mf.models,meta.model_pins))
 var stale:Array=mf.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="paving":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var previews:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p50_preview_match(previews.models,meta.preview_pin) and G._p51_previews_disjoint(previews.models,meta.bounds_no_preview_overlap))
 var bad_preview:Array=previews.models.duplicate(true);bad_preview.append({"bounds_xz":[-4,44,-3,45]});assert(not G._p51_previews_disjoint(bad_preview,meta.bounds_no_preview_overlap))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
 var checked:=0;var prior_checked:=0;var nz:=0;var weight:=0
 for y:int in 10:
  for x:int in 124:
   var value:=atlas[(301+y)*124+x]
   if x>=20:assert(value==0);continue
   var v:=raw[y*20+x];assert(v==value)
   if v==0:continue
   nz+=1;weight+=v
   var ix:=int(floor(392.75+.5*x));var iz:=int(floor(435.75+.5*y))
   for dy:int in 2:
    for dx:int in 2:
     for k:int in 3:assert(base[((iz+dy)*961+ix+dx)*4+k]==0);checked+=1
   for slot:Array in [[28,56,26,64,5,-17],[56,56,68,22,-43,44],[0,120,62,57,-13,15],[17,211,15,24,13.5,43.5],[0,237,42,64,-7.5,12]]:
    var ax:=int(floor((-7.25+.5*x-float(slot[4]))/.5));var az:=int(floor((43.75+.5*y-float(slot[5]))/.5))
    if ax>=0 and ax<int(slot[2]) and az>=0 and az<int(slot[3]):
     assert(atlas[(int(slot[1])+az)*124+int(slot[0])+ax]==0);prior_checked+=1
 assert(nz==156 and weight==38071 and checked==1872 and prior_checked==20)
 print("P60_AZUR_SOUTH_GAP_PASS 200 exact bytes,156 cells,1872 base RGB+20 prior masks zero, exact prior atlas, stale source fail closed; visual only")
 quit()
