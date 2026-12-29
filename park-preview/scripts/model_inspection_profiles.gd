extends RefCounted
## Actual source-model camera profiles only; never access or operation guarantees.
const PROFILES := {
	"hub_f1": {"title":"FLAMINGO 1 / HUB","button":"INSPECT HUB","notice":"Model preview only • dimensions and public access unverified","camera_script":"res://scripts/hub_inspection.gd","models":["hub_f1"],"point":Vector2(-21.237,-70.592),"range_m":48.0},
	"cliff": {"title":"CLIFF HANGER • STATIC MODEL","button":"INSPECT CLIFF","notice":"Queue traversal on HOLD • no ride motion • dimensions/access unverified","camera_script":"res://scripts/cliff_inspection.gd","models":["cliff"],"point":Vector2(-42.8378434,-191.5755183),"range_m":30.0,"collision_node":"CliffAuthoredStaticCollision"},
	"velocity": {"title":"VELOCITY • STATIC MODEL","button":"INSPECT VELOCITY","notice":"Static model only • station access and ride motion on HOLD","camera_script":"res://scripts/velocity_inspection.gd","models":["velocity_station","velocity_train","velocity_track"],"point":Vector2(-92.9430173,-11.1844928),"range_m":55.0}
}
static func get_profile(id:String)->Dictionary:
	return PROFILES.get(id,{})
