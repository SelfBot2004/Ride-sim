extends Node3D
## Isolated source-relative gameplay study for four rendered timber cores.
## No bench/canopy/blanket plaza or surveyed-real-world access claim.
## Default production activation deliberately HOLD until exact merged imported scene hashes exist.
const META="res://data/mumbo_f1_planter_blockers.json"
const DATA="res://data/mumbo_f1_planter_blockers.bin"
const META_SHA="a72b471d99d708c71b7a468ee5f86680af968fff3d72b7a9f9b14db54aa6e3d1"
const DATA_SHA="2c98895345ec477cfda3f317847d78dab3c768e7126e1b8c2b4ab34f9f990f94"
const ORIGIN=[477811.6840217991,480005.8051896143,23.0]
const VISUAL_ID="mumbo_f1_raised_planters"
const PLANTERS="res://scenic_previews/mumbo_f1_raised_planters.glb"
const HUB="res://actual_assets/hub_context.glb"
const SCENIC_MANIFEST="res://data/scenic_preview_manifest.json"
const ACTUAL_MANIFEST="res://actual_assets/manifest.json"
const HUB_ORIGINAL="6731152bac4c0840ee8b66e7cc76501b34ae24caa3b06d7e44d1eedc7f34a4a8"
const RAW_MODEL_PINS={PLANTERS:"f0856ac2066aee82aefb0aac4831c2b768ef5549dffcbfcefe0f77e2db69e0cf",HUB:"a8e609f5833704302bcae18b9ef4dbd5922ca9a65aea64a4c9bc04810261a8c3"}
# Populate only from independently verified exact combined native import. No fallback
# to unpinned packaged PackedScene. Source-direct test harness below deliberately
# requires raw hashes, and validates actual planter via GLTFDocument.
const IMPORTED_MODEL_PINS={"res://scenic_previews/mumbo_f1_raised_planters.glb":{"path":"res://.godot/imported/mumbo_f1_raised_planters.glb-4543f2bd86ec2aca38f9daec0748d95b.scn","sha256":"cc9d0ad1ad822a75323b415f72faddc194b0243fe27f392b7db873bf10179c6d"},"res://actual_assets/hub_context.glb":{"path":"res://.godot/imported/hub_context.glb-c964b766ea44e5946f96bf75fdfb00a1.scn","sha256":"cc441634492f8f853ced162d0d054a44967306c99989c8998199994362a0fb4f"}}
const SOURCE_PINS={
 "res://data/terrain_heights.bin":"b708319a1f48e061a777ee72d06c15deac47b45617e634c1c85422fddefb3a76",
 "res://data/terrain_meta.json":"0c8eb83caafaa17cc84edb33d44fde670979410a3d79a2d77b22c3ac103cf8ec",
 "res://actual_assets/paving_collision.bin":"2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83",
 "res://actual_assets/paving_collision.json":"c2005845c71fa150279aa2a2395ab5d91d4e471021086404c86189a62c19c58d",
 "res://data/cliff_facilities_walk.json":"8472171040040a74025aa6749e3c52ea1b3d1b90dbc04f8a2e5236c9c9a4e35b",
 "res://scripts/player.gd":"7fd5de887b78bd1670cd39c25b2cc94b9f13ab6c7ee30b7c8ff9656c66d56d66"
}
const CLEARANCE:=0.37
const LOCAL_RADIUS_M:=18.0
var source_direct_test_only:=false
var available:=false
var bodies:Array[StaticBody3D]=[]
var outlines:Array[PackedVector2Array]=[]
var centers:Array[Vector2]=[]
var chunk_specs:Array=[]
var active:Array[bool]=[false,false,false,false]
var reasons:Array[String]=["NOT_READY","NOT_READY","NOT_READY","NOT_READY"]
var startup_reason:="NOT_READY"
var _bound_visual:Node3D

static func exact_file(path:String,digest:String)->bool:
 return FileAccess.file_exists(path) and FileAccess.get_sha256(path)==digest

static func _path(path:String,overrides:Dictionary)->String:return str(overrides.get(path,path))
static func _json(path:String,overrides:Dictionary)->Variant:
 var p:=_path(path,overrides)
 if not FileAccess.file_exists(p):return null
 return JSON.parse_string(FileAccess.get_file_as_string(p))

static func verified_sources(overrides:Dictionary={}, direct_source_test:bool=false)->Dictionary:
 if not exact_file(_path(META,overrides),META_SHA) or not exact_file(_path(DATA,overrides),DATA_SHA):return {}
 if not direct_source_test and IMPORTED_MODEL_PINS.size()!=2:return {}
 for path:String in SOURCE_PINS:
  # Exported script source itself may be stripped; exact capsule parameters are
  # independently validated from the actual live BodyCapsule before activation.
  if path=="res://scripts/player.gd" and not direct_source_test and not overrides.has(path) and not FileAccess.file_exists(path):continue
  if not exact_file(_path(path,overrides),SOURCE_PINS[path]):return {}
 for path:String in RAW_MODEL_PINS:
  var raw:=_path(path,overrides)
  if direct_source_test or FileAccess.file_exists(raw) or overrides.has(path):
   if not exact_file(raw,RAW_MODEL_PINS[path]):return {}
  if not direct_source_test:
   var import_pin:Dictionary=IMPORTED_MODEL_PINS.get(path,{})
   if not ResourceLoader.exists(path,"PackedScene") or not exact_file(_path(str(import_pin.get("path","")),overrides),str(import_pin.get("sha256",""))):return {}
 var m:Variant=_json(META,overrides)
 if not m is Dictionary or m.get("schema")!=1 or m.get("status")!="isolated_source_relative_gameplay_candidate" or m.get("origin")!=ORIGIN or m.get("source_pins")!=SOURCE_PINS or m.get("source_model_pins")!=RAW_MODEL_PINS or m.get("data_sha256")!=DATA_SHA or m.get("bytes")!=105696 or m.get("triangles")!=2936:return {}
 if not direct_source_test and m.get("packaged_imported_scene_pins")!=IMPORTED_MODEL_PINS:return {}
 if not m.get("beds") is Array or m.beds.size()!=4:return {}
 var sm:Variant=_json(SCENIC_MANIFEST,overrides);var am:Variant=_json(ACTUAL_MANIFEST,overrides);var pm:Variant=_json("res://actual_assets/paving_collision.json",overrides)
 if not sm is Dictionary or sm.get("schema")!=1 or sm.get("origin")!=ORIGIN or not sm.get("models") is Array:return {}
 if not am is Dictionary or am.get("schema")!=1 or am.get("origin")!=ORIGIN or not am.get("models") is Array:return {}
 if not pm is Dictionary or pm.get("origin_bng_odn_m")!=ORIGIN or pm.get("sha256")!=SOURCE_PINS["res://actual_assets/paving_collision.bin"] or pm.get("terrain_sha256")!=SOURCE_PINS["res://data/terrain_heights.bin"] or pm.get("visual_hashes",{}).get("hub_context")!=RAW_MODEL_PINS[HUB] or pm.get("source_hashes",{}).get("hub_context")!=HUB_ORIGINAL or not pm.get("chunks") is Array:return {}
 var nv:=0;var nh:=0
 for row:Variant in sm.models:
  if not row is Dictionary or row.get("id")!=VISUAL_ID:continue
  nv+=1
  if row.get("path")!=PLANTERS or row.get("sha256")!=RAW_MODEL_PINS[PLANTERS] or row.get("status")!="approximate_visual_only" or row.get("collision")!=false or row.get("ride_admitted")!=false or row.get("bounds_xz")!=[-1.2360386848449707,-202.8500518798828,10.328502655029297,-184.76145935058594]:return {}
 for row:Variant in am.models:
  if not row is Dictionary or row.get("id")!="hub_context":continue
  nh+=1
  if row.get("path")!=HUB or row.get("asset_sha256")!=RAW_MODEL_PINS[HUB] or row.get("kind")!="authored_actual_recreation" or row.get("metrics",{}).get("triangles")!=67385:return {}
  var remap:Dictionary=row.get("spatial_remap",{})
  if remap.get("source_sha256")!=HUB_ORIGINAL or remap.get("verified_exact_topology_and_nonposition_attributes")!=true or float(remap.get("world_roundtrip_max_m",1))>.000031:return {}
 if nv!=1 or nh!=1:return {}
 for i:int in range(4):
  var bed:Dictionary=m.beds[i]
  if bed.get("bed")!=i or not bed.get("required_hub_context_chunks") is Array or bed.required_hub_context_chunks.is_empty():return {}
  for spec:Dictionary in bed.required_hub_context_chunks:
   var seen:=0
   for row:Dictionary in pm.chunks:
    if row.get("model")!=spec.model or row.get("cx")!=spec.cx or row.get("cz")!=spec.cz:continue
    seen+=1
    if row.get("triangles")!=spec.triangles or row.get("float_offset")!=spec.float_offset or row.get("bounds_xz")!=spec.bounds_xz:return {}
   if seen!=1:return {}
 return m

func _ready()->void:
 process_physics_priority=-100
 if not source_direct_test_only and IMPORTED_MODEL_PINS.size()!=2:
  startup_reason="PACKAGED_IMPORT_PIN_HOLD";return
 var m:=verified_sources({},source_direct_test_only)
 if m.is_empty():startup_reason="SOURCE_PIN_HOLD";return
 var values:=FileAccess.get_file_as_bytes(DATA).to_float32_array()
 if values.size()!=2936*9:return
 var cursor:=0
 for bed:Dictionary in m.beds:
  var count:=int(bed.triangles)
  if bed.triangle_offset!=cursor or count<=0 or cursor+count>2936 or not bed.ring_xz is Array or bed.ring_xz.size()!=4:return
  var poly:=PackedVector2Array()
  for q:Variant in bed.ring_xz:
   if not q is Array or q.size()!=2:return
   var xz:=Vector2(q[0],q[1])
   if not xz.is_finite():return
   poly.append(xz)
  var center:=Vector2(bed.center_xz[0],bed.center_xz[1])
  if not center.is_finite() or float(bed.min_top_above_floor_m)<.35:return
  var faces:=PackedVector3Array();faces.resize(count*3)
  var off:=cursor*9
  for i:int in range(faces.size()):
   var v:=Vector3(values[off+3*i],values[off+3*i+1],values[off+3*i+2])
   if not v.is_finite() or v.x<float(bed.xz_bounds[0])-.0001 or v.x>float(bed.xz_bounds[2])+.0001 or v.z<float(bed.xz_bounds[1])-.0001 or v.z>float(bed.xz_bounds[3])+.0001 or v.y<float(bed.world_bottom_m)-.0001 or v.y>float(bed.world_top_m)+.0001:return
   faces[i]=v
  for i:int in range(0,faces.size(),3):
   if (faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length()<.0000001:return
  var shape:=ConcavePolygonShape3D.new();shape.backface_collision=true;shape.set_faces(faces)
  var body:=StaticBody3D.new();body.name="MumboF1PlanterCore_"+str(bed.bed);body.collision_layer=0;body.collision_mask=0
  var cs:=CollisionShape3D.new();cs.shape=shape;body.add_child(cs);add_child(body)
  bodies.append(body);outlines.append(poly);centers.append(center);chunk_specs.append(bed.required_hub_context_chunks)
  reasons[int(bed.bed)]="WAITING_FOR_RESIDENCY"
  cursor+=count
 if cursor!=2936 or bodies.size()!=4:return
 available=true;startup_reason="SOURCE_DIRECT_REVIEW_READY" if source_direct_test_only else "PRODUCTION_SOURCE_READY"
 var actual:=get_parent().get_node_or_null("ActualModels")
 if is_instance_valid(actual) and actual.has_signal("model_unloading"):actual.connect("model_unloading",_on_actual_unloading)

func boundary_distance(bed:int,p:Vector2)->float:
 var poly:=outlines[bed];var best:=INF
 for i:int in range(poly.size()):
  var a:Vector2=poly[i];var e:Vector2=poly[(i+1)%poly.size()]-a
  var t:=clampf((p-a).dot(e)/maxf(e.length_squared(),.0000001),0.0,1.0)
  best=minf(best,p.distance_to(a+e*t))
 return best

func inside(bed:int,p:Vector2)->bool:
 return Geometry2D.is_point_in_polygon(p,outlines[bed])

func player_clear(bed:int,p:Vector2)->bool:
 return p.is_finite() and not inside(bed,p) and boundary_distance(bed,p)>=CLEARANCE

func deactivate(bed:int,why:String)->void:
 if bed<bodies.size() and is_instance_valid(bodies[bed]):bodies[bed].collision_layer=0
 active[bed]=false;reasons[bed]=why

func deactivate_all(why:String)->void:
 for bed:int in range(4):deactivate(bed,why)

func _resident(n:Node3D,expected:StringName)->bool:
 return is_instance_valid(n) and n.name==expected and n.is_inside_tree() and not n.is_queued_for_deletion() and n.is_visible_in_tree()

func _on_actual_unloading(id:String,_node:Node3D)->void:
 if id=="hub_context":deactivate_all("HUB_CONTEXT_UNLOADING")

func _on_visual_visibility(n:Node3D)->void:
 if n==_bound_visual and not _resident(n,&"Approximate_mumbo_f1_raised_planters"):deactivate_all("VISUAL_HIDDEN")

func _on_visual_exit(n:Node3D)->void:
 if n==_bound_visual:deactivate_all("VISUAL_UNLOADING");_bound_visual=null

func _bind_visual(n:Node3D)->void:
 if not is_instance_valid(n) or n==_bound_visual:return
 _bound_visual=n;n.visibility_changed.connect(_on_visual_visibility.bind(n));n.tree_exiting.connect(_on_visual_exit.bind(n),CONNECT_ONE_SHOT)

func local_chunk_keys(bed:int)->Array[String]:
 var result:Array[String]=[]
 var pc:=get_parent().get_node_or_null("PavingCollision")
 if not is_instance_valid(pc) or pc.get("available")!=true:return result
 var records:Variant=pc.get("records")
 if not records is Array:return result
 for spec:Dictionary in chunk_specs[bed]:
  var bounds:Variant=spec.bounds_xz
  var rect:=Rect2(float(bounds[0]),float(bounds[1]),float(bounds[2])-float(bounds[0]),float(bounds[3])-float(bounds[1]))
  var key:=""
  for row:Variant in records:
   if row is Dictionary and row.get("model")=="hub_context" and row.get("count")==spec.triangles and row.get("offset")==int(spec.float_offset)*4 and row.get("rect")==rect:
    if not key.is_empty():return []
    key=str(row.get("key",""))
  if key.is_empty():return []
  result.append(key)
 return result

func _chunks_ready(bed:int)->bool:
 var pc:=get_parent().get_node_or_null("PavingCollision")
 if not is_instance_valid(pc) or pc.get("available")!=true:return false
 var models:Variant=pc.get("active_models");var chunks:Variant=pc.get("active")
 if not models is Dictionary or not models.has("hub_context") or not chunks is Dictionary:return false
 var keys:=local_chunk_keys(bed)
 if keys.size()!=chunk_specs[bed].size():return false
 for k:String in keys:
  var body:=chunks.get(k) as StaticBody3D
  if not is_instance_valid(body) or not body.is_inside_tree() or body.is_queued_for_deletion() or body.collision_layer!=1 or body.get_meta("authored_paving",false)!=true:return false
 return true

func _capsule_exact(p:CharacterBody3D)->bool:
 var n:=p.get_node_or_null("BodyCapsule") as CollisionShape3D
 if not is_instance_valid(n) or n.disabled or not n.shape is CapsuleShape3D:return false
 var shape:=n.shape as CapsuleShape3D
 return absf(shape.radius-.32)<.0001 and absf(shape.height-1.72)<.0001 and absf(n.position.y-.875)<.0001 and p.collision_mask==3

func _physics_process(_delta:float)->void:update_live()

func update_live()->void:
 if not available:return
 var p:=get_parent().get_node_or_null("Player") as CharacterBody3D
 if not is_instance_valid(p) or not _capsule_exact(p):deactivate_all("PLAYER_CAPSULE_MISSING_OR_CHANGED");return
 var at:=Vector2(p.global_position.x,p.global_position.z)
 if not at.is_finite():deactivate_all("INVALID_PLAYER");return
 if not source_direct_test_only:
  var terrain:=get_parent().get_node_or_null("Terrain")
  if not is_instance_valid(terrain) or terrain.get("terrain_ready")!=true:deactivate_all("SOURCE_TERRAIN_NOT_READY");return
 var scenery:=get_parent().get_node_or_null("ApproximateScenery");var actual:=get_parent().get_node_or_null("ActualModels")
 if not is_instance_valid(scenery) or not is_instance_valid(actual):deactivate_all("LOADER_MISSING");return
 var scenic_loaded:Variant=scenery.get("loaded");var actual_loaded:Variant=actual.get("model_nodes")
 if not scenic_loaded is Dictionary or not actual_loaded is Dictionary:deactivate_all("LOADER_MISSING");return
 var visual:=scenic_loaded.get(VISUAL_ID) as Node3D;var hub:=actual_loaded.get("hub_context") as Node3D
 if not _resident(visual,&"Approximate_mumbo_f1_raised_planters") or not _resident(hub,&"Actual_hub_context"):deactivate_all("VISUAL_OR_HUB_NOT_RESIDENT");return
 _bind_visual(visual)
 for bed:int in range(4):
  if at.distance_to(centers[bed])>LOCAL_RADIUS_M:deactivate(bed,"OUTSIDE_LOCAL_RESIDENCY");continue
  if not _chunks_ready(bed):deactivate(bed,"LOCAL_HUB_PAVING_NOT_RESIDENT");continue
  if inside(bed,at):deactivate(bed,"RECOVERY_INSIDE_WALK_OUT");continue
  if not active[bed] and not player_clear(bed,at):deactivate(bed,"RECOVERY_NEAR_RIM_WALK_OUT");continue
  # Maintain active latch at resting capsule contact radius .32m.
  if not active[bed]:bodies[bed].collision_layer=2;active[bed]=true
  reasons[bed]="ACTIVE_SOURCE_RELATIVE_TIMBER_CORE"
