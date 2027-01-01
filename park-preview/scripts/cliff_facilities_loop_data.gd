extends RefCounted
## Rebuilt source map link. Fail closed until a fresh actual native capsule proof.
const PATH:="res://data/cliff_facilities_loop.json"
const SHA:="4af54cc521972010e458546f61b33eb88a85f636205e5c81d93dc6ab037e8963"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=["paving","hub_context","fences","hub_f1","navigator","cliff","water","scenic","vegetation"]
const POINT_COUNT:=258
const LENGTH_M:=51.064392998796784

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
 if not FileAccess.file_exists(PATH) or preload("res://scripts/route_digest_scope.gd").hash_file(PATH,scope)!=SHA:return {}
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 if not d is Dictionary or d.get("proof_status")!="REBUILT_NATIVE_PASS" or d.get("id")!="cliff_facilities_loop" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or absf(float(d.get("route_length_m",0.0))-LENGTH_M)>0.000001 or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=2449 or d.get("ground_contact_frames")!=40 or d.get("ground_contact_count")!=97 or d.get("grounded_frames")!=d.get("physics_frames") or d.get("required_models")!=REQUIRED:return {}
 var first:=preload("res://scripts/hub_cliff_route_data.gd").verified(map_path,scope)
 if first.is_empty() or d.get("parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/hub_cliff_walk.json",scope) or d.get("parent_point_index")!=696 or first.points[696]!=d.points[0]:return {}
 var second:=preload("res://scripts/cliff_facilities_walk_data.gd").verified(map_path,scope)
 if second.is_empty() or d.get("other_parent_route_sha256")!=preload("res://scripts/route_digest_scope.gd").hash_file("res://data/cliff_facilities_walk.json",scope) or d.get("other_parent_point_index")!=356 or second.points[356]!=d.points[-1]:return {}
 if not FileAccess.file_exists(map_path):return {}
 var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
 if not m is Dictionary or m.get("origin")!=ORIGIN:return {}
 for expected:Dictionary in d.source_map_rows:
  var matches:=0
  for row:Variant in m.get("paths",[]):
   if row is Dictionary and row.get("id")==expected.id:
    if row.get("kind")!=expected.kind or row.get("access")!=expected.access or row.get("points")!=expected.points:return {}
    matches+=1
  if matches!=1:return {}
 for path:String in d.source_file_hashes:
  if not preload("res://scripts/exact_pack_source_pin.gd").exact_or_pack(path,str(d.source_file_hashes[path]),str(d.source_file_hashes.get("actual_assets/manifest.json","")),scope):return {}
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 if not manifest is Dictionary or manifest.get("origin")!=ORIGIN:return {}
 for id:String in REQUIRED:
  var matches:=0
  for row:Variant in manifest.get("models",[]):
   if row is Dictionary and row.get("id")==id:
    if row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=d.source_visual_hashes[id]:return {}
    matches+=1
  if matches!=1:return {}
 return d
