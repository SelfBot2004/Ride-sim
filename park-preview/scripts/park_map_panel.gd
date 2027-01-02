extends CanvasLayer
## North-up map of the existing authored-model preview, historical EA DTM and
## reprojected OSM geometry. No implied surveyed ride shape or public access.
signal closed

const BROAD=preload("res://scripts/broad_park_walk_data.gd")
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
var _layout_view:=Vector2.ZERO
var _layout_safe:=Vector4.ZERO
var _layout_text_key:Array=[]
var directory_open := false
var directory_page := 0
var directory_rows: Array[Dictionary] = []
const PLACE_DATA_SHA:="6c62adecdae4f59e6595be7440f148416dd5c554984324367c3f6f9925ce4a66"
const PLACE_CATEGORIES:=["rides","zoo","food","shops","facilities","other"]
const PLACE_NAMES:={"rides":"Rides","zoo":"Zoo","food":"Food & drink","shops":"Shops","facilities":"Facilities","other":"Other attractions"}
var place_category:="rides"
var place_rows:Array[Dictionary]=[]
var selected_place:=""
const HERITAGE_ID:="nhle/1149704"
const HERITAGE_SHA:="59a9ba94f787ae7a6c59c0b2fae17f4fa779bc3b3013d4e367737565f7c135fe"
var heritage_landmark:Dictionary={}
const KUMALI_STATION_ID:="osm/way/875702556"
const KUMALI_STATION_SHA:="712be146187ddbbee3c4fc601f9141708fad62435ff9501df0834af186c7c7ff"
var kumali_station:Dictionary={}

class MapCanvas extends Control:
	var bounds := Rect2(-400,-392,960,992)
	var base_bounds := Rect2(-400,-392,960,992)
	var north_bounds := Rect2()
	var north_relief: Texture2D
	var context_reliefs:Array[Dictionary]=[]
	var holiday_reliefs:Array[Dictionary]=[]
	var holiday_outline_lines:=PackedVector2Array()
	var holiday_foot_lines:=PackedVector2Array()
	var holiday_service_lines:=PackedVector2Array()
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
	# Non-selectable map-only railway, never added to authored_routes/paths.
	var daktari_reference:Dictionary={}
	var saki_water_triangles: Array[PackedVector2Array] = []
	var saki_water_rings: Array[PackedVector2Array] = []
	var east_pond_triangles: Array[PackedVector2Array] = []
	var east_pond_ring:=PackedVector2Array()
	var mapped_water_edges:Array[Dictionary]=[]
	var selected := ""
	var selected_ride := ""
	var player_xz := Vector2.INF
	var directory_open := false
	var directory_page := 0
	var directory_rows: Array[Dictionary] = []
	var directory_title:="RIDES"
	var places:Array[Dictionary]=[]
	var selected_place:=""
	var heritage_landmark:Dictionary={}
	var kumali_station:Dictionary={}
	const DIR_HEADER := 24.0
	const DIR_ROW := 48.0
	var directory_row_height:=DIR_ROW
	var directory_line_cache:Array[Dictionary]=[]
	var _dir_layout_width:=-1.0

	# Keep readable original font sizes. Wrap at word boundaries, with a
	# character fallback only for an individual token wider than the row.
	func _directory_wrap(text:String,width:float,fs:int)->PackedStringArray:
		var font:=ThemeDB.fallback_font
		var result:=PackedStringArray()
		for paragraph:String in text.split("\n"):
			var line:=""
			for token:String in paragraph.split(" ",false):
				var next:=token if line.is_empty() else line+" "+token
				if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=width:
					line=next;continue
				if not line.is_empty():result.append(line);line=""
				if font.get_string_size(token,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x<=width:
					line=token;continue
				for c:String in token:
					if not line.is_empty() and font.get_string_size(line+c,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>width:
						result.append(line);line=""
					line+=c
			result.append(line)
		return result

	func rebuild_directory_layout()->void:
		_dir_layout_width=size.x
		directory_line_cache.clear();directory_row_height=DIR_ROW
		var font:=ThemeDB.fallback_font
		var width:=maxf(1.0,size.x-34.0)
		var name_h:=ceilf(font.get_height(16))+1.0
		var status_h:=ceilf(font.get_height(12))+1.0
		for row:Dictionary in directory_rows:
			var names:=_directory_wrap(str(row.name),width,16)
			var statuses:=_directory_wrap(str(row.status),width,12)
			directory_line_cache.append({"names":names,"statuses":statuses})
			directory_row_height=maxf(directory_row_height,7.0+names.size()*name_h+3.0+statuses.size()*status_h+6.0)

	func _ensure_directory_layout()->void:
		if _dir_layout_width!=size.x or directory_line_cache.size()!=directory_rows.size():rebuild_directory_layout()

	func rows_per_page()->int:
		_ensure_directory_layout()
		return maxi(1, mini(10, floori((size.y-DIR_HEADER)/directory_row_height)))
	func directory_page_count()->int:
		return maxi(1, ceili(float(directory_rows.size())/float(rows_per_page())))
	func directory_index_at(p:Vector2)->int:
		if not Rect2(Vector2.ZERO,size).has_point(p) or p.y<DIR_HEADER:return -1
		var count:=rows_per_page()
		var slot:=floori((p.y-DIR_HEADER)/directory_row_height)
		if slot>=count:return -1
		var i:=directory_page*count+slot
		return i if i<directory_rows.size() else -1
	func _draw_directory()->void:
		var font:=ThemeDB.fallback_font
		var count:=rows_per_page()
		draw_string(font,Vector2(12,18),"%s  •  %d / %d" % [directory_title.to_upper(),directory_page+1,directory_page_count()],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
		var first:=directory_page*count
		var name_h:=ceilf(font.get_height(16))+1.0
		var status_h:=ceilf(font.get_height(12))+1.0
		for i in range(first,mini(directory_rows.size(),first+count)):
			var row:=directory_rows[i]
			var y:=DIR_HEADER+(i-first)*directory_row_height
			var rect:=Rect2(4,y,size.x-8,directory_row_height-3)
			draw_rect(rect,Color(0.09,0.16,0.17))
			var tint:=Color(0.7,0.75,0.74) if not row.available else Color(0.45,0.95,0.85)
			var cy:=y+7.0+font.get_ascent(16)
			for line:String in directory_line_cache[i].names:
				draw_string(font,Vector2(13,cy),line,HORIZONTAL_ALIGNMENT_LEFT,maxf(1,size.x-34),16,Color.WHITE);cy+=name_h
			cy+=3.0+font.get_ascent(12)-font.get_ascent(16)
			for line:String in directory_line_cache[i].statuses:
				draw_string(font,Vector2(13,cy),line,HORIZONTAL_ALIGNMENT_LEFT,maxf(1,size.x-34),12,tint);cy+=status_h
			draw_string(font,Vector2(size.x-22,y+directory_row_height*0.5+6),"›",HORIZONTAL_ALIGNMENT_LEFT,-1,20,tint)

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
	# Continuous screen-space dash phase across the exact original source polyline.
	# No resampling or saved geometry edits; off-canvas segments still advance phase.
	func _draw_daktari_dashes(rail:PackedVector2Array,ink:Color)->void:
		const DASH:=5.0
		const PERIOD:=10.0
		var phase:=0.0
		var visible:=Rect2(Vector2.ZERO,size).grow(2.0)
		for i:int in range(rail.size()-1):
			var a:=rail[i];var b:=rail[i+1]
			var length:=a.distance_to(b)
			if length<=0.0001:continue
			var seg_box:=Rect2(a,Vector2.ZERO).expand(b).grow(2.0)
			if visible.intersects(seg_box):
				var direction:=(b-a)/length
				var start:=-phase
				while start<length:
					var lo:=maxf(0.0,start);var hi:=minf(length,start+DASH)
					if hi>lo:draw_line(a+direction*lo,a+direction*hi,ink,1.8,true)
					start+=PERIOD
			phase=fposmod(phase+length,PERIOD)
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color(0.055,0.08,0.09))
		if directory_open:
			_draw_directory()
			return
		if not valid:
			draw_string(ThemeDB.fallback_font,Vector2(16,28),"Map source unavailable",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color.WHITE)
			return
		var dr := Rect2(screen_from_world(base_bounds.position),base_bounds.size*scale_px)
		if relief!=null:draw_texture_rect(relief,dr,false)
		draw_rect(dr,Color(0.58,0.67,0.65),false,1.5)
		if north_relief!=null:
			var nr:=Rect2(screen_from_world(north_bounds.position),north_bounds.size*scale_px)
			draw_texture_rect(north_relief,nr,false)
			draw_rect(nr,Color(0.58,0.67,0.65),false,1.5)
		for row:Dictionary in context_reliefs:
			var rect:Rect2=row.bounds
			var rr:=Rect2(screen_from_world(rect.position),rect.size*scale_px)
			draw_texture_rect(row.texture,rr,false)
			draw_rect(rr,Color(0.58,0.67,0.65),false,1.0)
		for row:Dictionary in holiday_reliefs:
			var rect:Rect2=row.bounds
			var rr:=Rect2(screen_from_world(rect.position),rect.size*scale_px)
			draw_texture_rect(row.texture,rr,false)
			draw_rect(rr,Color(0.58,0.67,0.65),false,1.0)
		if not holiday_service_lines.is_empty():draw_multiline(_screen_points(holiday_service_lines),Color(0.69,0.73,0.71,0.85),1.1)
		if not holiday_foot_lines.is_empty():draw_multiline(_screen_points(holiday_foot_lines),Color(0.88,0.79,0.48,0.95),1.5)
		if not holiday_outline_lines.is_empty():
			draw_multiline(_screen_points(holiday_outline_lines),Color(0.70,0.55,0.93,0.9),1.0)
			var note:="885 OSM caravan outlines • grey/yellow: mapped roads/paths (access unverified)" if not holiday_service_lines.is_empty() else "885 mapped caravan outlines • OSM edits 2025–26 • no 3D models"
			var font:=ThemeDB.fallback_font
			var fontsize:=maxi(9,mini(13,int(size.x/47)))
			draw_rect(Rect2(3,3,mini(int(size.x)-6,int(font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,fontsize).x)+10),fontsize+9),Color(0.04,0.06,0.07,0.9))
			draw_string(font,Vector2(8,fontsize+5),note,HORIZONTAL_ALIGNMENT_LEFT,maxf(1,size.x-16),fontsize,Color(0.90,0.82,1))
		for row:Dictionary in mapped_water_edges:
			if row.kind=="water_fill":
				draw_colored_polygon(_screen_points(row.ring),Color(0.26,0.59,0.67,0.90))
			_outline(row.ring,Color(0.44,0.83,0.89,0.9) if row.kind!="wetplay_outline" else Color(0.33,0.79,0.80,0.9),1.2,true)
		for tri in saki_water_triangles:
			draw_colored_polygon(_screen_points(tri),Color(0.26,0.59,0.67,0.90))
		for ring in saki_water_rings:
			_outline(ring,Color(0.44,0.83,0.89),1.2,true)
		for tri in east_pond_triangles:
			draw_colored_polygon(_screen_points(tri),Color(0.26,0.59,0.67,0.90))
		if east_pond_ring.size()>2:_outline(east_pond_ring,Color(0.44,0.83,0.89),1.2,true)
		# Draw the mapped, approximate railway behind all existing selectable roles.
		if not daktari_reference.is_empty():
			var ink:=Color(0.96,0.56,0.73,0.92)
			var rail:=_screen_points(daktari_reference.points)
			_draw_daktari_dashes(rail,ink)
			for row:Dictionary in daktari_reference.stations:
				var mark:=screen_from_world(row.point)
				if not Rect2(Vector2.ZERO,size).has_point(mark):continue
				draw_rect(Rect2(mark-Vector2(4,4),Vector2(8,8)),Color(0.06,0.09,0.10,0.94),true)
				draw_rect(Rect2(mark-Vector2(4,4),Vector2(8,8)),ink,false,1.5)
			if zoom>=3.0:
				for p:Vector2 in daktari_reference.crossings:
					var mark:=screen_from_world(p)
					if not Rect2(Vector2.ZERO,size).has_point(mark):continue
					draw_line(mark-Vector2(3,3),mark+Vector2(3,3),ink,1.4,true)
					draw_line(mark+Vector2(-3,3),mark+Vector2(3,-3),ink,1.4,true)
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
		# Actual mapped station footprint only, distinct from ride perimeter.
		if not kumali_station.is_empty():
			var tint:=Color(0.99,0.78,0.51) if selected_place==kumali_station.id else Color(0.87,0.69,0.94)
			draw_colored_polygon(_screen_points(kumali_station.outline),Color(0.77,0.52,0.85,0.32))
			_outline(kumali_station.outline,tint,2.7 if selected_place==kumali_station.id else 1.8,true)
			if zoom>=3.0 or selected_place==kumali_station.id:
				var mark:=screen_from_world(kumali_station.point)
				if Rect2(Vector2.ZERO,size).has_point(mark):
					var font:=ThemeDB.fallback_font
					var caption:="Station • mapped"
					var label_size:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12)
					var tx:=clampf(mark.x+9.0,4.0,maxf(4.0,size.x-label_size.x-6.0))
					var ty:=clampf(mark.y-9.0,16.0,size.y-4.0)
					draw_rect(Rect2(tx-3,ty-12,label_size.x+6,16),Color(0.06,0.09,0.10,0.94))
					draw_string(font,Vector2(tx,ty),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12,tint)
		for route in authored_routes:
			_outline(route.points,Color(1.0,0.94,0.60) if route.id==selected else Color(0.45,0.96,0.96,0.92),4.0 if route.id==selected else 2.5)
			if zoom>=2.0 and route.has("label"):
				draw_string(ThemeDB.fallback_font,screen_from_world(route.points[-1])+Vector2(6,-8),str(route.label),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.65,1.0,1.0))
		for r:Dictionary in places:
			var pos:=screen_from_world(r.point)
			if not Rect2(Vector2.ZERO,size).grow(30).has_point(pos):continue
			var tint:=Color(0.55,0.84,0.56) if r.category=="zoo" else Color(0.79,0.72,0.96)
			if r.id==selected_place:tint=Color(1,0.94,0.6)
			if r.outline.size()>=3:_outline(r.outline,tint,1.6 if r.id==selected_place else 1.0,true)
			draw_circle(pos,4.5,tint)
			if r.id==selected_place:
				draw_arc(pos,10.0,0.0,TAU,24,Color.WHITE,1.5,true)
				draw_string(ThemeDB.fallback_font,pos+Vector2(8,-7),r.name,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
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
		# The designated landmark is a map reference, not an authored model.
		if not heritage_landmark.is_empty():
			var mark:=screen_from_world(heritage_landmark.point)
			if Rect2(Vector2.ZERO,size).has_point(mark):
				var halo:=Color(0.06,0.09,0.10,0.94)
				var ink:=Color(0.98,0.90,0.67)
				draw_circle(mark,10,halo)
				draw_colored_polygon(PackedVector2Array([mark+Vector2(0,-7),mark+Vector2(7,0),mark+Vector2(0,7),mark+Vector2(-7,0)]),ink)
				if selected_place==heritage_landmark.id:draw_arc(mark,13.0,0.0,TAU,32,Color.WHITE,2.0,true)
				var caption:="Historic obelisk"
				var label_size:=font.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12)
				var label_x:=clampf(mark.x+13.0,4.0,maxf(4.0,size.x-label_size.x-6.0))
				if label_x<mark.x+10.0:label_x=maxf(4.0,mark.x-label_size.x-14.0)
				var label_y:=clampf(mark.y-8.0,16.0,size.y-4.0)
				draw_rect(Rect2(label_x-3,label_y-12,label_size.x+6,16),halo)
				draw_string(font,Vector2(label_x,label_y),caption,HORIZONTAL_ALIGNMENT_LEFT,-1,12,ink)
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
	directory_open=false;directory_page=0;canvas.directory_open=false
	place_category="rides";selected_place="";place_rows.clear();canvas.places.clear()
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
	directory_open=false;canvas.directory_open=false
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

# The modal pauses walking, but streaming can still finish while it is open.
# Poll only the exact model/position state consumed by _refresh_models, rather
# than rebuilding all rows and redrawing the full geography twice per second.
# Direct actions and opening always call _refresh_models unconditionally.
var _last_model_snapshot:Array=[]
var model_refresh_passes:=0

func _model_snapshot()->Array:
	var records:Array=[]
	var resident:Array=[]
	var missing:Array=[]
	var loader_id:=0
	if is_instance_valid(loader):
		loader_id=loader.get_instance_id()
		var raw:Variant=loader.get("records")
		if raw is Array:
			for row:Variant in raw:
				if not row is Dictionary:continue
				var bounds:Variant=row.get("bounds_xz",[])
				records.append([row.get("id"),row.get("kind"),bounds.duplicate() if bounds is Array else bounds])
		var loaded_raw:Variant=loader.get("loaded_model_ids")
		var missing_raw:Variant=loader.get("missing_model_ids")
		if loaded_raw is Array:resident=loaded_raw.duplicate()
		if missing_raw is Array:missing=missing_raw.duplicate()
	var at:=Vector2.INF
	var player_id:=0
	if is_instance_valid(player) and player is Node3D:
		player_id=player.get_instance_id()
		at=Vector2(player.global_position.x,player.global_position.z)
	var ground_id:=terrain.get_instance_id() if is_instance_valid(terrain) else 0
	return [loader_id,ground_id,player_id,at,records,resident,missing]

func _process(delta: float) -> void:
	_refresh_clock+=delta
	if _refresh_clock>=0.5:
		_refresh_clock=0.0
		var snapshot:=_model_snapshot()
		if snapshot!=_last_model_snapshot:_refresh_models(snapshot)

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
	close_button=_button("BACK",_back_action)
	toolbar=[_button("−",_zoom_button.bind(0.75)),_button("+",_zoom_button.bind(1.333333)),_button("FIT",_fit),_button("RIDES",_toggle_directory)]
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
	canvas.daktari_reference.clear()
	heritage_landmark.clear();canvas.heritage_landmark.clear()
	kumali_station.clear();canvas.kumali_station.clear()
	candidates.clear();ride_rows.clear();route_rows.clear()
	canvas.paths.clear();canvas.buildings.clear();canvas.rides.clear();canvas.saki_water_triangles.clear();canvas.saki_water_rings.clear();canvas.east_pond_triangles.clear();canvas.east_pond_ring.clear();canvas.mapped_water_edges.clear();canvas.relief=null;canvas.north_relief=null;canvas.north_bounds=Rect2();canvas.valid=false;canvas.context_reliefs.clear();canvas.holiday_reliefs.clear();canvas.holiday_outline_lines.clear();canvas.holiday_foot_lines.clear();canvas.holiday_service_lines.clear()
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
	canvas.base_bounds=r
	canvas.valid=true
	canvas.daktari_reference=preload("res://scripts/daktari_map_reference_data.gd").verified(data_path,r)
	canvas.paths=_load_geometry(parsed.get("paths",[]))
	canvas.buildings=_load_geometry(parsed.get("buildings",[]))
	ride_rows=_load_geometry(parsed.get("rides",[]))
	route_rows=_load_geometry(parsed.get("authored_routes",[]))
	var scope:Variant=preload("res://scripts/route_digest_scope.gd").open_for_map(data_path)
	if scope!=null:
		var pin=preload("res://scripts/exact_pack_source_pin.gd")
		if not pin.verified_imported_paving("2d74d0677f0695c6b3452deefa4c5f34623bd445d99f40c4df2c9b303bd7b2b2",scope) or not pin.verified_imported_hub_context("2d74d0677f0695c6b3452deefa4c5f34623bd445d99f40c4df2c9b303bd7b2b2",scope):
			scope.close();scope=null
	_attach_hub_west_route(scope)
	_attach_hub_cliff_route(scope)
	_attach_cliff_east_route(scope)
	_attach_cliff_facilities_route(scope)
	_attach_cliff_facilities_loop(scope)
	_attach_splosh_east_route(scope)
	_attach_entrance_approach_route(scope)
	_attach_entrance_inner_route(scope)
	_attach_metropolis_arrival_walk(scope)
	_attach_inner_underpass_link(scope)
	_attach_inner_west_walk(scope)
	_attach_metropolis_west_walk(scope)
	_attach_zoo_paths_route(scope)
	_attach_zoo_north_branch(scope)
	_attach_zoo_main_north_link(scope)
	_attach_zoo_nature_walk(scope)
	_attach_farm_nature_side_loop(scope)
	_attach_aquarium_west_walk(scope)
	_attach_aquarium_east_loop(scope)
	_attach_aquarium_shortcut_walk(scope)
	_attach_muddy_duck_pond_loop(scope)
	_attach_broad_park_walk_group(scope)
	if scope!=null:scope.close()
	if ResourceLoader.exists(relief_path):canvas.relief=load(relief_path) as Texture2D
	elif FileAccess.file_exists(relief_path):
		var image:=Image.load_from_file(relief_path)
		if image!=null and not image.is_empty():canvas.relief=ImageTexture.create_from_image(image)
	_attach_north_relief(parsed)
	_attach_context_relief(parsed)
	_attach_holiday_relief()
	_attach_holiday_network()
	_attach_park_network_completion()
	_attach_saki_lake()
	_attach_east_pond()
	_attach_mapped_water_edges()
	_load_places(parsed)
	_load_heritage_landmark(parsed)
	_load_kumali_station(parsed)
	if entrance.is_finite() and r.has_point(Vector2(entrance.x,entrance.z)):
		candidates.append({"id":"entrance","name":"Entrance spawn","point":Vector2(entrance.x,entrance.z),"look":Vector2.INF,"required_models":[],"source_id":"Existing game spawn","source_access":"unverified","accuracy":"Existing entrance gameplay spawn; real access unverified."})
	for row:Variant in parsed.get("candidates",[]):
		if not row is Dictionary or not row.get("point_xz") is Array or row.point_xz.size()!=2 or not row.get("look_xz") is Array or row.look_xz.size()!=2:continue
		var p:=Vector2(float(row.point_xz[0]),float(row.point_xz[1]));var look:=Vector2(float(row.look_xz[0]),float(row.look_xz[1]))
		if not p.is_finite() or not look.is_finite() or not r.has_point(p):continue
		var v:Dictionary=row.duplicate();v.point=p;v.look=look;candidates.append(v)

## Separate dated source inventory; never alters coordinate/baseline map pins.
func _load_places(parsed:Dictionary)->void:
	place_rows.clear();canvas.places.clear()
	var path:="res://data/park_places.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=PLACE_DATA_SHA:return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	if d.get("osm_source_sha256")!=parsed.get("osm",{}).get("source_sha256") or d.get("original_map_sha256")!=FileAccess.get_sha256(data_path):return
	if not d.get("places") is Array or d.places.size()!=87:return
	var pending:Array[Dictionary]=[];var ids:Dictionary={}
	for row:Variant in d.places:
		if not row is Dictionary or ids.has(row.get("id")) or not row.get("category") in PLACE_CATEGORIES or row.category=="rides":return
		if not row.get("point_xz") is Array or row.point_xz.size()!=2 or not row.get("outline_xz") is Array:return
		var pt:=Vector2(float(row.point_xz[0]),float(row.point_xz[1]))
		if not pt.is_finite() or not canvas.base_bounds.has_point(pt):return
		var polygon:=PackedVector2Array()
		for pair:Variant in row.outline_xz:
			if not pair is Array or pair.size()!=2:return
			var q:=Vector2(float(pair[0]),float(pair[1]))
			if not q.is_finite():return
			polygon.append(q)
		if polygon.size()!=0 and (polygon.size()<3 or not Geometry2D.is_point_in_polygon(pt,polygon)):return
		var v:Dictionary=row.duplicate();v.point=pt;v.outline=polygon
		pending.append(v);ids[row.id]=true
	place_rows=pending
# Independent Historic England designation: reference-only, no unproven shape,
# access, viewpoint, operation or collision. Fail closed if provenance/ground is absent.
func _load_heritage_landmark(parsed:Dictionary)->void:
	heritage_landmark.clear();canvas.heritage_landmark.clear()
	var path:="res://data/heritage_landmark_p27.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=HERITAGE_SHA:return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	if d.get("id")!=HERITAGE_ID or d.get("entry_number")!=1149704 or d.get("grade")!="reference_only" or d.get("game_destination")!=false or d.get("access")!="unverified":return
	if d.get("source_url")!="https://historicengland.org.uk/listing/the-list/list-entry/1149704" or d.get("ngr")!="SE7817879695":return
	if not d.get("bn_e_n") is Array or d.bn_e_n.size()!=2 or float(d.bn_e_n[0])!=478178.0 or float(d.bn_e_n[1])!=479695.0 or not d.get("point_xz") is Array or d.point_xz.size()!=2:return
	var p:=Vector2(float(d.point_xz[0]),float(d.point_xz[1]))
	var expected:=Vector2(478178.0-float(ORIGIN[0]),float(ORIGIN[1])-479695.0)
	if not p.is_finite() or p.distance_to(expected)>0.001 or not canvas.base_bounds.has_point(p):return
	var mp:="res://data/terrain_meta.json"
	var hp:="res://data/terrain_heights.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(hp):return
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not m is Dictionary or m.get("origin_bng_odn_m")!=ORIGIN or m.get("source_sha256")!=d.source_dtm_sha256 or m.get("data_sha256")!=d.base_height_sha256:return
	if parsed.get("terrain",{}).get("source_sha256")!=d.source_dtm_sha256 or FileAccess.get_sha256(hp)!=d.base_height_sha256:return
	if not is_instance_valid(terrain) or not bool(terrain.get("terrain_ready")):return
	var h:=_ground(p)
	if not is_finite(h) or h+float(ORIGIN[2])<float(d.native_dtm_3m_odn_range[0]) or h+float(ORIGIN[2])>float(d.native_dtm_3m_odn_range[1]):return
	d.point=p;d.ground_y=h
	heritage_landmark=d;canvas.heritage_landmark=d
# Independently pinned actual building outline. Reject altered source/ground.
func _load_kumali_station(parsed:Dictionary)->void:
	kumali_station.clear();canvas.kumali_station.clear()
	var path:="res://data/kumali_station_reference_p28.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!=KUMALI_STATION_SHA:return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	if d.get("id")!=KUMALI_STATION_ID or d.get("grade")!="reference_only" or d.get("status")!="HOLD" or d.get("game_destination")!=false or d.get("access")!="unverified":return
	if d.get("source_url")!="https://www.openstreetmap.org/way/875702556" or d.get("osm_version")!=4 or d.get("original_map_sha256")!=FileAccess.get_sha256(data_path):return
	var mp:="res://data/terrain_meta.json";var hp:="res://data/terrain_heights.bin"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(hp):return
	var m:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not m is Dictionary or m.get("origin_bng_odn_m")!=ORIGIN or m.get("source_sha256")!=d.source_dtm_sha256 or m.get("data_sha256")!=d.base_height_sha256:return
	if parsed.get("terrain",{}).get("source_sha256")!=d.source_dtm_sha256 or FileAccess.get_sha256(hp)!=d.base_height_sha256:return
	if not is_instance_valid(terrain) or not bool(terrain.get("terrain_ready")):return
	if not d.get("polygon_xz") is Array or d.polygon_xz.size()!=10 or not d.get("polygon_bng") is Array or d.polygon_bng.size()!=10:return
	var outline:=PackedVector2Array()
	for i in range(d.polygon_xz.size()):
		var xz:Variant=d.polygon_xz[i];var en:Variant=d.polygon_bng[i]
		if not xz is Array or xz.size()!=2 or not en is Array or en.size()!=2:return
		var p:=Vector2(float(xz[0]),float(xz[1]))
		var expected:=Vector2(float(en[0])-float(ORIGIN[0]),float(ORIGIN[1])-float(en[1]))
		if not p.is_finite() or p.distance_to(expected)>0.001 or not canvas.base_bounds.has_point(p):return
		var h:=_ground(p)+float(ORIGIN[2])
		if not is_finite(h) or h<22.45 or h>22.76:return
		outline.append(p)
	if outline[0]!=outline[-1]:return
	outline.remove_at(outline.size()-1)
	if Geometry2D.triangulate_polygon(outline).size()!=21:return
	var pt:=Vector2(float(d.point_xz[0]),float(d.point_xz[1]))
	if not pt.is_finite() or not Geometry2D.is_point_in_polygon(pt,outline):return
	var h:=_ground(pt)+float(ORIGIN[2])
	if not is_finite(h) or h<22.45 or h>22.76:return
	d.point=pt;d.outline=outline
	kumali_station=d;canvas.kumali_station=d
func _mapped_place(id:String)->Dictionary:
	if id==HERITAGE_ID:return heritage_landmark
	if id==KUMALI_STATION_ID:return kumali_station
	for row:Dictionary in place_rows:
		if row.id==id:return row
	return {}
func _update_place_overlay()->void:
	canvas.places.clear()
	if place_category!="rides":
		for row:Dictionary in place_rows:
			if row.category==place_category:canvas.places.append(row)
	canvas.selected_place=selected_place
## Paint only the separately admitted mapped water extent. The islet is
## omitted using the same constrained triangles, not a filled bounding box.
func _attach_saki_lake()->void:
	if not is_instance_valid(terrain):return
	var lake:=terrain.get_node_or_null("SakiMonkeyIslandLake")
	if lake==null or float(lake.get("source_area_m2"))<1836.8:return
	var path:="res://data/saki_lake_mesh.json"
	var meta_path:="res://data/saki_lake_meta.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!="88c62cf9d5e42369a72ab61968ee6c313d55a0785a4765d605da7f311dfc941f":return
	if not FileAccess.file_exists(meta_path) or FileAccess.get_sha256(meta_path)!="f9fbf9cc40721da573e5a7708e186df5ab3c9cf89d2c89995f0a8cafde2c971d":return
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not md is Dictionary or d.get("origin_bng_odn_m")!=ORIGIN or d.get("vertices_xz",[]).size()!=41 or d.get("indices",[]).size()!=123:return
	var vertices:=PackedVector2Array()
	for pair:Variant in d.vertices_xz:
		if not pair is Array or pair.size()!=2:return
		var pt:=Vector2(float(pair[0]),float(pair[1]))
		if not pt.is_finite():return
		vertices.append(pt)
	var faces:Array[PackedVector2Array]=[]
	for i in range(0,d.indices.size(),3):
		var face:=PackedVector2Array()
		for n in range(i,i+3):
			var ix:=int(d.indices[n])
			if ix<0 or ix>=vertices.size():return
			face.append(vertices[ix])
		faces.append(face)
	var rings:Array[PackedVector2Array]=[]
	for row:Variant in md.get("rings_xz",[]):
		var ring:=PackedVector2Array()
		for pair:Variant in row:ring.append(Vector2(float(pair[0]),float(pair[1])))
		if ring.size()<3:return
		rings.append(ring)
	if rings.size()!=2:return
	canvas.saki_water_triangles=faces
	canvas.saki_water_rings=rings
func _attach_east_pond()->void:
	if not is_instance_valid(terrain):return
	var pond:=terrain.get_node_or_null("NorthEastMappedZooPond")
	if pond==null or float(pond.get("source_area_m2"))<597.7:return
	var path:="res://data/east_zoo_pond_mesh.json"
	var meta_path:="res://data/east_zoo_pond_meta.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!="df88a90a9d19ae05c9c5d7bf81152e99fff9be3bc4f39219d67606f4b4d00bdc":return
	if not FileAccess.file_exists(meta_path) or FileAccess.get_sha256(meta_path)!="b8a0c25587c2abf485861e6694606ad3b3d85b51f12b090d3009e27fbb76efd8":return
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or not md is Dictionary or d.get("origin_bng_odn_m")!=ORIGIN or d.get("vertices_xz",[]).size()!=21 or d.get("indices",[]).size()!=57:return
	var verts:=PackedVector2Array()
	for pair:Variant in d.vertices_xz:
		if not pair is Array or pair.size()!=2:return
		var pt:=Vector2(float(pair[0]),float(pair[1]))
		if not pt.is_finite():return
		verts.append(pt)
	var faces:Array[PackedVector2Array]=[]
	for i in range(0,d.indices.size(),3):
		var face:=PackedVector2Array()
		for n in range(i,i+3):
			var ix:=int(d.indices[n])
			if ix<0 or ix>=verts.size():return
			face.append(verts[ix])
		faces.append(face)
	var ring:=PackedVector2Array()
	if md.get("rings_xz",[]).size()!=1:return
	for pair:Variant in md.rings_xz[0]:
		if not pair is Array or pair.size()!=2:return
		ring.append(Vector2(float(pair[0]),float(pair[1])))
	if ring.size()!=21:return
	canvas.east_pond_triangles=faces
	canvas.east_pond_ring=ring
## P22 OSM edges that independently agree with already-authored water or rubber-pad geometry.
## No water depth, collision, current survey or route claim. Stale removed rides are held.
func _attach_mapped_water_edges()->void:
	if not is_instance_valid(terrain):return
	var path:="res://data/mapped_water_edges.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!="19b56d8979ba7dc330364e5fed301e4d329e719a35d035b4b31f578bb960da05":return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	var mf:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://actual_assets/manifest.json"))
	if not mf is Dictionary:return
	var pinned:=false
	for model:Variant in mf.get("models",[]):
		if model is Dictionary and model.get("id")=="water" and model.get("asset_sha256")==d.get("source_water_glb_sha256") and model.get("metrics",{}).get("triangles")==14584:pinned=true;break
	if not pinned or not ResourceLoader.exists("res://actual_assets/water.glb"):return
	if FileAccess.file_exists("res://actual_assets/water.glb") and FileAccess.get_sha256("res://actual_assets/water.glb")!=d.get("source_water_glb_sha256"):return
	var seen:Dictionary={}
	var rows:Array[Dictionary]=[]
	for raw:Variant in d.get("records",[]):
		if not raw is Dictionary or seen.has(raw.get("id")) or raw.get("kind") not in ["water_fill","water_outline","wetplay_outline"]:return
		var ring:=PackedVector2Array()
		for v:Variant in raw.get("xz",[]):
			if not v is Array or v.size()!=2:return
			var q:=Vector2(float(v[0]),float(v[1]))
			if not q.is_finite() or not canvas.base_bounds.has_point(q) or not is_finite(float(terrain.call("height_at",q.x,q.y))):return
			ring.append(q)
		if ring.size()<4 or ring[0]!=ring[-1]:return
		ring.remove_at(ring.size()-1)
		var twice:=0.0
		for i:int in range(ring.size()):twice+=ring[i].cross(ring[(i+1)%ring.size()])
		if absf(absf(twice)*0.5-float(raw.area))>0.06:return
		if Geometry2D.triangulate_polygon(ring).is_empty():return
		if raw.kind=="water_fill" and (float(raw.any_overlap_fraction)!=1.0 or int(raw.rubber_inside_cells)!=0):return
		rows.append({"id":raw.id,"kind":raw.kind,"label":raw.label,"ring":ring,"area":raw.area})
		seen[raw.id]=true
	if seen.size()!=6:return
	canvas.mapped_water_edges=rows
	print("MAPPED_WATER_EDGES_READY 3 mapped water footprints, 3 outline-only basins / wet-play areas; map visual only")

func _mapped_water_label(p:Vector2)->String:
	for row:Dictionary in canvas.mapped_water_edges:
		if Geometry2D.is_point_in_polygon(p,row.ring):return row.label
	return ""

func _east_pond_contains(p:Vector2)->bool:
	return canvas.east_pond_ring.size()==21 and Geometry2D.is_point_in_polygon(p,canvas.east_pond_ring)

func _saki_water_contains(p:Vector2)->bool:
	return canvas.saki_water_rings.size()==2 and Geometry2D.is_point_in_polygon(p,canvas.saki_water_rings[0]) and not Geometry2D.is_point_in_polygon(p,canvas.saki_water_rings[1])

## Optional north coverage only if exact runtime terrain is loaded and data agrees.
func _attach_north_relief(parsed: Dictionary) -> void:
	if not is_instance_valid(terrain):return
	var ext:=terrain.get_node_or_null("NorthTerrainExtension")
	if ext==null or ext.get("terrain_ready")!=true:return
	if not FileAccess.file_exists("res://data/north_map_meta.json") or not FileAccess.file_exists("res://data/north_terrain_meta.json"):return
	var map_meta:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/north_map_meta.json"))
	var height_meta:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/north_terrain_meta.json"))
	if not map_meta is Dictionary or not height_meta is Dictionary:return
	if map_meta.get("schema")!=1 or map_meta.get("origin")!=ORIGIN or height_meta.get("origin_bng_odn_m")!=ORIGIN:return
	if map_meta.get("source_dtm_sha256")!=height_meta.get("source_sha256") or height_meta.get("source_sha256")!="361668c75a65397180a2884a26aa07504439475598e4c5585783fbbcd09791e4":return
	if map_meta.get("north_height_sha256")!=height_meta.get("data_sha256") or height_meta.get("data_sha256")!="bb1e467acec59660bf2cce7e3740705c8eb8e0e6d658ec90b23035f98f69b80f":return
	var prior:Variant=parsed.get("terrain")
	if not prior is Dictionary:return
	if map_meta.get("base_height_sha256")!=prior.get("height_data_sha256") or map_meta.get("base_relief_sha256")!=prior.get("relief_sha256"):return
	if map_meta.get("base_bounds_xz")!=parsed.get("bounds_xz") or map_meta.get("bounds_xz")!=[-70.0,-502.0,86.0,-392.0]:return
	if map_meta.get("width")!=78 or map_meta.get("height")!=55 or map_meta.get("pixel_size_m")!=2:return
	var path:="res://data/north_map_relief.png"
	var tex:Texture2D
	if ResourceLoader.exists(path):tex=load(path) as Texture2D
	elif FileAccess.file_exists(path):tex=ImageTexture.create_from_image(Image.load_from_file(path))
	if tex==null or tex.get_width()!=78 or tex.get_height()!=55:return
	var im:=tex.get_image()
	if im==null or im.is_empty() or im.is_compressed():return
	im.convert(Image.FORMAT_RGB8)
	var hs:=HashingContext.new();hs.start(HashingContext.HASH_SHA256);hs.update(im.get_data())
	if hs.finish().hex_encode()!=map_meta.get("rgb_sha256") or map_meta.get("rgb_sha256")!="d5769a981d90b14666b84d23b56e79eec04a7df379154f7d492105367c108573":return
	canvas.north_bounds=Rect2(-70,-502,156,110)
	canvas.north_relief=tex
	# Fit/pan rectangle is only the envelope. Draw each coverage polygon separately.
	canvas.bounds=canvas.base_bounds.merge(canvas.north_bounds)
	print("NORTH_MAP_READY 17160 m2 survey ground, no new public routes")

## Context relief corresponds only to admitted terrain strips; no new paths or viewpoints.
func _attach_context_relief(parsed:Dictionary)->void:
	if not is_instance_valid(terrain):return
	var md:Variant=JSON.parse_string(FileAccess.get_file_as_string("res://data/context_terrain_meta.json")) if FileAccess.file_exists("res://data/context_terrain_meta.json") else null
	if not md is Dictionary or md.get("origin_bng_odn_m")!=ORIGIN or md.get("source_sha256")!="e6c7d5df8f5cba76b1cdee4a89b0fdd14292ed548be8b499dcbc35b615942302":return
	var prior:Variant=parsed.get("terrain")
	if not prior is Dictionary or prior.get("height_data_sha256")!=md.get("base_height_sha256"):return
	var pins:Dictionary={
		"west": ["1d5641f24a9b75f40848eb4ab43866eb4ff8f29f7469358f01a64113845d9d54", 30, 498],
		"east": ["75de3a3270a4512fb90f5f6861d94718660cc3e58d0ebea071224d584085e8fb", 38, 498],
		"south": ["b28892b49b4d209985181e2acf8525d38988e11aea29d84ff13332f020a37f37", 480, 2],
	}
	var rows:Array[Dictionary]=[]
	for id:String in ["west","east","south"]:
		var ext:=terrain.get_node_or_null("ContextTerrain_"+id)
		if ext==null or ext.get("terrain_ready")!=true:return
		var path:="res://data/context_terrain_%s.png"%id
		var tex:Texture2D
		if ResourceLoader.exists(path):tex=load(path) as Texture2D
		elif FileAccess.file_exists(path):tex=ImageTexture.create_from_image(Image.load_from_file(path))
		if tex==null or tex.get_width()!=pins[id][1] or tex.get_height()!=pins[id][2]:return
		var im:=tex.get_image()
		if im==null or im.is_empty() or im.is_compressed():return
		im.convert(Image.FORMAT_RGB8)
		var hs:=HashingContext.new();hs.start(HashingContext.HASH_SHA256);hs.update(im.get_data())
		if hs.finish().hex_encode()!=pins[id][0]:return
		var rect:=Rect2(float(ext.min_x),float(ext.min_z),float(ext.max_x-ext.min_x),float(ext.max_z-ext.min_z))
		rows.append({"bounds":rect,"texture":tex})
	canvas.context_reliefs=rows
	for row:Dictionary in rows:canvas.bounds=canvas.bounds.merge(row.bounds)
	print("CONTEXT_MAP_READY 139296 m2 historical survey surroundings; no new public routes")

func _attach_holiday_relief()->void:
	if not is_instance_valid(terrain) or canvas.north_relief==null or canvas.context_reliefs.size()!=3:return
	var pins:Dictionary={"north_west": ["a84d47a28ca5933b49c58fcec3dfe2b97c69004b3e165f61a5ac0fa144fae1d8", 285, 284], "north_east": ["a27e721e304c6d616d87a5fe6c4b3bd5edb46af8d8e6eea1ef919d47b14651f9", 78, 229], "west": ["1b7f721e2510aa213ff4ab6691a14f518bb64c4ac9e2745a201473015ed7ad59", 90, 196]}
	var mp:="res://data/holiday_terrain_meta.json"
	var fp:="res://data/holiday_footprints.json"
	if not FileAccess.file_exists(mp) or not FileAccess.file_exists(fp):return
	if FileAccess.get_sha256(mp)!="63a675a25a3734631cc26f61813bfd23f1089fffcd16d6ba7216b5a28446b385" or FileAccess.get_sha256(fp)!="f42a17372a44f874b0a83e18f597fb133ede423b6d0f591f7e3e797e2ee8a522":return
	var mapped:Variant=JSON.parse_string(FileAccess.get_file_as_string(fp))
	if not mapped is Dictionary or mapped.get("origin")!=ORIGIN or mapped.get("count")!=885:return
	var rows:Array[Dictionary]=[]
	for id:String in ["north_west","north_east","west"]:
		var ext:=terrain.get_node_or_null("HolidayTerrain_"+id)
		if ext==null or ext.get("terrain_ready")!=true:return
		var path:="res://data/holiday_terrain_%s.png"%id
		var tex:Texture2D
		if ResourceLoader.exists(path):tex=load(path) as Texture2D
		elif FileAccess.file_exists(path):tex=ImageTexture.create_from_image(Image.load_from_file(path))
		if tex==null or tex.get_width()!=pins[id][1] or tex.get_height()!=pins[id][2]:return
		var im:=tex.get_image()
		if im==null or im.is_empty() or im.is_compressed():return
		im.convert(Image.FORMAT_RGB8)
		var hs:=HashingContext.new();hs.start(HashingContext.HASH_SHA256);hs.update(im.get_data())
		if hs.finish().hex_encode()!=pins[id][0]:return
		rows.append({"bounds":Rect2(float(ext.min_x),float(ext.min_z),float(ext.max_x-ext.min_x),float(ext.max_z-ext.min_z)),"texture":tex})
	var lines:=PackedVector2Array()
	var seen:Dictionary={}
	for raw:Variant in mapped.get("polygons",[]):
		if not raw is Dictionary or seen.has(raw.get("osm_id")) or not raw.get("xz") is Array:return
		var points:=PackedVector2Array()
		for v:Variant in raw.xz:
			if not v is Array or v.size()!=2:return
			var point:=Vector2(float(v[0]),float(v[1]))
			if not point.is_finite() or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
			points.append(point)
		if points.size()<4 or points[0]!=points[-1]:return
		for i:int in range(points.size()-1):
			lines.append(points[i]);lines.append(points[i+1])
		seen[raw.osm_id]=true
	if seen.size()!=885:return
	canvas.holiday_reliefs=rows
	canvas.holiday_outline_lines=lines
	for row:Dictionary in rows:canvas.bounds=canvas.bounds.merge(row.bounds)
	print("HOLIDAY_MAP_READY 885 mapped outlines, not 3D structures or access routes")

## OSM map overlay only. No extra physical paths, access or walkability claims.
func _attach_holiday_network()->void:
	if canvas.holiday_reliefs.size()!=3 or canvas.holiday_outline_lines.is_empty():return
	var mp:="res://data/holiday_network.json"
	if not FileAccess.file_exists(mp) or FileAccess.get_sha256(mp)!="eeaef474f6e0fdeb2d25a7842ca180ff930fee713eecad6391e6abd8732c2402":return
	if FileAccess.get_sha256(data_path)!="104f7a1b2f2265bae1a0a1426be215e898d60519a3368c3deea84129bb95c20c":return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(mp))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	var foot:=PackedVector2Array()
	var service:=PackedVector2Array()
	var seen:Dictionary={}
	for row:Variant in d.get("lines",[]):
		if not row is Dictionary or seen.has(row.get("id")) or not row.get("points") is Array:return
		if row.get("kind") not in ["pedestrian","vehicle_service"]:return
		var old_id:="way/"+str(row.id)
		for previous:Dictionary in canvas.paths:
			if previous.get("id")==old_id:return
		var points:=PackedVector2Array()
		for raw:Variant in row.points:
			if not raw is Array or raw.size()!=2:return
			var v:=Vector2(float(raw[0]),float(raw[1]))
			if not v.is_finite() or not is_finite(float(terrain.call("height_at",v.x,v.y))):return
			points.append(v)
		if points.size()<2:return
		for i:int in range(points.size()-1):
			var a:Vector2=points[i]
			var b:Vector2=points[i+1]
			var n:=maxi(1,ceili(a.distance_to(b)/2.0))
			for k:int in range(n+1):
				var v:=a.lerp(b,float(k)/n)
				if not is_finite(float(terrain.call("height_at",v.x,v.y))):return
			if row.kind=="pedestrian":
				foot.append(a);foot.append(b)
			else:
				service.append(a);service.append(b)
		seen[row.id]=true
	if seen.size()!=53 or foot.size()!=26 or service.size()!=736:return
	canvas.holiday_foot_lines=foot
	canvas.holiday_service_lines=service
	print("HOLIDAY_NETWORK_READY 53 OSM map-only ways; no public access or walkability claim")

## P23 mapped network completion: source geometry only; never appends a playable route.
func _attach_park_network_completion()->void:
	if not is_instance_valid(terrain) or canvas.holiday_service_lines.size()!=736:return
	var path:="res://data/park_network_completion.json"
	var hol:="res://data/holiday_network.json"
	if not FileAccess.file_exists(path) or FileAccess.get_sha256(path)!="e6fef3f845a5b2100babe226b390e114b9cb79cdfaec3212e2f35fde9500a0e6":return
	var d:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not d is Dictionary or d.get("schema")!=1 or d.get("origin")!=ORIGIN:return
	if not FileAccess.file_exists(hol) or FileAccess.get_sha256(hol)!=d.get("holiday_network_sha256") or FileAccess.get_sha256(data_path)!=d.get("base_map_sha256"):return
	var rows:Array[Dictionary]=canvas.paths.duplicate(true)
	var ids:Dictionary={}
	for i:int in rows.size():
		ids[str(rows[i].get("id"))]=i
	var n_new:=0
	var n_extended:=0
	var delta:=0.0
	var seen:Dictionary={}
	for raw:Variant in d.get("records",[]):
		if not raw is Dictionary or seen.has(raw.get("id")) or raw.get("action") not in ["new","extend_existing"]:return
		var id:="way/"+str(raw.id)
		var points:=PackedVector2Array()
		for v:Variant in raw.get("points",[]):
			if not v is Array or v.size()!=2:return
			var q:=Vector2(float(v[0]),float(v[1]))
			if not q.is_finite() or not is_finite(float(terrain.call("height_at",q.x,q.y))):return
			points.append(q)
		if points.size()<2:return
		var length:=0.0
		for i:int in range(points.size()-1):
			var a:Vector2=points[i]
			var b:Vector2=points[i+1]
			length+=a.distance_to(b)
			var n:=maxi(1,ceili(a.distance_to(b)/2.0))
			for k:int in range(n+1):
				var q:=a.lerp(b,float(k)/n)
				if not is_finite(float(terrain.call("height_at",q.x,q.y))):return
		if absf(length-float(raw.length_m))>.01:return
		if raw.action=="extend_existing":
			if not ids.has(id) or not raw.get("old_points") is Array:return
			var old:Dictionary=rows[int(ids[id])]
			var prior:PackedVector2Array=old.points
			if prior.size()!=raw.old_points.size() or old.kind!=raw.kind:return
			var prior_len:=0.0
			for k:int in prior.size():
				var v:Variant=raw.old_points[k]
				if not v is Array or v.size()!=2 or prior[k]!=Vector2(float(v[0]),float(v[1])):return
				if k>0:prior_len+=prior[k].distance_to(prior[k-1])
			if absf((length-prior_len)-float(raw.added_m))>.015:return
			old.points=points
			rows[int(ids[id])]=old
			n_extended+=1
		else:
			if ids.has(id) or raw.kind!="path_unverified":return
			rows.append({"id":id,"kind":raw.kind,"access":"unverified","points":points})
			n_new+=1
		delta+=float(raw.added_m)
		seen[raw.id]=true
	if n_new!=10 or n_extended!=3 or absf(delta-880.8729721846877)>.001:return
	canvas.paths=rows
	print("PARK_NETWORK_COMPLETION_READY 10 mapped footways, 3 exact restored source junction lines; map only")

func _holiday_contains(p:Vector2)->bool:
	for row:Dictionary in canvas.holiday_reliefs:
		if row.bounds.has_point(p):return true
	return false

func _context_contains(p:Vector2)->bool:
	for row:Dictionary in canvas.context_reliefs:
		if row.bounds.has_point(p):return true
	return false

func _attach_hub_west_route(scope:Variant=null)->void:
	var path:="res://data/hub_west_route.json"
	if not FileAccess.file_exists(path) or preload("res://scripts/route_digest_scope.gd").hash_file(path,scope)!="4c6e35da89d7393b709f072847659a1c9f53ee087b2d0ea001cc7c0d5558e2c1":return
	var row:Variant=JSON.parse_string(FileAccess.get_file_as_string(path))
	if not row is Dictionary or row.get("schema")!=1 or row.get("origin")!=ORIGIN or row.get("bidirectional_sections")!=232:return
	if row.get("route_proof_sha256")!="139893215bfdf543388e3fe4ca3f6f1cb1cfdaec5ef963e0b12fbd98b88a711f":return
	var required:Dictionary={"paving_collision":"2b3fd848e0c8c23ad9f0dcb659b3f2fe1d6d53bbd3ddde26c0579eca37e16f83","fence_collision":"45dd7959ff90844be383bc30c595ace1e5ece7cb47a13a3866fdf6a3a73b7056","hub_collision_default":"7fe5d098727ed77c40dc2b5d02a7c49d01c8c07e72b5e63b27754a85f2ca8f5f","navigator_collision":"fe081231a3d9d95e1e18df7ea077f10cfc325948220c8889e6882a6932aaa78d"}
	if row.get("source_collision_sha256")!=required:return
	for id:String in required:
		var collision_path:="res://actual_assets/"+id+".bin"
		if not FileAccess.file_exists(collision_path) or preload("res://scripts/route_digest_scope.gd").hash_file(collision_path,scope)!=required[id]:return
	var parsed:=_load_geometry([row])
	if parsed.size()!=1 or parsed[0].points.size()!=116:return
	route_rows.append(parsed[0])
	print("HUB_WEST_ROUTE_READY 25.24m bidirectional game-tested route, no real access claim")

func _attach_hub_cliff_route(scope:Variant=null)->void:
	var d:=preload("res://scripts/hub_cliff_route_data.gd").verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=697:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("HUB_CLIFF_ROUTE_READY 140.74m bidirectional game-only viewpoint walk")

func _attach_cliff_east_route(scope:Variant=null)->void:
	var source=preload("res://scripts/cliff_east_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("CLIFF_EAST_ROUTE_READY 218.27m game-only eastern path branch")

func _attach_cliff_facilities_route(scope:Variant=null)->void:
	var source=preload("res://scripts/cliff_facilities_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("CLIFF_FACILITIES_ROUTE_READY 70.47m game-only connected facilities-side footway")

func _attach_splosh_east_route(scope:Variant=null)->void:
	var source=preload("res://scripts/splosh_east_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("SPLOSH_EAST_ROUTE_READY 86.79m connected source game walk; no attraction entry")

func _attach_aquarium_shortcut_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/aquarium_shortcut_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("AQUARIUM_SHORTCUT_READY 103.69m connected game-only source path; no Aquarium entry")



func _attach_aquarium_east_loop(scope:Variant=null)->void:
	var source=preload("res://scripts/aquarium_east_loop_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("AQUARIUM_EAST_LOOP_READY 177.23m connected game-only source path; no Aquarium entry")


func _attach_aquarium_west_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/aquarium_west_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("AQUARIUM_WEST_ROUTE_READY 281.83m connected game-only source path; no Aquarium entry")

func _attach_zoo_nature_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/zoo_nature_walk_data.gd")
	var d:=source.verified(data_path,scope)
	if d.is_empty():return
	var parsed:=_load_geometry([d])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("ZOO_NATURE_ROUTE_READY 86.53m game-only connected Nature Discovery-side footway")

func _attach_entrance_approach_route(scope:Variant=null)->void:
	var data:=preload("res://scripts/entrance_route_data.gd").verified(data_path,scope)
	if data.is_empty():return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=234:return
	parsed[0].label="Entrance approach"
	route_rows.append(parsed[0])
	print("ENTRANCE_APPROACH_ROUTE_READY 46.08m bidirectional game-tested route, no real access claim")

func _attach_entrance_inner_route(scope:Variant=null)->void:
	var data:=preload("res://scripts/entrance_inner_route_data.gd").verified(data_path,scope)
	if data.is_empty():return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=321:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("ENTRANCE_INNER_WALK_READY 63.67m bidirectional game-only junction walk; not connected to Hub")


func _attach_zoo_paths_route(scope:Variant=null)->void:
	var source=preload("res://scripts/zoo_paths_route_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	var checkpoint:Dictionary=source.start_checkpoint(data)
	if not checkpoint.is_empty() and canvas.base_bounds.has_point(checkpoint.point):candidates.append(checkpoint)
	print("ZOO_PATHS_WALK_READY 528.92m bidirectional game-only path; no public access claim")


func _attach_zoo_north_branch(scope:Variant=null)->void:
	var source=preload("res://scripts/zoo_north_branch_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	# Parent exact map route must also have admitted successfully.
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="zoo_paths_walk":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("ZOO_NORTH_BRANCH_READY 83.51m connected game-only branch; no onward arrival route")


func _attach_inner_underpass_link(scope:Variant=null)->void:
	var source=preload("res://scripts/inner_underpass_link_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="entrance_inner_walk":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("INNER_UNDERPASS_LINK_READY 3.57m source-tested route junction; no new checkpoint")

func _attach_inner_west_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/inner_west_walk_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="entrance_inner_walk":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("INNER_WEST_ROUTE_READY 20.74m connected game-only customer path; no onward west route, no new checkpoint")

func _attach_metropolis_west_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/metropolis_west_walk_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="inner_to_west_junction":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("METROPOLIS_WEST_ROUTE_READY 20.61m connected game-only footway; no onward route or checkpoint")

func _attach_metropolis_arrival_walk(scope:Variant=null)->void:
	var source=preload("res://scripts/metropolis_arrival_walk_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="entrance_inner_walk":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("METROPOLIS_ARRIVAL_ROUTE_READY 23.51m connected game-only footway, no new checkpoint or onward access")

func _refresh_models(snapshot:Array=[]) -> void:
	model_refresh_passes+=1
	_last_model_snapshot=_model_snapshot() if snapshot.is_empty() else snapshot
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
		var ok:=true
		var ids:Array=route.get("required_models",[route.get("required_model","")])
		for id:Variant in ids:ok=ok and available_ids.has(str(id))
		if ok:canvas.authored_routes.append(route)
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

func _inspection_action(v:Dictionary)->String:
	if not is_instance_valid(player):return ""
	var park:=player.get_parent()
	var area:=str(v.get("id",""))
	if not is_instance_valid(park) or not park.has_method("model_inspection_available") or not bool(park.call("model_inspection_available",area)):return ""
	return str(park.call("model_inspection_button",area))

func _can_inspect_hub(v:Dictionary)->bool:
	return v.get("id","")=="hub_f1" and _inspection_action(v)!=""

func _selected_hub_walk() -> Dictionary:
	if selected not in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:return {}
	for route in canvas.authored_routes:
		if route.id==selected:return route
	return {}

func _update_selection() -> void:
	_update_selection_content()
	if _layout_view.x>0.0 and _layout_text_state()!=_layout_text_key:
		layout_for(_layout_view,_layout_safe)

func _update_selection_content() -> void:
	_sync_directory()
	if directory_open:
		travel_button.disabled=true
		status.text="Choose a mapped place or available game viewpoint"
		detail.text="Selecting a row centres the map. It never moves you."
		return
	var place:=_mapped_place(selected_place)
	if selected_place==KUMALI_STATION_ID and not place.is_empty() and selected.is_empty() and selected_ride.is_empty():
		travel_button.text="MAP ONLY";travel_button.disabled=true
		status.text="Kumali station • mapped roof"
		detail.text="Reference only • shared fence edge; supports unresolved; no game destination or verified access."
		canvas.selected="";canvas.selected_ride="";canvas.selected_place=selected_place
		canvas.queue_redraw();return
	if selected_place==HERITAGE_ID and not place.is_empty() and selected.is_empty() and selected_ride.is_empty():
		travel_button.text="MAP ONLY";travel_button.disabled=true
		status.text="Historic obelisk • Grade II"
		detail.text="Historic England 1149704 • Reference only. No game destination or verified access."
		canvas.selected="";canvas.selected_ride="";canvas.selected_place=selected_place
		canvas.queue_redraw();return
	if not place.is_empty() and selected.is_empty() and selected_ride.is_empty():
		travel_button.text="MAP ONLY";travel_button.disabled=true
		status.text=str(place.name)+" • "+str(place.type)
		detail.text="Mapped location only • operating status and real access unverified"
		canvas.selected="";canvas.selected_ride="";canvas.selected_place=selected_place
		canvas.queue_redraw();return
	var walk:=_selected_hub_walk()
	if selected in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:
		travel_button.text="GUIDE WALK"
		travel_button.disabled=walk.is_empty() or not is_instance_valid(player)
		var route_name:=BROAD.title(selected) if selected in BROAD.IDS else "Muddy Duck pond-side walk" if selected=="muddy_duck_pond_loop" else "Nature Discovery side loop" if selected=="farm_nature_side_loop" else "Zoo main to north junction" if selected=="zoo_main_north_link" else "Cliff viewpoint to facilities loop" if selected=="cliff_facilities_loop" else "Western plaza footway" if selected=="metropolis_west_walk" else "Zoo main to Aquarium East shortcut" if selected=="aquarium_shortcut_walk" else "Arrival picnic-plaza footway" if selected=="metropolis_arrival_walk" else "Zoo main to Aquarium-side loop" if selected=="aquarium_east_loop" else "Zoo north to Aquarium-side path" if selected=="aquarium_west_walk" else "Inner junction to western junction" if selected=="inner_to_west_junction" else "Splish Splosh-side path" if selected=="splosh_east_walk" else "Nature Discovery-side zoo footway" if selected=="zoo_nature_walk" else "Eastern path to facilities-side footway" if selected=="cliff_facilities_walk" else "Cliff junction to eastern path" if selected=="cliff_east_walk" else "Inner junction to underpass" if selected=="inner_underpass_link" else "Zoo north junction branch" if selected=="zoo_north_branch" else "Zoo paths walk" if selected=="zoo_paths_walk" else "Entrance to inner junction" if selected=="entrance_inner_walk" else ("Entrance approach walk" if selected=="entrance_approach" else ("Hub to Cliff viewpoint walk" if selected=="hub_cliff_walk" else "Hub plaza walk"))
		status.text=message if not message.is_empty() else ("%s • %.2f m" % [route_name,float(walk.get("route_length_m",0))] if not walk.is_empty() else route_name+" unavailable")
		detail.text="On foot • source-proved game connection only; no teleport or attraction access" if selected in BROAD.IDS else "On foot • connects two Zoo path junctions • game route only; no teleport" if selected=="muddy_duck_pond_loop" else "On foot • connects two Nature Discovery path junctions • no teleport or attraction entry" if selected=="farm_nature_side_loop" else "On foot • connects Zoo main and north junction • no teleport or enclosure entry" if selected=="zoo_main_north_link" else "On foot • connects Cliff viewpoint and facilities-side paths • no teleport or facility entry" if selected=="cliff_facilities_loop" else "On foot • from verified western junction • no teleport or onward route" if selected=="metropolis_west_walk" else "On foot • connects Zoo main and Aquarium East • no teleport or enclosure entry" if selected=="aquarium_shortcut_walk" else "On foot • starts on existing inner walk • no teleport or onward route" if selected=="metropolis_arrival_walk" else "On foot • connects Zoo main and Aquarium-side paths • no teleport or Aquarium entry" if selected=="aquarium_east_loop" else "On foot • starts on Zoo north walk • no teleport or Aquarium entry" if selected=="aquarium_west_walk" else "On foot • verified western junction only • no teleport or onward route" if selected=="inner_to_west_junction" else "On foot • starts on Cliff-east path • no teleport or water play access" if selected=="splosh_east_walk" else "On foot • starts on zoo walk • no teleport or attraction entry" if selected=="zoo_nature_walk" else "On foot • starts on eastern path • no teleport or facility entry claim" if selected=="cliff_facilities_walk" else "On foot • starts on Hub–Cliff walk • no teleport or onward ride claim" if selected=="cliff_east_walk" else "On foot • stops at inner junction • no Hub connection" if selected=="entrance_inner_walk" else ("On foot • Mansion House vicinity to eastern zoo path • no teleport" if selected=="zoo_paths_walk" else ("On foot • starts on zoo walk • no arrival connection" if selected=="zoo_north_branch" else ("On foot • existing inner junction to tunnel south • no teleport" if selected=="inner_underpass_link" else "Follow the tested game walk on foot • no teleport")))
		canvas.selected=selected;canvas.selected_ride=""
		canvas.queue_redraw()
		return
	var v:=_selected_candidate()
	var action:=_inspection_action(v)
	travel_button.text=action if not action.is_empty() else ("GO TO START" if selected=="zoo_walk_start" else "GO TO VIEW")
	travel_button.disabled=v.is_empty() or not v.get("available",false) or not is_instance_valid(player) or not player.has_method("teleport_destination")
	if not message.is_empty():status.text=message
	elif not v.is_empty():status.text=v.name+(" • entrance" if v.id=="entrance" else (" • loaded" if v.loaded else (" • will stream nearby" if v.available else " • model unavailable")))
	elif not selected_ride.is_empty():
		var row:Dictionary={}
		for r in ride_rows:
			if r.id==selected_ride:row=r;break
		status.text=str(row.get("name","Mapped attraction"))+" • mapped outline only; no game destination"
	else:status.text="Tap an actual viewpoint or mapped ride outline"
	detail.text=str(v.get("source_id",""))+" • game viewpoint; public access unverified" if not v.is_empty() else "Drag / pinch • sticks pan / point • A select • B back • game walks only; real access unverified"
	if selected=="zoo_walk_start":detail.text="Separate game checkpoint teleport • real access unverified"
	canvas.selected=selected;canvas.selected_ride=selected_ride
	canvas.queue_redraw()

func _select_at(p:Vector2) -> void:
	if directory_open:
		var i:=canvas.directory_index_at(p)
		if i>=0:_select_directory(i)
		return
	message="";selected_place=""
	if not heritage_landmark.is_empty():
		var mark:=canvas.screen_from_world(heritage_landmark.point)
		if Rect2(Vector2.ZERO,canvas.size).has_point(mark) and mark.distance_to(p)<=20.0:
			selected="";selected_ride="";selected_place=HERITAGE_ID
			_update_selection();return
	# Exact surveyed map-only footprint must win over a nearby viewpoint's
	# fixed screen-pixel hit radius, especially at compact fit zoom.
	var world_point:=canvas.world_from_screen(p)
	if not kumali_station.is_empty() and Geometry2D.is_point_in_polygon(world_point,kumali_station.outline):
		selected="";selected_ride="";selected_place=KUMALI_STATION_ID
		_update_selection();return
	var best:Dictionary={};var d:=25.0
	for v in candidates:
		if not v.get("available",false):continue
		var distance:=canvas.screen_from_world(v.point).distance_to(p)
		if distance<d:d=distance;best=v
	if not best.is_empty():
		selected=best.id;selected_ride=best.get("ride_id","")
	else:
		selected="";selected_ride=""
		for route in canvas.authored_routes:
			if route.id not in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:continue
			for i in range(1,route.points.size()):
				var a:=canvas.screen_from_world(route.points[i-1])
				var b:=canvas.screen_from_world(route.points[i])
				if Geometry2D.get_closest_point_to_segment(p,a,b).distance_to(p)<=14.0:
					selected=route.id
					_update_selection()
					return
		for r in ride_rows:
			if Geometry2D.is_point_in_polygon(world_point,r.points):
				selected_ride=r.id
				for v in candidates:
					if v.get("ride_id","")==r.id and v.available:selected=v.id;break
				break
		if selected_ride.is_empty():
			var closest:=30.0
			for row:Dictionary in canvas.places:
				var nd:=canvas.screen_from_world(row.point).distance_to(p)
				if row.outline.size()>=3 and Geometry2D.is_point_in_polygon(world_point,row.outline):nd=0.0
				if nd<closest:closest=nd;selected_place=row.id
			if not selected_place.is_empty():
				_update_selection();return
			if _saki_water_contains(world_point):
				message="Saki Monkey island lake • mapped water; no game destination"
			elif _east_pond_contains(world_point):
				message="North-east mapped zoo pond • mapped water; no game destination"
			elif not _mapped_water_label(world_point).is_empty():
				message=_mapped_water_label(world_point)+" • mapped only; no game destination"
			elif canvas.north_relief!=null and canvas.north_bounds.has_point(world_point):
				message="Northern EA survey ground • public access unverified"
			elif _holiday_contains(world_point):
				message="Holiday Village • historical bare earth and mapped outlines; no structures/access validated"
			elif _context_contains(world_point):
				message="Historical surveyed surroundings • public access unverified"
			elif not canvas.base_bounds.has_point(world_point):
				message="Outside loaded survey ground"
	_update_selection()

func _next_view() -> void:
	var valid:Array[Dictionary]=[]
	for v in candidates:
		if v.get("available",false):valid.append(v)
	for route in canvas.authored_routes:
		if route.id in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:valid.append({"id":route.id,"point":route.points[0]})
	if valid.is_empty():message="No valid game viewpoints available.";_update_selection();return
	var index:=-1
	for i in range(valid.size()):
		if valid[i].id==selected:index=i;break
	var v:Dictionary=valid[(index+1)%valid.size()]
	selected=v.id;selected_ride=v.get("ride_id","");selected_place="";message=""
	canvas.centre=v.point;canvas.zoom=maxf(canvas.zoom,2.0);canvas.recompute();_update_selection()

func _travel() -> void:
	# Map heritage pin never reaches a teleport, viewpoint or guide branch.
	if selected_place in [HERITAGE_ID,KUMALI_STATION_ID]:_update_selection();return
	_refresh_models()
	if selected in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:
		var walk:=_selected_hub_walk()
		if walk.is_empty() or not is_instance_valid(player):message="Walk unavailable.";_update_selection();return
		var walk_world:=player.get_parent()
		var method:="request_broad_park_walk_guide" if selected in BROAD.IDS else "request_muddy_duck_pond_loop_guide" if selected=="muddy_duck_pond_loop" else "request_farm_nature_side_loop_guide" if selected=="farm_nature_side_loop" else "request_zoo_main_north_link_guide" if selected=="zoo_main_north_link" else "request_cliff_facilities_loop_guide" if selected=="cliff_facilities_loop" else "request_metropolis_west_walk_guide" if selected=="metropolis_west_walk" else "request_aquarium_shortcut_guide" if selected=="aquarium_shortcut_walk" else "request_metropolis_arrival_walk_guide" if selected=="metropolis_arrival_walk" else "request_aquarium_east_loop_guide" if selected=="aquarium_east_loop" else "request_aquarium_west_walk_guide" if selected=="aquarium_west_walk" else "request_inner_west_walk_guide" if selected=="inner_to_west_junction" else "request_splosh_east_walk_guide" if selected=="splosh_east_walk" else "request_zoo_nature_walk_guide" if selected=="zoo_nature_walk" else "request_cliff_facilities_walk_guide" if selected=="cliff_facilities_walk" else "request_cliff_east_walk_guide" if selected=="cliff_east_walk" else "request_underpass_link_guide" if selected=="inner_underpass_link" else "request_zoo_north_branch_guide" if selected=="zoo_north_branch" else "request_zoo_paths_walk_guide" if selected=="zoo_paths_walk" else "request_entrance_inner_walk_guide" if selected=="entrance_inner_walk" else ("request_entrance_walk_guide" if selected=="entrance_approach" else ("request_hub_cliff_walk_guide" if selected=="hub_cliff_walk" else "request_hub_walk_guide"))
		if not is_instance_valid(walk_world) or not walk_world.has_method(method):
			message="Walk guide unavailable.";_update_selection();return
		close_panel()
		if not (bool(walk_world.call(method,selected)) if selected in BROAD.IDS else bool(walk_world.call(method))):
			# Reopen the same map on failed source admission; leave the player alone.
			walk_world.request_park_map()
			message="Walk source unavailable.";_update_selection()
		return
	var v:=_selected_candidate()
	if not _inspection_action(v).is_empty():
		var park:=player.get_parent()
		if park.has_method("request_model_inspection") and bool(park.call("request_model_inspection",str(v.id))):return
		message="Model inspection is currently unavailable."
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

## The directory uses the exact saved OSM outline inventory plus the admitted
## game viewpoints. Entries are not new geometry, travel or operation claims.
func _rebuild_directory()->void:
	directory_rows.clear()
	if place_category!="rides":
		for row:Dictionary in place_rows:
			if row.category!=place_category:continue
			var dist:=""
			if canvas.player_xz.is_finite():dist=" • %dm away (map)" % roundi(row.point.distance_to(canvas.player_xz))
			directory_rows.append({"id":row.id,"ride":"","candidate":"","point":row.point,"name":row.name,"available":false,"status":str(row.type)+dist+" • map only","is_place":true})
		canvas.directory_rows=directory_rows
		canvas.rebuild_directory_layout()
		return
	for r:Dictionary in ride_rows:
		var a:=false
		var target:=""
		for v:Dictionary in candidates:
			if v.get("ride_id","")==r.id and v.get("available",false):
				a=true;target=v.id;break
		var box:=Rect2(r.points[0],Vector2.ZERO)
		for p:Vector2 in r.points:box=box.expand(p)
		directory_rows.append({"id":r.id,"ride":r.id,"candidate":target,"point":box.get_center(),"name":r.name,"available":a,"status":"Game viewpoint available" if a else "Mapped outline only • no game destination"})
	for v:Dictionary in candidates:
		if not v.get("available",false) or not str(v.get("ride_id","")).is_empty():continue
		directory_rows.append({"id":v.id,"ride":"","candidate":v.id,"point":v.point,"name":v.name,"available":true,"status":"Game viewpoint available"})
	for route:Dictionary in canvas.authored_routes:
		if route.id in ["hub_west_plaza","entrance_approach","hub_cliff_walk","entrance_inner_walk","zoo_paths_walk","zoo_north_branch","aquarium_west_walk","aquarium_east_loop","aquarium_shortcut_walk","inner_underpass_link","cliff_east_walk","splosh_east_walk","cliff_facilities_walk","zoo_nature_walk","inner_to_west_junction","metropolis_west_walk","metropolis_arrival_walk","zoo_main_north_link","cliff_facilities_loop","farm_nature_side_loop","muddy_duck_pond_loop","arrival_approach_continuation","cliff_eastern_plaza_loop","zoo_far_east_spur"]:
			var title:=BROAD.title(route.id) if route.id in BROAD.IDS else "Muddy Duck pond-side walk" if route.id=="muddy_duck_pond_loop" else "Nature Discovery side loop" if route.id=="farm_nature_side_loop" else "Zoo main to north junction" if route.id=="zoo_main_north_link" else "Cliff viewpoint to facilities loop" if route.id=="cliff_facilities_loop" else "Western plaza footway" if route.id=="metropolis_west_walk" else "Zoo main to Aquarium East shortcut" if route.id=="aquarium_shortcut_walk" else "Arrival picnic-plaza footway" if route.id=="metropolis_arrival_walk" else "Zoo main to Aquarium-side loop" if route.id=="aquarium_east_loop" else "Zoo north to Aquarium-side path" if route.id=="aquarium_west_walk" else "Inner junction to western junction" if route.id=="inner_to_west_junction" else "Splish Splosh-side path" if route.id=="splosh_east_walk" else "Nature Discovery-side zoo footway" if route.id=="zoo_nature_walk" else "Eastern path to facilities-side footway" if route.id=="cliff_facilities_walk" else "Cliff junction to eastern path" if route.id=="cliff_east_walk" else "Inner junction to underpass" if route.id=="inner_underpass_link" else "Zoo north junction branch" if route.id=="zoo_north_branch" else "Zoo paths walk" if route.id=="zoo_paths_walk" else "Entrance to inner junction" if route.id=="entrance_inner_walk" else ("Entrance approach walk" if route.id=="entrance_approach" else ("Hub to Cliff viewpoint walk" if route.id=="hub_cliff_walk" else "Hub plaza walk"))
			directory_rows.append({"id":route.id,"ride":"","candidate":route.id,"point":route.points[0],"name":title,"available":true,"status":"Game-tested walking guide"})
	directory_rows.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return str(a.name).naturalnocasecmp_to(str(b.name))<0)
	canvas.directory_rows=directory_rows
	canvas.rebuild_directory_layout()
func _sync_directory()->void:
	canvas.directory_open=directory_open
	canvas.directory_title=str(PLACE_NAMES.get(place_category,"Rides"))
	_update_place_overlay()
	if directory_open:
		_rebuild_directory()
		directory_page=clampi(directory_page,0,canvas.directory_page_count()-1)
		canvas.directory_page=directory_page
	toolbar[0].text="PREV" if directory_open else "−"
	toolbar[1].text="NEXT" if directory_open else "+"
	toolbar[2].text="CATEGORY" if directory_open else "FIT"
	toolbar[3].text="MAP" if directory_open else "PLACES"
	toolbar[0].disabled=directory_open and directory_page<=0
	toolbar[1].disabled=directory_open and directory_page>=canvas.directory_page_count()-1
	toolbar[2].disabled=directory_open and place_rows.is_empty()
	canvas.queue_redraw()
func _toggle_directory()->void:
	directory_open=not directory_open
	if directory_open:
		touch_buttons.clear();map_touches.clear();touch_origins.clear();mouse_down=false
		directory_page=0
	_update_selection()
func _back_action()->void:
	if directory_open:_toggle_directory()
	else:close_panel()
func _select_directory(i:int)->void:
	if i<0 or i>=directory_rows.size():return
	var row:=directory_rows[i]
	selected=str(row.candidate);selected_ride=str(row.ride);selected_place=str(row.id) if row.get("is_place",false) else "";message=""
	directory_open=false
	canvas.centre=row.point
	canvas.zoom=maxf(canvas.zoom,4.0)
	canvas.recompute()
	_update_selection()
func _fit()->void:
	if directory_open:
		if place_rows.is_empty():return
		place_category=PLACE_CATEGORIES[(PLACE_CATEGORIES.find(place_category)+1)%PLACE_CATEGORIES.size()]
		directory_page=0;_sync_directory()
	else:canvas.fit()
func _zoom_button(factor:float)->void:
	if directory_open:
		directory_page+=1 if factor>1.0 else -1
		_sync_directory()
	else:canvas.zoom_at(factor,canvas.size*0.5)

static func safe_insets(view:Vector2,screen:Vector2,safe:Rect2)->Vector4:
	if screen.x<=0 or screen.y<=0 or safe.size.x<=0 or safe.size.y<=0:return Vector4.ZERO
	var ratio:=view/screen
	return Vector4(clampf(safe.position.x*ratio.x,0,view.x*0.32),clampf(safe.position.y*ratio.y,0,view.y*0.32),clampf((screen.x-safe.end.x)*ratio.x,0,view.x*0.32),clampf((screen.y-safe.end.y)*ratio.y,0,view.y*0.32))

func _layout_for_view()->void:
	if not is_instance_valid(surface):return
	var v:=get_viewport().get_visible_rect().size
	if v.x<160 or v.y<160:v=Vector2(1280,720)
	layout_for(v,safe_insets(v,Vector2(DisplayServer.screen_get_size()),Rect2(DisplayServer.get_display_safe_area())))

# Read the actual wrapped line count using the configured Label, retaining all
# text/credit characters. Add a measured line-spacing allowance instead of a
# fixed caption height. No map data refresh, digest, or route probe is involved.
func _layout_label_height(l:Label,width:float,fs:int)->float:
	l.add_theme_font_size_override("font_size",fs)
	l.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	l.size=Vector2(width,1.0)
	var lines:=maxi(1,l.get_line_count())
	var h:=ceilf(l.get_theme_font("font").get_height(fs)*lines+float(l.get_theme_constant("line_spacing"))*maxi(0,lines-1))+2.0
	l.size=Vector2(width,h)
	return h

func _layout_text_state()->Array:
	var result:Array=[directory_open,progress.text,status.text,detail.text]
	for b:Button in toolbar:result.append(b.text)
	return result

func _cancel_relayout_gesture()->void:
	var active:=not map_touches.is_empty() or not touch_buttons.is_empty() or mouse_down
	map_touches.clear();touch_origins.clear();touch_buttons.clear();mouse_down=false;mouse_moved=false;touch_moved=false
	if active and is_instance_valid(player):
		var pad:Variant=player.get("gamepad")
		if pad!=null and pad.has_method("reset_sticks"):pad.reset_sticks()

func layout_for(view:Vector2,safe:Vector4)->void:
	var before_canvas:=Rect2(canvas.position,canvas.size)
	var before_buttons:Array[Rect2]=[]
	for b:Button in toolbar+[close_button]:before_buttons.append(Rect2(b.position,b.size))
	var changed_view:=_layout_view!=view or _layout_safe!=safe
	_layout_view=view;_layout_safe=safe
	var scale:=clampf(minf(view.x,view.y)/720.0,0.68,1.3)
	var pad:=maxf(8.0,12.0*scale);var gap:=maxf(4.0,6.0*scale)
	var x:=safe.x+pad;var y:=safe.y+pad;var w:=maxf(1.0,view.x-safe.x-safe.z-2*pad)
	var bottom:=view.y-safe.w-pad
	var bh:=maxf(48.0,53.0*scale)
	var close_w:=maxf(68.0,90.0*scale)
	close_button.position=Vector2(x+w-close_w,y);close_button.size=Vector2(close_w,bh)
	close_button.add_theme_font_size_override("font_size",maxi(12,roundi(16*scale)))
	header.text="PARK MAP  •  NORTH UP";header.position=Vector2(x,y)
	var header_w:=maxf(1.0,w-close_w-gap)
	var header_h:=_layout_label_height(header,header_w,maxi(13,roundi(20*scale)))
	progress.position=Vector2(x,y+header_h+gap)
	var progress_h:=_layout_label_height(progress,header_w,maxi(11,roundi(13*scale)))
	var each:float=(w-4*gap)/5.0
	var split_action:=false
	for b:Button in toolbar:
		var fs:=maxi(11,roundi(16*scale if each>100 else 13*scale))
		b.add_theme_font_size_override("font_size",fs)
		var skin:=b.get_theme_stylebox("normal")
		var need:=b.get_theme_font("font").get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x+skin.get_margin(SIDE_LEFT)+skin.get_margin(SIDE_RIGHT)+4.0
		if need>each:split_action=true
	var bar_y:=bottom-bh
	if split_action:
		bar_y-=bh+gap
		each=(w-3*gap)/4.0
	for i in range(toolbar.size()):
		var b:=toolbar[i]
		if split_action and i==toolbar.size()-1:
			b.position=Vector2(x,bottom-bh);b.size=Vector2(w,bh)
		else:
			b.position=Vector2(x+i*(each+gap),bar_y);b.size=Vector2(each,bh)
	var detail_h:=_layout_label_height(detail,w,maxi(11,roundi(13*scale)))
	detail.position=Vector2(x,bar_y-gap-detail_h)
	var status_h:=_layout_label_height(status,w,maxi(13,roundi(17*scale)))
	status.position=Vector2(x,detail.position.y-gap-status_h)
	legend.text="© OpenStreetMap contributors (ODbL) • EA LiDAR 2021 (OGL) • OS OpenData © Crown copyright 2026" if directory_open else "Cyan: loaded/authored route • Amber: model available • Grey: mapped only • Blue: mapped water • Outline: water/wet-play zone • Green/purple: places • Diamond: historic reference • Lilac fill: mapped station\n© OpenStreetMap contributors (ODbL) • EA LiDAR 2021 (OGL) • OS OpenData © Crown copyright 2026"
	if not directory_open and not canvas.daktari_reference.is_empty():
		legend.text=legend.text.replace("\n©"," • Pink dash: Daktari approx. (no guide), □ station, × crossing\n©")
	var legend_h:=_layout_label_height(legend,w,maxi(11,roundi(12*scale)))
	var map_top:=y+maxf(bh,header_h+gap+progress_h)+gap
	var rail_visible:=not directory_open and not canvas.daktari_reference.is_empty()
	if rail_visible and status.position.y-gap-legend_h-gap-map_top<72.0:
		# Only compact the overlay-enabled legend; retain every prior meaning and all credits.
		legend.text="Cyan: loaded/authored route • Amber: model available • Grey: mapped only • Blue: mapped water • Outline: water/wet-play • Green/purple: places • Diamond: historic ref. • Lilac fill: mapped station • Pink dash: Daktari approx. (no guide); □ station; × crossing\n© OpenStreetMap contributors (ODbL) • EA LiDAR 2021 (OGL) • OS OpenData © Crown copyright 2026"
		legend_h=_layout_label_height(legend,w,11)
	legend.position=Vector2(x,status.position.y-gap-legend_h)
	var available_h:=legend.position.y-gap-map_top
	# Never let the former 72px minimum overlap the additional legend.
	# Actual populated layout QA still requires at least 72px for usable map targets.
	canvas.position=Vector2(x,map_top);canvas.size=Vector2(w,maxf(1.0,available_h) if rail_visible else maxf(72.0,available_h))
	canvas.recompute()
	if directory_open:_sync_directory()
	var geometry_changed:=changed_view or before_canvas!=Rect2(canvas.position,canvas.size)
	var after_buttons:Array=toolbar+[close_button]
	for i in range(after_buttons.size()):
		if before_buttons[i]!=Rect2(after_buttons[i].position,after_buttons[i].size):geometry_changed=true
	if geometry_changed:_cancel_relayout_gesture()
	_layout_text_key=_layout_text_state()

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
		if directory_open and map_touches.has(event.index):
			if (event.position-canvas.position).distance_to(touch_origins[event.index])>7:touch_moved=true
		elif map_touches.has(event.index):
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
			if event.button_index==MOUSE_BUTTON_WHEEL_UP and event.pressed:
				if directory_open:_zoom_button(0.75)
				else:canvas.zoom_at(1.18,event.position-canvas.position)
			elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
				if directory_open:_zoom_button(1.333333)
				else:canvas.zoom_at(0.85,event.position-canvas.position)
			elif event.button_index==MOUSE_BUTTON_LEFT:
				if event.pressed:mouse_down=true;mouse_moved=false;mouse_origin=event.position
				elif mouse_down:
					if not mouse_moved:_select_at(event.position-canvas.position)
					mouse_down=false
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and mouse_down:
		if event.position.distance_to(mouse_origin)>7:mouse_moved=true
		if mouse_moved and not directory_open:canvas.pan(event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE:_back_action();get_viewport().set_input_as_handled()

func _notification(what:int)->void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and opened:
		# Directory or map consumes Back before exposing the underlying non-modal guide.
		var park:Node=player.get_parent() if is_instance_valid(player) else null
		if is_instance_valid(park) and park.has_method("claim_android_back") and not bool(park.call("claim_android_back")):return
		_back_action()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		touch_buttons.clear();map_touches.clear();touch_origins.clear();mouse_down=false


func _attach_zoo_main_north_link(scope:Variant=null)->void:
	var source=preload("res://scripts/zoo_main_north_link_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parents:Dictionary={"zoo_paths_walk":false,"zoo_north_branch":false}
	for row:Dictionary in route_rows:
		if parents.has(row.id):parents[row.id]=true
	if not parents["zoo_paths_walk"] or not parents["zoo_north_branch"]:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("ZOO_MAIN_NORTH_LINK_READY ",source.LENGTH_M,"m connected game-only footway; no new checkpoint")


func _attach_cliff_facilities_loop(scope:Variant=null)->void:
	var source=preload("res://scripts/cliff_facilities_loop_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parents:Dictionary={"hub_cliff_walk":false,"cliff_facilities_walk":false}
	for row:Dictionary in route_rows:
		if parents.has(row.id):parents[row.id]=true
	if not parents["hub_cliff_walk"] or not parents["cliff_facilities_walk"]:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("CLIFF_FACILITIES_LOOP_READY ",source.LENGTH_M,"m connected game-only footway; no new checkpoint")


func _attach_farm_nature_side_loop(scope:Variant=null)->void:
	var source=preload("res://scripts/farm_nature_side_loop_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parent_ok:=false
	for row:Dictionary in route_rows:
		if row.id=="zoo_nature_walk":parent_ok=true;break
	if not parent_ok:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("FARM_NATURE_SIDE_LOOP_READY ",source.LENGTH_M,"m connected game-only footway; no new checkpoint")


func _attach_muddy_duck_pond_loop(scope:Variant=null)->void:
	var source=preload("res://scripts/muddy_duck_pond_loop_data.gd")
	var data:=source.verified(data_path,scope)
	if data.is_empty():return
	var parents:=0
	for row:Dictionary in route_rows:
		if row.id=="zoo_paths_walk":parents+=1
		if row.id=="muddy_duck_pond_loop":return
	if parents!=1:return
	var parsed:=_load_geometry([data])
	if parsed.size()!=1 or parsed[0].points.size()!=source.POINT_COUNT:return
	for point:Vector2 in parsed[0].points:
		if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):return
	route_rows.append(parsed[0])
	print("MUDDY_DUCK_POND_LOOP_READY ",source.LENGTH_M,"m connected game-only footway; no new checkpoint")

func _attach_broad_park_walk_group(scope:Variant=null)->void:
	for id:String in BROAD.IDS:
		var data:=BROAD.verified(id,data_path,scope)
		if data.is_empty():continue
		var parents:=0;var duplicate:=false
		for row:Dictionary in route_rows:
			if row.id==BROAD.ROUTES[id].parent:parents+=1
			if row.id==id:duplicate=true
		if parents!=1 or duplicate:continue
		var parsed:=_load_geometry([data])
		if parsed.size()!=1 or parsed[0].points.size()!=BROAD.ROUTES[id].count:continue
		var finite:=true
		for point:Vector2 in parsed[0].points:
			if not is_instance_valid(terrain) or not is_finite(float(terrain.call("height_at",point.x,point.y))):finite=false;break
		if not finite:continue
		route_rows.append(parsed[0])
		print("BROAD_PARK_WALK_READY ",id," ",BROAD.length_m(id),"m connected game-only path")
