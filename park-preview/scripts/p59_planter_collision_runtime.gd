extends Node3D
## Source-correlated local gameplay exclusion, not a real surveyed boundary.
## Independent of approximate scenic mesh subtree and the four existing world loaders.
const META="res://data/p59_planter_ring.json"
const DATA="res://data/p59_planter_ring.bin"
const META_SHA="ba4010c8fe2f7b7047f6f4cbf05de683f11f7b8ff93416a7a31d46082041cdbf"
const DATA_SHA="cdb553e1299264022187af6e01c89445e50eddffc3f0bec68d75f217701f0d1d"
const SOURCE_PINS={
 "res://actual_assets/paving_collision.bin":"2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83",
 "res://actual_assets/paving_collision.json":"ce397bc26d607c4007b99969f6f358a55c42445f671b0a6666672ddd06194418",
 "res://data/terrain_heights.bin":"b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76",
 "res://data/terrain_meta.json":"0c8eb83caafaa17cc84edb33d44fde670979410a3d79a2d77b22c3ac103cf8ec",
 "res://data/cliff_east_walk.json":"760e49b9360b5719271200ad4ce3b3cdb22dc44ce40446b47db33ab13e34237f"
}
const PLANTER="res://scenic_previews/lost_kingdom_planting_island.glb"
const PAVING="res://actual_assets/paving.glb"
const MODEL_PINS={
 PLANTER:{"source_sha256":"560ebc3aca8322c65d6d352eebd8767c3b4967113e21bb36f927a619868450a8","imported_path":"res://.godot/imported/lost_kingdom_planting_island.glb-1827b5ffe649cdb342111c8169e841a5.scn","imported_sha256":"97b5ee64993b324763f588eaceac047657ccd82f7306356c5df753b0bfafd04a"},
 PAVING:{"source_sha256":"bc7001bcbd9d49c52b80858d5b05b51e1b76a517081dcb6c51cbeb2450bfa03c","imported_path":"res://.godot/imported/paving.glb-9ab219fb2bd868cf88ce44f0c1e83e56.scn","imported_sha256":"0917a033149da70eab06d868c6be6b48973afcf48aeb91c36b70571fbf00d38d"}
}
const VISUAL_ID="lost_kingdom_planting_island"
const SCENIC_MANIFEST="res://data/scenic_preview_manifest.json"
const ACTUAL_MANIFEST="res://actual_assets/manifest.json"
const ORIGIN=[477811.6840217991,480005.8051896143,23.0]
const PAVING_ORIGINAL="af69b62fea44388366d0c9d5aff9be267ee8334be898aaea74c2781890d72c84"
const REQUIRED_CHUNK="paving_1.0_-3.0"
const CHUNK_RECT=Rect2(63.31597900390625,-193.0,129.0-63.31597900390625,66.0)
const LOCAL_CENTER=Vector2(76.60,-172.08)
const LOCAL_RADIUS_M=24.0
const PLAYER_CLEARANCE:=.37
var available:=false
var active:=false
var outline:=PackedVector2Array()
var body:StaticBody3D
var reason:="NOT_READY"
var _bound_visual:Node3D

static func exact_file(path:String,digest:String)->bool:
 return FileAccess.file_exists(path) and FileAccess.get_sha256(path)==digest

static func _path(path:String, overrides:Dictionary)->String:
 return str(overrides.get(path,path))

static func _json(path:String, overrides:Dictionary)->Variant:
 var p:=_path(path,overrides)
 if not FileAccess.file_exists(p):return null
 return JSON.parse_string(FileAccess.get_file_as_string(p))

# Public self-contained validator accepts test-only path substitution. Production calls
# with no override; mismatched source, derivative, imported export or manifests disable.
# APK may strip raw glTF; exact packaged imported PackedScene remains mandatory.
static func verified_sources(overrides:Dictionary={})->Dictionary:
 if not exact_file(_path(META,overrides),META_SHA) or not exact_file(_path(DATA,overrides),DATA_SHA):return {}
 for path:String in SOURCE_PINS:
  if not exact_file(_path(path,overrides),SOURCE_PINS[path]):return {}
 for path:String in MODEL_PINS:
  var pin:Dictionary=MODEL_PINS[path]
  var raw:=_path(path,overrides)
  if (FileAccess.file_exists(raw) or overrides.has(path)) and not exact_file(raw,pin.source_sha256):return {}
  if not ResourceLoader.exists(path,"PackedScene") or not exact_file(_path(pin.imported_path,overrides),pin.imported_sha256):return {}
 var m:Variant=_json(META,overrides)
 if not m is Dictionary:return {}
 if m.get("schema")!=2 or m.get("status")!="source_relative_gameplay_candidate_p59" or m.get("origin")!=ORIGIN or m.get("source_pins")!=SOURCE_PINS or m.get("source_model_pins")!=MODEL_PINS:return {}
 if m.get("triangles")!=1508 or m.get("bytes")!=54288 or m.get("ring_sha256")!=DATA_SHA or m.get("collision_layer")!=2 or m.get("collision_mask")!=0:return {}
 var sm:Variant=_json(SCENIC_MANIFEST,overrides)
 var am:Variant=_json(ACTUAL_MANIFEST,overrides)
 if not sm is Dictionary or sm.get("schema")!=1 or sm.get("origin")!=ORIGIN or not sm.get("models") is Array:return {}
 if not am is Dictionary or am.get("schema")!=1 or am.get("origin")!=ORIGIN or not am.get("models") is Array:return {}
 var count_s:=0;var count_a:=0
 for row:Variant in sm.models:
  if not row is Dictionary or row.get("id")!=VISUAL_ID:continue
  count_s+=1
  if row.get("path")!=PLANTER or row.get("sha256")!=MODEL_PINS[PLANTER].source_sha256 or row.get("status")!="approximate_visual_only" or row.get("collision")!=false or row.get("ride_admitted")!=false or row.get("bounds_xz")!=[73.20468697,-175.30984193,80.33501852,-169.0862082]:return {}
 for row:Variant in am.models:
  if not row is Dictionary or row.get("id")!="paving":continue
  count_a+=1
  if row.get("path")!=PAVING or row.get("asset_sha256")!=MODEL_PINS[PAVING].source_sha256 or row.get("kind")!="authored_actual_recreation" or row.get("metrics",{}).get("triangles")!=80929:return {}
  var remap:Dictionary=row.get("spatial_remap",{})
  if remap.get("source_sha256")!=PAVING_ORIGINAL or remap.get("verified_exact_topology_and_nonposition_attributes")!=true or float(remap.get("world_roundtrip_max_m",1.0))>0.000031:return {}
 if count_s!=1 or count_a!=1:return {}
 var pm:Variant=_json("res://actual_assets/paving_collision.json",overrides)
 if not pm is Dictionary or pm.get("origin_bng_odn_m")!=ORIGIN or pm.get("visual_hashes",{}).get("paving")!=MODEL_PINS[PAVING].source_sha256 or pm.get("source_hashes",{}).get("paving")!=PAVING_ORIGINAL or pm.get("sha256")!=SOURCE_PINS["res://actual_assets/paving_collision.bin"] or pm.get("terrain_sha256")!=SOURCE_PINS["res://data/terrain_heights.bin"] or not pm.get("chunks") is Array:return {}
 var chunk_count:=0
 for q:Variant in pm.chunks:
  if not q is Dictionary or q.get("model")!="paving" or q.get("cx")!=1 or q.get("cz")!=-3:continue
  chunk_count+=1
  if q.get("triangles")!=1440 or q.get("float_offset")!=188847 or q.get("float_count")!=12960 or q.get("bounds_xz")!=[63.31597900390625,-193.0,129.0,-127.0]:return {}
 if chunk_count!=1:return {}
 return m

func _ready()->void:
 # This guard resolves before the player's ordinary priority-0 physical step.
 process_physics_priority=-100
 var m:=verified_sources()
 if m.is_empty():reason="SOURCE_PIN_HOLD";return
 if not m.get("candidate_xz_outline") is Array or m.candidate_xz_outline.size()!=18:return
 for q:Variant in m.candidate_xz_outline:
  if not q is Array or q.size()!=2:return
  var p:=Vector2(float(q[0]),float(q[1]))
  if not p.is_finite():return
  outline.append(p)
 var bytes:=FileAccess.get_file_as_bytes(DATA)
 if bytes.size()!=54288:return
 var values:=bytes.to_float32_array()
 var faces:=PackedVector3Array()
 faces.resize(values.size()/3)
 for i:int in range(faces.size()):
  var v:=Vector3(values[3*i],values[3*i+1],values[3*i+2])
  if not v.is_finite() or v.x<73.66 or v.x>79.81 or v.z< -174.79 or v.z> -169.58 or v.y< -.20 or v.y>.36:return
  faces[i]=v
 for i:int in range(0,faces.size(),3):
  if (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length()<0.0000001:return
 var shape:=ConcavePolygonShape3D.new();shape.backface_collision=true;shape.set_faces(faces)
 body=StaticBody3D.new();body.name="LostKingdomPlantingRing_Candidate";body.collision_layer=0;body.collision_mask=0
 var collider:=CollisionShape3D.new();collider.shape=shape;body.add_child(collider);add_child(body)
 available=true;reason="WAITING_FOR_RESIDENT_VISUAL_AND_CLEAR_PLAYER"
 var actual:=get_parent().get_node_or_null("ActualModels")
 if is_instance_valid(actual) and actual.has_signal("model_unloading"):actual.connect("model_unloading",_on_actual_unloading)
 print("P59_PLANTER_RING_READY isolated source-relative local gameplay blocker; no real access admission")

func boundary_distance(p:Vector2)->float:
 var best:=INF
 for i:int in range(outline.size()):
  var a:Vector2=outline[i];var b:Vector2=outline[(i+1)%outline.size()];var e:=b-a
  var t:=clampf((p-a).dot(e)/maxf(e.length_squared(),0.0000001),0.0,1.0)
  best=minf(best,p.distance_to(a+e*t))
 return best

func sample_inside(p:Vector2)->bool:
 return outline.size()>=3 and Geometry2D.is_point_in_polygon(p,outline)

func player_clear(p:Vector2)->bool:
 return p.is_finite() and not sample_inside(p) and boundary_distance(p)>=PLAYER_CLEARANCE

func _resident(n:Node3D,expected:StringName)->bool:
 return is_instance_valid(n) and n.name==expected and n.is_inside_tree() and not n.is_queued_for_deletion() and n.is_visible_in_tree()

func deactivate(why:String="NOT_RESIDENT")->void:
 if is_instance_valid(body):body.collision_layer=0
 active=false;reason=why

func _on_actual_unloading(id:String,_node:Node3D)->void:
 if id=="paving":deactivate("PAVING_UNLOADING")

func _on_visual_visibility(n:Node3D)->void:
 if n==_bound_visual and not _resident(n,&"Approximate_lost_kingdom_planting_island"):deactivate("VISUAL_HIDDEN")

func _on_visual_exit(n:Node3D)->void:
 if n==_bound_visual:deactivate("VISUAL_UNLOADING");_bound_visual=null

func _bind_visual(n:Node3D)->void:
 if not is_instance_valid(n) or n==_bound_visual:return
 # The existing scenery loader hides the object synchronously before queue_free.
 # Bind both signals so no extra physics frame can retain a hidden local wall.
 _bound_visual=n
 n.visibility_changed.connect(_on_visual_visibility.bind(n))
 n.tree_exiting.connect(_on_visual_exit.bind(n),CONNECT_ONE_SHOT)

func local_chunk_key()->String:
 # PavingCollision formats keys from parsed JSON numeric variants; resolve the
 # unique exact source record rather than guessing integer-vs-float strings.
 var pc:=get_parent().get_node_or_null("PavingCollision")
 if not is_instance_valid(pc) or pc.get("available")!=true:return ""
 var records:Variant=pc.get("records")
 if not records is Array:return ""
 var key:=""
 for row:Variant in records:
  if row is Dictionary and row.get("model")=="paving" and row.get("count")==1440 and row.get("offset")==188847*4 and row.get("rect")==CHUNK_RECT:
   if not key.is_empty():return ""
   key=str(row.get("key",""))
 return key

func _local_paving_ready()->bool:
 var pc:=get_parent().get_node_or_null("PavingCollision")
 if not is_instance_valid(pc) or pc.get("available")!=true:return false
 var key:=local_chunk_key()
 var models:Variant=pc.get("active_models")
 var chunks:Variant=pc.get("active")
 if key.is_empty() or not models is Dictionary or not models.has("paving") or not chunks is Dictionary or not chunks.has(key):return false
 var local:=chunks[key] as StaticBody3D
 return is_instance_valid(local) and local.is_inside_tree() and not local.is_queued_for_deletion() and local.collision_layer==1 and local.get_meta("authored_paving",false)==true

func _physics_process(_delta:float)->void:
 update_live()

func update_live()->void:
 if not available:return
 var p:=get_parent().get_node_or_null("Player") as CharacterBody3D
 if not is_instance_valid(p):deactivate("PLAYER_MISSING");return
 var at:=Vector2(p.global_position.x,p.global_position.z)
 if not at.is_finite() or at.distance_to(LOCAL_CENTER)>LOCAL_RADIUS_M:deactivate("OUTSIDE_LOCAL_RESIDENCY");return
 var scenery:=get_parent().get_node_or_null("ApproximateScenery")
 var actual:=get_parent().get_node_or_null("ActualModels")
 if not is_instance_valid(scenery) or not is_instance_valid(actual):deactivate("LOADER_MISSING");return
 var scenic_loaded:Variant=scenery.get("loaded");var actual_loaded:Variant=actual.get("model_nodes")
 if not scenic_loaded is Dictionary or not actual_loaded is Dictionary:deactivate("LOADER_MISSING");return
 var visual:=scenic_loaded.get(VISUAL_ID) as Node3D;var paving:=actual_loaded.get("paving") as Node3D
 if not _resident(visual,&"Approximate_lost_kingdom_planting_island") or not _resident(paving,&"Actual_paving"):deactivate("VISUAL_OR_PAVING_NOT_RESIDENT");return
 _bind_visual(visual)
 if not _local_paving_ready():deactivate("ACTUAL_LOCAL_PAVING_NOT_RESIDENT");return
 # Old saved positions or test-relocation inside are recoverable by ordinary movement.
 # No code writes player transform, velocity, checkpoint or route. Once active, ordinary
 # wall contact .32m never disables due to the .37m activation clearance.
 if sample_inside(at):deactivate("RECOVERY_INSIDE_WALK_OUT");return
 if not active and not player_clear(at):deactivate("RECOVERY_NEAR_RIM_WALK_OUT");return
 if not active:body.collision_layer=2;active=true
 reason="ACTIVE_SOURCE_RELATIVE_LOCAL_BLOCKER"
