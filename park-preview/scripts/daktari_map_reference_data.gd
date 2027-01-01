extends RefCounted
## Read-only non-guide map overlay. No path/ride/admission/teleport API.
const DATA_PATH := "res://data/daktari_map_reference.json"
const DATA_SHA := "f675ae9371d7810d09cac61cc22b25a2e51f68a84c45fa04303c89d8158c8cff"
const BASE_MAP := "res://data/park_map_data.json"
const BASE_SHA := "104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c"
const ORIGIN := [477811.6840217991,480005.8051896143,23.0]
const STATIONS := [8149349361, 8149349367, 8149349362]
const CROSSINGS := [8148611600, 1997308146, 1997308276, 1997308111, 1997308101, 1997373421, 4814368376, 1997308269, 1997308201, 1997029923, 8148611576]

static func _point(raw:Variant,bounds:Rect2)->Vector2:
 if not raw is Array or raw.size()!=2:return Vector2.INF
 if not (raw[0] is float or raw[0] is int) or not (raw[1] is float or raw[1] is int):return Vector2.INF
 var p:=Vector2(float(raw[0]),float(raw[1]))
 return p if p.is_finite() and bounds.has_point(p) else Vector2.INF

static func verified(map_path:String,bounds:Rect2)->Dictionary:
 if map_path!=BASE_MAP or not FileAccess.file_exists(BASE_MAP) or not FileAccess.file_exists(DATA_PATH):return {}
 if FileAccess.get_sha256(BASE_MAP)!=BASE_SHA or FileAccess.get_sha256(DATA_PATH)!=DATA_SHA:return {}
 var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(DATA_PATH))
 if not d is Dictionary or d.get("schema")!=1 or d.get("role")!="mapped_railway_reference_only" or d.get("id")!="osm/way/189083572":return {}
 if d.get("origin")!=ORIGIN or d.get("source_map_sha256")!=BASE_SHA or d.get("source_way_id")!=189083572 or d.get("source_way_version")!=10:return {}
 var source_ids:Variant=d.get("source_node_ids")
 var raw:Variant=d.get("points")
 if not source_ids is Array or not raw is Array or source_ids.size()!=82 or raw.size()!=82 or source_ids[0]!=source_ids[-1]:return {}
 var points:=PackedVector2Array()
 var index:Dictionary={}
 for i:int in range(82):
  var p:=_point(raw[i],bounds)
  if not p.is_finite():return {}
  if i<81 and index.has(int(source_ids[i])):return {}
  if i>0 and p==points[-1]:return {}
  index[int(source_ids[i])]=i
  points.append(p)
 if points[0]!=points[-1]:return {}
 var stations:Array[Dictionary]=[]
 var crossings:=PackedVector2Array()
 var station_rows:Variant=d.get("stations")
 var crossing_rows:Variant=d.get("crossings")
 if not station_rows is Array or station_rows.size()!=3 or not crossing_rows is Array or crossing_rows.size()!=11:return {}
 for i:int in range(3):
  var r:Variant=station_rows[i]
  if not r is Dictionary or r.get("id")!=STATIONS[i] or not r.get("name") is String:return {}
  var p:=_point(r.get("point_xz"),bounds)
  if not p.is_finite():return {}
  stations.append({"point":p,"name":str(r.name)})
 for i:int in range(11):
  var r:Variant=crossing_rows[i]
  if not r is Dictionary or r.get("id")!=CROSSINGS[i] or not index.has(CROSSINGS[i]):return {}
  var p:=_point(r.get("point_xz"),bounds)
  if not p.is_finite() or p!=points[index[CROSSINGS[i]]]:return {}
  crossings.append(p)
 return {"points":points,"stations":stations,"crossings":crossings}
