extends SceneTree
const SHA="7d67e266ae5f7aaeb1b9e9670ffa2ccab03bc109971929dca99247f28ab22532"
const OLD_C=Vector3(-11.883,0,-1.4465)
const U0=Vector3(.986,0,.166)
const N0=Vector3(.166,0,-.986)
const BOXES=[AABB(Vector3(-2.134571,2.677267,-2.565529),Vector3(.971527,1.452003,.629209)),AABB(Vector3(-.038866,2.682827,-2.810723),Vector3(.971527,1.452004,.629210))]
func _initialize()->void:call_deferred("run")
func old_region(v:Vector3)->bool:
 var q=v-OLD_C
 return absf(q.dot(U0.normalized()))<.49 and absf(q.dot(N0.normalized()))<.30 and v.y>2.64 and v.y<4.15
func top_y(p:Vector3,deck:Array)->float:
 var result:float=-INF
 for t:Array in deck:
  var a=Vector2(t[0].x,t[0].z);var b=Vector2(t[1].x,t[1].z);var c=Vector2(t[2].x,t[2].z)
  var d=(b-a).cross(c-a)
  if absf(d)<.000000001:continue
  var q=Vector2(p.x,p.z)-a;var u=q.cross(c-a)/d;var v=(b-a).cross(q)/d
  if u>=-.00001 and v>=-.00001 and u+v<=1.00001:result=maxf(result,t[0].y+u*(t[1].y-t[0].y)+v*(t[2].y-t[0].y))
 return result
func run()->void:
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));var row:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_station":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA and row.metrics.triangles==497745 and row.metrics.mesh_instances==21 and row.metrics.primitives==87 and row.metrics.materials==55 and row.metrics.images==11)
 if FileAccess.file_exists("res://actual_assets/velocity_station.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_station.glb")==SHA)
 var pack:PackedScene=load("res://actual_assets/velocity_station.glb");assert(pack!=null)
 var n:Node=pack.instantiate();root.add_child(n);var meshes=n.find_children("*","MeshInstance3D",true,false);assert(meshes.size()==21)
 var count=[0,0];var feet=[[],[]];var deck:Array=[];var total:int=0;var surfaces:int=0;var old_count:int=0
 for mi:MeshInstance3D in meshes:
  for k:int in mi.mesh.get_surface_count():
   var ar=mi.mesh.surface_get_arrays(k);var ix:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var vv:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var mat:Material=mi.mesh.surface_get_material(k);assert(mat!=null and ix.size()%3==0)
   total+=ix.size()/3;surfaces+=1
   var rack_mat=mat.resource_name=="Modern red painted steel";var deck_node=mi.name.begins_with("Boarding platform top")
   if not rack_mat and not deck_node:continue
   for i:int in range(0,ix.size(),3):
    var a:Vector3=mi.global_transform*vv[ix[i]];var b:Vector3=mi.global_transform*vv[ix[i+1]];var c:Vector3=mi.global_transform*vv[ix[i+2]]
    if deck_node:deck.append([a,b,c])
    if rack_mat:
     if old_region(a) and old_region(b) and old_region(c):old_count+=1
     for j:int in range(2):
      var box:AABB=BOXES[j].grow(.001)
      if box.has_point(a) and box.has_point(b) and box.has_point(c):
       count[j]+=1
       for v:Vector3 in [a,b,c]:
        if v.y<BOXES[j].position.y+.0005:feet[j].append(v)
 assert(total==497745 and surfaces==87 and old_count==0 and count==[3096,3096] and not deck.is_empty())
 for j:int in range(2):
  assert(feet[j].size()>=5)
  for p:Vector3 in feet[j]:
   var h=top_y(p,deck);assert(is_finite(h) and p.y-h>.002 and p.y-h<.007)
 print("P48_VELOCITY_RACKS_PASS ",total," tris ",count," cages with exact source deck support; original rack bay empty, source relative static art only")
 quit()
