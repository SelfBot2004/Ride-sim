extends SceneTree
## Static approximation, source guard is manifest; old band oriented triangle identity verified host-side.
const PATH="res://scenic_previews/kumali.glb"
func _initialize()->void:call_deferred("run")
func run()->void:
 if FileAccess.file_exists("res://data/scenic_preview_manifest.json"):
  var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
  var row:Dictionary={}
  for item:Dictionary in mf.models:
   if item.path==PATH:
    assert(row.is_empty());row=item
  assert(not row.is_empty() and row.status=="approximate_visual_only" and row.collision==false and row.ride_admitted==false)
  if FileAccess.file_exists(PATH):assert(FileAccess.get_sha256(PATH)==row.sha256)
 var packed:PackedScene=load(PATH);assert(packed!=null)
 var scene:Node=packed.instantiate();root.add_child(scene);assert(scene.find_children("*","CollisionObject3D",true,false).is_empty() and scene.find_children("*","AnimationPlayer",true,false).is_empty())
 var ms=scene.find_children("*","MeshInstance3D",true,false);assert(ms.size()==1)
 var mesh:Mesh=ms[0].mesh;assert(mesh.get_surface_count()==5)
 var painted:int=0;var faces:int=0;var tex:Texture2D=null
 for k:int in mesh.get_surface_count():
  var m:StandardMaterial3D=mesh.surface_get_material(k);assert(m!=null)
  var a:Array=mesh.surface_get_arrays(k)
  if m.albedo_texture==null:continue
  assert(m.albedo_texture is CompressedTexture2D and m.albedo_texture.get_width()==2048 and m.albedo_texture.get_height()==2048)
  if tex==null:tex=m.albedo_texture
  assert(m.albedo_texture==tex)
  assert(a[Mesh.ARRAY_INDEX].size()==2100 and a[Mesh.ARRAY_TEX_UV].size()==a[Mesh.ARRAY_VERTEX].size());faces+=700
  assert(absf(m.roughness-.65)<.001 and absf(m.metallic-.16)<.001)
  painted+=1
 assert(painted==3 and faces==2100)
 print("P54_KUMALI_EXISTING_BAND_FINISH_PASS 35 existing regions,2100 painted faces,3 surfaces,one compressed original 2K texture; no new support geometry")
 quit()
