extends RefCounted
## Explicit route-only current source/packed equivalence; never admits missing unknown files.
const D=preload("res://scripts/route_digest_scope.gd")
const H=preload("res://scripts/exact_pack_source_pin.gd")
const F=preload("res://scripts/farm_nature_side_loop_pack_pin.gd")
const AM="res://actual_assets/manifest.json"
const SM="res://data/scenic_preview_manifest.json"
const AM_SHA="2d74d0677f0695c6b3452deefa4c5f34623bd445d99f40c4df2c9b303bd7b2b2"
const SM_SHA="4f500a04f188e651e2b49b24544d22b0cdeb06221999a31b2d3d52512e027f24"
const PARENT="res://scripts/zoo_paths_route_data.gd"
const PARENT_RAW="c30f39e53acba33e7b3b2b0a8e28b3bc7f4c809e228521e7af98406373540c45"
const PARENT_PACK="res://scripts/zoo_paths_route_data.gdc"
const PARENT_PACK_SHA="a9f92ddbbaec81875cfa1ebd172301a8ed8c13f82332154b55fad297335d1ffa"
const PARENT_REMAP_SHA="1f9378d55624db190d6618cb29d5bd6f25cd0626725714f726743124ae7622b1"
const EXTRA={
 "res://actual_assets/hub_f1.glb":{
  "id":"hub_f1","raw":"d391632e103e8f5aa0f345d03095c2aa534b2ba2fd4e7f49527d3b17592fbdbf","scene":"res://.godot/imported/hub_f1.glb-e0fc370a65e5c4d0c4185b1a7739f98b.scn","scene_sha":"4bc0ce50abfb81ea197f5c84ff256f677f0327d0f23ad0fe00363915d801c169","uid":"uid://co8ees0gan61b","compact_sha":"e79d1c92bacf8f5909c0bf1b241ae2946965230935bbcf66505eeef125163fc8"},
 "res://scenic_previews/muddy_duck_tractors_station.glb":{
  "id":"muddy_duck_tractors_station","raw":"412b0a886caddfecea30c3243389285e8f62dafea5ee5312d5546879a90d02b0","scene":"res://.godot/imported/muddy_duck_tractors_station.glb-5eda2776ff1dfce1028a2a969febc603.scn","scene_sha":"25251757927f49e0f009514a1f32275ae18d8f174c3de98d526abbfd7630136f","uid":"uid://b6grnp5an5wxb","compact_sha":"a2f2468d3a52e32ea4a482859ca3e7ed37a74acf67d9da898fd71e595fbd139f"}
}
static func exact_file(path:String,digest:String,scope:Variant=null)->bool:
 return FileAccess.file_exists(path) and D.hash_file(path,scope)==digest

static func manifest_row_matches(path:String,manifest:Variant)->bool:
 if not EXTRA.has(path) or not manifest is Dictionary or manifest.get("schema")!=1 or manifest.get("origin")!=[477811.6840217991,480005.8051896143,23.0] or not manifest.get("models") is Array:return false
 var b:Dictionary=EXTRA[path]
 var count:=0
 for row:Variant in manifest.models:
  if not row is Dictionary:continue
  if row.get("id")!=b.id and row.get("path")!=path:continue
  count+=1
  if row.get("id")!=b.id or row.get("path")!=path:return false
  if path.begins_with("res://actual_assets/"):
   var m:Variant=row.get("metrics")
   if row.get("kind")!="authored_actual_recreation" or row.get("asset_sha256")!=b.raw or not m is Dictionary or m.get("sha256")!=b.raw or m.get("triangles")!=283884 or m.get("mesh_instances")!=12 or m.get("primitives")!=151 or m.get("materials")!=138:return false
  else:
   if row.get("sha256")!=b.raw or row.get("status")!="approximate_visual_only" or row.get("collision")!=false or row.get("ride_admitted")!=false or row.get("group")!="ride" or row.get("bounds_xz")!=[53.02450180053711,421.5615234375,64.28227996826172,434.6495666503906]:return false
 return count==1

static func exact_or_pack(path:String,digest:String,scope:Variant=null)->bool:
 # Only caller's exact known 23 paths are accepted; this helper does not extend global allowlists.
 if path.is_empty() or ".." in path or "\\" in path or "://" in path:return false
 if not (path.begins_with("actual_assets/") or path.begins_with("data/") or EXTRA.has("res://"+path) or "res://"+path==PARENT):return false
 var full:="res://"+path
 if digest.length()!=64:return false
 if FileAccess.file_exists(full):return exact_file(full,digest,scope)
 if full==PARENT:
  if digest!=PARENT_RAW or not exact_file(PARENT+".remap",PARENT_REMAP_SHA,scope) or not exact_file(PARENT_PACK,PARENT_PACK_SHA,scope):return false
  var cfg:=ConfigFile.new()
  return cfg.load(PARENT+".remap")==OK and cfg.get_section_keys("remap").size()==1 and cfg.get_value("remap","path","")==PARENT_PACK and ResourceLoader.exists(PARENT,"Script")
 if EXTRA.has(full):
  var b:Dictionary=EXTRA[full]
  if digest!=b.raw or FileAccess.file_exists(full+".remap") or not exact_file(full+".import",b.compact_sha,scope) or not exact_file(b.scene,b.scene_sha,scope):return false
  var cfg:=ConfigFile.new()
  if cfg.load(full+".import")!=OK or cfg.get_value("remap","importer","")!="scene" or cfg.get_value("remap","importer_version",0)!=1 or cfg.get_value("remap","type","")!="PackedScene" or cfg.get_value("remap","uid","")!=b.uid or cfg.get_value("remap","path","")!=b.scene:return false
  for k:String in cfg.get_section_keys("remap"):
   if k.begins_with("path."):return false
  if cfg.has_section_key("deps","source_file") and cfg.get_value("deps","source_file")!=full:return false
  if cfg.has_section_key("deps","dest_files") and cfg.get_value("deps","dest_files")!=[b.scene]:return false
  var mf:=AM if full.begins_with("res://actual_assets/") else SM
  var mf_sha:=AM_SHA if mf==AM else SM_SHA
  return exact_file(mf,mf_sha,scope) and manifest_row_matches(full,JSON.parse_string(FileAccess.get_file_as_string(mf))) and ResourceLoader.exists(full,"PackedScene")
 # Strict old six known model bindings only, not unknown missing raw fallback.
 return F.exact_or_pack(full,digest,AM_SHA,scope)
