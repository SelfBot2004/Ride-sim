extends SceneTree
func _initialize()->void:
 var row:Dictionary={}
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 for record:Dictionary in manifest.models:
  if record.id=="cliff":row=record
 assert(row.asset_sha256=="4b67f5e820794efa407f846d0861614165d99f4691e476afc19c26b577c9285d")
 assert(FileAccess.get_sha256("res://actual_assets/cliff_collision.bin")=="65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e")
 var n:Node=(load("res://actual_assets/cliff.glb") as PackedScene).instantiate();assert(n!=null);root.add_child(n)
 var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==1)
 var mesh:ArrayMesh=meshes[0].mesh;assert(mesh.get_surface_count()==35)
 var total:=0;var target:=0
 for i in mesh.get_surface_count():
  var ar:Array=mesh.surface_get_arrays(i);var ix:PackedInt32Array=ar[Mesh.ARRAY_INDEX];total+=ix.size()/3
  if mesh.surface_get_material(i).resource_name!="P34 Cliff observed dark brown sign mounting strips":continue
  target=ix.size()/3
  var v:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
  for p in v:
   assert(p.x>=-22.587 and p.x<=-20.869 and p.y>=4.299 and p.y<=6.841 and p.z>=-187.309 and p.z<=-185.352)
 assert(total==232348 and target==48)
 print("P34_CLIFF_MOUNTS_PASS ",total," tris, ",target," observed mount strip visual tris; collision source exact")
 quit()
