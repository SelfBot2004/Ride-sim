extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var n:=Node3D.new();n.set_script(load("res://scripts/velocity_diagnostic_train.gd"));root.add_child(n)
 assert(n.ready_source(),"source mounts load and exact static coach binding")
 assert(n.coaches.size()==8 and n.links.size()==7)
 var samples:=0;var max_anchor_error:=0.0;var max_load:=0.0
 for k:int in range(1320):
  assert(n.set_offset(float(k)*.5))
  var g:Vector3=n.diagnostic_g();assert(g.is_finite());max_load=maxf(max_load,g.length())
  for link:Dictionary in n.links:
   var a:Vector3=link.a;var e0:Vector3=link.e0;var c=n.coaches[link.preceding];var next=n.coaches[link.following];var connector:Node3D=link.node
   var actual:Vector3=c.transform*(connector.transform*e0);var expected:Vector3=next.transform*link.b
   max_anchor_error=maxf(max_anchor_error,actual.distance_to(expected))
   assert(actual.distance_to(expected)<.0002)
  samples+=1
 assert(n.set_offset(n.route.length_m))
 for i:int in range(8):assert(n.coaches[i].transform.is_equal_approx(n.rest[i]))
 print("P45_GAME_DIAGNOSTIC_PASS ",samples," samples, 8 original coach poses, 7 visual links, max anchor error ",max_anchor_error," m, synthetic visual loads finite (not real forces); no collisions or authoritative source mutation")
 quit()
