extends RefCounted
## Existing source-relative pond-side connection only. Model capsule proof, not real access.
const PATH="res://data/muddy_duck_pond_loop.json"
const SHA="28e7a34bbda8d645c966055362e7da436a9ad479059cc498e8aeef48f45d380e"
const ORIGIN=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED=["paving","fences","water","vegetation"]
const POINT_COUNT=303
const LENGTH_M=59.52109226063866
const MAP_PATH="res://data/park_map_data.json"
const MAP_SHA="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const PARENT_PATH="res://data/zoo_paths_walk.json"
const PARENT_SHA="c4e6fa6fe0599dcf97f29eb000b1850b2a21dbb33f38d56dfbf5347bfaf44f7d"
const PARENT_RAW_ID="farm_pond_west_south_connection"
const D=preload("res://scripts/route_digest_scope.gd")
const PIN=preload("res://scripts/muddy_duck_pond_pack_pin.gd")
const ZOO=preload("res://scripts/zoo_paths_route_data.gd")
static func verified(map_path:String=MAP_PATH,scope:Variant=null)->Dictionary:
 if map_path!=MAP_PATH or not FileAccess.file_exists(PATH) or D.hash_file(PATH,scope)!=SHA:return {}
 var q:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 if not q is Dictionary or q.get("id")!="muddy_duck_pond_loop" or q.get("schema")!=1 or q.get("origin")!=ORIGIN or q.get("kind")!="authored_game_walk" or q.get("proof_status")!="POND_MODEL_NATIVE_PASS_SOURCE_CORROBORATED":return {}
 if q.get("source_pending_id")!=PARENT_RAW_ID or q.get("source_pending_sha256")!="833c7b45714dafffe346c0eb56c6585005bd8a3c59c4e32d8d9bfc052e09a5f2" or q.get("physical_native_console_sha256")!="347f549935fedc30edcfc6b5a15362a687a744900a2b902c99498979ab5a6800" or q.get("historical_source_review_sha256")!="d76893589cb033e0f25f872ed5536be34e53f8f93375c8efac90ef27220d1812":return {}
 if q.get("required_models")!=REQUIRED or q.get("points",[]).size()!=POINT_COUNT or q.get("chainage_m",[]).size()!=POINT_COUNT or q.get("point_collider_center_support",[]).size()!=POINT_COUNT or absf(float(q.get("route_length_m",0))-LENGTH_M)>.000001 or float(q.get("maximum_segment_m",1))>.2:return {}
 if q.get("bidirectional_sections")!=606 or q.get("grounded_frames")!=2857 or q.get("physics_frames")!=2857 or q.get("native_checks")!=970 or q.get("gap_grounded_frames")!=932 or q.get("gap_frames")!=932 or q.get("gap_ground_contacts")!=681 or q.get("ground_contact_frames")!=682:return {}
 var physical:Variant=q.get("physical_native_result")
 if not physical is Dictionary or physical.get("id")!=PARENT_RAW_ID or physical.get("pass")!=true or physical.get("failed")!=0 or physical.get("candidate_sha256")!=q.source_pending_sha256 or physical.get("sections")!=606 or physical.get("grounded")!=2857 or physical.get("frames")!=2857 or physical.get("gap_frames")!=932 or physical.get("gap_grounded")!=932 or physical.get("gap_ground_contacts")!=681 or physical.get("ground_contact_frames")!=682 or not _exact_contact_counts(physical.get("contacts")):return {}
 if q.get("real_access_claim",true)!=false or q.get("new_collider",true)!=false or q.get("new_material",true)!=false or q.get("checkpoint_or_journal_changed",true)!=false:return {}
 if q.get("source_osm_way")!="189083579" or q.get("source_osm_version")!=3 or q.get("source_osm_tags")!={"access":"customers","highway":"footway","source":"bing"} or q.get("source_osm_nodes",[]).size()!=8:return {}
 if q.get("static_center_samples")!=303 or q.get("static_center_visual_hits")!=303 or q.get("static_center_collider_hits")!=206 or q.get("static_radial_samples")!=5151 or q.get("static_radial_visual_hits")!=5151 or q.get("static_full_radial_collision_centers")!=199:return {}
 if q.get("parent_route_id")!="zoo_paths_walk" or q.get("parent_point_index")!=686 or q.get("other_parent_point_index")!=526 or q.get("parent_route_sha256")!=PARENT_SHA:return {}
 if not PIN.exact_file(PARENT_PATH,PARENT_SHA,scope) or not PIN.exact_file(map_path,MAP_SHA,scope):return {}
 var parent:=ZOO.verified(map_path,scope)
 if parent.is_empty() or parent.points.size()<=686 or parent.points[686]!=q.points[0] or parent.points[526]!=q.points[-1]:return {}
 var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
 if not m is Dictionary or m.get("origin")!=ORIGIN or not m.get("paths") is Array or q.get("source_map_rows",[]).size()!=1:return {}
 var expected:Dictionary=q.source_map_rows[0]
 if expected.get("id")!="way/189083579" or expected.get("kind")!="customer_path" or expected.get("access")!="customers" or expected.get("points",[]).size()!=16:return {}
 var matches:=0
 for row:Variant in m.paths:
  if row is Dictionary and row.get("id")==expected.id:
   if row.get("kind")!=expected.kind or row.get("access")!=expected.access or row.get("points")!=expected.points:return {}
   matches+=1
 if matches!=1:return {}
 if not q.get("source_file_hashes") is Dictionary or q.source_file_hashes.size()!=23:return {}
 for p:String in q.source_file_hashes:
  if not PIN.exact_or_pack(p,str(q.source_file_hashes[p]),scope):return {}
 var am:Variant=JSON.parse_string(FileAccess.get_file_as_string(PIN.AM))
 var sm:Variant=JSON.parse_string(FileAccess.get_file_as_string(PIN.SM))
 for p:String in PIN.EXTRA:
  if not PIN.manifest_row_matches(p,am if p.begins_with("res://actual_assets/") else sm):return {}
 if not am is Dictionary or am.get("origin")!=ORIGIN or not am.get("models") is Array:return {}
 for id:String in REQUIRED:
  var count:=0
  for row:Variant in am.models:
   if row is Dictionary and (row.get("id")==id or row.get("path")=="res://actual_assets/"+id+".glb"):
    if row.get("id")!=id or row.get("path")!="res://actual_assets/"+id+".glb" or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=q.source_file_hashes.get("actual_assets/"+id+".glb"):return {}
    count+=1
  if count!=1:return {}
 return q

## JSON numbers arrive as floats; require the same three exact integral counts.
static func _exact_contact_counts(value:Variant)->bool:
 if not value is Dictionary or value.size()!=3:return false
 var expected={"AuthoredPaving_paving_0_0_6_0":1986,"AuthoredPaving_paving_1_0_6_0":2861,"Ground_224_384":1693}
 for key:String in expected:
  if not value.has(key):return false
  var n:Variant=value[key]
  if not (n is int or n is float) or not is_finite(float(n)) or n!=expected[key]:return false
 return true
