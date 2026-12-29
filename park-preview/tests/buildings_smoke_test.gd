extends SceneTree
## Standalone actual terrain + building previews (no other layer dependencies).
func _initialize()->void:
	call_deferred("run")
func point_interior(poly:Array)->Vector2:
	var p:=PackedVector2Array()
	for q in poly:
		p.append(Vector2(q[0],-q[1]))
	var tri:=Geometry2D.triangulate_polygon(p)
	return (p[tri[0]]+p[tri[1]]+p[tri[2]])/3.0
func run()->void:
	var world:=Node3D.new()
	root.add_child(world)
	var terrain:=Node3D.new()
	terrain.name="Terrain"
	terrain.set_script(load("res://scripts/terrain.gd"))
	world.add_child(terrain)
	var bb:=Node3D.new()
	bb.name="Buildings"
	bb.set_script(load("res://scripts/buildings.gd"))
	world.add_child(bb)
	await physics_frame
	await physics_frame
	var stats:Dictionary=bb.get_meta("stats",{})
	assert(stats["shells"]==43 and stats["skipped"]==0)
	assert(stats["solid"]==24 and stats["canopy"]==15 and stats["upper"]==4)
	assert(stats["collision_triangles"]>0 and stats["triangles"]>stats["collision_triangles"])
	var ids:Dictionary={}
	for child in bb.get_children():
		for id in child.get_meta("source_way_ids"):
			assert(not ids.has(id))
			ids[id]=true
	assert(ids.size()==43)
	assert(bb.get_child_count()==stats["zones"])
	var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://data/buildings.json"))
	var checked_solid:=0
	var checked_open:=0
	var space:=world.get_world_3d().direct_space_state
	for r in data["buildings"]:
		# Representative solid shell and entrance open pass-through.
		if str(r["osm_way"]) not in ["188998167","489165570","188998169","189467498"]:continue
		var p:=point_interior(r["local_polygon_m"])
		var h:float=terrain.call("height_at",p.x,p.y)
		var query:=PhysicsRayQueryParameters3D.create(Vector3(p.x,h+25,p.y),Vector3(p.x,h-2,p.y))
		var hit:=space.intersect_ray(query)
		assert(not hit.is_empty())
		if str(r["mode"])=="solid":
			assert(str(hit["collider"].name)=="SolidShells")
			checked_solid+=1
		else:
			assert(str(hit["collider"].name).begins_with("Ground_"))
			checked_open+=1
	assert(checked_solid==3 and checked_open==1)
	print("PASS BUILDINGS: ",stats," solid roof collision rays=",checked_solid," open entrance ground ray=",checked_open)
	quit()
