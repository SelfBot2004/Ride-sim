extends SceneTree
func _initialize()->void: call_deferred("run")
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var source_hash:="a6c8b343dd8be847ff1c523ebd0e0a812c69a8fb8fc86efcaf0c1f188bb156e5"
 var matched:=false
 for row:Dictionary in manifest.models:
  if row.id=="hub_f1":matched=row.asset_sha256==source_hash
 assert(matched)
 # Android exports the imported scene rather than the original GLB bytes.
 if FileAccess.file_exists("res://actual_assets/hub_f1.glb"):
  assert(FileAccess.get_sha256("res://actual_assets/hub_f1.glb")==source_hash)
 var n:Node=(load("res://actual_assets/hub_f1.glb") as PackedScene).instantiate()
 root.add_child(n)
 var meshes:Array[Node]=n.find_children("*","MeshInstance3D",true,false)
 assert(meshes.size()==12)
 var tris:int=0;var orange=0;var boxes:Array[int]=[0,0,0]
 for mi:MeshInstance3D in meshes:
  for s in mi.mesh.get_surface_count():
   var a:Array=mi.mesh.surface_get_arrays(s)
   var f:PackedInt32Array=a[Mesh.ARRAY_INDEX];var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   tris+=f.size()/3
   if mi.mesh.surface_get_material(s).resource_name!="P19 F1 visible reel warm orange painted casing":continue
   orange+=f.size()/3
   for i in range(0,f.size(),3):
    for k in range(3):
     var cx:float=[-10.225,-6.025,-1.825][k]
     var ok=true
     for m in range(3):
      var p:Vector3=v[f[i+m]]
      ok=ok and abs(p.x-cx)<.07 and p.y>=-2.14 and p.y<=-1.85 and abs(p.z-.495)<.12
     if ok:boxes[k]+=1
 assert(tris==283520 and orange==516 and boxes==[172,172,172])
 assert(FileAccess.get_sha256("res://actual_assets/hub_collision_default.bin")=="7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f")
 print("P19_F1_REELS_PASS ",tris," tris, 3 orange housings ",boxes," source collision unchanged")
 quit()
