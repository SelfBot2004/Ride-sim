extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material();assert(m is ShaderMaterial and m.get_shader_parameter("p61_west_link_hardstanding_enabled")==true and m.get_shader_parameter("p60_azur_south_gap_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=364)
 var atlas:=t.get_image().get_data().slice(0,124*364);var old:=atlas.slice(0,124*311)
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p61_west_link_hardstanding_mask.bin")
 assert(raw.size()==60*53 and G._p49_sha(raw)=="6c3fbd48f4dac11acddc614fd54a08cf01becd15a2ec24d92dc60a64fdfb1679")
 assert(G._p49_sha(old)=="5ed41f2fb2b3c7198c95a1739241db147debe3d10305d8d009864065cde5b343" and G._p49_sha(atlas)=="b24dcb29727b94d3abb6bc57d195438a94464355599ce067748e8cea35e09525" and G._p61_west_link_atlas_candidate(old,raw)==atlas)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p61_west_link_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[2]=bad[2]^1;assert(G._p61_west_link_atlas_candidate(bad,raw).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p61_west_link_hardstanding_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_path_changed==false and meta.physical_walk_admitted==false and meta.way.new_supported_centers==26 and meta.way.new_supported_radius9==22)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));assert(G._p49_models_match(mf.models,meta.model_pins))
 var stale:Array=mf.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="paving":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var prs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p61_west_link_preview_guard(prs.models,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 # AABB exception never admits a stale SIK proxy, changed bounds, or new overlapping preview.
 stale=prs.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="sik":row.sha256="stale"
 assert(not G._p61_west_link_preview_guard(stale,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 stale=prs.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="sik":row.bounds_xz[2]=0
 assert(not G._p61_west_link_preview_guard(stale,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 stale=prs.models.duplicate(true);stale.append({"id":"future","bounds_xz":[-10,52,-9,53]})
 assert(not G._p61_west_link_preview_guard(stale,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
 var checked:=0;var prior_checked:=0;var nz:=0;var weight:=0
 for y:int in 53:
  for x:int in 124:
   var value:=atlas[(311+y)*124+x]
   if x>=60:assert(value==0);continue
   var v:=raw[y*60+x];assert(v==value)
   if v==0:continue
   nz+=1;weight+=v
   var wx:float=-12.45+.1*x;var wz:float=50.55+.1*y
   var ix:=int(floor(wx+400.0));var iz:=int(floor(wz+392.0))
   for dy:int in 2:
    for dx:int in 2:
     for k:int in 3:assert(base[((iz+dy)*961+ix+dx)*4+k]==0);checked+=1
   for slot:Array in [[28,56,26,64,5,-17],[56,56,68,22,-43,44],[0,120,62,57,-13,15],[17,211,15,24,13.5,43.5],[0,237,42,64,-7.5,12],[0,301,20,10,-7.5,43.5],[0,177,103,34,-36.5,-34.5]]:
    var ax:=int(floor((wx-float(slot[4]))/.5));var az:=int(floor((wz-float(slot[5]))/.5))
    if ax>=0 and ax<int(slot[2]) and az>=0 and az<int(slot[3]):
     assert(atlas[(int(slot[1])+az)*124+int(slot[0])+ax]==0);prior_checked+=1
 assert(nz==1287 and weight==323403 and checked==15444 and prior_checked==225)
 print("P61_WEST_LINK_HARDSTANDING_PASS 3180 exact mask bytes; 1287 cells; ",checked," base RGB + ",prior_checked," prior mask zero; exact 124x311 prefix; stale SIK/new preview rejected; route HOLD")
 quit()
