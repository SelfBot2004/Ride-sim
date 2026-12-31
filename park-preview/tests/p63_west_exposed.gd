extends SceneTree
const G=preload("res://scripts/authored_ground.gd")
func _initialize()->void:call_deferred("run")
func run()->void:
 var m=G.create_material()
 assert(m is ShaderMaterial and m.get_shader_parameter("p63_west_exposed_enabled")==true and m.get_shader_parameter("p62_dino_apron_enabled")==true)
 var t:Texture2D=m.get_shader_parameter("swoosh_paving_mask");assert(t.get_width()==124 and t.get_height()>=499)
 var atlas:=t.get_image().get_data().slice(0,124*499);var old:=atlas.slice(0,124*389)
 var s:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p63_south_exposed_mask.bin");var n:=FileAccess.get_file_as_bytes("res://data/terrain_surface/p63_middle_exposed_mask.bin")
 assert(G._p49_sha(atlas)=="f7ef738ffff4eae4a7cc3650d2df89c7b711b6b81a88002ab6ee0e304ac8d6c2" and G._p49_sha(old)=="ad4b6e71bcb3da89ec245f72f104a90330f9d71fd120819f8405c7b29aa06e71" and G._p63_atlas_candidate(old,s,n)==atlas)
 var bad:=s.duplicate();bad[0]=bad[0]^1;assert(G._p63_atlas_candidate(old,bad,n).is_empty())
 bad=n.duplicate();bad[0]=bad[0]^1;assert(G._p63_atlas_candidate(old,s,bad).is_empty())
 bad=old.duplicate();bad[0]=bad[0]^1;assert(G._p63_atlas_candidate(bad,s,n).is_empty())
 var meta:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_surface/p63_west_exposed_meta.json"))
 assert(meta.collision_changed==false and meta.height_geometry_changed==false and meta.physical_walk_admitted==false)
 for p:String in meta.pins:assert(FileAccess.get_sha256("res://"+p)==meta.pins[p])
 var base:=FileAccess.get_file_as_bytes("res://data/terrain_surface/authored_surface_mask.bin")
 var pm:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var checked:=0;var prior_checked:=0;var nz:=0
 for study:Dictionary in meta.studies:
  assert(G._p63_preview_guard(pm.models,study))
  var box:Array=study.padded_bounds_xz;var stale:Array=pm.models.duplicate(true);stale.append({"id":"future","bounds_xz":box});assert(not G._p63_preview_guard(stale,study))
  if not study.allowed_previews.is_empty():
   stale=pm.models.duplicate(true)
   for row:Dictionary in stale:
    if row.id==study.allowed_previews[0].id:row.sha256="stale"
   assert(not G._p63_preview_guard(stale,study))
  var raw:=FileAccess.get_file_as_bytes("res://data/terrain_surface/"+study.raw);var w:=int(study.grid.width);var h:=int(study.grid.depth);var sx:=int(study.slot_xy[0]);var sz:=int(study.slot_xy[1])
  var count:=0;var weight:=0
  for y:int in h:
   for x:int in w:
    var v:=raw[y*w+x];assert(atlas[(sz+y)*124+sx+x]==v)
    if v==0:continue
    count+=1;weight+=v
    var wx:=float(study.grid.bounds_xz[0])+.1*(float(x)+.5);var wz:=float(study.grid.bounds_xz[1])+.1*(float(y)+.5)
    var ix:=int(floor(wx+400.0));var iz:=int(floor(wz+392.0))
    for dy:int in 2:
     for dx:int in 2:
      for k:int in 3:assert(base[((iz+dy)*961+ix+dx)*4+k]==0);checked+=1
    for slot:Array in [[28, 56, 26, 64, 5, -17, 0.5], [56, 56, 68, 22, -43, 44, 0.5], [0, 120, 62, 57, -13, 15, 0.5], [17, 211, 15, 24, 13.5, 43.5, 0.5], [0, 237, 42, 64, -7.5, 12, 0.5], [0, 301, 20, 10, -7.5, 43.5, 0.5], [0, 177, 103, 34, -36.5, -34.5, 0.5], [0, 311, 60, 53, -12.5, 50.5, 0.1], [0, 364, 27, 25, 56.5, 137.5, 0.5]]:
     var ax:=int(floor((wx-float(slot[4]))/float(slot[6])));var az:=int(floor((wz-float(slot[5]))/float(slot[6])))
     if ax>=0 and ax<int(slot[2]) and az>=0 and az<int(slot[3]):assert(atlas[(int(slot[1])+az)*124+int(slot[0])+ax]==0);prior_checked+=1
  assert(count==int(study.grid.nonzero_cells) and weight==int(study.weighted_byte_sum));nz+=count
 for y:int in range(389,499):
  for x:int in 124:
   if x>=111 or (x<33 and y>=459):assert(atlas[y*124+x]==0)
 assert(nz==1475 and checked==17700 and prior_checked==1530)
 print("P63_WEST_EXPOSED_PASS exact two masks, 1475 cells, ",checked," base RGB checks; ",prior_checked," prior slot checks; exact P62 prefix; stale preview rejected, route HOLD")
 quit()
