extends SceneTree
const PANEL=preload("res://scripts/park_map_panel.gd")
class LoaderFixture extends Node:
	var records:Array[Dictionary]=[]
	var loaded_model_ids:Array[String]=[]
	var missing_model_ids:Array[String]=[]
class PlayerFixture extends Node3D:
	var modal:=false
	var teleport_count:=0
	func register_touch_exclusion(_c:Control)->void:pass
	func set_park_map_modal(v:bool)->void:modal=v
	func teleport_destination(v:Vector3)->bool:
		position=v;teleport_count+=1;return true
var failures:=0
var checks:=0
func ck(ok:bool,msg:String)->void:
	checks+=1
	if not ok:failures+=1;push_error(msg)
func _initialize()->void:call_deferred("run")
func run()->void:
	root.size=Vector2i(1280,720)
	var t:=Node3D.new();t.set_script(load("res://scripts/terrain.gd"));root.add_child(t)
	var l:=LoaderFixture.new();root.add_child(l)
	var player:=PlayerFixture.new();root.add_child(player)
	var panel:=PANEL.new();root.add_child(panel)
	panel.open_panel(l,t,player,Vector3(-60.3,0.16,154.0))
	await process_frame
	panel.toolbar[3].pressed.emit()
	ck(panel.directory_open and panel.canvas.directory_open,"Directory opens from map toolbar")
	ck(panel.travel_button.disabled and player.modal,"No travel or player inputs in directory")
	var source:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/park_map_data.json"))
	var names:Dictionary={}
	for r in panel.directory_rows:
		names[r.id]=r.name
	ck(names.size()==21,"20 source rides + entrance only with absent models")
	for r in source.rides:ck(names.get(r.id,"")==r.name,"Exact source name "+r.id)
	for f in [[Vector2(1280,720),Vector4(32,18,24,20)],[Vector2(1560,720),Vector4(72,0,50,24)],[Vector2(390,844),Vector4(8,48,8,34)],[Vector2(640,360),Vector4(12,6,12,10)]]:
		panel.layout_for(f[0],f[1]);await process_frame
		var c:=panel.canvas
		var safe:=Rect2(Vector2(f[1].x,f[1].y),f[0]-Vector2(f[1].x+f[1].z,f[1].y+f[1].w))
		ck(safe.encloses(c.get_global_rect()),"Safe directory layout")
		for b in panel.toolbar:ck(safe.encloses(b.get_global_rect()) and b.size.y>=48,"Safe toolbar touch")
		ck(c.rows_per_page()>=1,"Usable row count")
		ck(c.directory_index_at(Vector2(10,5))==-1,"No header selection")
		panel.directory_page=0;panel._sync_directory()
		var ids:Dictionary={}
		for page in range(c.directory_page_count()):
			for i in range(c.rows_per_page()):
				var p:=Vector2(20,c.DIR_HEADER+i*c.DIR_ROW+10)
				var idx:=c.directory_index_at(p)
				if idx>=0:ids[panel.directory_rows[idx].id]=true
			if page<c.directory_page_count()-1:panel.toolbar[1].pressed.emit()
		ck(ids.size()==21,"All rows reachable at viewport "+str(f[0]))
		ck(panel.toolbar[1].disabled,"Last page next disabled")
		panel.directory_page=0;panel._sync_directory()
		ck(panel.toolbar[0].disabled,"First page prev disabled")
	panel.layout_for(Vector2(1280,720),Vector4.ZERO)
	var i:=-1
	for k in range(panel.directory_rows.size()):
		if panel.directory_rows[k].id=="kumali":i=k;break
	ck(i>=0,"Kumali mapped outline exists")
	panel._select_directory(i)
	ck(not panel.directory_open and panel.selected_ride=="kumali" and panel.travel_button.disabled,"Mapped-only selection cannot travel")
	ck(player.teleport_count==0 and player.position==Vector3.ZERO,"Directory never moves player")
	panel.toolbar[3].pressed.emit()
	var j:=-1
	for k in range(panel.directory_rows.size()):
		if panel.directory_rows[k].id=="entrance":j=k;break
	panel._select_directory(j)
	ck(panel.selected=="entrance" and not panel.travel_button.disabled,"Admitted entrance actionable from map only")
	ck(player.teleport_count==0,"No automatic travel")
	panel.toolbar[3].pressed.emit();panel._back_action()
	ck(panel.opened and not panel.directory_open and player.modal,"Back closes directory before map")
	panel._back_action()
	ck(not panel.opened and not player.modal,"Back then closes map")
	print("P11_RIDE_DIRECTORY ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
