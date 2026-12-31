extends SceneTree
const EXPECTED = {"paving":{"triangles":80929,"materials":{"K09 Splosh! buff poured apron with subtle joints":[0.39602985978126526,0.3117271959781647,0.2526015639305115,1.0],"K10 Splosh! tarmac-like weathered aggregate":[0.1965728998184204,0.17343705892562866,0.1589440405368805,1.0],"K10 Flip Flop weathered poured concrete":[0.3117271959781647,0.2526015639305115,0.20466242730617523,1.0],"K10 Lost Kingdom Cast photo-matched finish":[0.2087787240743637,0.16249823570251465,0.16249823570251465,1.0],"K09 Splosh! warm grey weathered promenade":[0.2087787240743637,0.16249823570251465,0.16249823570251465,1.0],"K10 Lost Kingdom Path photo-matched finish":[0.2087787240743637,0.16249823570251465,0.16249823570251465,1.0],"K09 Splosh! warm buff brushed border":[0.3013676702976227,0.22572438418865204,0.17717598378658295,1.0],"K10 Lost Kingdom Band photo-matched finish":[0.3013676702976227,0.22572438418865204,0.17717598378658295,1.0]}},"water":{"triangles":14584,"materials":{"K05 \u2022 pond water \u2022 dark green blue visual":[0.03999999910593033,0.1599999964237213,0.18000000715255737,1.0],"K07 splash pad \u2022 blue wet rubber visual":[0.04500000178813934,0.23999999463558197,0.4000000059604645,1.0]}},"vegetation":{"triangles":1537372,"materials":{"R11 poplar-like vertically furrowed bark":[0.17000000178813934,0.13500000536441803,0.09000000357627869,1.0]}},"scenic":{"triangles":16631,"materials":{"K10 dark ship timber":[0.07500000298023224,0.050999999046325684,0.03200000151991844,1.0],"K10 worn rail timber":[0.1599999964237213,0.10999999940395355,0.06499999761581421,1.0],"K10 aged decking timber":[0.2199999988079071,0.1599999964237213,0.10999999940395355,1.0],"P43 Zanzibar observed striated scenic rock pale upright rock forms":[1.0,1.0,1.0,1.0],"P43 Zanzibar observed striated scenic rock weathered lower stones":[1.0,1.0,1.0,1.0],"P43 Zanzibar observed weathered front boundary timber posts":[0.097,0.062,0.035,1.0],"P43 Zanzibar observed dark front boundary rope":[0.031,0.025,0.022,1.0]}}}
var seen:Dictionary={}
var triangles:=0
func _initialize()->void:call_deferred("run")
func visit(n:Node,wanted:Dictionary)->void:
	if n is MeshInstance3D and n.mesh!=null:
		for s in n.mesh.get_surface_count():
			var arr:Array=n.mesh.surface_get_arrays(s)
			triangles+=arr[Mesh.ARRAY_INDEX].size()/3 if arr[Mesh.ARRAY_INDEX]!=null else arr[Mesh.ARRAY_VERTEX].size()/3
			var mat:=n.mesh.surface_get_material(s) as StandardMaterial3D
			if mat!=null and wanted.has(mat.resource_name):
				var values:Array=wanted[mat.resource_name]
				var c:=Color(values[0],values[1],values[2],values[3]).linear_to_srgb()
				assert(absf(mat.albedo_color.r-c.r)<.002 and absf(mat.albedo_color.g-c.g)<.002 and absf(mat.albedo_color.b-c.b)<.002 and absf(mat.albedo_color.a-c.a)<.002)
				seen[mat.resource_name]=true
	for child in n.get_children():visit(child,wanted)
func run()->void:
	var total:=0
	for id:String in EXPECTED:
		var p:PackedScene=load("res://actual_assets/"+id+".glb")
		assert(p!=null)
		var n:=p.instantiate();root.add_child(n);seen.clear();triangles=0
		visit(n,EXPECTED[id].materials)
		assert(triangles==EXPECTED[id].triangles)
		assert(seen.size()==EXPECTED[id].materials.size())
		total+=seen.size()
		print("P09_SOURCE_COLOR_PASS ",id," ",triangles," triangles; ",seen.size()," authored colors")
		n.queue_free();await process_frame
	assert(total==18)
	quit()
