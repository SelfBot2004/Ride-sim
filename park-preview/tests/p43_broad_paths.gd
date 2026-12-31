extends SceneTree
const GROUND=preload("res://scripts/authored_ground.gd")
const DIR="res://data/terrain_surface/"
func _initialize()->void:call_deferred("run")
func run()->void:
 var m:=GROUND.create_material() as ShaderMaterial
 assert(m!=null and m.get_shader_parameter("broad_paths_enabled")==true)
 var tex:Texture2D=m.get_shader_parameter("swoosh_paving_mask")
 assert(tex.get_width()==124 and tex.get_height()>=301)
 var raw:=tex.get_image().get_data()
 var spec:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(DIR+"broad_paths_meta.json"))
 var offsets:Dictionary={"navigator_apron":0,"velocity_east_plaza":28,"inner_plaza":56}
 var area:=0.0
 for name:String in offsets:
  var data:=FileAccess.get_file_as_bytes(DIR+name+"_mask.bin")
  var w:=int(spec.masks[name].width);var h:=int(spec.masks[name].depth)
  assert(FileAccess.get_sha256(DIR+name+"_mask.bin")==spec.masks[name].sha256)
  for y:int in range(h):
   for x:int in range(w):
    assert(raw[(y+56)*124+int(offsets[name])+x]==data[y*w+x])
    area+=float(data[y*w+x])/255.0*.25
 assert(abs(area-627.871568627451)<.00001)
 assert(FileAccess.get_sha256(DIR+"authored_surface_mask.bin")==spec.pins["data/terrain_surface/authored_surface_mask.bin"])
 print("P43_BROAD_PATHS_PASS ",area," m2, all 3 exact R8 masks; no source terrain changes")
 quit()
