extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var m=G.create_material();assert(m is ShaderMaterial)
 assert(m.get_shader_parameter("p49_promenade_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()==237)
 var a:=t.get_image().get_data();var p49_prefix:=a.slice(0,124*177);var old:=p49_prefix.slice(0,124*120);var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p49_sik_promenade_mask.bin")
 assert(G._p49_sha(old)=="30dd75fbcdd662a563f442ff5adbdd602f7347b524f8cd904a0aade502a832c2")
 assert(G._p49_sha(p49_prefix)=="5af43d5cc5f6cf533b4d8044086bc96d584458b4f9ddab4dadafcbfc62b583b4")
 assert(G._p49_atlas_candidate(old,raw)==p49_prefix)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p49_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[1]=bad[1]^1;assert(G._p49_atlas_candidate(bad,raw).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p49_sik_promenade_meta.json"))
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 assert(G._p49_models_match(mf.models,meta.model_pins))
 var stale:Array=mf.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="velocity_station":row.asset_sha256="stale"
 assert(not G._p49_models_match(stale,meta.model_pins))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin");var nz:=0;var weight:=0
 for y:int in 57:
  for x:int in 62:
   var v:=raw[y*62+x];assert(a[(120+y)*124+x]==v)
   if v==0:continue
   nz+=1;weight+=v
   var ix:=int(floor(387.25+0.5*x));var iz:=int(floor(407.25+0.5*y))
   for dy:int in 2:
    for dx:int in 2:
     for k:int in 3:assert(base[((iz+dy)*961+ix+dx)*4+k]==0)
 assert(nz==1368 and absf(float(weight)/255.0*.25-311.93039215686275)<0.000001)
 for y:int in 57:
  for x:int in range(62,124):assert(a[(120+y)*124+x]==0)
 print("P49_SIK_PROMENADE_MASK_PASS exact old/new atlas, stale-byte and stale-model fail closed, 16416 untouched base RGB checks, visual only")
 quit()
