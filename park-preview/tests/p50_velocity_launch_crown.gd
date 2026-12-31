extends SceneTree
## Source-local decorative rail reflection visual only; no engineering or operational claim.
const SHA="5856fa25fb45e82b5bae4708f0248ce7670bc6f61668b42c8758c0ae2f72a8b5"
func _initialize()->void:call_deferred("run")
func run()->void:
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var row:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_track":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA and row.metrics.sha256==SHA)
 assert(row.metrics.triangles==412460 and row.metrics.mesh_instances==1 and row.metrics.primitives==24 and row.metrics.materials==23 and row.metrics.images==7 and row.metrics.animations==0)
 assert(row.p50_launch_crown_visual_derivative.selected_source_triangles==1404 and row.p50_launch_crown_visual_derivative.each_rail==702 and not row.p50_launch_crown_visual_derivative.collision_changed)
 if FileAccess.file_exists("res://actual_assets/velocity_track.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_track.glb")==SHA)
 var scene:PackedScene=load("res://actual_assets/velocity_track.glb");assert(scene!=null)
 var n:Node=scene.instantiate();root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty())
 var meshes=n.find_children("*","MeshInstance3D",true,false)
 if n is MeshInstance3D:meshes.push_front(n)
 assert(meshes.size()==1)
 var mesh:Mesh=meshes[0].mesh
 var tris:int=0;var count:int=0;var red_count:int=0;var return_count:int=0;var surface_count:int=0
 var lo:=Vector3(INF,INF,INF);var hi:=Vector3(-INF,-INF,-INF)
 var source_red:StandardMaterial3D=null;var crown:StandardMaterial3D=null
 for i:int in mesh.get_surface_count():
  var a:Array=mesh.surface_get_arrays(i);var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX];tris+=ix.size()/3
  var mat:Material=mesh.surface_get_material(i)
  if mat.resource_name=="Modern red painted steel":
   red_count+=ix.size()/3
   source_red=mat
  if mat.resource_name.begins_with("P39 return rail crown"):return_count+=ix.size()/3
  if not mat.resource_name.begins_with("P50 launch running-rail crown restrained red gloss"):continue
  assert(mat is StandardMaterial3D and absf(mat.roughness-.22)<.001)
  crown=mat;surface_count+=1;count+=ix.size()/3
  var vs:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  for t:int in range(0,ix.size(),3):
   var p:Vector3=vs[ix[t]];var q:Vector3=vs[ix[t+1]];var r:Vector3=vs[ix[t+2]]
   assert(absf((q-p).cross(r-p).normalized().y)>.99)
   for v:Vector3 in [p,q,r]:lo=lo.min(v);hi=hi.max(v)
 assert(tris==412460 and mesh.get_surface_count()==24 and surface_count==1 and count==1404 and red_count==357540 and return_count==128)
 assert(source_red!=null and crown!=null and absf(source_red.roughness-.34)<.001 and crown.albedo_color.is_equal_approx(source_red.albedo_color) and absf(crown.metallic-source_red.metallic)<.001)
 assert(lo.distance_to(Vector3(-99.530098,2.771749,-10.998017))<.01 and hi.distance_to(Vector3(-11.995646,4.622325,1.174925))<.01)
 print("P50_VELOCITY_LAUNCH_CROWN_PASS ",tris," tris 24 surfaces 1404 exact crown triangles; prior return 128 retained; source red color unchanged")
 quit()
