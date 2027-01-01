extends CanvasLayer
## Optional non-modal guidance along the actual authored Navigator queue model.
## Guidance is purely a HUD; never moves the player, never creates physical
## geometry, and does not claim this is a verified real-world access route.
signal closed
const ORIGIN := [477811.6840217991,480005.8051896143,23.0]
const START_RADIUS := 1.5
const ROUTE_RADIUS := 1.05
const VERTICAL_TOL := 0.85
const LOOK_AHEAD_M := 1.0
var data_path := "res://data/navigator_guide_data.json"
var player: Node3D
var loader: Node
var world: Node
var opened := false
var _pending := false
var route_valid := false
var points := PackedVector3Array()
var stations := PackedFloat64Array()
var total_m := 0.0
var authored_m := 0.0
var booth := Vector3.INF
var phase := "WAITING"
var station_m := 0.0
var route_index := 0
var off_route := false
var last_pos := Vector3.INF
var _sample_clock := 0.0
var _asset_present := false
var _touches: Dictionary = {}
var _layout_view:=Vector2.ZERO
var _layout_safe:=Vector4.ZERO
var _layout_text_key:Array=[]
var _layout_line_key:Array=[]
var surface: Control
var card: Panel
var title_label: Label
var status_label: Label
var detail_label: Label
var progress_bar: ProgressBar
var close_button: Button
var arrow: DirectionArrow

class DirectionArrow extends Control:
	var heading := 0.0
	var active := true
	func _draw()->void:
		var centre:=size*0.5
		var r:=minf(size.x,size.y)*0.43
		draw_arc(centre,r,0.0,TAU,40,Color(0.39,0.62,0.61,0.9),1.5,true)
		if not active:return
		var q:=PackedVector2Array([Vector2(0,-r*0.83),Vector2(r*0.37,r*0.55),Vector2(0,r*0.32),Vector2(-r*0.37,r*0.55)])
		for i in range(q.size()):q[i]=centre+q[i].rotated(heading)
		draw_colored_polygon(q,Color(0.56,0.94,0.88))

func _ready()->void:
	layer=21
	_build()
	get_viewport().size_changed.connect(_layout_for_view)
	surface.hide();set_process(false);set_process_input(false)
	if _pending:_show_guide()

func open_guide(follow_player: Node3D, actual_loader: Node, park_world: Node = null)->void:
	player=follow_player;loader=actual_loader;world=park_world
	_pending=true
	if is_node_ready():_show_guide()

func _show_guide()->void:
	_pending=false
	opened=true
	_reset_tracking()
	_read_route()
	surface.show()
	if is_instance_valid(player) and player.has_method("register_touch_exclusion"):
		player.call("register_touch_exclusion",close_button)
	set_process(true);set_process_input(true)
	_layout_for_view()
	_update_live(0.0)
	_refresh_text_layout()

func close_guide()->void:
	if not opened:return
	opened=false
	surface.hide();set_process(false);set_process_input(false)
	_touches.clear()
	closed.emit()

func _reset_tracking()->void:
	phase="WAITING";station_m=0.0;route_index=0;off_route=false;last_pos=Vector3.INF

func _read_route()->void:
	route_valid=false;points.clear();stations.clear();total_m=0.0;authored_m=0.0;booth=Vector3.INF
	if not FileAccess.file_exists(data_path):return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(data_path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN or d.get("source_sections")!=333 or d.get("integrated_passed_sections")!=333 or d.get("proof_complete")!=true:return
	var raw:Variant=d.get("points")
	if not raw is Array or raw.size()!=334:return
	for v:Variant in raw:
		if not v is Array or v.size()!=3:return
		var p:=Vector3(float(v[0]),float(v[1]),float(v[2]))
		if not p.is_finite():return
		points.append(p)
	stations.append(0.0)
	for i in range(1,points.size()):
		var length:=points[i].distance_to(points[i-1])
		if length<=0.00001 or not is_finite(length):return
		total_m+=length;stations.append(total_m)
	authored_m=total_m-stations[1]
	if absf(total_m-float(d.get("guide_length_m",-1)))>0.002 or absf(authored_m-float(d.get("authored_queue_length_m",-1)))>0.002:return
	var b:Variant=d.get("booth_base_godot_m")
	if b is Array and b.size()==3:
		booth=Vector3(float(b[0]),float(b[1]),float(b[2]))
	route_valid=true

func _navigator_resident()->bool:
	if not is_instance_valid(loader):return false
	var resident:Variant=loader.get("loaded_model_ids")
	return resident is Array and resident.has("navigator")

func _operator_ready()->bool:
	return is_instance_valid(world) and world.has_method("operator_available") and bool(world.call("operator_available"))

func refresh_modal_visibility() -> void:
	if not is_instance_valid(surface):return
	surface.visible=opened and not _other_modal()
	if not surface.visible:_touches.clear()

func _process(delta:float)->void:
	if _other_modal():
		surface.hide();_sample_clock=0.0;_touches.clear()
		return
	if opened and not surface.visible:surface.show()
	_sample_clock+=delta
	if _sample_clock<0.10:return
	var dt:=_sample_clock
	_sample_clock=0.0
	_update_live(dt)
	if opened:_refresh_text_layout()

func _update_live(delta:float)->void:
	var present:=_navigator_resident()
	if not present and _asset_present:_reset_tracking()
	_asset_present=present
	if not route_valid:
		phase="UNAVAILABLE"
	elif not present:
		phase="STREAMING"
	elif is_instance_valid(player):
		if phase=="STREAMING":_reset_tracking()
		update_position(player.global_position,delta)
	_update_hud()

static func _horizontal(a:Vector3,b:Vector3)->float:
	return Vector2(a.x-b.x,a.z-b.z).length()

func _segment_for(s:float)->int:
	if stations.size()<2:return 0
	var lo:=0;var hi:=stations.size()-1
	while hi-lo>1:
		var mid:=(lo+hi)/2
		if stations[mid]<=s:lo=mid
		else:hi=mid
	return mini(lo,stations.size()-2)

func point_at(s:float)->Vector3:
	if points.size()<2:return Vector3.INF
	var t:=clampf(s,0.0,total_m)
	var i:=_segment_for(t)
	var fraction:float=(t-stations[i])/(stations[i+1]-stations[i])
	return points[i].lerp(points[i+1],fraction)

func _local_projection(p:Vector3,min_s:float,max_s:float)->Dictionary:
	var result:Dictionary={}
	var best:=INF
	var first:=_segment_for(min_s);var last:=_segment_for(max_s)
	for i in range(first,last+1):
		var a:=points[i];var b:=points[i+1];var d:=b-a
		var length:=stations[i+1]-stations[i]
		var min_t:=clampf((min_s-stations[i])/length,0.0,1.0)
		var max_t:=clampf((max_s-stations[i])/length,0.0,1.0)
		# Include height to reject spatial crossings on different ramp levels.
		var t:=clampf((p-a).dot(d)/d.length_squared(),min_t,max_t)
		var q:=a+d*t
		var horizontal:=_horizontal(p,q);var vertical:=absf(p.y-q.y)
		var station:=stations[i]+length*t
		# Near-ties favour the currently tracked station, not a later crossing.
		var score:=horizontal*horizontal+vertical*vertical*0.75+absf(station-station_m)*0.012
		if score<best:
			best=score;result={"station":station,"index":i,"horizontal":horizontal,"vertical":vertical}
	return result

## Pure observation update. Arc-length neighborhood is bounded by observed
## travel; a crossing several metres later cannot jump the progress cursor.
## A large discontinuity (e.g. map teleport or reset) clears the route cursor.
func update_position(pos:Vector3,delta:float)->void:
	if not route_valid or not pos.is_finite():return
	if not is_finite(delta) or delta<0.0:return
	if phase=="UNAVAILABLE" or phase=="STREAMING":_reset_tracking()
	if phase=="DECK":
		# End of verified gameplay path. Do not claim a new route to the booth.
		if _horizontal(pos,points[-1])>8.0:_reset_tracking()
		last_pos=pos
		return
	if phase=="WAITING":
		if _horizontal(pos,points[0])<=START_RADIUS and absf(pos.y-points[0].y)<=VERTICAL_TOL:
			phase="TRACKING";station_m=0.0;route_index=0;off_route=false
		last_pos=pos
		return
	var travelled:=pos.distance_to(last_pos) if last_pos.is_finite() else 0.0
	last_pos=pos
	if travelled>maxf(2.4,minf(4.0,delta*7.0+0.8)):
		_reset_tracking()
		last_pos=pos
		return
	# A stationary player cannot accumulate progress by repeated nearby overlap.
	var reach:=clampf(travelled*1.35+0.12,0.12,2.1)
	var low:=maxf(0.0,station_m-reach)
	var high:=minf(total_m,station_m+reach)
	var hit:=_local_projection(pos,low,high)
	if hit.is_empty() or hit.horizontal>ROUTE_RADIUS or hit.vertical>VERTICAL_TOL:
		off_route=true
		return
	off_route=false
	if travelled>0.015:
		station_m=float(hit.station);route_index=int(hit.index)
	if station_m>=total_m-0.65 and _horizontal(pos,points[-1])<=0.85 and absf(pos.y-points[-1].y)<=VERTICAL_TOL:
		station_m=total_m;route_index=points.size()-2;phase="DECK"
		off_route=false

func target_point()->Vector3:
	if not route_valid:return Vector3.INF
	match phase:
		"WAITING":return points[0]
		"TRACKING":return point_at(station_m if off_route else minf(total_m,station_m+LOOK_AHEAD_M))
		"DECK":return booth
	return Vector3.INF

static func heading_for(pos:Vector3,target:Vector3,yaw:float)->float:
	var d:=target-pos
	if Vector2(d.x,d.z).length_squared()<0.001:return 0.0
	var target_yaw:=atan2(-d.x,-d.z)
	return -wrapf(target_yaw-yaw,-PI,PI)

func snapshot()->Dictionary:
	return {"phase":phase,"station_m":station_m,"total_m":total_m,"route_index":route_index,"off_route":off_route,"target":target_point(),"route_valid":route_valid}

func _build()->void:
	surface=Control.new();surface.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(surface);surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card=Panel.new();card.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var skin:=StyleBoxFlat.new();skin.bg_color=Color(0.035,0.075,0.09,0.9);skin.border_color=Color(0.34,0.61,0.60,0.8);skin.set_border_width_all(1);skin.set_corner_radius_all(10);card.add_theme_stylebox_override("panel",skin);surface.add_child(card)
	title_label=_make_label(Color(0.89,0.98,0.97));title_label.text="NAVIGATOR QUEUE GUIDE"
	status_label=_make_label(Color(0.86,0.96,0.94))
	detail_label=_make_label(Color(0.73,0.84,0.83))
	progress_bar=ProgressBar.new();progress_bar.min_value=0;progress_bar.max_value=1;progress_bar.step=0;progress_bar.show_percentage=false;progress_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var track:=StyleBoxFlat.new();track.bg_color=Color(0.14,0.23,0.24);track.set_corner_radius_all(3)
	var fill:=track.duplicate() as StyleBoxFlat;fill.bg_color=Color(0.43,0.86,0.78)
	progress_bar.add_theme_stylebox_override("background",track);progress_bar.add_theme_stylebox_override("fill",fill);card.add_child(progress_bar)
	arrow=DirectionArrow.new();arrow.mouse_filter=Control.MOUSE_FILTER_IGNORE;card.add_child(arrow)
	close_button=Button.new();close_button.text="×";close_button.focus_mode=Control.FOCUS_NONE
	var button_skin:=StyleBoxFlat.new();button_skin.bg_color=Color(0.07,0.17,0.20);button_skin.border_color=Color(0.37,0.65,0.63);button_skin.set_border_width_all(1);button_skin.set_corner_radius_all(8)
	close_button.add_theme_stylebox_override("normal",button_skin);close_button.add_theme_stylebox_override("hover",button_skin);close_button.add_theme_stylebox_override("pressed",button_skin)
	close_button.pressed.connect(close_guide);card.add_child(close_button)

func _make_label(tint:Color)->Label:
	var l:=Label.new();l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_color_override("font_color",tint);card.add_child(l);return l

func _update_hud()->void:
	var target:=target_point()
	arrow.active=target.is_finite() and is_instance_valid(player)
	if arrow.active:arrow.heading=heading_for(player.global_position,target,player.global_rotation.y)
	progress_bar.value=clampf(station_m/total_m,0.0,1.0) if total_m>0 else 0.0
	match phase:
		"UNAVAILABLE":status_label.text="Source guide unavailable";detail_label.text="No route generated."
		"STREAMING":status_label.text="Waiting for Navigator model";detail_label.text="Guide starts when the actual asset loads."
		"WAITING":
			status_label.text="Go to queue approach"
			detail_label.text="Game route only • real access unverified"
		"TRACKING":
			status_label.text=("Return to queue line" if off_route else "Follow queue route")
			detail_label.text="%.1f / %.1f m • game guide" % [station_m,total_m]
		"DECK":
			status_label.text="Deck reached • tap OPERATOR" if _operator_ready() else "Deck reached • booth nearby"
			detail_label.text="Game route ends here • not public access"
			if _operator_ready():arrow.active=false
	arrow.queue_redraw()

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
	if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var ratio:=view/screen
	return Vector4(clampf(safe.position.x*ratio.x,0,view.x*0.32),clampf(safe.position.y*ratio.y,0,view.y*0.32),clampf((screen.x-safe.end.x)*ratio.x,0,view.x*0.32),clampf((screen.y-safe.end.y)*ratio.y,0,view.y*0.32))

func _layout_for_view()->void:
	if not is_instance_valid(surface):return
	var v:=get_viewport().get_visible_rect().size
	if v.x<160 or v.y<160:v=Vector2(1280,720)
	layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func _layout_text_state()->Array:
	return [title_label.text,status_label.text,detail_label.text]

func _layout_line_state()->Array:
	return [title_label.get_line_count(),status_label.get_line_count(),detail_label.get_line_count()]

# Numeric distance changes need no relayout unless the wrapped line count
# changes. Called on existing 10Hz guide updates, not every render frame.
func _refresh_text_layout()->void:
	var text:=_layout_text_state()
	if text==_layout_text_key:return
	if _layout_view.x>0.0 and _layout_line_state()!=_layout_line_key:
		layout_for(_layout_view,_layout_safe)
	else:_layout_text_key=text

func _measured_label_height(l:Label,width:float,fs:int)->float:
	l.add_theme_font_size_override("font_size",fs)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size=Vector2(width,1.0)
	var lines:=maxi(1,l.get_line_count())
	var h:=ceilf(l.get_theme_font("font").get_height(fs)*lines+float(l.get_theme_constant("line_spacing"))*maxi(0,lines-1))+2.0
	l.size=Vector2(width,h)
	return h

func layout_for(view:Vector2,safe:Vector4)->void:
	var prior_close:=Rect2(card.position+close_button.position,close_button.size)
	var changed_view:=_layout_view!=view or _layout_safe!=safe
	_layout_view=view;_layout_safe=safe
	var scale:=clampf(minf(view.x,view.y)/720.0,0.68,1.2)
	var pad:=maxf(6.0,9.0*scale)
	var usable:=view.x-safe.x-safe.z-2*pad
	var w:=minf(usable,410.0*scale)
	# Landscape keeps upper left park info and upper right operator button free.
	# Narrow/portrait places the guide below the park-info band.
	var left:=safe.x+pad+(usable-w)*0.5
	var overlap_info:=left<safe.x+2*pad+360.0*scale
	var y:=safe.y+pad+(105.0*scale if overlap_info or view.x/view.y<=1.4 else 0.0)
	var arrow_w:=maxf(42.0,54.0*scale);var close_w:=48.0
	close_button.position=Vector2(w-pad-close_w,pad);close_button.size=Vector2(close_w,48.0);close_button.add_theme_font_size_override("font_size",26)
	var x0:=2*pad+arrow_w
	var tw:=maxf(1.0,w-x0-close_w-2*pad)
	title_label.position=Vector2(x0,pad)
	var title_h:=_measured_label_height(title_label,tw,maxi(11,roundi(14*scale)))
	status_label.position=Vector2(x0,pad+title_h)
	var status_h:=_measured_label_height(status_label,tw,maxi(11,roundi(14*scale)))
	detail_label.position=Vector2(x0,maxf(status_label.position.y+status_h,close_button.position.y+close_button.size.y+2.0))
	var detail_h:=_measured_label_height(detail_label,maxf(1.0,w-x0-pad),maxi(10,roundi(12*scale)))
	var h:=maxf(maxf(85.0,96.0*scale),detail_label.position.y+detail_h+2.0*pad+6.0)
	card.position=Vector2(left,y);card.size=Vector2(w,h)
	arrow.position=Vector2(pad,(h-arrow_w)*0.5);arrow.size=Vector2(arrow_w,arrow_w)
	progress_bar.position=Vector2(x0,h-pad-6);progress_bar.size=Vector2(w-x0-pad,6)
	if changed_view or prior_close!=Rect2(card.position+close_button.position,close_button.size):_touches.clear()
	_layout_text_key=_layout_text_state();_layout_line_key=_layout_line_state()

func _other_modal()->bool:
	return is_instance_valid(player) and (player.get("operator_modal")==true or player.get("park_map_modal")==true or player.get("map_open")==true)

func _input(event:InputEvent)->void:
	if not opened or _other_modal():return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled and close_button.get_global_rect().has_point(event.position):
			_touches[event.index]=true;get_viewport().set_input_as_handled()
		elif not event.pressed and _touches.has(event.index):
			_touches.erase(event.index)
			if not event.canceled and close_button.get_global_rect().has_point(event.position):close_guide()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.device==InputEvent.DEVICE_ID_EMULATION and close_button.get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		close_guide();get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened and not _other_modal():
		# A map or the player's earlier Back handler may have already consumed this broadcast.
		if is_instance_valid(world) and world.has_method("claim_android_back") and not bool(world.call("claim_android_back")):return
		close_guide()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:_touches.clear()
