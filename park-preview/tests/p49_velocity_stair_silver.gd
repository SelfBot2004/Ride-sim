extends SceneTree
## Exact photo-supported material partition, no altered geometry or collider.
const SHA="7d67e266ae5f7aaeb1b9e9670ffa2ccab03bc109971929dca99247f28ab22532"
const STAIR_KEYS_SHA="0caec77141f66cd4e6e0a1c4cd3bb77fa21ae71e257d515c7d385c39fb819659"
const SOURCE_ROWS_SHA="ab653854bfb7d723efdafaad705d6ab7b88bdd865cb4b8474a5d3932f5b4f39d"
func _initialize()->void:call_deferred("run")
func vertex_key(p:Vector3)->String:
 ## Deliberate phase offset keeps source vertices >27 micrometres from quantization boundaries.
 return "%d,%d,%d"%[floori(p.x*1000.0+.61703),floori(p.y*1000.0+.61703),floori(p.z*1000.0+.61703)]
func tri_key(a:Vector3,b:Vector3,c:Vector3)->String:
 var v:PackedStringArray=PackedStringArray([vertex_key(a),vertex_key(b),vertex_key(c)])
 v.sort()
 return "|".join(v)
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"));var row:Dictionary={}
 for r:Dictionary in m.models:
  if r.id=="velocity_station":row=r
 assert(not row.is_empty() and row.asset_sha256==SHA and row.metrics.sha256==SHA)
 assert(row.metrics.triangles==497745 and row.metrics.mesh_instances==21 and row.metrics.primitives==87 and row.metrics.materials==55 and row.metrics.images==11)
 assert(row.p49_stair_rail_finish.selected_source_rows_sha256==SOURCE_ROWS_SHA and row.p49_stair_rail_finish.selected_original_triangles==504 and row.p49_stair_rail_finish.geometry_changed==false and row.p49_stair_rail_finish.collision_changed==false)
 if FileAccess.file_exists("res://actual_assets/velocity_station.glb"):assert(FileAccess.get_sha256("res://actual_assets/velocity_station.glb")==SHA)
 var pack:PackedScene=load("res://actual_assets/velocity_station.glb");assert(pack!=null)
 var n:Node=pack.instantiate();root.add_child(n)
 var mesh_nodes=n.find_children("*","MeshInstance3D",true,false);assert(mesh_nodes.size()==21)
 var keys:PackedStringArray=PackedStringArray();var red:Dictionary={};var tri_count:int=0;var surface_count:int=0;var silver:int=0;var red_total:int=0;var target:int=0
 for mi:MeshInstance3D in mesh_nodes:
  var node_match:bool=mi.name.begins_with("P10 Velocity static source tile 0 0")
  if node_match:target+=1
  for i:int in mi.mesh.get_surface_count():
   var ar:Array=mi.mesh.surface_get_arrays(i);var ix:PackedInt32Array=ar[Mesh.ARRAY_INDEX];var vv:PackedVector3Array=ar[Mesh.ARRAY_VERTEX];var mat:Material=mi.mesh.surface_get_material(i)
   assert(mat!=null and ix.size()%3==0);tri_count+=ix.size()/3;surface_count+=1
   if mat.resource_name=="Modern red painted steel":red_total+=ix.size()/3
   if mat.resource_name=="R8 grey galvanised walkway steel":silver+=ix.size()/3
   if not node_match:continue
   if mat.resource_name not in ["Modern red painted steel","R8 grey galvanised walkway steel"]:continue
   for j:int in range(0,ix.size(),3):
    var key=tri_key(mi.global_transform*vv[ix[j]],mi.global_transform*vv[ix[j+1]],mi.global_transform*vv[ix[j+2]])
    if mat.resource_name=="Modern red painted steel":red[key]=true
    else:keys.append(key)
 assert(target==1 and tri_count==497745 and surface_count==87 and silver==6400 and red_total==36852 and keys.size()==504)
 keys.sort()
 assert(";".join(keys).sha256_text()==STAIR_KEYS_SHA)
 for k:String in keys:assert(not red.has(k))
 assert(n.find_children("*","CollisionShape3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 print("P49_VELOCITY_STAIR_SILVER_PASS 504 exact quantized native triangle keys, red complement unchanged; 497745 total, 87 surfaces")
 n.queue_free()
 await process_frame
 quit()
