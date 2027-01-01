extends SceneTree
# Conditional source-relative Kumali Games red canopy stall exterior. Native importer + actual scenic loader
# dependency lifetime. This deliberately does not admit collision or a new route.
const KIOSK_ID:="kumali_games_red_canopy"
const KIOSK_PATH:="res://scenic_previews/kumali_games_red_canopy.glb"
const KIOSK_SHA:="aa0056c795549aee244c5a7835bed6be17e4cfcf903b37e9dceeb30a54301601"
const SCENIC_SHA:="252499aabfe7d7aa74f900a3c4e8be8775f27425e9b2d1c8e286c53e15d31feb"
const SOURCE_PINS:={"res://actual_assets/cliff_collision.bin":"65ea2ce58108b2ffcaefebf938d5ba1cfad4cf034fc29aec2830dc511751a84e","res://actual_assets/fence_collision.bin":"45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056","res://actual_assets/hub_collision_default.bin":"7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f","res://actual_assets/navigator_collision.bin":"fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d","res://actual_assets/paving_collision.bin":"2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83","res://data/aquarium_east_loop.json":"6837ec33ded66bdb515d4eb6af3128596b45e67d80e4a4d9cf5408cde7fd36b1","res://data/aquarium_shortcut_walk.json":"99cffef4697f6ec15c64ef3d840f7bb6459edff3d41a882bc4ebfe84f1038afc","res://data/aquarium_west_walk.json":"2d302238cf2930715314965a1ef861b07351008e06f5653e197d8478afc50ecb","res://data/cliff_east_walk.json":"760e49b9360b5719271200ad4ce3b3cdb22dc44ce40446b47db33ab13e34237f","res://data/cliff_facilities_loop.json":"3a23cbc8aea62a5a1d79b95fa2f9725b4c2120f3db49d2b7988298be0e4dead1","res://data/cliff_facilities_walk.json":"a4ec0c64fd5c58b52dbd48baefd84a879c79851af2d0d4770c68e5988d7b9dc7","res://data/entrance_approach_route.json":"49055f83962aa42c855cda5a28107cbc20b49547e5d5397419c7d9678d65a1ce","res://data/entrance_inner_walk.json":"c5d63e9ca6e5e247034ac84fc895d0b5d4c50de7783be4135ac4fad0c969dbbf","res://data/farm_nature_side_loop.json":"959df9211623439782efeb49320edc56776b711a400293d313d0e432c22c1dd5","res://data/hub_cliff_walk.json":"f83caac21ddec89d23d900829ed20998ce1514377350302baa91effdad6b7958","res://data/hub_west_route.json":"4c6e35da89d7393b709f072847659a1c9f53ee087b2d0ea001cc7c0d5558e2c1","res://data/inner_to_west_junction.json":"0f0ff70bec4a4e0750fe23c561b2db7e0f7e09ca45d8d4475e854abaf85c2a2a","res://data/inner_underpass_link.json":"837c184b5f7e3bee54d2be83d7d95083f13312368e3381dc7b2d5557a7e22c1a","res://data/metropolis_arrival_walk.json":"683dc9ba58582f74b2e1867c99eec544dd2fa0e06fd2c3e37c4428a33df37c0e","res://data/metropolis_west_walk.json":"f4b131836b2a62eaa52af63a79f3509a71588d475e9b0744154577f766912fae","res://data/park_map_data.json":"104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c","res://data/splosh_east_walk.json":"79f0a2e17158fc36d6f940a471fa4023ed3afb35e0cb83f1e7b0f0b847e4fa9a","res://data/terrain_heights.bin":"b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76","res://data/terrain_meta.json":"0c8eb83caafaa17cc84edb33d44fde670979410a3d79a2d77b22c3ac103cf8ec","res://data/zoo_main_north_link.json":"51527a90a6c2cb244e083372ddb0939af503399caac4e8e1fd43f78093ab819b","res://data/zoo_nature_walk.json":"6a1f25b0df9a008299a72b1cf7489b856fd27d8fa82485088db1be343133977f","res://data/zoo_north_branch.json":"c924316b1b6c35eb34d682a69621f62b9629383b8977dae7a2d4e7d0593ac84d","res://data/zoo_paths_walk.json":"c4e6fa6fe0599dcf97f29eb000b1850b2a21dbb33f38d56dfbf5347bfaf44f7d"}
const ROOF_SAMPLES:=[Vector3(71.8159782009,3.3874511829,-157.6948103857),Vector3(72.8159782009,3.3639949666,-157.6948103857),Vector3(73.8159782009,3.3969432050,-157.6948103857),Vector3(74.8159782009,3.3467903152,-157.6948103857),Vector3(75.8159782009,3.3696559421,-157.6948103857),Vector3(71.8159782009,3.6194258531,-156.6948103857),Vector3(72.8159782009,3.5862444619,-156.6948103857),Vector3(73.8159782009,3.6768016561,-156.6948103857),Vector3(74.8159782009,3.5853525774,-156.6948103857),Vector3(75.8159782009,3.6533911621,-156.6948103857),Vector3(76.8159782009,3.5520454464,-156.6948103857),Vector3(77.8159782009,3.5511504048,-156.6948103857),Vector3(78.8159782009,3.4779550690,-156.6948103857),Vector3(71.8159782009,3.7469674993,-155.6948103857),Vector3(72.8159782009,3.7088654193,-155.6948103857),Vector3(73.8159782009,3.8285935012,-155.6948103857),Vector3(74.8159782009,3.7162286564,-155.6948103857),Vector3(75.8159782009,3.8071556647,-155.6948103857),Vector3(76.8159782009,3.6823517408,-155.6948103857),Vector3(77.8159782009,3.6851898503,-155.6948103857),Vector3(78.8159782009,3.5964936009,-155.6948103857),Vector3(71.8159782009,3.7689729549,-154.6948103857),Vector3(72.8159782009,3.7307693984,-154.6948103857),Vector3(73.8159782009,3.8509652091,-154.6948103857),Vector3(74.8159782009,3.7382897917,-154.6948103857),Vector3(75.8159782009,3.8295382040,-154.6948103857),Vector3(76.8159782009,3.7044328199,-154.6948103857),Vector3(77.8159782009,3.7072731795,-154.6948103857),Vector3(78.8159782009,3.6183964398,-154.6948103857),Vector3(70.8159782009,3.6158048153,-153.6948103857),Vector3(71.8159782009,3.6865206741,-153.6948103857),Vector3(72.8159782009,3.6529674075,-153.6948103857),Vector3(73.8159782009,3.7452404385,-153.6948103857),Vector3(74.8159782009,3.6526753688,-153.6948103857),Vector3(75.8159782009,3.7217585046,-153.6948103857),Vector3(76.8159782009,3.6196599610,-153.6948103857),Vector3(77.8159782009,3.6183673055,-153.6948103857),Vector3(78.8159782009,3.5450341425,-153.6948103857),Vector3(72.8159782009,3.4755388898,-152.6948103857),Vector3(75.8159782009,3.4839918503,-152.6948103857),Vector3(77.8159782009,3.4185007826,-152.6948103857)]
func assert_source_pins()->void:
 for path:String in SOURCE_PINS:
  assert(FileAccess.get_sha256(path)==SOURCE_PINS[path],"source guide/terrain/collision pin drift "+path)
 if FileAccess.file_exists("res://actual_assets/paving.glb"):
  assert(FileAccess.get_sha256("res://actual_assets/paving.glb")=="bc7001bcbd9d49c52b80858d5b05b51e1b76a517081dcb6c51cbeb2450bfa03c")
func projected_height(q:Vector2,mesh_node:MeshInstance3D)->float:
 var high:float=-INF
 var mesh:=mesh_node.mesh as ArrayMesh
 for k:int in mesh.get_surface_count():
  var arrays:Array=mesh.surface_get_arrays(k)
  var v:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var ii:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  for t:int in range(0,ii.size(),3):
   var a:=mesh_node.global_transform*v[ii[t]]
   var b:=mesh_node.global_transform*v[ii[t+1]]
   var c:=mesh_node.global_transform*v[ii[t+2]]
   var e:=Vector2(b.x-a.x,b.z-a.z)
   var f:=Vector2(c.x-a.x,c.z-a.z)
   var d:=q-Vector2(a.x,a.z)
   var det:=e.cross(f)
   if absf(det)<.00000001:continue
   var u:=d.cross(f)/det
   var w:=e.cross(d)/det
   if u>=-.0001 and w>=-.0001 and u+w<=1.0001:
    high=maxf(high,a.y+u*(b.y-a.y)+w*(c.y-a.y))
 return high
func assert_roof_samples(mesh_nodes:Array[Node])->void:
 var roof_node:MeshInstance3D=null
 for obj:Node in mesh_nodes:
  var mn:=obj as MeshInstance3D
  var b:AABB=mn.global_transform*mn.mesh.get_aabb()
  if absf(b.end.y-3.859316825866699)<.002:
   assert(roof_node==null,"ambiguous highest roof visual mesh")
   roof_node=mn
 assert(roof_node!=null and ROOF_SAMPLES.size()==41)
 for q:Vector3 in ROOF_SAMPLES:
  var y:=projected_height(Vector2(q.x,q.z),roof_node)
  assert(is_finite(y) and absf(y-q.y)<.006,"imported roof source-fit sample drift") 

class ActualStub extends Node3D:
 var model_nodes:Dictionary={}
 var _pending:Dictionary={}
func _initialize()->void:call_deferred("run")
func pump(s:Node,pred:Callable)->bool:
 # Fixed-FPS SceneTree timers advance simulation time, not threaded loader wall time.
 var deadline:=Time.get_ticks_msec()+15000
 while Time.get_ticks_msec()<deadline:
  s._process(.36)
  if pred.call():return true
  OS.delay_msec(5)
  await process_frame
 return false
func clean(n:Node)->bool:
 if n.get_script()!=null or not (n.get_class() in ["Node3D","MeshInstance3D"]):return false
 for c:Node in n.get_children():
  if not clean(c):return false
 return true
func run()->void:
 var before:=FileAccess.get_sha256("res://actual_assets/manifest.json")
 assert(before=="1ce9fd624129e0599aab2d1a8843d430848e3a9a166ce6f72a6fdf34e6a887d0")
 assert_source_pins()
 var collision:=FileAccess.get_sha256("res://actual_assets/paving_collision.bin")
 assert(collision=="2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83")
 assert(FileAccess.get_sha256("res://data/scenic_preview_manifest.json")==SCENIC_SHA)
 if FileAccess.file_exists(KIOSK_PATH):assert(FileAccess.get_sha256(KIOSK_PATH)==KIOSK_SHA)
 var w:=Node3D.new();root.add_child(w)
 var p:=Node3D.new();p.name="Player";p.position=Vector3(74.85,-.20,-155.175);w.add_child(p)
 var actual:=ActualStub.new();actual.name="ActualModels";w.add_child(actual)
 var s:=Node3D.new();s.set_script(load("res://scripts/scenic_preview_models.gd"));w.add_child(s);s.set_process(false)
 assert(s.rows.size()==45)
 var keep:Array[Dictionary]=[]
 for row:Dictionary in s.rows:
  if row.id==KIOSK_ID:keep.append(row)
 assert(keep.size()==1 and keep[0].requires_actual=="paving" and keep[0].group=="scenery" and keep[0].collision==false and keep[0].ride_admitted==false and keep[0].sha256==KIOSK_SHA and keep[0].path==KIOSK_PATH and keep[0].bounds_xz==[70.30000305175781,-158.3000030517578,79.4000015258789,-152.0500030517578])
 assert(s.rows.filter(func(row:Dictionary):return row.id=="kumali_forecourt_thatch_kiosk").size()==1)
 s.rows=keep
 for i:int in range(6):s._process(.36);await process_frame
 assert(s.loaded.is_empty() and s.pending.is_empty(),"no kiosk while original paving absent")
 var paving:=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 s._process(.36);assert(not s.pending.is_empty())
 actual.model_nodes.erase("paving");paving.queue_free()
 assert(await pump(s,func():return s.pending.is_empty()))
 assert(s.loaded.is_empty(),"stale kiosk request must be dropped after parent removes")
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(KIOSK_ID)))
 var kiosk:Node3D=s.loaded[KIOSK_ID]
 assert(clean(kiosk) and kiosk.find_children("*","CollisionObject3D",true,false).is_empty())
 var mesh_nodes:=kiosk.find_children("*","MeshInstance3D",true,false)
 var faces:=0;var surfaces:=0;var maps:=0;var plaque_charts:=0;var box:=AABB();var first:=true
 for obj:Node in mesh_nodes:
  var mesh_node:=obj as MeshInstance3D
  assert(mesh_node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
  var mesh:=mesh_node.mesh as ArrayMesh;assert(mesh!=null)
  var b:AABB=mesh_node.global_transform*mesh.get_aabb();box=b if first else box.merge(b);first=false
  surfaces+=mesh.get_surface_count()
  for k:int in mesh.get_surface_count():
   assert(mesh.surface_get_primitive_type(k)==Mesh.PRIMITIVE_TRIANGLES)
   faces+=int(mesh.surface_get_array_index_len(k)/3)
   var mat:=mesh.surface_get_material(k) as StandardMaterial3D;assert(mat!=null)
   if mat.albedo_texture!=null:
    assert(mat.normal_enabled and mat.normal_texture!=null)
    if mat.albedo_texture.get_width()==1024:
     plaque_charts+=1;assert(mat.albedo_texture.get_height()==128 and mat.normal_texture.get_width()==1024 and mat.normal_texture.get_height()==128)
    else:
     maps+=1;assert(mat.albedo_texture.get_width()==2048 and mat.albedo_texture.get_height()==2048 and mat.normal_texture.get_width()==2048 and mat.normal_texture.get_height()==2048)
 assert(mesh_nodes.size()==8 and surfaces==9 and faces==9516 and maps==3 and plaque_charts==1)
 assert(box.position.distance_to(Vector3(70.30000305175781,-.2935009002685547,-158.3000030517578))<.002)
 assert(box.end.distance_to(Vector3(79.4000015258789,3.859316825866699,-152.0500030517578))<.002)
 assert(s.residency_report().mesh_instances==mesh_nodes.size() and s.residency_report().triangles==faces)
 assert_roof_samples(mesh_nodes)
 paving.queue_free();s._process(.0)
 assert(not s.loaded.has(KIOSK_ID) and not kiosk.visible and s.residency_report().triangles==0)
 actual.model_nodes.clear();await process_frame
 assert(not is_instance_valid(kiosk))
 paving=Node3D.new();actual.add_child(paving);actual.model_nodes.paving=paving
 assert(await pump(s,func():return s.loaded.has(KIOSK_ID)))
 p.position=Vector3(-10000,0,-10000)
 assert(await pump(s,func():return s.loaded.is_empty() and s.pending.is_empty()))
 await process_frame
 assert(s.get_child_count()==0 and s.residency_report().triangles==0 and s.resident_dependencies.is_empty())
 assert(FileAccess.get_sha256("res://actual_assets/manifest.json")==before and FileAccess.get_sha256("res://actual_assets/paving_collision.bin")==collision)
 assert_source_pins()
 print("KUMALI_GAMES_COMBINED_PASS 45 scenic rows; source-relative Games V1A with current blue plaque; parent-only residency/stale request/unload; 9516 visual-only tris, 9 surfaces, 3 original 2K PBR surfaces + 1 compact1024x128 plaque chart, exact bounds and 41 raw roof rays; current frontal state/floor HOLD, no collider/route; actual manifest/paving/terrain/route bytes unchanged")
 quit()
