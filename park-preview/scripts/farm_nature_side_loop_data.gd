extends RefCounted
## Verified game-only Nature Discovery side loop, source-pinned exact standalone capsule result.
## Future packed guide still requires successor package regression. No geometry or access claim.
const PATH:="res://data/farm_nature_side_loop.json"
const SHA:="a0ed4e9a26c014e50bc68dbf7fbd110c96f6a1af636ea70487557d8532add61e"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const REQUIRED:=[ "paving","fences","water","vegetation" ]
const POINT_COUNT:=82
const LENGTH_M:=15.691605281362893
const PARENT_PATH:="res://data/zoo_nature_walk.json"
const MAP_SHA:="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const Digest=preload("res://scripts/route_digest_scope.gd")
const FarmPin=preload("res://scripts/farm_nature_side_loop_pack_pin.gd")
const SharedPin=preload("res://scripts/exact_pack_source_pin.gd")

static func verified(map_path:String="res://data/park_map_data.json",scope:Variant=null)->Dictionary:
 if not FileAccess.file_exists(PATH) or Digest.hash_file(PATH,scope)!=SHA:return {}
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(PATH))
 if not d is Dictionary or d.get("proof_status")!="FARM_NATIVE_PASS" or d.get("id")!="farm_nature_side_loop" or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("points",[]).size()!=POINT_COUNT or absf(float(d.get("route_length_m",0.0))-LENGTH_M)>0.000001 or float(d.get("maximum_segment_m",1.0))>.2 or d.get("bidirectional_sections")!=POINT_COUNT*2 or d.get("grounded_frames")!=749 or d.get("physics_frames")!=749 or d.get("ground_contact_frames")!=0 or d.get("ground_contact_count")!=0 or d.get("native_checks")!=296 or d.get("required_models")!=REQUIRED:return {}
 if d.get("real_access_claim",true)!=false or d.get("new_collider",true)!=false or d.get("new_material",true)!=false or d.get("checkpoint_or_journal_changed",true)!=false:return {}
 if d.get("source_osm_way")!="875702561" or d.get("source_osm_version")!=2 or d.get("source_osm_tags")!={"access":"customers","highway":"footway"} or d.get("source_osm_nodes",[]).size()!=6 or d.get("static_center_samples")!=160 or d.get("static_center_collider_hits")!=160 or d.get("static_center_visual_hits")!=160 or d.get("static_radial_samples")!=10400 or d.get("static_radial_collider_hits")!=10400 or d.get("static_radial_visual_hits")!=10400:return {}
 if d.get("parent_route_id")!="zoo_nature_walk" or d.get("parent_point_index")!=380 or d.get("other_parent_point_index")!=423 or d.get("parent_route_sha256")!=Digest.hash_file(PARENT_PATH,scope):return {}
 var parent:=preload("res://scripts/zoo_nature_walk_data.gd").verified(map_path,scope)
 if parent.is_empty() or parent.points.size()<=423 or parent.points[380]!=d.points[0] or parent.points[423]!=d.points[-1]:return {}
 if not FileAccess.file_exists(map_path) or Digest.hash_file(map_path,scope)!=MAP_SHA:return {}
 var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(map_path))
 if not m is Dictionary or m.get("origin")!=ORIGIN or not m.get("paths") is Array or d.get("source_map_rows",[]).size()!=1:return {}
 var expected:Dictionary=d.source_map_rows[0]
 if expected.id!="way/875702561" or expected.kind!="customer_path" or expected.access!="customers" or expected.points.size()!=6:return {}
 var matches:=0
 for row:Variant in m.paths:
  if row is Dictionary and row.get("id")==expected.id:
   if row.get("kind")!=expected.kind or row.get("access")!=expected.access or row.get("points")!=expected.points:return {}
   matches+=1
 if matches!=1:return {}
 if not d.get("source_file_hashes") is Dictionary or d.source_file_hashes.size()!=20 or not d.get("source_imported_bindings") is Dictionary or d.source_imported_bindings.size()!=6:return {}
 # Current exact visual files are raw in editor, absent in exported pack. Only the
 # four explicit sealed farm models and pre-existing paving/hub pair may bridge.
 for path:String in d.source_file_hashes:
  if not FarmPin.exact_or_pack(path,str(d.source_file_hashes[path]),str(d.source_file_hashes.get("actual_assets/manifest.json","")),scope):return {}
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 if not manifest is Dictionary or manifest.get("origin")!=ORIGIN or not manifest.get("models") is Array:return {}
 for id:String in FarmPin.BINDINGS:
  if not FarmPin.binding_metadata_matches(id,d.source_imported_bindings.get(id)) or not FarmPin.manifest_matches(FarmPin.BINDINGS[id],manifest):return {}
 if d.source_imported_bindings.paving.raw_sha256!=SharedPin.RAW_SHA or d.source_imported_bindings.paving.imported_sha256!=SharedPin.IMPORTED_SHA or d.source_imported_bindings.hub_context.raw_sha256!=SharedPin.HUB_RAW_SHA or d.source_imported_bindings.hub_context.imported_sha256!=SharedPin.HUB_IMPORTED_SHA:return {}
 for id:String in REQUIRED:
  var count:=0
  for row:Variant in manifest.models:
   if row is Dictionary and (row.get("id")==id or row.get("path")=="res://actual_assets/"+id+".glb"):
    if row.get("id")!=id or row.get("path")!="res://actual_assets/"+id+".glb" or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=d.source_visual_hashes[id]:return {}
    count+=1
  if count!=1:return {}
 return d
