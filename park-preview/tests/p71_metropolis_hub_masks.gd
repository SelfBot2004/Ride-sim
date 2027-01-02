extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
const OLD_SHA="1fff8df5451c7e498a3d4a0bda37efb0c1cd3e11f66edc41e220763c3f94ddbb"
const NEW_SHA="85f7ae7cabde701169f90da1ecff35533e0d18228ea0f4bb2028f08c76a24c0c"
const A_SHA="c96448a38188f45e8e14c89155b94e8c55396f4cee1f3aa67f09af4aa83a48a4"
const B_SHA="3e7064c405ac3363e3e76dbb634332b573b964a111338eaac0622dfcc441b223"
func _initialize()->void:call_deferred("run")
func prior_nearest(old:PackedByteArray,at:Vector2)->int:
 # Only exact existing east and P50 slots intersect the P71 world windows.
 var origins:=[Vector2(5.0,-17.0),Vector2(-36.5,-34.5)]
 var dims:=[Vector2i(26,64),Vector2i(103,34)]
 var offsets:=[Vector2i(28,56),Vector2i(0,177)]
 var v:=0
 for k:int in 2:
  var q:Vector2=(at-origins[k])/.5
  if q.x>=0.0 and q.y>=0.0 and q.x<dims[k].x and q.y<dims[k].y:
   v=maxi(v,old[(offsets[k].y+int(floor(q.y)))*124+offsets[k].x+int(floor(q.x))])
 return v
func run()->void:
 var m=G.create_material()
 assert(m is ShaderMaterial and m.get_shader_parameter("p67_picnic_seam_enabled")==true and m.get_shader_parameter("p71_metropolis_hub_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=684)
 var atlas:=t.get_image().get_data().slice(0,124*684);var old:=atlas.slice(0,124*540)
 assert(G._p49_sha(old)==OLD_SHA and G._p49_sha(atlas)==NEW_SHA)
 var a:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p71_metropolis_hub_corner_mask.bin")
 var b:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p71_metropolis_hub_shop_mask.bin")
 assert(G._p49_sha(a)==A_SHA and G._p49_sha(b)==B_SHA and G._p71_metropolis_hub_atlas_candidate(old,a,b)==atlas)
 var bad:=old.duplicate();bad[0]=bad[0]^1;assert(G._p71_metropolis_hub_atlas_candidate(bad,a,b).is_empty())
 bad=a.duplicate();bad[0]=bad[0]^1;assert(G._p71_metropolis_hub_atlas_candidate(old,bad,b).is_empty())
 bad=b.duplicate();bad[0]=bad[0]^1;assert(G._p71_metropolis_hub_atlas_candidate(old,a,bad).is_empty())
 assert(G._p71_metropolis_hub_atlas_candidate(old,a,b.slice(0,b.size()-1)).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p71_metropolis_hub_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_walk_admitted==false and meta.cells==967 and absf(float(meta.area_m2)-60.4375)<.00001)
 for p:String in meta.pins:
  assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var pm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 assert(G._p51_previews_disjoint(pm.models,meta.padded_active_component_bounds_xz))
 var stale:Array=pm.models.duplicate();stale.append({"bounds_xz":meta.padded_active_component_bounds_xz[0]})
 assert(not G._p51_previews_disjoint(stale,meta.padded_active_component_bounds_xz))
 var ev:Texture2D=m.get_shader_parameter("evidence_mask");var base:=ev.get_image().get_data()
 assert(FileAccess.get_sha256("res://data/terrain_surface/authored_surface_mask.bin")=="283c4748cb6f907b535085ab448e4ef7f59698cd2b1452a29448f080a29f198f")
 # Runtime P41 original gravel/grass classifications deliberately derive an in-memory evidence texture.
 assert(G._p49_sha(base)=="5d5c6132d939bef056bc807b9b37bab8cccff01708a2216f888e3fb1cdc53112")
 var ca:=0;var cb:=0
 for y:int in 144:
  for x:int in 124:
   var v:=atlas[(540+y)*124+x]
   if y<50 and x<86:assert(v==a[y*86+x])
   elif x>=86 and x<120:assert(v==b[y*34+x-86])
   else:assert(v==0)
   if y==0 or y==143:assert(v==0)
   if v==0:continue
   assert(v==255)
   var c:=Vector2.ZERO
   if x<86:
    ca+=1;c=Vector2(-8.5,-22.5)+Vector2(float(x)+.5,float(y)+.5)*.25
   else:
    cb+=1;c=Vector2(-19.0,-65.0)+Vector2(float(x-86)+.5,float(y)+.5)*.25
   # Exact base bilinear contributing corners within .25m cell; all B zero.
   # Old atlas nearest previous material sample center + inward corners are all zero.
   for dz:float in [-.1249,0.0,.1249]:
    for dx:float in [-.1249,0.0,.1249]:
     var q:=c+Vector2(dx,dz);assert(prior_nearest(old,q)==0)
     var ix:=int(floor(q.x+400.0));var iz:=int(floor(q.y+392.0))
     for iy:int in 2:
      for k:int in 2:
       assert(base[((iz+iy)*961+ix+k)*4+2]==0)
 assert(ca==465 and cb==502)
 print("P71_METROPOLIS_HUB_PASS exact 124x540 old prefix, 465+502 full source cells, 60.4375m2 visual only; old nearest and base B disjoint, stale preview and 4 byte/size negatives rejected; no physical route")
 quit()
