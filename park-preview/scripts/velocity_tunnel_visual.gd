extends RefCounted
## Material-only optional station visual upgrade; source GLB and all collision bins remain exact.
## Invoke only on actual loaded velocity_station scene, after successful source hash validator.
const OUTER_NAME="K15 silver weathered galvanized exterior | P05 source-baked base color"
const FASCIA_NAME="K15 segmented bright metal fascia | P05 source-baked base color"
const NODE_NAME="K14 Velocity true arched pedestrian cover"
const OUTER_SHADER="res://scripts/velocity_tunnel_exterior.gdshader"
const OUTER_TEXTURE="res://actual_assets/VelocityTunnel_ExteriorNormalLookup.png"
const FASCIA_SHADER="res://scripts/velocity_tunnel_fascia.gdshader"
const FASCIA_TEXTURE="res://actual_assets/PortalFascia_Galvanized_2K.jpg"
static func apply(station:Node3D)->bool:
 var candidates:Array[Node]=station.find_children("*","MeshInstance3D",true,false)
 var matched:MeshInstance3D
 var outer:=-1
 var fascia:=-1
 for node in candidates:
  var m:=node as MeshInstance3D
  if m.name!=NODE_NAME or not m.mesh is ArrayMesh:continue
  if matched!=null:return false
  matched=m
  for i in m.mesh.get_surface_count():
   var mat:=m.mesh.surface_get_material(i)
   if mat==null:continue
   if mat.resource_name==OUTER_NAME and m.mesh.surface_get_array_index_len(i)==26496*3:outer=i
   if mat.resource_name==FASCIA_NAME and m.mesh.surface_get_array_index_len(i)==192*3:fascia=i
 if matched==null or outer<0 or fascia<0:return false
 var sh:=load(OUTER_SHADER) as Shader
 var tx:=load(OUTER_TEXTURE) as Texture2D
 if sh==null or tx==null or tx.get_width()!=49 or tx.get_height()!=277:return false
 var sm:=ShaderMaterial.new()
 sm.shader=sh;sm.resource_name=OUTER_NAME
 sm.set_shader_parameter("source_profile",tx)
 matched.set_surface_override_material(outer,sm)
 var fs:=load(FASCIA_SHADER) as Shader
 var ft:=load(FASCIA_TEXTURE) as Texture2D
 if fs!=null and ft!=null and ft.get_width()==2048 and ft.get_height()==512:
  var fm:=ShaderMaterial.new()
  fm.shader=fs;fm.resource_name=FASCIA_NAME
  fm.set_shader_parameter("fascia_atlas",ft)
  matched.set_surface_override_material(fascia,fm)
 return true
