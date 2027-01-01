extends RefCounted
## One synchronous immutable package map-open digest transaction. Actual SHA
## strings only, never acceptance verdicts. No static/global state.
var _actual:Dictionary={}
var _closed:=false
var logical_reads:=0
var physical_reads:=0

static func open_for_map(map_path:String)->RefCounted:
 if map_path!="res://data/park_map_data.json":return null
 # Production activation only Android exported template; desktop, editor and
 # loose source remain fresh. The caller also checks both exact sealed scenes.
 if not OS.has_feature("android") or not OS.has_feature("template") or OS.has_feature("editor"):return null
 var manifest:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 if not manifest is Dictionary or not manifest.get("models") is Array or manifest.models.size()!=12:return null
 for row:Variant in manifest.models:
  if not row is Dictionary or not row.get("path") is String:return null
  if FileAccess.file_exists(row.path):return null
 return load("res://scripts/route_digest_scope.gd").new()

static func hash_file(path:String,scope:Variant=null)->String:
 # Default null is exactly existing raw/source/individual-guide behavior.
 if scope==null:return FileAccess.get_sha256(path)
 return scope._digest(path)

func _digest(path:String)->String:
 if _closed:return ""
 if path.is_empty() or ".." in path or "\\" in path:return ""
 var canonical:=path
 if path.begins_with("actual_assets/") or path.begins_with("data/"):canonical="res://"+path
 if not canonical.begins_with("res://") or canonical.substr(6).begins_with("/") or "://" in canonical.substr(6):return ""
 logical_reads+=1
 if not _actual.has(canonical):
  physical_reads+=1
  _actual[canonical]=FileAccess.get_sha256(canonical) if FileAccess.file_exists(canonical) else ""
 return str(_actual[canonical])

func close()->void:
 _closed=true
 _actual.clear()
