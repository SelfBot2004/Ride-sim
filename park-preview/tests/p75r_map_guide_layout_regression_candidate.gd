extends SceneTree
## SOURCE-ONLY proposed UI regression. External script, no world/map data loads.
## Not executed. Current source expected to fail precise clipping/touch cases.
const MapPanel = preload("res://scripts/park_map_panel.gd")
const GuidePanel = preload("res://scripts/navigator_queue_guide.gd")
var checks := 0
var fails := 0
func ck(ok: bool, message: String) -> void:
 checks += 1
 if not ok:
  fails += 1
  printerr("FAIL ", message)
func _initialize() -> void:
 call_deferred("run")
func no_clip(label: Label, tag: String) -> void:
 var font := label.get_theme_font("font")
 var fs := label.get_theme_font_size("font_size")
 if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
  for line: String in label.text.split("\n"):
   var needed := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
   ck(needed <= label.size.x + 1.0, tag + " horizontal needed=" + str(needed) + " actual=" + str(label.size.x))
 ck(label.get_visible_line_count()==label.get_line_count(), tag + " vertical visible=" + str(label.get_visible_line_count()) + "/" + str(label.get_line_count()))
func button_fit(b: Button, safe_rect: Rect2, tag: String) -> void:
 var font := b.get_theme_font("font")
 var fs := b.get_theme_font_size("font_size")
 var style := b.get_theme_stylebox("normal")
 var need := font.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x + style.get_margin(SIDE_LEFT) + style.get_margin(SIDE_RIGHT)
 ck(need<=b.size.x+1.0,tag+" caption "+b.text+" needs "+str(need)+" actual "+str(b.size.x))
 ck(safe_rect.encloses(b.get_global_rect()),tag+" safe button "+b.text)
func safe_rect(v: Vector2,s: Vector4)->Rect2:
 return Rect2(Vector2(s.x,s.y),v-Vector2(s.x+s.z,s.y+s.w))
func run() -> void:
 var m := MapPanel.new()
 var g := GuidePanel.new()
 root.add_child(m);root.add_child(g)
 m.surface.show();g.surface.show()
 # The exact live copy of several existing app strings, not alternate claim text.
 # No source route/data changes; physical scene not instantiated.
 var cases := [
  ["base-landscape",Vector2(1280,720),Vector4.ZERO],
  ["A15-ratio-landscape-notch-left-nav-right",Vector2(1560,720),Vector4(44,0,48,0)],
  ["A15-ratio-landscape-notch-right-nav-left",Vector2(1560,720),Vector4(48,0,44,0)],
  ["A15-portrait-fallback",Vector2(390,844),Vector4(0,45,0,32)],
  ["existing-narrow-portrait-stress",Vector2(340,640),Vector4(15,45,15,32)],
  ["existing-small-landscape-stress",Vector2(640,360),Vector4(12,6,12,10)]
 ]
 for row: Array in cases:
  var tag: String=row[0]
  var v: Vector2=row[1]
  var s: Vector4=row[2]
  m.progress.text="Models: 12 loaded / 12 available  •  0 not resident  •  0 missing"
  m.status.text="Zoo main to Aquarium East shortcut • 103.69 m"
  m.detail.text="On foot • connects Zoo main and Aquarium East • no teleport or enclosure entry"
  m.travel_button.text="GUIDE WALK"
  g.title_label.text="CLIFF VIEWPOINT–FACILITIES LOOP"
  g.status_label.text="Walk toward facilities-side junction"
  g.detail_label.text="Game walk • real access unverified"
  m.layout_for(v,s);g.layout_for(v,s)
  await process_frame
  for l: Label in [m.header,m.progress,m.legend,m.status,m.detail]:
   no_clip(l,tag+" map "+l.text.left(25))
  for l: Label in [g.title_label,g.status_label,g.detail_label]:
   no_clip(l,tag+" guide "+l.text.left(25))
  var r := safe_rect(v,s)
  for b: Button in m.toolbar+[m.close_button]:button_fit(b,r,tag)
  button_fit(g.close_button,r,tag)
  # Existing directory captions share the same toolbar width.
  m.toolbar[0].text="PREV";m.toolbar[1].text="NEXT";m.toolbar[2].text="CATEGORY";m.toolbar[3].text="MAP"
  m.layout_for(v,s)
  await process_frame
  for b: Button in m.toolbar:button_fit(b,r,tag+" directory")
  m.toolbar[0].text="−";m.toolbar[1].text="+";m.toolbar[2].text="FIT";m.toolbar[3].text="PLACES"
  m.layout_for(v,s)
  ck(r.encloses(m.canvas.get_global_rect()),tag+" canvas safe")
  ck(m.canvas.get_global_rect().end.y<=m.legend.get_global_rect().position.y+1.0,tag+" map and legend do not overlap")
  ck(m.progress.get_global_rect().end.y<=m.canvas.get_global_rect().position.y+1.0,tag+" map and top labels do not overlap")
  for l: Label in [m.header,m.progress,m.legend,m.status,m.detail]:ck(r.encloses(l.get_global_rect()),tag+" map label safe")
  ck(r.encloses(g.card.get_global_rect()),tag+" guide safe")
  # Check actual label bounds and progress separation, not only outer card.
  ck(g.detail_label.position.y+g.detail_label.size.y<=g.progress_bar.position.y+1.0,tag+" guide text above progress")
  m.status.text="Northern EA survey ground • mapped outline only; no game destination"
  m.detail.text="Reference only • shared fence edge; supports unresolved; no game destination or verified access."
  m.travel_button.text="INSPECT VELOCITY"
  m.layout_for(v,s);await process_frame
  no_clip(m.status,tag+" long status");no_clip(m.detail,tag+" long disclosure");no_clip(m.legend,tag+" credits retained")
  button_fit(m.travel_button,r,tag+" long action")
  ck(m.canvas.get_global_rect().end.y<=m.legend.get_global_rect().position.y+1.0,tag+" long text map and legend separated")
 # Gesture cancellation after layout change, regardless of mapped data.
 # No direct _select_at: inject actual existing panel touch handler.
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0))
 m.opened=true;m.canvas.zoom=4.0;m.canvas.recompute()
 var e := InputEventScreenTouch.new();e.index=8;e.pressed=true;e.position=m.canvas.get_global_rect().get_center();m._input(e)
 ck(m.map_touches.has(8),"touch captured before layout")
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0))
 ck(m.map_touches.has(8),"identical layout preserves stationary captured touch")
 m.layout_for(Vector2(390,844),Vector4(0,45,0,32))
 ck(m.map_touches.is_empty() and m.touch_origins.is_empty() and m.touch_buttons.is_empty() and not m.mouse_down,"layout change cancels old coordinate gesture")
 var after:=m.canvas.centre
 var drag:=InputEventScreenDrag.new();drag.index=8;drag.position=m.canvas.get_global_rect().get_center()+Vector2(24,0);drag.relative=Vector2(24,0);m._input(drag)
 ck(m.canvas.centre.distance_to(after)<0.0001,"post-rotation stale touch drag does not pan")
 e.pressed=false;e.position=drag.position;m._input(e)
 ck(m.map_touches.is_empty() and m.touch_origins.is_empty(),"old release leaves no captured gesture")
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0));m.canvas.zoom=2.0;m.canvas.recompute()
 e.index=9;e.pressed=true;e.position=m.toolbar[1].get_global_rect().get_center();m._input(e)
 ck(m.touch_buttons.has(9),"actual plus touch captured")
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0))
 e.pressed=false;m._input(e)
 ck(m.canvas.zoom>2.5,"stationary same-layout actual plus tap activates once")
 var zoom:=m.canvas.zoom
 e.pressed=true;e.position=m.toolbar[1].get_global_rect().get_center();m._input(e)
 m.layout_for(Vector2(390,844),Vector4(0,45,0,32))
 e.pressed=false;e.position=m.toolbar[1].get_global_rect().get_center();m._input(e)
 ck(is_equal_approx(m.canvas.zoom,zoom),"stale plus release cannot activate")
 var mb:=InputEventMouseButton.new();mb.button_index=MOUSE_BUTTON_LEFT;mb.pressed=true;mb.position=m.canvas.get_global_rect().get_center();m._input(mb)
 ck(m.mouse_down,"mouse capture before relayout")
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0));after=m.canvas.centre
 var mm:=InputEventMouseMotion.new();mm.position=m.canvas.get_global_rect().get_center()+Vector2(20,0);mm.relative=Vector2(20,0);m._input(mm)
 ck(not m.mouse_down and m.canvas.centre.distance_to(after)<0.0001,"stale mouse drag cannot pan")
 mb.pressed=false;mb.position=mm.position;m._input(mb)
 m.opened=false
 g.opened=true;g.surface.show();g.layout_for(Vector2(1560,720),Vector4(44,0,48,0))
 e.index=13;e.pressed=true;e.position=g.close_button.get_global_rect().get_center();g._input(e)
 ck(g._touches.has(13),"actual guide close captured")
 g.layout_for(Vector2(390,844),Vector4(0,45,0,32))
 e.pressed=false;e.position=g.close_button.get_global_rect().get_center();g._input(e)
 ck(g.opened and g._touches.is_empty(),"stale guide close release cancelled")
 e.pressed=true;g._input(e);g.layout_for(Vector2(390,844),Vector4(0,45,0,32));e.pressed=false;g._input(e)
 ck(not g.opened,"same-layout actual guide close taps normally")
 print("P75R_MAP_GUIDE_LAYOUT_", "PASS" if fails==0 else "FAIL", " checks=",checks," fails=",fails)
 quit(1 if fails else 0)
