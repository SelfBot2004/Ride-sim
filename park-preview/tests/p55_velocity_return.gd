extends SceneTree
## Game-art source visual continuity, not real ride dimensions, mechanics or operation.
const TRACK_SHA="056a80b99282893891b18439012acb83d3d7c2cfb8af7e3d664c1e86024967bc"
const STATION_SHA="67842a16c0cb6463f81f1b08b0ff69508ce84f4fa8f40f5b12866585a8485907"
const ROUTE_SHA="6b5f0d5ec9a67bf78ebe758821e8b76d6377c2fd4c9ca8d44353a6b24bf32355"
func _initialize()->void:call_deferred("run")
func point(a:Array,i:int)->Vector3:
 var p:Array=a[i].position_m
 return Vector3(p[0],p[1],p[2])
func run()->void:
 var manifest:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
 var track:Dictionary={};var station:Dictionary={}
 for r:Dictionary in manifest.models:
  if r.id=="velocity_track":track=r
  if r.id=="velocity_station":station=r
 assert(track.asset_sha256==TRACK_SHA and track.metrics.sha256==TRACK_SHA and track.metrics.triangles==412460 and track.metrics.primitives==24)
 assert(station.asset_sha256==STATION_SHA and station.metrics.sha256==STATION_SHA and station.metrics.triangles==497745 and station.metrics.primitives==87)
 assert(track.p55_return_visual_derivative.active_ring_count==32 and track.p55_return_visual_derivative.max_center_deflection_m<.022 and track.p55_return_visual_derivative.return_crown_vertices_matched==94 and not track.p55_return_visual_derivative.collision_changed)
 assert(station.p55_return_visual_derivative.edited_band_vertices==128 and not station.p55_return_visual_derivative.collision_changed)
 assert(track.p54_departure_visual_derivative.active_ring_count==41 and station.p54_departure_visual_derivative.edited_band_vertices==164)
 for r:Dictionary in [track,station]:
  if FileAccess.file_exists(r.path):assert(FileAccess.get_sha256(r.path)==r.asset_sha256)
 assert(FileAccess.get_sha256("res://data/velocity_source_route.json")==ROUTE_SHA)
 var d:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/velocity_source_route.json"));var a:Array=d.points
 assert(d.source_track_sha256==TRACK_SHA and a.size()==2606 and absf(d.length_m-659.07204001224)<.00001)
 assert(point(a,117).distance_to(Vector3(7.88917608603,2.36015362747,-8.98853523997))<.00001)
 assert(point(a,2577).distance_to(Vector3(-20.39731330349,2.57597453771,-5.47452425481))<.00001)
 assert(point(a,2592).distance_to(Vector3(-17.72475624084,2.53394079208,-2.94242238998))<.00001)
 var k:float=rad_to_deg((point(a,2577)-point(a,2576)).normalized().angle_to((point(a,2578)-point(a,2577)).normalized()))
 assert(k>4.3 and k<4.5 and point(a,0).distance_to(point(a,2605))<.00001)
 print("P55_VELOCITY_RETURN_PASS 32 ring frames; prior departure and fixed closure preserved; 94 original crown vertices follow same rail; local angle ",k," deg; no operating claim")
 quit()
