extends SceneTree
## External V3 directory-only fixture; exact live text and real UI hit callbacks,
## synthetic catalog entries only (not route admission or physical access).
const PANEL=preload("res://scripts/park_map_panel.gd")
const PAD=preload("res://scripts/gamepad_input.gd")
var checks:=0
var fails:=0
func ck(ok:bool,description:String)->void:
 checks+=1
 if not ok:fails+=1;printerr("FAIL ",description)
func _initialize()->void:call_deferred("run")
func test_rows(m:Node,tag:String)->void:
 var c=m.canvas
 var font:=ThemeDB.fallback_font
 var width:float=c.size.x-34.0
 var count:int=c.rows_per_page()
 var total:int=c.directory_page_count()
 ck(c.directory_line_cache.size()==c.directory_rows.size(),tag+" all rows measured")
 ck(c.DIR_HEADER+c.directory_row_height<=c.size.y+0.01,tag+" full row fits compact viewport")
 ck(c.directory_row_height>=48.0,tag+" row touch target >=48")
 for i in range(c.directory_rows.size()):
  var row:Dictionary=c.directory_rows[i]
  var lines:Dictionary=c.directory_line_cache[i]
  ck(" ".join(lines.names)==row.name,tag+" name no dropped chars "+str(row.name))
  ck(" ".join(lines.statuses)==row.status,tag+" status no dropped chars "+str(row.status))
  for line:String in lines.names:ck(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x<=width+0.01,tag+" name width "+line)
  for line:String in lines.statuses:ck(font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x<=width+0.01,tag+" status width "+line)
 for page in range(total):
  m.directory_page=page;m._sync_directory()
  ck(c.directory_page==page,tag+" page accepted "+str(page))
  for slot in range(count):
   var i:=page*count+slot
   var top:float=c.DIR_HEADER+slot*c.directory_row_height
   var at:=Vector2(20.0,top+c.directory_row_height*0.5)
   if i<c.directory_rows.size():
    ck(c.directory_index_at(at)==i,tag+" paged hit center "+str(i))
    ck(c.directory_index_at(Vector2(20.0,top+0.1))==i,tag+" top row hit "+str(i))
   else:ck(c.directory_index_at(at)==-1,tag+" empty slot not hit")
 ck(c.directory_index_at(Vector2(20,3))==-1,tag+" header not hit")
func run()->void:
 var m:=PANEL.new();root.add_child(m);m.surface.show();m.opened=true
 # Current P75 real route IDs drive the production directory's exact name/status
 # choices. Minimal point payload is a UI-only stand-in and cannot travel.
 for id in ["cliff_facilities_walk","cliff_facilities_loop","aquarium_shortcut_walk","farm_nature_side_loop","zoo_nature_walk","zoo_main_north_link","metropolis_arrival_walk"]:
  m.canvas.authored_routes.append({"id":id,"points":PackedVector2Array([Vector2(10,10),Vector2(12,10)])})
 m.ride_rows.append({"id":"mock-mapped-only-ui","name":"Runaway Mine Train","points":PackedVector2Array([Vector2(1,1),Vector2(2,2)])})
 m.directory_open=true;m._update_selection()
 for row:Array in [["landscape",Vector2(1560,720),Vector4(44,0,48,0)],["compact portrait",Vector2(340,640),Vector4(15,45,15,32)],["small landscape",Vector2(640,360),Vector4(12,6,12,10)]]:
  m.layout_for(row[1],row[2]);await process_frame
  test_rows(m,row[0]);ck("© OpenStreetMap contributors" in m.legend.text and "EA LiDAR" in m.legend.text and "OS OpenData" in m.legend.text,row[0]+" full legal attribution")
  ck(m.canvas.get_global_rect().end.y<=m.legend.get_global_rect().position.y+1.0,row[0]+" directory and credits separated")
  ck("never moves you" in m.detail.text,row[0]+" directory selection disclosure")
 # Actual production touch hit uses same dynamic row height, no old 48px assumption.
 m.layout_for(Vector2(340,640),Vector4(15,45,15,32));m.directory_page=0;m._sync_directory()
 var case_index:=0
 for i in range(m.directory_rows.size()):
  if m.directory_rows[i].id=="cliff_facilities_walk":case_index=i;break
 var count:=m.canvas.rows_per_page();m.directory_page=floori(float(case_index)/count);m._sync_directory()
 var slot:=case_index%count
 var local:=Vector2(20,m.canvas.DIR_HEADER+(float(slot)+0.5)*m.canvas.directory_row_height)
 var e:=InputEventScreenTouch.new();e.index=10;e.position=m.canvas.get_global_rect().position+local;e.pressed=true;m._input(e);e.pressed=false;m._input(e)
 ck(not m.directory_open and m.selected=="cliff_facilities_walk" and m.travel_button.text=="GUIDE WALK","actual wrapped-row touch selects correct identity, not travel")
 ck("no teleport" in m.detail.text and "Cyan:" in m.legend.text,"route warning and full map color key restored")
 # Right cursor uses existing normalized resize and selects within page geometry.
 m._toggle_directory();m.directory_page=0;m._sync_directory()
 var pad:=PAD.new();pad._show_cursor(m)
 pad.cursor_point=Vector2(m.canvas.size.x-10,m.canvas.size.y-10);pad._sync_cursor(m)
 m.layout_for(Vector2(1560,720),Vector4(44,0,48,0));pad._sync_cursor(m)
 ck(Rect2(Vector2.ZERO,m.canvas.size).encloses(Rect2(pad.cursor.position,pad.cursor.size)),"controller cursor wholly visible after directory resize")
 pad.clear_focus()
 print("P75R_DIRECTORY_WRAP_V3_","PASS" if fails==0 else "FAIL"," checks=",checks," fails=",fails)
 quit(1 if fails else 0)
