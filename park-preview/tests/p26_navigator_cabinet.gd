extends SceneTree
func _initialize()->void:
 var ps:PackedScene=load("res://actual_assets/navigator.glb")
 assert(ps!=null)
 var scene=ps.instantiate()
 var nodes=scene.find_children("*","MeshInstance3D",true,false)
 var tris:=0
 var surfaces:=0
 var cabinet:=0
 var dark:=0
 var previous:=0
 for mi:MeshInstance3D in nodes:
  for i in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(i)
   var t:int=a[Mesh.ARRAY_INDEX].size()/3
   tris+=t;surfaces+=1
   var mat:Material=mi.mesh.surface_get_material(i)
   if mat!=null and mat.resource_name.begins_with("P26 Navigator"):
    assert(mi.name.contains("scenery placement") and t==12 and mat is BaseMaterial3D)
    assert(is_zero_approx(mat.metallic) and is_equal_approx(mat.roughness,.75) and mat.albedo_color.is_equal_approx(Color(.4,.44,.4,1).linear_to_srgb()))
    cabinet+=1
   elif mat!=null and mat.resource_name=="Dark trim" and mi.name.contains("scenery placement"):dark+=t
   elif mat!=null and (mat.resource_name.begins_with("P20 Navigator") or mat.resource_name.begins_with("P21 Navigator") or mat.resource_name.begins_with("P22 Navigator") or mat.resource_name.begins_with("P23 Navigator")):previous+=1
 assert(nodes.size()==3 and tris==850963 and surfaces==76 and cabinet==1 and dark==500 and previous==6)
 assert(FileAccess.get_sha256("res://actual_assets/navigator_collision.bin")=="fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d")
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var matched:=false
 for row:Dictionary in manifest.models:
  if row.id=="navigator":
   assert(row.asset_sha256=="33ffa72d1f5322681082c81c02b323713de52c6b7146b2358845aef76ba187ec" and row.metrics.primitives==76 and row.metrics.materials==65)
   matched=true
 assert(matched)
 print("P26_NAVIGATOR_CABINET_PASS ",tris," tris, ",surfaces," surfaces, 12 exact cabinet faces, 500 remaining trim faces")
 scene.free()
 quit()
