extends SceneTree
func _initialize()->void:call_deferred("run")
func run()->void:
	var w:Node=(load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(w);current_scene=w
	var p:Node=w.player
	for sample in [[Vector2(1280,720),Vector4(22,16,26,20)],[Vector2(1560,720),Vector4(78,0,50,24)],[Vector2(390,844),Vector4(10,48,10,34)],[Vector2(640,360),Vector4(16,8,16,10)]]:
		var view:Vector2=sample[0];var safe:Vector4=sample[1]
		p.layout_hud_for(view,safe)
		var safe_rect:=Rect2(Vector2(safe.x,safe.y),view-Vector2(safe.x+safe.z,safe.y+safe.w))
		var buttons:Array=p.action_buttons
		assert(buttons.size()==6) # original five controls plus Visit
		for i in buttons.size():
			var b:Button=buttons[i]
			var rect:=b.get_global_rect()
			if not safe_rect.encloses(rect) or rect.size.y<47.99: print("LAYOUT_FAIL ",view," ",b.text," ",rect," safe ",safe_rect)
			assert(safe_rect.encloses(rect) and rect.size.y>=47.99)
			assert(not rect.has_point(p.stick.centre))
			for j in range(i+1,buttons.size()):assert(not rect.intersects(buttons[j].get_global_rect()))
		print("P05_GFX_LAYOUT_PASS ",view," ",p.quality_button.get_global_rect())
	quit()
