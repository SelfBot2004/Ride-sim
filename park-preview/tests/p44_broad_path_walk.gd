extends SceneTree
## Actual game controller traverses source-correlated north link. No guide, real access or new checkpoint.
var w:Node
var p:CharacterBody3D
var frames:=0
var grounded:=0
var sections:=0
var contacts:Dictionary={}
func _initialize()->void:call_deferred("run")
func step_to(target:Vector3)->bool:
 if p.movement_finger<0:assert(p.begin_touch(99,Vector2(10,300)))
 for tick:int in range(150):
  await physics_frame
  var d:=Vector3(target.x-p.position.x,0,target.z-p.position.z)
  if d.length()<.065:
   p.move_axis=Vector2.ZERO
   return true
  var local:=p.transform.basis.inverse()*d.normalized()*minf(.5,d.length()*6.)
  p.move_axis=Vector2(local.x,local.z)
  frames+=1
  if p.is_on_floor():grounded+=1
  for i in p.get_slide_collision_count():
   var c=p.get_slide_collision(i).get_collider()
   if c is Node:contacts[c.name]=contacts.get(c.name,0)+1
 return false
func run()->void:
 assert(FileAccess.get_sha256("res://data/park_map_data.json")=="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c")
 var map:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/park_map_data.json"))
 var exists:=false
 for row:Dictionary in map.paths:
  if row.id=="way/1444862713":
   assert(row.points[0]==[-47.277,-30.599] and row.points[1]==[-35.405,-10.521]);exists=true
 assert(exists)
 w=load("res://main.tscn").instantiate();root.add_child(w)
 assert(w.boot_complete and w.terrain._velocity_underpass.installed)
 var loader:Node=w.layers["ActualModels"];loader._test_mode=true
 for row:Dictionary in loader.records:
  if row.id in ["velocity_station","velocity_train","velocity_track","paving","fences","hub_context","scenic","vegetation","water","navigator","hub_f1"]:loader._instantiate(row,load(row.path))
 assert(w.underpass_walk_guide==null)
 w.visit_session.set_physics_process(false);w.visit_session.awaiting_continue=false
 p=w.player;var before:Dictionary=w.visit_session.get_view()
 var source:Array=JSON.parse_string(FileAccess.get_file_as_string("res://data/velocity_underpass_walk.json"))
 var start:Vector3=Vector3(source[-8][0],source[-8][1],source[-8][2])
 p.position=start+Vector3(0,.15,0)
 for i:int in range(35):await physics_frame
 assert(p.is_on_floor())
 for k:int in range(source.size()-8,source.size()):
  assert(await step_to(Vector3(source[k][0],source[k][1],source[k][2])))
 # Source north exit to the verified junction and into broad Navigator apron.
 var chain: Array[Vector2]=[Vector2(-40.42,-19.0),Vector2(-47.277,-30.599),Vector2(-50,-33),Vector2(-53,-39),Vector2(-54,-46),Vector2(-54.25,-51.5)]
 var seq:Array[Vector3]=[]
 for k:int in range(chain.size()-1):
  var a:=chain[k];var b:=chain[k+1];var count:=ceili(a.distance_to(b)/.2)
  for i:int in range(count+1):
   var xz:=a.lerp(b,float(i)/count)
   seq.append(Vector3(xz.x,w.terrain.height_at(xz.x,xz.y),xz.y))
 frames=0;grounded=0;contacts.clear()
 for direction:int in [1,-1]:
  var list:=seq.duplicate()
  if direction<0:list.reverse()
  for t:Vector3 in list:
   assert(await step_to(t),"North link physical obstruction "+str(t))
   sections+=1
 assert(p.end_touch(99))
 assert(sections==2*seq.size() and grounded>=frames*.99)
 assert(w.visit_session.get_view()==before)
 print("P44_BROAD_PATH_PHYSICAL_PASS ",sections," sections, ",grounded,"/",frames," grounded, contacts=",contacts,"; no guide or save mutation")
 quit()
