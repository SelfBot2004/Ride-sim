extends RefCounted
## Optional render-only wet appearance of exactly five F1 R12 source material surfaces.
## Dry P04 materials restored exactly; no changes to geometry, collisions or simulated physics.
const SETTINGS: Dictionary={
	"F1 R12 brushed concrete 2K": [[.20,.21,.22],1.,0.],
	"F1 R12 pale edge concrete": [[.255,.275,.265],.43,0.],
	"F1 R12 shadowed concrete deck face": [[.115,.125,.12],.55,0.],
	"F1 R12 lane guide shadow visual": [[.062,.067,.066],.42,0.],
	"F1 R12 weathered silver guide appearance": [[.38,.41,.415],.29,.62],
}
var _targets:Array[Dictionary]=[]
var _enabled:=false
func bind(root:Node, roughness:Texture2D)->bool:
	if _enabled or roughness==null or not _targets.is_empty(): return false
	var stack:Array[Node]=[root]
	var counts:Dictionary={}
	while not stack.is_empty():
		var n:Node=stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not n is MeshInstance3D:continue
		var mi:=n as MeshInstance3D
		if mi.mesh==null:continue
		for i in range(mi.mesh.get_surface_count()):
			var active:Material=mi.get_active_material(i)
			if not active is StandardMaterial3D or not SETTINGS.has(active.resource_name):continue
			var source:=active as StandardMaterial3D
			var wet:=source.duplicate() as StandardMaterial3D
			var cfg:Array=SETTINGS[source.resource_name]
			var rgb:Array=cfg[0]
			wet.resource_name=source.resource_name+" - Wet2026"
			wet.albedo_color=Color(rgb[0],rgb[1],rgb[2],1).linear_to_srgb()
			wet.roughness=cfg[1]
			wet.metallic=cfg[2]
			if source.resource_name=="F1 R12 brushed concrete 2K":
				wet.normal_scale=.16
				wet.roughness_texture=roughness
				wet.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			counts[source.resource_name]=counts.get(source.resource_name,0)+1
			_targets.append({"instance":weakref(mi),"surface":i,"dry_override":mi.get_surface_override_material(i),"wet":wet})
	if _targets.size()!=5 or counts.size()!=5:
		_targets.clear()
		return false
	return true
func set_wet(value:bool)->bool:
	if _targets.is_empty():return false
	for d in _targets:
		if d.instance.get_ref()==null:return false
	for d in _targets:
		var mi:MeshInstance3D=d.instance.get_ref()
		mi.set_surface_override_material(d.surface,d.wet if value else d.dry_override)
	_enabled=value
	return true
func is_wet()->bool:
	return _enabled
