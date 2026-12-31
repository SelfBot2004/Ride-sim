extends RefCounted
## Read-only visual track sampler from actual K33 rail mesh samples.
## Does not dispatch, move nodes, simulate forces, implement controls or approve
## motion. The source's physical dimensions and clearance remain HOLD.

const SOURCE_STATUS := "AUTHORED_VISUAL_CANDIDATE_TRACK_DIMENSIONAL_HOLD"
var points: PackedVector3Array
var stations: PackedFloat64Array
var orientations: Array[Quaternion] = []
var mounts: Dictionary = {}
var length_m: float = 0.0
var source_loaded: bool = false
const MotionAdmitted := false

func _vec(v: Array) -> Vector3:
	return Vector3(float(v[0]),float(v[1]),float(v[2]))

func _quat(v: Array) -> Quaternion:
	return Quaternion(float(v[0]),float(v[1]),float(v[2]),float(v[3]))

func load_authoring_data(track_path: String, coach_path: String) -> bool:
	source_loaded = false
	points.clear()
	stations.clear()
	orientations.clear()
	mounts.clear()
	length_m=0.0
	if not FileAccess.file_exists(track_path) or not FileAccess.file_exists(coach_path):
		return false
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(track_path))
	var c: Variant = JSON.parse_string(FileAccess.get_file_as_string(coach_path))
	if not d is Dictionary or not c is Dictionary:
		return false
	if d.get("status","")!=SOURCE_STATUS or c.get("scope","")!=SOURCE_STATUS or not d.get("closed",false):
		return false
	# Game-only source binding: the exact authored route remains tied to the admitted visual track.
	var route_track_sha: String = str(d.get("source_track_sha256",""))
	if route_track_sha.length()!=64:
		return false
	var mf: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary or not mf.get("models") is Array:
		return false
	var matching_track: int = 0
	for record: Variant in mf.models:
		if not record is Dictionary or record.get("id")!="velocity_track":
			continue
		if record.get("kind")!="authored_actual_recreation" or record.get("path")!="res://actual_assets/velocity_track.glb" or record.get("asset_sha256")!=route_track_sha or not record.get("metrics") is Dictionary or record.metrics.get("sha256")!=route_track_sha:
			return false
		matching_track+=1
	if matching_track!=1:
		return false
	var rows: Variant = d.get("points",[])
	if not rows is Array or rows.size()!=2606:
		return false
	for row: Variant in rows:
		if not row is Dictionary:
			return false
		var s := float(row.get("s_m",NAN))
		var pv: Array = row.get("position_m",[])
		var qv: Array = row.get("rotation_xyzw",[])
		if pv.size()!=3 or qv.size()!=4 or not is_finite(s) or (not stations.is_empty() and s<=stations[-1]):
			return false
		var p := _vec(pv)
		var q := _quat(qv)
		if not p.is_finite() or not q.is_finite() or absf(q.length()-1.0)>0.00001:
			return false
		points.append(p)
		stations.append(s)
		orientations.append(q.normalized())
	length_m=stations[-1]
	if stations[0]!=0.0 or length_m<=0.0 or points[0].distance_to(points[-1])>0.00001 or absf(orientations[0].dot(orientations[-1]))<0.999999:
		return false
	for row: Variant in c.get("coach_offsets",[]):
		if not row is Dictionary:
			return false
		var name := str(row.get("name",""))
		var arc := float(row.get("source_arc_m",NAN))
		var pv: Array = row.get("mount_offset_godot_local_m",[])
		var qv: Array = row.get("mount_rotation_godot_xyzw",[])
		if name.is_empty() or mounts.has(name) or not is_finite(arc) or arc<0.0 or arc>=length_m or pv.size()!=3 or qv.size()!=4:
			return false
		var p := _vec(pv)
		var q := _quat(qv)
		if not p.is_finite() or not q.is_finite() or absf(q.length()-1.0)>0.00001:
			return false
		mounts[name]={"arc_m":arc,"mount":Transform3D(Basis(q.normalized()),p)}
	if mounts.size()!=8:
		return false
	source_loaded=true
	return true

func sample_frame(arc_m: float) -> Transform3D:
	if not source_loaded or not is_finite(arc_m):
		return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
	var s := fposmod(arc_m,length_m)
	var lo:=0
	var hi:=stations.size()-1
	while hi-lo>1:
		var mid: int=(lo+hi)>>1
		if stations[mid]<=s:
			lo=mid
		else:
			hi=mid
	var t := clampf((s-stations[lo])/(stations[hi]-stations[lo]),0.0,1.0)
	var q := orientations[lo].slerp(orientations[hi],t).normalized()
	return Transform3D(Basis(q),points[lo].lerp(points[hi],t))

func sample_coach_pose(name: String, virtual_offset_m: float=0.0) -> Transform3D:
	if not mounts.has(name) or not is_finite(virtual_offset_m):
		return Transform3D(Basis.IDENTITY,Vector3(NAN,NAN,NAN))
	var row: Dictionary=mounts[name]
	return sample_frame(float(row.arc_m)+virtual_offset_m)*row.mount
