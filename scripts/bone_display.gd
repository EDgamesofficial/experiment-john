class_name JohnBoneDisplay
extends Node3D

var stage := 0
var intact: Node3D
var fracture: Node3D
var part: String
var dimensions: Vector3
var bone_color: Color

static func stage_for(damage: float) -> int:
 if damage>=92: return 3
 if damage>=70: return 2
 if damage>=42: return 1
 return 0

static func stage_name(value: int) -> String:
 return ["Кость цела","Трещина кости","Перелом","Кость раздроблена"][value]

func setup(key: String,rig: Dictionary,color: Color) -> void:
 part = key.get_slice("_",0)
 dimensions = JohnSubject.bone_size(key,rig)
 bone_color = color
 position = rig[key].get("offset",Vector3.ZERO)
 intact = Node3D.new()
 add_child(intact)
 if part=="neck":
  for i in 3:
   var disk := JohnArt.cylinder(intact,dimensions.x*0.26,dimensions.y*0.20,Vector3(0,(i-1)*dimensions.y*0.28,-dimensions.z*0.22),color)
   disk.scale.z = 0.80
 else:
  var kind := "torso" if part=="chest" else part
  JohnArt.model("bone_"+kind,intact,color).scale = dimensions

func set_damage(damage: float) -> void:
 var next := stage_for(damage)
 if next==stage: return
 stage = next
 if is_instance_valid(fracture):
  remove_child(fracture)
  fracture.queue_free()
  fracture = null
 intact.show()
 JohnArt.paint(intact,bone_color if stage==0 else bone_color.lerp(Color("ef795b"),stage*0.19))
 if stage==0: return
 fracture = Node3D.new()
 add_child(fracture)
 var long_bone := part in ["arm","forearm","thigh","shin"]
 if long_bone and stage>=2:
  intact.hide()
  var offset := dimensions.x*(0.14 if stage==2 else 0.23)
  _piece(Vector3(-offset,-dimensions.y*0.26,0),dimensions.y*0.43,-0.23)
  _piece(Vector3(offset,dimensions.y*0.26,0),dimensions.y*0.43,0.22)
  if stage==3:
   _piece(Vector3(-dimensions.x*0.49,-0.004,0.015),dimensions.y*0.17,0.79,0.46)
   _piece(Vector3(dimensions.x*0.48,0.009,-0.014),dimensions.y*0.13,-0.84,0.38)
  return
 var width := dimensions.x*(0.37 if long_bone else 0.46)
 var front := dimensions.z*0.48
 var line := PackedVector3Array([Vector3(-width,0.015,front),Vector3(-width*0.30,-0.010,front),Vector3(width*0.15,0.008,front),Vector3(width,-0.012,front)])
 for i in range(1,line.size()):
  var span := line[i]-line[i-1]
  var seam := JohnArt.cylinder(fracture,0.002+stage*0.001,span.length(),(line[i]+line[i-1])*0.5,Color("d76053"))
  seam.basis = Basis(Quaternion(Vector3.UP,span.normalized()))
 if stage>=2:
  _piece(Vector3(-width*0.55,-0.018,front),dimensions.y*0.15,0.66,0.31)
 if stage==3:
  _piece(Vector3(width*0.76,0.024,front),dimensions.y*0.15,-0.80,0.27)

func _piece(center: Vector3,length: float,angle: float,width := 1.0) -> void:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var top := PackedVector3Array()
 var bottom := PackedVector3Array()
 var teeth := [0.07,-0.05,0.11,-0.12,0.02,-0.08]
 for i in teeth.size():
  var phase := TAU*float(i)/teeth.size()
  var radial := Vector3(cos(phase)*dimensions.x,0,sin(phase)*dimensions.z)*0.27*width
  top.append(radial+Vector3.UP*length*(0.5+(teeth[i] if angle>0 else 0.0)))
  bottom.append(radial-Vector3.UP*length*(0.5+(teeth[i] if angle<0 else 0.0)))
 for i in teeth.size():
  var next := (i+1)%teeth.size()
  for vertex in [bottom[i],top[i],top[next],bottom[i],top[next],bottom[next],Vector3.UP*length*0.49,top[next],top[i],Vector3.DOWN*length*0.49,bottom[i],bottom[next]]:
   surface.add_vertex(vertex)
 surface.generate_normals()
 var chip := MeshInstance3D.new()
 chip.mesh = surface.commit()
 chip.material_override = JohnArt.mat(bone_color.lerp(Color("eb917b"),0.25),0.84)
 chip.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
 fracture.add_child(chip)
 chip.position = center
 chip.rotation.z = angle
