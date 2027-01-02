extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material();assert(m is ShaderMaterial and m.get_shader_parameter("p62_dino_apron_enabled")==true and m.get_shader_parameter("p61_west_link_hardstanding_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=389)
 var atlas:=t.get_image().get_data().slice(0,124*389);var old:=atlas.slice(0,124*364)
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p62_dino_apron_mask.bin")
 assert(raw.size()==675 and G._p49_sha(raw)=="529fddb797505c26e9c67e4f0db696b15dbd06052228b1f89b606df7a4d2dc35")
 assert(G._p49_sha(old)=="b24dcb29727b94d3abb6bc57d195438a94464355599ce067748e8cea35e09525" and G._p49_sha(atlas)=="ad4b6e71bcb3da89ec245f72f104a90330f9d71fd120819f8405c7b29aa06e71" and G._p62_dino_atlas_candidate(old,raw)==atlas)
 var bad:=raw.duplicate();bad[100]=bad[100]^1;assert(G._p62_dino_atlas_candidate(old,bad).is_empty());bad=old.duplicate();bad[2]=bad[2]^1;assert(G._p62_dino_atlas_candidate(bad,raw).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p62_dino_apron_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_path_changed==false and meta.physical_walk_admitted==false and meta.base_mask_changed==false)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var mf:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));assert(mf.models.size()==meta.model_count and G._p49_models_match(mf.models,meta.model_pins))
 var prs:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p62_dino_preview_guard(prs.models,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 var stale:Array=prs.models.duplicate(true)
 for row:Dictionary in stale:
  if row.id=="cyclosoar":row.sha256="stale"
 assert(not G._p62_dino_preview_guard(stale,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 stale=prs.models.duplicate(true);stale.append({"id":"future","bounds_xz":[64,144,65,145]})
 assert(not G._p62_dino_preview_guard(stale,meta.allowed_intersecting_preview,meta.padded_bounds_xz))
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
 assert(G._p62_dino_base_class_guard(base,raw) and G._p49_sha(base)=="283c4748cb6f907b535085ab448e4ef7f59698cd2b1452a29448f080a29f198f")
 var source:Texture2D=m.get_shader_parameter("evidence_mask")
 assert(G._p49_sha(source.get_image().get_data())=="5d5c6132d939bef056bc807b9b37bab8cccff01708a2216f888e3fb1cdc53112")
 var checked:=0;var nz:=0;var weight:=0;var bad_index:=-1;var mixchecks:=0
 for y:int in 25:
  for x:int in 124:
   var value:=atlas[(364+y)*124+x]
   if x>=27:assert(value==0);continue
   var v:=raw[y*27+x];assert(v==value)
   if v==0:continue
   nz+=1;weight+=v
   var ix:=int(floor(456.75+.5*x));var iz:=int(floor(529.75+.5*y))
   for dy:int in 2:
    for dx:int in 2:
     var i:=((iz+dy)*961+ix+dx)*4;bad_index=i
     assert(base[i]==0 and base[i+1]>=128 and base[i+2]==255);checked+=3
     var before:=Vector2(float(base[i])/255.0,float(base[i+1])/255.0)
     var after:=before.lerp(Vector2(1.0,0.0),float(v)/255.0)
     assert(after.x>0 and after.y<before.y);mixchecks+=1
 assert(nz==176 and weight==42986 and checked==2112 and mixchecks==704)
 bad=base.duplicate();bad[bad_index]=1;assert(not G._p62_dino_base_class_guard(bad,raw))
 bad=base.duplicate();bad[bad_index+1]=127;assert(not G._p62_dino_base_class_guard(bad,raw))
 bad=base.duplicate();bad[bad_index+2]=254;assert(not G._p62_dino_base_class_guard(bad,raw))
 assert(m.shader.code.contains("mask.rg=mix(mask.rg,vec2(1.0,0.0),p62_weight);"))
 assert(G._p49_sha(base)=="283c4748cb6f907b535085ab448e4ef7f59698cd2b1452a29448f080a29f198f" and G._p49_sha(source.get_image().get_data())=="5d5c6132d939bef056bc807b9b37bab8cccff01708a2216f888e3fb1cdc53112")
 print("P62_DINO_APRON_PASS 675 exact mask bytes; 176 cells; ",checked," base RGB corner checks + ",mixchecks," scoped RG corrections; exact P61 prefix, raw base immutable; route HOLD")
 quit()
