extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material()
 assert(m is ShaderMaterial and m.get_shader_parameter("p67_picnic_seam_enabled")==true and m.get_shader_parameter("p63_west_exposed_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=540)
 var atlas:=t.get_image().get_data().slice(0,124*540);var old:=atlas.slice(0,124*499)
 var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p67_picnic_seam_mask.bin")
 assert(G._p49_sha(old)=="f7ef738ffff4eae4a7cc3650d2df89c7b711b6b81a88002ab6ee0e304ac8d6c2" and G._p49_sha(atlas)=="1fff8df5451c7e498a3d4a0bda37efb0c1cd3e11f66edc41e220763c3f94ddbb" and G._p67_picnic_atlas_candidate(old,raw)==atlas)
 var bad:=old.duplicate();bad[0]=bad[0]^1;assert(G._p67_picnic_atlas_candidate(bad,raw).is_empty());bad=raw.duplicate();bad[0]=bad[0]^1;assert(G._p67_picnic_atlas_candidate(old,bad).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p67_picnic_seam_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_walk_admitted==false and meta.material_area_m2==1.0725 and meta.mask_nodes==429)
 for p:String in meta.pins:
  if p=="actual_assets/paving.glb" and not FileAccess.file_exists("res://"+p):continue
  assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var pm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"));assert(G._p51_previews_disjoint(pm.models,[meta.padded_bounds_xz]));var stale:Array=pm.models.duplicate();stale.append({"bounds_xz":meta.padded_bounds_xz});assert(not G._p51_previews_disjoint(stale,[meta.padded_bounds_xz]))
 var evidence:Texture2D=m.get_shader_parameter("evidence_mask");var b:=evidence.get_image().get_data();var count:=0;var grass:=0
 for y:int in 41:
  for x:int in 124:
   var v:=atlas[(499+y)*124+x]
   if x>=41:assert(v==0);continue
   assert(v==raw[y*41+x]);if v==0:continue
   assert(v==255);count+=1
   var wx:=19.0+.05*x;var wz:=353.0+.05*y;var ux:=wx+400.0;var uz:=wz+392.0
   var ix:=int(floor(ux));var iz:=int(floor(uz));var fx:=ux-ix;var fz:=uz-iz
   var rg:=Vector3.ZERO
   for dy:int in 2:
    for dx:int in 2:
     var idx:=((iz+dy)*961+ix+dx)*4;var w:float=(fx if dx==1 else 1.0-fx)*(fz if dy==1 else 1.0-fz)
     rg+=Vector3(b[idx],b[idx+1],b[idx+2])*w/255.0
   assert(absf(rg.z-1.0)<.001)
   if (1.0-rg.x)*(1.0-rg.y)>=.5:grass+=1
 assert(count==429 and grass>=420)
 print("P67_PICNIC_SEAM_PASS exact old atlas prefix; 429 buried full cells, ",grass," previous grass-dominant; B coverage preserved; stale preview and bad bytes rejected; visual only, route HOLD")
 quit()
