extends CanvasLayer
## North-up map of the existing authored-model preview, historical EA DTM and
## reprojected OSM geometry. No implied surveyed ride shape or public access.
signal closed

const ORIGIN := [477811.6840217991,480005.8051896143,23.0]
var data_path := "res://data/park_map_data.json"
var relief_path := "res://data/park_map_relief.png"
var loader: Node
var terrain: Node
var player: Node
var entrance := Vector3.INF
var opened := false
var _pending := false
var _refresh_clock := 0.0
var surface: Control
var canvas: MapCanvas
var header: Label
var progress: Label
var status: Label
var detail: Label
var legend: Label
var close_button: Button
var travel_button: Button
var toolbar: Array[Button] = []
var candidates: Array[Dictionary] = []
var ride_rows: Array[Dictionary] = []
var route_rows: Array[Dictionary] = []
var selected := ""
var selected_ride := ""
var message := ""
var map_data: Dictionary = {}
var available_ids: Array[String] = []
var loaded_ids: Array[String] = []
var missing_ids: Array[String] = []
var touch_buttons: Dictionary = {}
var map_touches: Dictionary = {}
var touch_origins: Dictionary = {}
var touch_moved := false
var mouse_down := false
var mouse_moved := false
var mouse_origin := Vector2.ZERO

class MapCanvas extends Control:
	var bounds := Rect2(-400,-392,960,992)
	var valid := false
	var centre := Vector2.ZERO
	var zoom := 1.0
	var scale_px := 1.0
	var relief: Texture2D
	var paths: Array[Dictionary] = []
	var buildings: Array[Dictionary] = []
	var rides: Array[Dictionary] = []
	var viewpoints: Array[Dictionary] = []
	var extents: Array[Dictionary] = []
	var authored_routes: Array[Dictionary] = []
	var selected := ""
	var selected_ride := ""
	var player_xz := Vector2.INF
	func fit() -> void:
		centre = bounds.get_center()
		zoom = 1.0
		recompute()
	func recompute() -> void:
		scale_px = maxf(0.0001,minf(size.x/bounds.size.x,size.y/bounds.size.y)*0.94*zoom)
		var half := size/(2.0*scale_px)
		var bx0 := bounds.position.x+half.x; var bx1 := bounds.end.x-half.x
		var bz0 := bounds.position.y+half.y; var bz1 := bounds.end.y-half.y
		centre.x = clampf(centre.x,bx0,bx1) if bx0<=bx1 else bounds.get_center().x
		centre.y = clampf(centre.y,bz0,bz1) if bz0<=bz1 else bounds.get_center().y
		queue_redraw()
	func screen_from_world(p: Vector2) -> Vector2:
		return size*0.5+(p-centre)*scale_px
	func world_from_screen(p: Vector2) -> Vector2:
		return centre+(p-size*0.5)/scale_px
	func pan(delta: Vector2) -> void:
		centre -= delta/scale_px
		recompute()
	func zoom_at(factor: float, p: Vector2) -> void:
		if not is_finite(factor) or factor<=0.0:
			return
		var before := world_from_screen(p)
		zoom = clampf(zoom*factor,1.0,10.0)
		recompute()
		centre += before-world_from_screen(p)
		recompute()
	func _screen_points(p: PackedVector2Array) -> PackedVector2Array:
		var q := PackedVector2Array()
		q.resize(p.size())
		for i in range(p.size()):
			q[i]=screen_from_world(p[i])
		return q
	func _outline(p: PackedVector2Array, tint: Color, width: float, closed: bool = false) -> void:
		if p.size()<2: return
		var q:=_screen_points(p)
		if closed and q[0]!=q[-1]:q.append(q[0])
		draw_polyline(q,tint,width,true)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.055,0.08,0.09))
		if not valid:
			draw_string(ThemeDB.fallback_font,Vector2(16,28),"Map source unavailable",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
			return
		var dr := Rect2(screen_from_world(bounds.position),bounds.size*scale_px)
		if relief!=null:draw_texture_rect(relief,dr,false)
		draw_rect(dr,Color(0.58,0.67,0.65),false,1.5)
		for line in paths:
			_outline(line.points,Color(0.78,0.77,0.60,0.82) if line.kind=="customer_path" else Color(0.62,0.65,0.63,0.70),1.25)
		for b in buildings:
			_outline(b.points,Color(0.69,0.73,0.72,0.7),1.0,true)
		for r in rides:
			var tint := Color(0.52,0.59,0.58,0.85)
			if r.get("available",false):tint=Color(0.87,0.67,0.31)
			if r.get("loaded",false):tint=Color(0.38,0.91,0.85)
			if r.id==selected_ride:tint=Color(1.0,0.94,0.60)
			_outline(r.points,tint,2.2 if r.id==selected_ride else 1.5,true)
		for route in authored_routes:
			_outline(route.points,Color(0.45,0.96,0.96,0.92),2.5)
		for e in extents:
			var r:Rect2=e.rect
			var box:=Rect2(screen_from_world(r.position),r.size*scale_px)
			draw_rect(box,Color(0.36,0.85,0.76,0.22) if e.loaded else Color(0.81,0.59,0.27,0.19),false,1.0)
		var font:=ThemeDB.fallback_font
		for v in viewpoints:
			var pos:=screen_from_world(v.point)
			if not Rect2(Vector2.ZERO,size).grow(24).has_point(pos):continue
			var active:bool=v.get("available",false)
			var tint:=Color(0.36,0.90,0.83) if v.get("loaded",false) else Color(0.97,0.75,0.38)
			if v.id=="entrance":tint=Color(0.80,0.91,1.0)
			if not active:continue
			draw_circle(pos,6.0,tint)
			draw_arc(pos,10.0,0.0,TAU,32,Color(0.04,0.10,0.11),3.0,true)
			if v.id==selected:draw_arc(pos,15.0,0.0,TAU,32,Color.WHITE,2.0,true)
			draw_string(font,pos+Vector2(12,-8),str(v.name),HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(0.96,0.99,0.96))
		if player_xz.is_finite():
			var pos:=screen_from_world(player_xz)
			draw_circle(pos,7.0,Color(0.51,0.76,1.0))
			draw_arc(pos,8.0,0,TAU,24,Color.WHITE,1.2,true)
		# North up and a real map-scale ruler.
		draw_string(font,Vector2(12,22),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
		var metres := 100.0 if scale_px<0.85 else (50.0 if scale_px<2.5 else 10.0)
		var length := metres*scale_px
		var start := Vector2(12,maxf(26,size.y-24))
		draw_line(start,start+Vector2(length,0),Color.WHITE,2.0)
		draw_line(start-Vector2(0,4),start+Vector2(0,4),Color.WHITE,2.0)
		draw_line(start+Vector2(length,-4),start+Vector2(length,4),Color.WHITE,2.0)
		draw_string(font,start+Vector2(0,17),"%dm" % roundi(metres),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color.WHITE)

func _ready() -> void:
	layer=29
	_build()
	get_viewport().size_changed.connect(_layout_for_view)
	surface.hide()
	set_process(false)
	set_process_input(false)
	if _pending:_show_panel()

func open_panel(actual_loader: Node, ground: Node, modal_player: Node, entry: Vector3) -> void:
	loader=actual_loader;terrain=ground;player=modal_player;entrance=entry
	_pending=true
	if is_node_ready():_show_panel()

func _show_panel() -> void:
	_pending=false
	opened=true
	selected=""; selected_ride=""; message=""
	touch_buttons.clear();map_touches.clear();touch_origins.clear()
	surface.show()
	if is_instance_valid(player):
		if player.has_method("register_touch_exclusion"):player.call("register_touch_exclusion",surface)
		if player.has_method("set_park_map_modal"):player.call("set_park_map_modal",true)
		elif player.has_method("set_operator_modal"):player.call("set_operator_modal",true)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	set_process(true);set_process_input(true)
	_read_map()
	_refresh_models()
	_layout_for_view()
	canvas.fit()
	_focus_model_views()

func close_panel() -> void:
	if not opened:return
	opened=false
	surface.hide()
	set_process(false);set_process_input(false)
	touch_buttons.clear();map_touches.clear();touch_origins.clear()
	_release_player()
	closed.emit()

func _release_player() -> void:
	if is_instance_valid(player):
		if player.has_method("set_park_map_modal"):player.call("set_park_map_modal",false)
		elif player.has_method("set_operator_modal"):player.call("set_operator_modal",false)
func _exit_tree() -> void:
	if opened:_release_player()

func _process(delta: float) -> void:
	_refresh_clock+=delta
	if _refresh_clock>=0.5:
		_refresh_clock=0.0
		_refresh_models()

func _build() -> void:
	surface=Control.new();surface.mouse_filter=Control.MOUSE_FILTER_STOP
	add_child(surface);surface.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg:=ColorRect.new();bg.color=Color(0.035,0.065,0.075);bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
	surface.add_child(bg);bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	header=_label(Color(0.93,0.99,1.0))
	progress=_label(Color(0.76,0.88,0.87))
	legend=_label(Color(0.81,0.88,0.84))
	status=_label(Color(0.97,0.88,0.65))
	detail=_label(Color(0.74,0.84,0.85))
	canvas=MapCanvas.new();canvas.name="ScaledMap";canvas.clip_contents=true;canvas.mouse_filter=Control.MOUSE_FILTER_STOP
	surface.add_child(canvas)
	close_button=_button("BACK",close_panel)
	toolbar=[_button("−",_zoom_button.bind(0.75)),_button("+",_zoom_button.bind(1.333333)),_button("FIT",_fit),_button("NEXT VIEW",_next_view)]
	travel_button=_button("GO TO VIEW",_travel)
	toolbar.append(travel_button)
	travel_button.disabled=true

func _label(tint: Color) -> Label:
	var l:=Label.new();l.clip_text=true;l.mouse_filter=Control.MOUSE_FILTER_IGNORE;l.add_theme_color_override("font_color",tint);surface.add_child(l);return l
func _button(caption: String,callback: Callable) -> Button:
	var b:=Button.new();b.text=caption;b.clip_text=true;b.focus_mode=Control.FOCUS_NONE
	var normal:=StyleBoxFlat.new();normal.bg_color=Color(0.07,0.17,0.20);normal.border_color=Color(0.43,0.68,0.67);normal.set_border_width_all(1);normal.set_corner_radius_all(10)
	var pressed:=normal.duplicate() as StyleBoxFlat;pressed.bg_color=Color(0.14,0.36,0.39)
	var disabled:=normal.duplicate() as StyleBoxFlat;disabled.bg_color=Color(0.06,0.09,0.11);disabled.border_color=Color(0.19,0.23,0.25)
	b.add_theme_stylebox_override("normal",normal);b.add_theme_stylebox_override("pressed",pressed);b.add_theme_stylebox_override("hover",pressed);b.add_theme_stylebox_override("disabled",disabled)
	b.pressed.connect(callback);surface.add_child(b);return b

func _load_geometry(rows: Variant) -> Array[Dictionary]:
	var out:Array[Dictionary]=[]
	if not rows is Array:return out
	for raw:Variant in rows:
		if not raw is Dictionary or not raw.get("points") is Array:continue
		var points:=PackedVector2Array()
		for v:Variant in raw.points:
			if v is Array and v.size()==2:
				var p:=Vector2(float(v[0]),float(v[1]))
				if p.is_finite():points.append(p)
		if points.size()<2:continue
		var row:Dictionary=raw.duplicate()
		row.points=points;out.append(row)
	return out

func _read_map() -> void:
	map_data={}
	candidates.clear();ride_rows.clear();route_rows.clear()
	canvas.paths.clear();canvas.buildings.clear();canvas.rides.clear();canvas.relief=null;canvas.valid=false
	if not FileAccess.file_exists(data_path):message="Map source data not available.";return
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(data_path))
	if not parsed is Dictionary or parsed.get("schema")!=1 or parsed.get("origin")!=ORIGIN:
		message="Map coordinate metadata invalid.";return
	var box:Variant=parsed.get("bounds_xz")
	if not box is Array or box.size()!=4:message="Map bounds invalid.";return
	var r:=Rect2(float(box[0]),float(box[1]),float(box[2])-float(box[0]),float(box[3])-float(box[1]))
	if not r.position.is_finite() or not r.size.is_finite() or r.size.x<=0 or r.size.y<=0:message="Map bounds invalid.";return
	map_data=parsed
	canvas.bounds=r
	canvas.valid=true
	canvas.paths=_load_geometry(parsed.get("paths",[]))
	canvas.buildings=_load_geometry(parsed.get("buildings",[]))
	ride_rows=_load_geometry(parsed.get("rides",[]))
	route_rows=_load_geometry(parsed.get("authored_routes",[]))
	if ResourceLoader.exists(relief_path):canvas.relief=load(relief_path) as Texture2D
	elif FileAccess.file_exists(relief_path):
		var image:=Image.load_from_file(relief_path)
		if image!=null and not image.is_empty():canvas.relief=ImageTexture.create_from_image(image)
	if entrance.is_finite() and r.has_point(Vector2(entrance.x,entrance.z)):
		candidates.append({"id":"entrance","name":"Entrance spawn","point":Vector2(entrance.x,entrance.z),"look":Vector2.INF,"required_models":[],"source_id":"Existing game spawn","source_access":"unverified","accuracy":"Existing entrance gameplay spawn; real access unverified."})
	for row:Variant in parsed.get("candidates",[]):
		if not row is Dictionary or not row.get("point_xz") is Array or row.point_xz.size()!=2 or not row.get("look_xz") is Array or row.look_xz.size()!=2:continue
		var p:=Vector2(float(row.point_xz[0]),float(row.point_xz[1]));var look:=Vector2(float(row.look_xz[0]),float(row.look_xz[1]))
		if not p.is_finite() or not look.is_finite() or not r.has_point(p):continue
		var v:Dictionary=row.duplicate();v.point=p;v.look=look;candidates.append(v)

func _refresh_models() -> void:
	available_ids.clear();loaded_ids.clear();missing_ids.clear()
	canvas.extents.clear()
	var records:Array=[]
	if is_instance_valid(loader):
		var raw:Variant=loader.get("records")
		if raw is Array:records=raw
		for v:Variant in loader.get("loaded_model_ids") if loader.get("loaded_model_ids") is Array else []:loaded_ids.append(str(v))
		for v:Variant in loader.get("missing_model_ids") if loader.get("missing_model_ids") is Array else []:missing_ids.append(str(v))
	for row:Variant in records:
		if not row is Dictionary or row.get("kind")!="authored_actual_recreation":continue
		var id:=str(row.get("id",""))
		if id.is_empty() or missing_ids.has(id) or available_ids.has(id):continue
		available_ids.append(id)
		if id not in ["navigator","cliff","velocity_track","velocity_station","hub_f1"]:continue
		var b:Variant=row.get("bounds_xz",[])
		if b is Array and b.size()==4:
			var rect:=Rect2(float(b[0]),float(b[1]),float(b[2])-float(b[0]),float(b[3])-float(b[1]))
			if rect.position.is_finite() and rect.size.is_finite() and rect.size.x>0 and rect.size.y>0:canvas.extents.append({"rect":rect,"loaded":loaded_ids.has(id)})
	for v in candidates:
		var ok:=true;var resident:=true
		for id:Variant in v.get("required_models",[]):
			ok=ok and available_ids.has(str(id));resident=resident and loaded_ids.has(str(id))
		v.available=ok and _ground(v.point)!=INF
		v.loaded=ok and resident and v.id!="entrance"
	for row in ride_rows:
		row.available=false;row.loaded=false
		for v in candidates:
			if v.get("ride_id","")==row.id:
				row.available=v.available;row.loaded=v.loaded;break
	canvas.rides=ride_rows;canvas.viewpoints=candidates
	canvas.authored_routes.clear()
	for route in route_rows:
		if available_ids.has(str(route.get("required_model",""))):canvas.authored_routes.append(route)
	var resident_count:=0
	for id in available_ids:
		if loaded_ids.has(id):resident_count+=1
	progress.text="Models: %d loaded / %d available  •  %d not resident  •  %d missing" % [resident_count,available_ids.size(),available_ids.size()-resident_count,missing_ids.size()]
	if is_instance_valid(player) and player is Node3D:canvas.player_xz=Vector2(player.global_position.x,player.global_position.z)
	canvas.selected=selected;canvas.selected_ride=selected_ride
	canvas.queue_redraw()
	_update_selection()

func _ground(p:Vector2)->float:
	if not is_instance_valid(terrain) or not terrain.has_method("height_at"):return INF
	var h:=float(terrain.call("height_at",p.x,p.y))
	return h if is_finite(h) else INF

func _selected_candidate() -> Dictionary:
	for v in candidates:
		if v.id==selected:return v
	return {}

func _can_inspect_hub(v:Dictionary)->bool:
	if v.get("id","")!="hub_f1" or not is_instance_valid(player):return false
	var park:=player.get_parent()
	return is_instance_valid(park) and park.has_method("hub_inspection_available") and bool(park.call("hub_inspection_available"))

func _update_selection() -> void:
	var v:=_selected_candidate()
	travel_button.text="INSPECT HUB" if _can_inspect_hub(v) else "GO TO VIEW"
	travel_button.disabled=v.is_empty() or not v.get("available",false) or not is_instance_valid(player) or not player.has_method("teleport_destination")
	if not message.is_empty():status.text=message
	elif not v.is_empty():status.text=v.name+(" • entrance" if v.id=="entrance" else (" • loaded" if v.loaded else (" • will stream nearby" if v.available else " • model unavailable")))
	elif not selected_ride.is_empty():
		var row:Dictionary={}
		for r in ride_rows:
			if r.id==selected_ride:row=r;break
		status.text=str(row.get("name","Mapped attraction"))+" • mapped outline only; no game destination"
	else:status.text="Tap an actual viewpoint or mapped ride outline"
	detail.text=str(v.get("source_id",""))+" • game viewpoint; public access unverified" if not v.is_empty() else "Pan with one finger • pinch or use + / − • no verified pedestrian routes"
	canvas.selected=selected;canvas.selected_ride=selected_ride
	canvas.queue_redraw()

func _select_at(p:Vector2) -> void:
	message=""
	var best:Dictionary={};var d:=25.0
	for v in candidates:
		if not v.get("available",false):continue
		var distance:=canvas.screen_from_world(v.point).distance_to(p)
		if distance<d:d=distance;best=v
	if not best.is_empty():
		selected=best.id;selected_ride=best.get("ride_id","")
	else:
		selected="";selected_ride=""
		var world_point:=canvas.world_from_screen(p)
		for r in ride_rows:
			if Geometry2D.is_point_in_polygon(world_point,r.points):
				selected_ride=r.id
				for v in candidates:
					if v.get("ride_id","")==r.id and v.available:selected=v.id;break
				break
	_update_selection()

func _next_view() -> void:
	var valid:Array[Dictionary]=[]
	for v in candidates:
		if v.get("available",false):valid.append(v)
	if valid.is_empty():message="No valid game viewpoints available.";_update_selection();return
	var index:=-1
	for i in range(valid.size()):
		if valid[i].id==selected:index=i;break
	var v:Dictionary=valid[(index+1)%valid.size()]
	selected=v.id;selected_ride=v.get("ride_id","");message=""
	canvas.centre=v.point;canvas.zoom=maxf(canvas.zoom,2.0);canvas.recompute();_update_selection()

func _travel() -> void:
	_refresh_models()
	var v:=_selected_candidate()
	if _can_inspect_hub(v):
		var park:=player.get_parent()
		if park.has_method("request_hub_inspection") and bool(park.call("request_hub_inspection")):return
		message="Hub inspection is currently unavailable."
		_update_selection()
		return
	if v.is_empty() or not v.get("available",false) or not is_instance_valid(player):message="Viewpoint currently unavailable.";_update_selection();return
	var h:=_ground(v.point)
	if h==INF or not bool(player.call("teleport_destination",Vector3(v.point.x,h,v.point.y))):message="Viewpoint could not be reached in this preview.";_update_selection();return
	if player is Node3D and v.look.is_finite():
		var d:Vector2=v.look-v.point
		if d.length_squared()>0.01:player.rotation.y=atan2(-d.x,-d.y)
	close_panel()
	# Only the actual measured-in-game Navigator queue receives guidance. Other
	# mapped destinations never acquire synthetic navigation lines.
	var park:=player.get_parent()
	if is_instance_valid(park):
		if park.has_method("record_visit_checkpoint"):park.call("record_visit_checkpoint",str(v.id))
		if v.id=="navigator" and park.has_method("request_navigator_guide"):park.call("request_navigator_guide")
		elif park.has_method("close_navigator_guide"):park.call("close_navigator_guide")

## Initial view focuses the available authored destination cluster. FIT retains
## the complete source DTM extent, so both detailed and park-wide views exist.
func _focus_model_views() -> void:
	var low:=Vector2.INF
	var high:=-Vector2.INF
	var count:=0
	for v in candidates:
		if not v.available:continue
		low=low.min(v.point);high=high.max(v.point);count+=1
	if count<2:return
	var extent:=high-low+Vector2(100,100)
	var fit_scale:=maxf(0.0001,minf(canvas.size.x/canvas.bounds.size.x,canvas.size.y/canvas.bounds.size.y)*0.94)
	var target_scale:=minf(canvas.size.x/extent.x,canvas.size.y/extent.y)*0.9
	canvas.centre=(low+high)*0.5
	canvas.zoom=clampf(target_scale/fit_scale,1.0,4.0)
	canvas.recompute()

func _fit()->void:canvas.fit()
func _zoom_button(factor:float)->void:canvas.zoom_at(factor,canvas.size*0.5)

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
	if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var ratio:=view/screen
	return Vector4(clampf(safe.position.x*ratio.x,0,view.x*0.32),clampf(safe.position.y*ratio.y,0,view.y*0.32),clampf((screen.x-safe.end.x)*ratio.x,0,view.x*0.32),clampf((screen.y-safe.end.y)*ratio.y,0,view.y*0.32))

func _layout_for_view()->void:
	if not is_instance_valid(surface):return
	var v:=get_viewport().get_visible_rect().size
	if v.x<160 or v.y<160:v=Vector2(1280,720)
	layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

func layout_for(view:Vector2,safe:Vector4)->void:
	var scale:=clampf(minf(view.x,view.y)/720.0,0.68,1.3)
	var pad:=maxf(8.0,12.0*scale);var gap:=maxf(4.0,6.0*scale)
	var x:=safe.x+pad;var y:=safe.y+pad;var w:=maxf(1.0,view.x-safe.x-safe.z-2*pad)
	var bottom:=view.y-safe.w-pad
	var bh:=maxf(48.0,53.0*scale)
	var close_w:=maxf(68.0,90.0*scale)
	close_button.position=Vector2(x+w-close_w,y);close_button.size=Vector2(close_w,bh)
	close_button.add_theme_font_size_override("font_size",maxi(12,roundi(16*scale)))
	header.text="PARK MAP  •  NORTH UP";header.position=Vector2(x,y);header.size=Vector2(w-close_w-gap,roundi(25*scale));header.add_theme_font_size_override("font_size",roundi(20*scale))
	progress.position=Vector2(x,y+roundi(26*scale));progress.size=Vector2(w-close_w-gap,roundi(38*scale));progress.add_theme_font_size_override("font_size",maxi(11,roundi(13*scale)));progress.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var bar_y:=bottom-bh
	var each:float=(w-4*gap)/5.0
	for i in range(toolbar.size()):
		var b:=toolbar[i];b.position=Vector2(x+i*(each+gap),bar_y);b.size=Vector2(each,bh);b.add_theme_font_size_override("font_size",maxi(11,roundi(16*scale if each>100 else 13*scale)))
	var detail_h:=maxf(27.0,34.0*scale)
	var status_h:=maxf(22.0,26.0*scale)
	var legend_h:=maxf(30.0,36.0*scale)
	detail.position=Vector2(x,bar_y-gap-detail_h);detail.size=Vector2(w,detail_h);detail.add_theme_font_size_override("font_size",maxi(11,roundi(13*scale)));detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	status.position=Vector2(x,detail.position.y-gap-status_h);status.size=Vector2(w,status_h);status.add_theme_font_size_override("font_size",maxi(13,roundi(17*scale)))
	legend.text="Cyan: loaded/authored route • Amber: model available • Grey: mapped only • Box: model extent\n© OpenStreetMap contributors (ODbL) • EA LiDAR 2021 (OGL)"
	legend.position=Vector2(x,status.position.y-gap-legend_h);legend.size=Vector2(w,legend_h);legend.add_theme_font_size_override("font_size",maxi(11,roundi(12*scale)));legend.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var map_top:=y+maxf(bh,roundi(63*scale))+gap
	canvas.position=Vector2(x,map_top);canvas.size=Vector2(w,maxf(70.0,legend.position.y-gap-map_top))
	canvas.recompute()

func _button_at(p:Vector2)->Button:
	for b:Button in toolbar+[close_button]:
		if not b.disabled and b.get_global_rect().has_point(p):return b
	return null

func _input(event:InputEvent)->void:
	if not opened:return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			var b:=_button_at(event.position)
			if b!=null:touch_buttons[event.index]=b
			elif canvas.get_global_rect().has_point(event.position):
				if map_touches.is_empty():touch_moved=false
				map_touches[event.index]=event.position-canvas.position;touch_origins[event.index]=map_touches[event.index]
				if map_touches.size()>1:touch_moved=true
		else:
			if touch_buttons.has(event.index):
				var b:Button=touch_buttons[event.index];touch_buttons.erase(event.index)
				if not event.canceled and not b.disabled and b.get_global_rect().has_point(event.position):b.pressed.emit()
			elif map_touches.has(event.index):
				if not event.canceled and not touch_moved and map_touches.size()==1:_select_at(event.position-canvas.position)
				map_touches.erase(event.index);touch_origins.erase(event.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if map_touches.has(event.index):
			var p:Vector2=event.position-canvas.position
			var old:Vector2=map_touches[event.index]
			if map_touches.size()>=2:
				var other:=Vector2.ZERO
				for k in map_touches.keys():
					if k!=event.index:other=map_touches[k];break
				var prev:=old.distance_to(other);var next:=p.distance_to(other)
				canvas.pan((p-old)*0.5)
				if prev>4 and next>4:canvas.zoom_at(next/prev,(p+other)*0.5)
				touch_moved=true
			else:
				if p.distance_to(touch_origins[event.index])>7:touch_moved=true
				if touch_moved:canvas.pan(p-old)
			map_touches[event.index]=p
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		if event.device==InputEvent.DEVICE_ID_EMULATION:get_viewport().set_input_as_handled();return
		if canvas.get_global_rect().has_point(event.position) or mouse_down:
			if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:canvas.zoom_at(1.18,event.position-canvas.position)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:canvas.zoom_at(0.85,event.position-canvas.position)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:mouse_down=true;mouse_moved=false;mouse_origin=event.position
				elif mouse_down:
					if not mouse_moved:_select_at(event.position-canvas.position)
					mouse_down=false
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_down:
		if event.position.distance_to(mouse_origin)>7:mouse_moved=true
		if mouse_moved:canvas.pan(event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:close_panel();get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened:close_panel()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_buttons.clear();map_touches.clear();touch_origins.clear();mouse_down=false
