extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
 var m:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/scenic_preview_manifest.json"))
 var k:Dictionary={}
 for d:Dictionary in m.models:
  if d.id=="kumali":k=d
 assert(k.sha256=="031b769fcb3b41d1e128298d00f92acd1bd92b38e75888e7984e5aa84622990b" and k.status=="approximate_visual_only" and k.collision==false and k.ride_admitted==false)
 assert(FileAccess.get_sha256(k.path)==k.sha256)
 assert(FileAccess.get_sha256("res://data/kumali_ostn15_plan_controls.bin")=="13e9da87b721b803a66354ac2e9704d4110e5193ad3e084adae6a46a24d0a867")
 var lines:=FileAccess.get_file_as_string("res://data/kumali_ostn15_plan_controls.bin").strip_edges().split("\n")
 assert(lines.size()==114)
 var first:=lines[1].split(",")
 var last:=lines[-1].split(",")
 assert(first[1]==last[1] and absf(float(last[-1])-555.236189323)<.000001)
 var p:=load(k.path) as PackedScene;assert(p!=null)
 var n:=p.instantiate();root.add_child(n)
 assert(n.find_children("*","CollisionObject3D",true,false).is_empty() and n.find_children("*","AnimationPlayer",true,false).is_empty())
 var ms:=n.find_children("*","MeshInstance3D",true,false);assert(ms.size()==1)
 var me:Mesh=ms[0].mesh;assert(me.get_surface_count()==5)
 var count:int=0
 for i:int in range(5):count+=int(me.surface_get_array_index_len(i)/3)
 assert(count==130996)
 assert(FileAccess.get_sha256("res://data/terrain_heights.bin")=="b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76")
 print("P53_KUMALI_TRACK_FRAME_PASS 112 unique mapped controls, exact closure and corrected static 130996 triangles; no measured ride or collision/access claim.")
 quit()
