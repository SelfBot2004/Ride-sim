extends SceneTree
const GROUND = preload("res://scripts/authored_ground.gd")
const ROOT="res://data/terrain_surface/"
func _initialize()->void:call_deferred("run")
func run()->void:
 var m:=GROUND.create_material() as ShaderMaterial
 assert(m!=null)
 assert(bool(m.get_shader_parameter("velocity_surface_atlas_enabled")))
 assert(bool(m.get_shader_parameter("velocity_north_enabled")))
 assert(bool(m.get_shader_parameter("swoosh_paving_enabled")))
 var src:=FileAccess.get_file_as_bytes(ROOT+"authored_surface_mask.bin")
 assert(FileAccess.get_sha256(ROOT+"authored_surface_mask.bin")=="283c4748cb6f907b535085ab448e4ef7f59698cd2b1452a29448f080a29f198f")
 var tex:Texture2D=m.get_shader_parameter("evidence_mask")
 assert(tex.get_width()==961 and tex.get_height()==993)
 var derived:=tex.get_image().get_data()
 var gravel:=0
 var sik:=0
 var sik_raw:=FileAccess.get_file_as_bytes(ROOT+"sik_southwest_gravel_mask.bin")
 assert(GROUND._p49_sha(sik_raw)==GROUND.SIK_GRAVEL_RAW_SHA)
 var grass:=0
 assert(src.size()==derived.size())
 for i:int in range(0,src.size(),4):
  var changed:=false
  for j:int in range(4):changed=changed or src[i+j]!=derived[i+j]
  if not changed:continue
  assert(src[i]==0 and src[i+1]==0 and src[i+2]==0 and src[i+3]==derived[i+3])
  assert(derived[i]==0 and derived[i+2]==255)
  if derived[i+1]==255:
   var n:=int(i/4);var x:=n%961-224;var z:=int(n/961)-432
   if x>=0 and x<15 and z>=0 and z<4 and sik_raw[z*15+x]==255:sik+=1
   else:gravel+=1
  else:
   assert(derived[i+1]==0)
   grass+=1
 assert(gravel==694 and grass==220 and sik==46 and GROUND._p49_sha(derived)==GROUND.SIK_GRAVEL_NEW_SHA)
 var atlas:Texture2D=m.get_shader_parameter("swoosh_paving_mask")
 assert(atlas.get_width()==124 and atlas.get_height()>=301)
 var a:=atlas.get_image().get_data()
 var old:=FileAccess.get_file_as_bytes(ROOT+"swoosh_paving_mask.bin")
 var north:=FileAccess.get_file_as_bytes(ROOT+"velocity_north_link_mask.bin")
 var nonzero:=0
 for y:int in range(56):
  for x:int in range(56):assert(a[y*124+x]==old[y*56+x])
  for x:int in range(40):
   assert(a[y*124+56+x]==north[y*40+x])
   if north[y*40+x]>0:nonzero+=1
 assert(nonzero==364)
 # Failure of an exact base source pin must leave a new material unmodified.
 var bad:=ShaderMaterial.new()
 bad.shader=GROUND.SHADER
 var g:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/terrain_meta.json"))
 GROUND._attach_velocity_surfaces(bad,src,{"mask_sha256":"bad"},g)
 assert(bad.get_shader_parameter("velocity_north_enabled")!=true)
 print("P41_VELOCITY_SURFACE_MASKS_PASS 694 Velocity gravel,46 SIK gravel,220 grass,364 fractional north cells; 3136 Swoosh cells exact; source base bytes unchanged")
 quit()
