extends RefCounted
## Farm route exact, restricted imported visual fallback. No generalized raw-model admission.
## All exact pairs were present in the independent sealed P73R capsule proof and P74R source.
const MANIFEST:="res://actual_assets/manifest.json"
const ORIGIN:=[477811.6840217991,480005.8051896143,23.0]
const BINDINGS:={
 "fences": {
  "id": "fences",
  "path": "res://actual_assets/fences.glb",
  "raw_sha256": "98683c9402f496b7a1467587b3c4462b2637c509db29d5bbfb9eaff0c66834e6",
  "imported_scene": "res://.godot/imported/fences.glb-ef4e74aa556fda937bcb687228081d6d.scn",
  "imported_sha256": "71a3ad81e22cc9ba1df43110424bf2f97212007b1165b81d6e1cce15bb567f48",
  "uid": "uid://4m7v355r4qa4",
  "triangles": 70644,
  "mesh_instances": 26,
  "primitives": 27,
  "materials": 2
 },
 "water": {
  "id": "water",
  "path": "res://actual_assets/water.glb",
  "raw_sha256": "32a0f2032eb9a59819183c758a1d4faf01422392af312afa68e776efc6ba52d6",
  "imported_scene": "res://.godot/imported/water.glb-49a30c1668244ba2852bd4eed27d4d1c.scn",
  "imported_sha256": "0c1e3e5e0f38a11e70ab573819062df9ecdea789dcffeb00b5fdcca78e84aa72",
  "uid": "uid://48pgedvee3mq",
  "triangles": 14584,
  "mesh_instances": 13,
  "primitives": 16,
  "materials": 3
 },
 "vegetation": {
  "id": "vegetation",
  "path": "res://actual_assets/vegetation.glb",
  "raw_sha256": "933549095bea5830e22d4b68efa088d7ec069d8dc9b85b20f560729647d1691c",
  "imported_scene": "res://.godot/imported/vegetation.glb-e606f4a9e100d931f03671c161d2c153.scn",
  "imported_sha256": "d0264eb71e6c78cfbeba5953a54a94bd8b4debc2f599fd444aeba0c5673445b6",
  "uid": "uid://nnat3auvbgiu",
  "triangles": 1537372,
  "mesh_instances": 521,
  "primitives": 2781,
  "materials": 15
 },
 "scenic": {
  "id": "scenic",
  "path": "res://actual_assets/scenic.glb",
  "raw_sha256": "bb024fe1708a81d2b20a9be77c843c89184bb05e470755b112f84bd456c79142",
  "imported_scene": "res://.godot/imported/scenic.glb-fb44a29d278c11cedb108d8e7804a134.scn",
  "imported_sha256": "e4ebc382847a60129fa4beb47ec8be05121f48af21eb0fc28b2bf4696f74a96f",
  "uid": "uid://cwco58s0vin05",
  "triangles": 16631,
  "mesh_instances": 1,
  "primitives": 18,
  "materials": 19
 }
}
const Shared=preload("res://scripts/exact_pack_source_pin.gd")
const Digest=preload("res://scripts/route_digest_scope.gd")

static func known(path:String)->Dictionary:
 var file:=Shared.canonical(path)
 for b:Dictionary in BINDINGS.values():
  if b.path==file:return b
 return {}

static func binding_metadata_matches(id:String,candidate:Variant)->bool:
 if not BINDINGS.has(id) or not candidate is Dictionary:return false
 var b:Dictionary=BINDINGS[id]
 if candidate.size()!=b.size():return false
 for k:String in ["id","path","raw_sha256","imported_scene","imported_sha256","uid"]:
  if candidate.get(k)!=b[k]:return false
 for k:String in ["triangles","mesh_instances","primitives","materials"]:
  if not (candidate.get(k) is int or candidate.get(k) is float) or float(candidate[k])!=float(b[k]):return false
 return true

static func manifest_matches(b:Dictionary,manifest:Variant)->bool:
 if b.is_empty() or known(str(b.get("path","")))!=b:return false
 if not manifest is Dictionary or manifest.get("schema")!=1 or manifest.get("origin")!=ORIGIN or not manifest.get("models") is Array:return false
 var seen:=0
 for row:Variant in manifest.models:
  if not row is Dictionary:continue
  if row.get("id")!=b.id and row.get("path")!=b.path:continue
  seen+=1
  if row.get("id")!=b.id or row.get("path")!=b.path or row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=b.raw_sha256:return false
  var metrics:Variant=row.get("metrics")
  if not metrics is Dictionary or metrics.get("sha256")!=b.raw_sha256 or metrics.get("triangles")!=b.triangles or metrics.get("mesh_instances")!=b.mesh_instances or metrics.get("primitives")!=b.primitives or metrics.get("materials")!=b.materials:return false
 return seen==1

static func remap_matches(b:Dictionary,cfg:ConfigFile)->bool:
 if b.is_empty() or known(str(b.get("path","")))!=b or not cfg.has_section("remap"):return false
 if cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","path","")!=b.imported_scene or cfg.get_value("remap","uid","")!=b.uid:return false
 for k:String in cfg.get_section_keys("remap"):
  if k.begins_with("path."):return false
 if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=b.path:return false
 if cfg.has_section_key("deps","dest_files"):
  var dest:Variant=cfg.get_value("deps","dest_files")
  if not (dest is Array or dest is PackedStringArray) or dest.size()!=1 or str(dest[0])!=b.imported_scene:return false
 return true

static func packed_binding_matches(path:String,digest:String,cfg:ConfigFile,manifest:Variant,scene_sha:String,resource_exists:bool,competing_remap:bool)->bool:
 var b:=known(path)
 return not b.is_empty() and digest==b.raw_sha256 and scene_sha==b.imported_sha256 and resource_exists and not competing_remap and remap_matches(b,cfg) and manifest_matches(b,manifest)

static func raw_or_imported_matches(path:String,digest:String,raw_exists:bool,raw_sha:String,packed_verified:bool)->bool:
 var b:=known(path)
 if b.is_empty() or digest!=b.raw_sha256:return false
 if raw_exists:return raw_sha==digest
 return packed_verified

static func exact_or_pack(path:String,digest:String,expected_manifest_sha:String,scope:Variant=null)->bool:
 var b:=known(path)
 # Other source files use the pre-existing restricted helper only; no arbitrary fallback.
 if b.is_empty():return Shared.exact_or_pack(path,digest,expected_manifest_sha,scope)
 if digest!=b.raw_sha256:return false
 if FileAccess.file_exists(b.path):return raw_or_imported_matches(b.path,digest,true,Digest.hash_file(b.path,scope),false)
 if not Shared.exact_file(MANIFEST,expected_manifest_sha,scope):return false
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 var cfg:=ConfigFile.new()
 if not FileAccess.file_exists(b.path+".import") or cfg.load(b.path+".import")!=OK or not FileAccess.file_exists(b.imported_scene):return false
 var verified:=packed_binding_matches(b.path,digest,cfg,manifest,Digest.hash_file(b.imported_scene,scope),ResourceLoader.exists(b.path,"PackedScene"),FileAccess.file_exists(b.path+".remap"))
 return raw_or_imported_matches(b.path,digest,false,"",verified)
