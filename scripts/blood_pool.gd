class_name JohnBloodPool
extends MeshInstance3D

const SHADER := preload("res://scripts/blood_pool.gdshader")
const MAX_DROPS := 12
var footprints: Array[Vector4] = []
var shader_parameters := PackedVector4Array()

func setup(point: Vector3,normal: Vector3) -> void:
 global_position = point+normal*0.003
 global_basis = Basis(Quaternion(Vector3.UP,normal))
 var plane := PlaneMesh.new()
 plane.size = Vector2.ONE*0.20
 mesh = plane
 var material := ShaderMaterial.new()
 material.shader = SHADER
 material_override = material
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 shader_parameters.resize(MAX_DROPS)

func merge_distance(point: Vector3,normal: Vector3) -> float:
 if global_basis.y.dot(normal)<0.97: return INF
 var local := to_local(point)
 if absf(local.y)>0.022 or Vector2(local.x,local.z).length()>1.10: return INF
 var plane_point := Vector2(local.x,local.z)
 var distance := INF
 for stamp in footprints:
  distance = minf(distance,plane_point.distance_to(Vector2(stamp.x,stamp.y))-stamp.z)
 return distance

func add_drop(point: Vector3,amount: float) -> void:
 var local := to_local(point)
 var plane_point := Vector2(local.x,local.z)
 var nearest := -1
 var nearest_distance := INF
 for i in footprints.size():
  var stamp := footprints[i]
  var distance := plane_point.distance_to(Vector2(stamp.x,stamp.y))
  if distance<nearest_distance:
   nearest = i
   nearest_distance = distance
 var radius := 0.022+sqrt(amount)*0.103
 if nearest>=0 and (nearest_distance<0.043 or footprints.size()>=MAX_DROPS):
  var stamp := footprints[nearest]
  var center := Vector2(stamp.x,stamp.y).lerp(plane_point,0.12)
  footprints[nearest] = Vector4(center.x,center.y,minf(0.33,sqrt(stamp.z*stamp.z+radius*radius*0.54)),stamp.w)
 else:
  footprints.append(Vector4(local.x,local.z,radius,float(footprints.size())*2.39+point.x*1.27))
 var extent := Vector2.ONE*0.07
 for i in footprints.size():
  var stamp := footprints[i]
  shader_parameters[i] = stamp
  var reach := stamp.z*1.31+0.052
  extent = extent.max(Vector2(absf(stamp.x)+reach,absf(stamp.y)+reach))
 var plane: PlaneMesh = mesh
 plane.size = extent*2.0
 var material: ShaderMaterial = material_override
 material.set_shader_parameter("drop_count",footprints.size())
 material.set_shader_parameter("drops",shader_parameters)
