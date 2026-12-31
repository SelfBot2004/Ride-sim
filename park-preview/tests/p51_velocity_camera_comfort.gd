extends SceneTree
## Camera-only native regression. No park save scene entered; existing source motion test remains separate.
const DIAG=preload("res://scripts/velocity_diagnostic_scene.gd")
var checks:=0
var fails:=0
func _initialize()->void:call_deferred("run")
func check(ok:bool,label:String)->void:
 checks+=1
 if not ok:fails+=1;push_error("P51 camera: "+label)
func joy(n:Node,idx:int)->void:
 var e:=InputEventJoypadButton.new();e.device=4;e.button_index=idx;e.pressed=true;n._input(e)
 e=InputEventJoypadButton.new();e.device=4;e.button_index=idx;e.pressed=false;n._input(e)
func run()->void:
 var n:Node=load("res://velocity_diagnostic.tscn").instantiate();root.add_child(n)
 await process_frame
 check(n.source_ready and n.train.active and n.train.coaches.size()==8,"exact source train admitted")
 if not n.source_ready:quit(1);return
 var train:Node3D=n.train
 var period:float=train.route.length_m
 var max_old_roll:=0.;var max_new_roll:=0.;var head_range:=0.;var max_basis_error:=0.;var max_chase_up_error:=0.
 for k:int in range(1320):
  var off:=float(k)*.5
  check(train.set_offset(off),"valid existing linked source sample")
  var front:Transform3D=train.coaches[-1].global_transform
  var rider:=DIAG.camera_pose(front,false,off,period)
  var chase:=DIAG.camera_pose(front,true,off,period)
  check(rider.is_finite() and chase.is_finite(),"both camera transforms finite")
  check((front.affine_inverse()*rider.origin).distance_to(DIAG.RIDER_EYE)<.0002,"eye anchored over authored bike, not moving vehicle geometry")
  var forward:Vector3=(-rider.basis.z).normalized()
  var old_up:Vector3=(front.basis.y-forward*front.basis.y.dot(forward)).normalized()
  var level:Vector3=(Vector3.UP-forward*Vector3.UP.dot(forward)).normalized()
  var old_roll:=old_up.angle_to(level);var new_roll:=rider.basis.y.angle_to(level)
  max_old_roll=maxf(max_old_roll,old_roll);max_new_roll=maxf(max_new_roll,new_roll)
  check(new_roll<=old_roll+.0005,"rider horizon stabilization does not exaggerate visual bank")
  check(forward.dot(front.basis.x.normalized())>.99,"rider looks forward")
  var chase_forward:Vector3=(-chase.basis.z).normalized()
  var chase_level:Vector3=(Vector3.UP-chase_forward*Vector3.UP.dot(chase_forward)).normalized()
  max_chase_up_error=maxf(max_chase_up_error,chase.basis.y.angle_to(chase_level))
  check(chase.basis.y.dot(chase_level)>.99999,"chase uses stable world-up")
  var horizontal:=Vector3(front.basis.x.x,0,front.basis.x.z).normalized()
  var side:=horizontal.cross(Vector3.UP).normalized()
  var target:=front.origin-horizontal*1.25+Vector3.UP*.78
  check(chase_forward.dot((target-chase.origin).normalized())>.99999,"chase aims at visible lead train region")
  check(rider.basis.is_finite() and chase.basis.is_finite() and absf(rider.basis.determinant()-1.0)<.00001 and absf(chase.basis.determinant()-1.0)<.00001,"orthonormal visual camera bases")
  max_basis_error=maxf(max_basis_error,absf(rider.basis.determinant()-1.0));max_basis_error=maxf(max_basis_error,absf(chase.basis.determinant()-1.0))
  check(absf(train.virtual_offset-fposmod(off,period))<.00001,"camera computation never alters source offset")
 # Smooth periodic correction at wrap and station window endpoints (same frame isolates offset-only profile).
 var frame:Transform3D=train.coaches[-1].global_transform
 var c0:=DIAG.camera_pose(frame,true,0.,period)
 var c1:=DIAG.camera_pose(frame,true,period,period)
 check(c0.is_equal_approx(c1),"camera profile wraps seamlessly")
 for edge:float in [-.625,15.375]:
  var a:=DIAG.camera_pose(frame,true,edge-.001,period)
  var b:=DIAG.camera_pose(frame,true,edge+.001,period)
  check(a.origin.distance_to(b.origin)<.0001,"station framing correction has smooth edge")
 check(max_new_roll<max_old_roll*.6 and max_new_roll>0.01,"nonzero but substantially reduced rider roll")
 # Scene control actions alter only camera/view and intentional synthetic playback state.
 n.action("restart")
 check(not n.playing and is_zero_approx(train.virtual_offset),"restart sets frame zero and pauses")
 check(n.heading.text.contains("RIDER") and is_equal_approx(n.camera.fov,DIAG.RIDER_FOV),"active Rider label and FOV")
 joy(n,JOY_BUTTON_A);n._process(.02);check(n.playing and train.virtual_offset>0.,"fresh A starts visual motion")
 var off:float=train.virtual_offset;var speed:float=train.synthetic_speed;var rest_poses:Array=[]
 for coach:Node3D in train.coaches:rest_poses.append(coach.transform)
 joy(n,JOY_BUTTON_X)
 check(n.external_view and n.heading.text.contains("CHASE") and is_equal_approx(n.camera.fov,DIAG.CHASE_FOV),"active Chase label and FOV")
 check(n.playing and is_equal_approx(train.virtual_offset,off) and is_equal_approx(train.synthetic_speed,speed),"camera switch does not pause or mutate visual mathematics")
 for k:int in range(8):check(train.coaches[k].transform.is_equal_approx(rest_poses[k]),"camera switch does not move coach")
 joy(n,JOY_BUTTON_Y)
 check(not n.playing and is_zero_approx(train.virtual_offset),"Y restart during playback pauses at frame zero")
 for i:int in range(8):check(train.coaches[i].transform.is_equal_approx(train.rest[i]),"restart exact rest coach pose")
 n._process(.2);check(is_zero_approx(train.virtual_offset),"no movement after reset without fresh A")
 joy(n,JOY_BUTTON_A);n._process(.05);check(n.playing and train.virtual_offset>.0,"fresh A resumes after reset")
 joy(n,JOY_BUTTON_A);var stopped:float=train.virtual_offset;n._process(.5);check(not n.playing and is_equal_approx(stopped,train.virtual_offset),"user pause is stable")
 n.free()
 if fails>0:quit(1);return
 print("P51_VELOCITY_CAMERA_COMFORT_PASS ",checks," checks, 1320 samples each camera, max raw roll ",rad_to_deg(max_old_roll)," -> ",rad_to_deg(max_new_roll)," deg, chase up error ",rad_to_deg(max_chase_up_error)," deg, basis error ",max_basis_error,"; restart paused; no source motion rewrite")
 quit()
