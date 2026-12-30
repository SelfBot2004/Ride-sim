extends SceneTree
func _initialize()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var pinned:=false
 for row:Dictionary in manifest.models:
  if row.id=="cliff":pinned=row.asset_sha256=="4b67f5e820794efa407f846d0861614165d99f4691e476afc19c26b577c9285d"
 assert(pinned)
 assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
 var node:Node=(load("res://actual_assets/cliff.glb") as PackedScene).instantiate()
 assert(node!=null)
 root.add_child(node)
 var items=node.find_children("*","MeshInstance3D",true,false)
 assert(items.size()==1)
 var mesh:ArrayMesh=items[0].mesh
 assert(mesh.get_surface_count()==35)
 var total:int=0
 var count:int=0
 for s in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(s)
  var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  total+=inds.size()/3
  var material:Material=mesh.surface_get_material(s)
  if material.resource_name=="P21 Cliff observed varied paving visual 2K":
   count=inds.size()/3
   assert(material.albedo_texture.get_width()==2048 and material.albedo_texture.get_height()==2048)
   var verts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   for i in inds:assert(abs(verts[i].y-.92)<.0001)
 assert(total==232348 and count==62)
 print("P21_CLIFF_PODIUM_PASS ",total," tri, 62 top faces, 2K material")
 quit()
