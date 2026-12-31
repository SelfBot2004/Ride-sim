extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var m=G.create_material();assert(m is ShaderMaterial)
 assert(m.get_shader_parameter("p50_forecourt_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()==237)
 var a:=t.get_image().get_data();var p50_prefix:=a.slice(0,124*211);var old:=p50_prefix.slice(0,124*177);var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p50_velocity_navigator_forecourt_mask.bin")
 assert(G._p49_sha(old)=="5af43d5cc5f6cf533b4d8044086bc96d584458b4f9ddab4dadafcbfc62b583b4")
 assert(G._p49_sha(p50_prefix)=="d0fa35e4704daab556f836f1bfbaa80a0c18523969e55102c16721e8f25b7a8a")
 assert(G._p50_atlas_candidate(old,raw)==p50_prefix)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p50_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[1]=bad[1]^1;assert(G._p50_atlas_candidate(bad,raw).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p50_velocity_navigator_forecourt_meta.json"))
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 assert(G._p49_models_match(mf.models,meta.model_pins))
 var stale:Array=mf.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="velocity_track":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var previews:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p50_preview_match(previews.models,meta.preview_pin));var bad_preview:Array=previews.models.duplicate(true)
 for row:Dictionary in bad_preview:
  if row.id=="fuel_stop_awning":row.sha256="stale"
 assert(not G._p50_preview_match(bad_preview,meta.preview_pin))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin");var nz:=0;var weight:=0
 for y:int in 34:
  for x:int in 103:
   var v:=raw[y*103+x];assert(a[(177+y)*124+x]==v)
   if v==0:continue
   nz+=1;weight+=v
   var ix:=int(floor(363.75+0.5*x));var iz:=int(floor(357.75+0.5*y))
   for dy:int in 2:
    for dx:int in 2:
     for k:int in 3:assert(base[((iz+dy)*961+ix+dx)*4+k]==0)
 assert(nz==1123 and absf(float(weight)/255.0*.25-247.37156862745098)<.000001)
 for y:int in 34:
  for x:int in range(103,124):assert(a[(177+y)*124+x]==0)
 print("P50_VELOCITY_NAVIGATOR_FORECOURT_PASS exact prior atlas,3502 source mask samples,13476 old base RGB checks, stale byte/model/preview fail-closed; visual only")
 quit()
