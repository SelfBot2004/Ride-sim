extends RefCounted
## Exact source pin bridge for approved explicit imported actual scenes.
## Raw GLB is not bundled by Godot Android exporter. Never replace an unknown
## missing source file with a generic ResourceLoader existence check.
const PAVING="res://actual_assets/paving.glb"
const HUB_CONTEXT="res://actual_assets/hub_context.glb"
const HUB_RAW_SHA="a8e609f5833704302bcae18b9ef4dbd5922ca9a65aea64a4c9bc04810261a8c3"
const HUB_IMPORTED_SCENE="res://.godot/imported/hub_context.glb-c964b766ea44e5946f96bf75fdfb00a1.scn"
const HUB_IMPORTED_SHA="1b615f4e6b666e7be6af20e4c2e8dd3ed3089ea7bd6c6945c041938be9ba4699"
const HUB_IMPORT_APPROVED=true # exact root-approved fresh source/native oriented-equivalence rebind
const HUB_UID="uid://5xoq5xvqprg0"
const ORIGINAL_HUB_CONTEXT="6731152bac4c0840ee8b66e7cc76501b34ae24caa3b06d7e44d1eedc7f34a4a8"
const MANIFEST="res://actual_assets/manifest.json"
const RAW_SHA="bc7001bcbd9d49c52b80858d5b05b51e1b76a517081dcb6c51cbeb2450bfa03c"
const IMPORTED_SCENE="res://.godot/imported/paving.glb-9ab219fb2bd868cf88ce44f0c1e83e56.scn"
const IMPORTED_SHA="54f6bfae1dbb109a84fc959bc244fc6159be24600a4d8e12d798397f4c89c808"
const UID="uid://cqqy5vuo7t3no"
const ORIGIN=[477811.6840217991,480005.8051896143,23.0]
const ORIGINAL_PAVING="af69b62fea44388366d0c9d5aff9be267ee8334be898aaea74c2781890d72c84"

static func canonical(path:String)->String:
 if path.is_empty() or ".." in path or "\\" in path:return ""
 if path.begins_with("res://"):
  if "://" in path.substr(6) or path.substr(6).begins_with("/"):return ""
  return path
 if path.begins_with("actual_assets/") or path.begins_with("data/"):return "res://"+path
 return ""

static func _sha_valid(digest:String)->bool:
 if digest.length()!=64:return false
 for k:int in digest.length():
  if not "0123456789abcdef".contains(digest[k]):return false
 return true

static func exact_file(path:String,digest:String,scope:Variant=null)->bool:
 return FileAccess.file_exists(path) and preload("res://scripts/route_digest_scope.gd").hash_file(path,scope)==digest

# The exporter removes import parameters/dependency metadata from .import, so
# compare canonical remap semantics, not host and APK .import byte equality.
static func remap_matches(cfg:ConfigFile)->bool:
 if not cfg.has_section("remap"):return false
 if cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","path","")!=IMPORTED_SCENE:return false
 if cfg.get_value("remap","uid","")!=UID:return false
 for k:String in cfg.get_section_keys("remap"):
  if k.begins_with("path."):return false # no feature-specific override allowed
 if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=PAVING:return false
 if cfg.has_section_key("deps","dest_files"):
  var dest:Variant=cfg.get_value("deps","dest_files")
  if not (dest is Array or dest is PackedStringArray) or dest.size()!=1 or str(dest[0])!=IMPORTED_SCENE:return false
 return true

static func manifest_provenance_matches(manifest:Variant)->bool:
 if not manifest is Dictionary or manifest.get("schema")!=1 or manifest.get("origin")!=ORIGIN or not manifest.get("models") is Array:return false
 var seen:=0
 for row:Variant in manifest.models:
  if not row is Dictionary:continue
  # Both unique ID and logical path matter; duplicate/path aliases fail closed.
  if row.get("id")!="paving" and row.get("path")!=PAVING:continue
  seen+=1
  if row.get("id")!="paving" or row.get("path")!=PAVING or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=RAW_SHA:return false
  var metrics:Variant=row.get("metrics")
  if not metrics is Dictionary or metrics.get("sha256")!=RAW_SHA or metrics.get("triangles")!=80929 or metrics.get("mesh_instances")!=37:return false
  var remap:Variant=row.get("spatial_remap")
  if not remap is Dictionary or remap.get("source_sha256")!=ORIGINAL_PAVING or remap.get("verified_exact_topology_and_nonposition_attributes")!=true or float(remap.get("world_roundtrip_max_m",1.0))>0.000031:return false
 return seen==1

# Pure metadata/digest binding checks for targeted negative tests. Production
# supplies only actual file bytes and ResourceLoader result below.
static func packed_binding_matches(cfg:ConfigFile,manifest:Variant,scene_sha:String,resource_exists:bool,competing_remap:bool)->bool:
 return not competing_remap and resource_exists and scene_sha==IMPORTED_SHA and remap_matches(cfg) and manifest_provenance_matches(manifest)

static func verified_imported_paving(expected_manifest_sha:String,scope:Variant=null)->bool:
 if not _sha_valid(expected_manifest_sha) or not exact_file(MANIFEST,expected_manifest_sha,scope):return false
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 var cfg:=ConfigFile.new()
 if not FileAccess.file_exists(PAVING+".import") or cfg.load(PAVING+".import")!=OK:return false
 if not FileAccess.file_exists(IMPORTED_SCENE):return false
 return packed_binding_matches(cfg,manifest,preload("res://scripts/route_digest_scope.gd").hash_file(IMPORTED_SCENE,scope),ResourceLoader.exists(PAVING,"PackedScene"),FileAccess.file_exists(PAVING+".remap"))

static func hub_remap_matches(cfg:ConfigFile)->bool:
 if not cfg.has_section("remap"):return false
 if cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","path","")!=HUB_IMPORTED_SCENE:return false
 if cfg.get_value("remap","uid","")!=HUB_UID:return false
 for k:String in cfg.get_section_keys("remap"):
  if k.begins_with("path."):return false
 if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=HUB_CONTEXT:return false
 if cfg.has_section_key("deps","dest_files"):
  var dest:Variant=cfg.get_value("deps","dest_files")
  if not (dest is Array or dest is PackedStringArray) or dest.size()!=1 or str(dest[0])!=HUB_IMPORTED_SCENE:return false
 return true

static func hub_manifest_provenance_matches(manifest:Variant)->bool:
 if not manifest is Dictionary or manifest.get("schema")!=1 or manifest.get("origin")!=ORIGIN or not manifest.get("models") is Array:return false
 var seen:=0
 for row:Variant in manifest.models:
  if not row is Dictionary:continue
  if row.get("id")!="hub_context" and row.get("path")!=HUB_CONTEXT:continue
  seen+=1
  if row.get("id")!="hub_context" or row.get("path")!=HUB_CONTEXT or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=HUB_RAW_SHA:return false
  var metrics:Variant=row.get("metrics")
  if not metrics is Dictionary or metrics.get("sha256")!=HUB_RAW_SHA or metrics.get("triangles")!=67385 or metrics.get("mesh_instances")!=6:return false
  var remap:Variant=row.get("spatial_remap")
  if not remap is Dictionary or remap.get("source_sha256")!=ORIGINAL_HUB_CONTEXT or remap.get("verified_exact_topology_and_nonposition_attributes")!=true or float(remap.get("world_roundtrip_max_m",1.0))>0.000002:return false
 return seen==1

static func hub_packed_binding_matches(cfg:ConfigFile,manifest:Variant,scene_sha:String,resource_exists:bool,competing_remap:bool)->bool:
 return HUB_IMPORT_APPROVED and not competing_remap and resource_exists and scene_sha==HUB_IMPORTED_SHA and hub_remap_matches(cfg) and hub_manifest_provenance_matches(manifest)

static func verified_imported_hub_context(expected_manifest_sha:String,scope:Variant=null)->bool:
 if not HUB_IMPORT_APPROVED or not _sha_valid(expected_manifest_sha) or not exact_file(MANIFEST,expected_manifest_sha,scope):return false
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 var cfg:=ConfigFile.new()
 if not FileAccess.file_exists(HUB_CONTEXT+".import") or cfg.load(HUB_CONTEXT+".import")!=OK:return false
 if not FileAccess.file_exists(HUB_IMPORTED_SCENE):return false
 return hub_packed_binding_matches(cfg,manifest,preload("res://scripts/route_digest_scope.gd").hash_file(HUB_IMPORTED_SCENE,scope),ResourceLoader.exists(HUB_CONTEXT,"PackedScene"),FileAccess.file_exists(HUB_CONTEXT+".remap"))

# Testable decision boundary: when actual raw exists, packed status is irrelevant.
# Production callers supply only actual FileAccess results and verified import.
static func raw_or_imported_matches(file:String,digest:String,raw_exists:bool,raw_sha:String,packed_verified:bool)->bool:
 if raw_exists:return raw_sha==digest
 return ((file==PAVING and digest==RAW_SHA) or (HUB_IMPORT_APPROVED and file==HUB_CONTEXT and digest==HUB_RAW_SHA)) and packed_verified

static func exact_or_pack(path:String,digest:String,expected_manifest_sha:String="",scope:Variant=null)->bool:
 var file:=canonical(path)
 if file.is_empty() or not _sha_valid(digest):return false
 # Raw exists but wrong digest is a hard failure; never try imported fallback.
 if FileAccess.file_exists(file):return raw_or_imported_matches(file,digest,true,preload("res://scripts/route_digest_scope.gd").hash_file(file,scope),false)
 # Only the explicit raw SHA plus exact model’s own PackedScene can use fallback.
 if file==PAVING and digest==RAW_SHA:return raw_or_imported_matches(file,digest,false,"",verified_imported_paving(expected_manifest_sha,scope))
 if file==HUB_CONTEXT and digest==HUB_RAW_SHA:return raw_or_imported_matches(file,digest,false,"",verified_imported_hub_context(expected_manifest_sha,scope))
 return false
