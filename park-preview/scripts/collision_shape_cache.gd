extends RefCounted
## Small inactive immutable collision-shape LRU, one instance per source layer.
## Static bodies still unload at the exact old distance. The cache contains no
## bodies and is purged immediately on visual owner unload. Triangle count caps
## retained source-face bytes; physics server BVH overhead is not estimated.
const MAX_ENTRIES:=4
const MAX_TRIANGLES:=6144
var entries:Dictionary={}
var order:Array=[]
var triangles:=0
var hits:=0
var evictions:=0
var stores:=0

func _erase(key:Variant)->void:
	if not entries.has(key):return
	triangles-=int(entries[key].triangles)
	order.erase(key)
	entries.erase(key)

func take(key:Variant)->ConcavePolygonShape3D:
	if not entries.has(key):return null
	var result:ConcavePolygonShape3D=entries[key].shape
	_erase(key)
	hits+=1
	return result

func store(key:Variant,model:String,shape:ConcavePolygonShape3D,count:int)->void:
	if shape==null or count<=0 or count>MAX_TRIANGLES:return
	_erase(key)
	while not order.is_empty() and (order.size()>=MAX_ENTRIES or triangles+count>MAX_TRIANGLES):
		_erase(order[0])
		evictions+=1
	entries[key]={"model":model,"shape":shape,"triangles":count}
	order.append(key)
	triangles+=count
	stores+=1

func purge_model(model:String)->void:
	for key:Variant in order.duplicate():
		if entries[key].model==model:_erase(key)

func clear()->void:
	entries.clear();order.clear();triangles=0
