extends SceneTree
## Static authoring visual regression; does not certify actual operation or tolerances.
func _initialize()->void:call_deferred("_run")
func _run()->void:
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var trackrow:Dictionary={}
 var stationrow:Dictionary={}
 for r:Dictionary in d.models:
  if r.id=="velocity_track":trackrow=r
  if r.id=="velocity_station":stationrow=r
 assert(trackrow.asset_sha256=="f4427b16ce1cc121beea85f6380975063d0f698dac1456d3a487ee03762179cf")
 assert(stationrow.asset_sha256=="63b6762c6d9fd90f1b9650dc0b3e2ec3d1818491516d393e8d2bfad7962aec1c")
 assert(trackrow.metrics.triangles==398540 and trackrow.metrics.mesh_instances==1 and trackrow.metrics.animations==0)
 assert(trackrow.p39_visual_derivative.source_triangles_preserved==385728 and trackrow.p39_visual_derivative.added_visual_triangles==12812 and not trackrow.p39_visual_derivative.collision_changed)
 var sc:PackedScene=load("res://actual_assets/velocity_track.glb")
 assert(sc!=null)
 var inst:Node3D=sc.instantiate()
 root.add_child(inst)
 assert(inst.find_children("*","CollisionObject3D",true,false).is_empty())
 var meshes:=inst.find_children("*","MeshInstance3D",true,false)
 if inst is MeshInstance3D:meshes.push_front(inst)
 assert(meshes.size()==1)
 var m:Mesh=(meshes[0] as MeshInstance3D).mesh
 var tri:=0
 var totals:Dictionary={}
 var bounds:=m.get_aabb()
 for i:int in range(m.get_surface_count()):
  var a=m.surface_get_arrays(i)
  var ids:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  var n:=ids.size()/3
  tri+=n
  var mat:Material=m.surface_get_material(i)
  assert(mat!=null)
  var label:=mat.resource_name
  totals[label]=totals.get(label,0)+n
  if "footing top" in label or "footing side" in label:
   assert(mat is StandardMaterial3D and mat.albedo_texture!=null)
   assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048)
 assert(tri==398540 and m.get_surface_count()==17)
 var requested:Dictionary={"Modern red painted steel":344456,"Grey painted structural steel":23924,"R8 painted concrete panel 2K PBR":1050,"Bike brushed alloy":12600,"return rail crown":128,"footing top":1050,"footing side":2520,"Weathered silver-dark line":5600,"Observed red launch inner surface":1400,"Observed red upper strip":1400,"visible station roller rubber":1920,"visible station roller recessed graphite hub":1248,"visible red station plinth":384,"visible grey tapered housing":288,"aged platform fascia plate":312,"visible silver head accents":260}
 for prefix:String in requested:
  var count:=0
  for label:String in totals:
   if prefix in label:count+=int(totals[label])
  assert(count==requested[prefix],prefix+" actual imported triangles "+str(count))
 assert(bounds.position.distance_to(Vector3(-193.624222,-.469,-27.370226))<.001)
 assert(bounds.end.distance_to(Vector3(8.886410,16.650141,15.173906))<.001)
 print("P39_VELOCITY_TRACK_DETAILS_PASS ",tri," triangles, ",m.get_surface_count()," surfaces, 16 material groups; no collision object")
 inst.queue_free()
 quit()
