extends Node3D
## Developer/game-only linked visual train, never a real control system.
const ROUTE=preload("res://scripts/velocity_diagnostic_route.gd")
const TRAIN="res://actual_assets/velocity_train.glb"
const ROUTE_FILE="res://data/velocity_source_route.json"
const MOUNT_FILE="res://data/velocity_source_mounts.json"
const ROUTE_SHA="6b5f0d5ec9a67bf78ebe758821e8b76d6377c2fd4c9ca8d44353a6b24bf32355"
const MOUNT_SHA="d10ef114e70aebe741da0eb24964539549c958a2c8c9ae9ecc21e3993030a74c"
var route=ROUTE.new()
var clone:Node3D
var coaches:Array[Node3D]=[]
var rest:Array[Transform3D]=[]
var names:Array[String]=[]
var links:Array[Dictionary]=[]
var source:Dictionary={}
var virtual_offset:=0.0
var synthetic_speed:=10.0
var active:=false
func v(a:Array)->Vector3:return Vector3(float(a[0]),float(a[1]),float(a[2]))
func ready_source()->bool:
 if active:return true
 if FileAccess.get_sha256(ROUTE_FILE)!=ROUTE_SHA or FileAccess.get_sha256(MOUNT_FILE)!=MOUNT_SHA:return false
 if not route.load_authoring_data(ROUTE_FILE,MOUNT_FILE):return false
 source=JSON.parse_string(FileAccess.get_file_as_string(MOUNT_FILE))
 var scene:=load(TRAIN) as PackedScene
 if scene==null:return false
 clone=scene.instantiate() as Node3D
 if clone==null:return false
 clone.name="Diagnostic_Train_Not_Actual"
 # Match each direct source coach by its exact source-pose position and rotation.
 var used:Dictionary={}
 for row:Dictionary in source.coach_offsets:
  var label:=str(row.name);var expected:Transform3D=route.sample_coach_pose(label,0.0)
  var best:Node3D=null;var d:=INF
  for child:Node in clone.get_children():
   if not child is MeshInstance3D or used.has(child):continue
   var delta:float=child.transform.origin.distance_to(expected.origin)
   if delta<d:d=delta;best=child
  if best==null or d>.0001 or absf(best.transform.basis.get_rotation_quaternion().dot(expected.basis.get_rotation_quaternion()))<.99999:
   clone.free();clone=null;return false
  used[best]=true;coaches.append(best);rest.append(best.transform);names.append(label)
 for row:Dictionary in source.visual_connectors:
  var i:=int(row.preceding);var j:=int(row.following);var items:=coaches[i].get_children()
  if items.size()!=1 or not items[0] is MeshInstance3D:
   clone.free();clone=null;return false
  links.append({"node":items[0],"preceding":i,"following":j,"a":v(row.preceding_local_anchor),"b":v(row.following_local_anchor),"e0":v(row.original_child_local_end)})
 if coaches.size()!=8 or links.size()!=7:
  clone.free();clone=null;return false
 for mesh:Node in clone.find_children("*","MeshInstance3D",true,false):mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(clone);active=true
 return set_offset(0.0)
func axis_frame(a:Vector3)->Basis:
 var x:=a.normalized();var ref:=Vector3.UP if absf(x.dot(Vector3.UP))<.97 else Vector3.FORWARD
 var z:=x.cross(ref).normalized();return Basis(x,z.cross(x).normalized(),z)
func set_offset(offset:float)->bool:
 if not active or not is_finite(offset):return false
 virtual_offset=fposmod(offset,route.length_m)
 for i:int in range(coaches.size()):
  var tr:Transform3D=rest[i] if is_zero_approx(virtual_offset) else route.sample_coach_pose(names[i],virtual_offset)
  if not tr.is_finite():return false
  coaches[i].transform=tr
 for link:Dictionary in links:
  var a:Vector3=link.a;var b:Vector3=link.b;var e0:Vector3=link.e0
  var preceding:Node3D=coaches[link.preceding];var following:Node3D=coaches[link.following]
  var end:=preceding.transform.affine_inverse()*(following.transform*b)
  var old:=e0-a;var now:=end-a
  if old.length()<.001 or now.length()<.001:return false
  var basis:=axis_frame(now)*Basis.from_scale(Vector3(now.length()/old.length(),1,1))*axis_frame(old).inverse()
  var target:Node3D=link.node
  target.transform=Transform3D.IDENTITY if is_zero_approx(virtual_offset) else Transform3D(basis,a-basis*a)
 return true
func diagnostic_g()->Vector3:
 if not active:return Vector3.ZERO
 # Smoothed finite difference over the artistic path at synthetic fixed speed.
 # This is game-specific load visualization, not a physical ride acceleration prediction.
 var s:=float(source.coach_offsets[-1].source_arc_m)+virtual_offset
 var h:=1.5;var p0:Transform3D=route.sample_frame(s);var pm:Transform3D=route.sample_frame(s-h);var pp:Transform3D=route.sample_frame(s+h)
 var a:Vector3=(pp.origin+pm.origin-2.0*p0.origin)/(h*h)*synthetic_speed*synthetic_speed
 return p0.basis.inverse()*(a+Vector3.UP*9.81)/9.81
func move_frame(dt:float)->bool:return set_offset(virtual_offset+synthetic_speed*dt)
