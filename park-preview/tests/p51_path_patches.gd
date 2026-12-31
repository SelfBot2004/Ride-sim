extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material();assert(m is ShaderMaterial and m.get_shader_parameter("p51_path_patches_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=301)
 var atlas:=t.get_image().get_data().slice(0,124*237);var old:=atlas.slice(0,124*211)
 var a:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p51_navigator_north_mask.bin");var b:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p51_metropolis_corner_mask.bin")
 assert(G._p49_sha(old)=="d0fa35e4704daab556f836f1bfbaa80a0c18523969e55102c16721e8f25b7a8a")
 assert(G._p49_sha(atlas)=="bc331ab74eb310ec6357f711788ce5206fb0d4056747799a68ade121cc0d3e99" and G._p51_atlas_candidate(old,a,b)==atlas)
 var bad:=a.duplicate();bad[100]=bad[100]^1;assert(G._p51_atlas_candidate(old,bad,b).is_empty());bad=b.duplicate();bad[100]=bad[100]^1;assert(G._p51_atlas_candidate(old,a,bad).is_empty());bad=old.duplicate();bad[1]=bad[1]^1;assert(G._p51_atlas_candidate(bad,a,b).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p51_path_patches_meta.json"));var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));assert(G._p49_models_match(mf.models,meta.model_pins))
 var stale:Array=mf.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="velocity_train":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var previews:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"));assert(G._p50_preview_match(previews.models,meta.preview_pin) and G._p51_previews_disjoint(previews.models,meta.bounds_no_preview_overlap))
 var bad_preview:Array=previews.models.duplicate(true);bad_preview.append({"bounds_xz":[-56,-65,-55,-64]});assert(not G._p51_previews_disjoint(bad_preview,meta.bounds_no_preview_overlap))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin");var checked:=0
 for spec:Array in [[a,17,26,0,343.75,326.25,180,37.095098039215685],[b,15,24,17,413.75,435.75,210,44.63039215686275]]:
  var raw:PackedByteArray=spec[0];var width:int=spec[1];var height:int=spec[2];var offset:int=spec[3];var nz:=0;var weight:=0
  for y:int in height:
   for x:int in width:
    var v:=raw[y*width+x];assert(atlas[(211+y)*124+offset+x]==v)
    if v==0:continue
    nz+=1;weight+=v
    var ix:=int(floor(float(spec[4])+.5*x));var iz:=int(floor(float(spec[5])+.5*y))
    for dy:int in 2:
     for dx:int in 2:
      for k:int in 3:
       assert(base[((iz+dy)*961+ix+dx)*4+k]==0);checked+=1
  assert(nz==int(spec[6]) and absf(float(weight)/255.0*.25-float(spec[7]))<.000001)
 for y:int in 26:
  for x:int in range(32 if y<24 else 17,124):assert(atlas[(211+y)*124+x]==0)
 assert(checked==4680)
 print("P51_PATH_PATCHES_PASS 802 exact mask samples,4680 old base RGB checks, prior atlas prefix exact, stale source/preview fail closed; visual only")
 quit()
