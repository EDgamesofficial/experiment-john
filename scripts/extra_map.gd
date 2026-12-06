class_name JohnExtraMap
extends Node3D

var index := 2
var surfaces: Array[StaticBody3D] = []
func solid(size: Vector3,point: Vector3,color: String) -> StaticBody3D:
 var result := JohnArt.static_box(self,size,point,Color(color))
 surfaces.append(result)
 return result
func visual(size: Vector3,point: Vector3,color: String) -> MeshInstance3D:
 return JohnArt.box(self,size,point,Color(color))
func _ready() -> void:
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("778788") if index==3 else Color("10181f")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("e4d4b9") if index==3 else Color("b6cdd6")
 env.ambient_light_energy = 0.7 if index==3 else 0.52
 if index==3:
  env.background_mode = Environment.BG_SKY
  env.sky = Sky.new()
  var sky := ProceduralSkyMaterial.new()
  sky.sky_top_color = Color("466b80")
  sky.sky_horizon_color = Color("c9b99c")
  sky.ground_horizon_color = Color("a99a80")
  sky.ground_bottom_color = Color("6f6d62")
  env.sky.sky_material = sky
 var world := WorldEnvironment.new()
 world.environment = env
 add_child(world)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-50,-25,0)
 sun.light_color = Color("ffddaa") if index==3 else Color("d2e0e3")
 sun.light_energy = 1.1 if index==3 else 0.85
 sun.shadow_enabled = true
 add_child(sun)
 solid(Vector3(48,0.5,50),Vector3(0,-0.25,0),"716957" if index==3 else "35454b")
 if index==2: _warehouse()
 elif index==3: _quarry()
 else: _sector()
 for x in [-23,23]: solid(Vector3(0.5,2,50),Vector3(x,1,0),"293b43")
 for z in [-25,25]: solid(Vector3(46,2,0.5),Vector3(0,1,z),"293b43")
 var spec: Dictionary = JohnMapCatalog.ITEMS[index]
 JohnArt.text(self,spec.tag,Vector3(0,4.7,-19),72,Color("e9dbbb"))
 JohnArt.text(self,"EXPERIMENT JOHN",Vector3(0,3.9,-18.95),32,Color("c4c7bd"))

func _rail(point: Vector3,length: float,sideways := false) -> void:
 var size := Vector3(length,0.08,0.08) if sideways else Vector3(0.08,0.08,length)
 solid(size,point+Vector3.UP,"cead68")
 for end in [-1,1]:
  solid(Vector3(0.08,1,0.08),point+(Vector3.RIGHT if sideways else Vector3.BACK)*length*0.5*end+Vector3.UP*0.5,"cead68")
func _ramp(lower: Vector3,upper: Vector3,width: float,color: String) -> void:
 var ramp := JohnArt.walkway(self,lower,upper,width,Color(color))
 surfaces.append(ramp)
 for side in [-1,1]:
  var rail := JohnArt.static_box(ramp,Vector3(0.08,0.08,lower.distance_to(upper)),Vector3(side*(width*0.5-0.05),0.83,0),Color("cead68"))
  surfaces.append(rail)
func _light(point: Vector3,color: String) -> void:
 visual(Vector3(1.4,0.06,0.38),point,color).material_override = JohnArt.mat(Color(color),0,true)
 var lamp := OmniLight3D.new()
 lamp.position = point-Vector3.UP*0.2
 lamp.light_color = Color(color)
 lamp.light_energy = 1.6
 lamp.omni_range = 8
 add_child(lamp)

func _warehouse() -> void:
 solid(Vector3(40,0.25,42),Vector3(0,8.2,0),"38484d")
 for x in [-20,20]: solid(Vector3(0.4,9,42),Vector3(x,4.5,0),"526369")
 solid(Vector3(40,9,0.4),Vector3(0,4.5,-21),"526369")
 for x in [-15,-5,5,15]:
  for z in [-14,0,14]:
   solid(Vector3(0.32,8,0.32),Vector3(x,4,z),"263c44")
  visual(Vector3(0.25,0.35,40),Vector3(x,8,0),"738387")
 for z in [-13,0,13]: visual(Vector3(40,0.25,0.3),Vector3(0,8,z),"7d8987")
 for data in [[Vector3(-12,1.4,-8),"b56947"],[Vector3(11,1.4,-10),"527681"],[Vector3(-12,1.4,6),"7b8472"],[Vector3(12,1.4,5),"b49e72"],[Vector3(-12,4.25,-8),"697f82"]]:
  var point: Vector3 = data[0]
  solid(Vector3(4,2.8,8),point,data[1])
  for strip in 12: visual(Vector3(0.05,2.5,0.09),point+Vector3(2.02,0,-3.5+strip*0.62),"d0b891")
 solid(Vector3(37,0.24,3),Vector3(0,3.00,-16),"7f8b88")
 _rail(Vector3(0,3.12,-14.50),28.5,true)
 _rail(Vector3(0,3.12,-17.44),36,true)
 for x in [-16.7,16.7]:
  _ramp(Vector3(x,0,0.8),Vector3(x,3.12,-14.52),3.15,"899590")
 for z in range(-18,20,4):
  visual(Vector3(0.10,0.01,1.8),Vector3(-5,0.012,z),"d0ad61")
  visual(Vector3(0.10,0.01,1.8),Vector3(5,0.012,z),"d0ad61")
 for point in [Vector3(-7,6,0),Vector3(7,6,-10),Vector3(7,6,10)]: _light(point,"f2d6a4")
 for x in [-5,5]: solid(Vector3(7,2,0.35),Vector3(x,1,-20),"283d45")

func _quarry() -> void:
 for side in [-1,1]:
  for i in 8:
   var height := 4.5+float(i%3)*1.6
   var rock := solid(Vector3(5.5,height,5.8),Vector3(side*(18+sin(i)*0.7),height*0.5,-19+i*5.5),["746b58","8e7d62","a28d6d"][i%3])
   rock.rotation.y = side*0.08*sin(i*2)
   _shape_rock(rock,i+side*21)
   visual(Vector3(5.7,0.18,5.7),rock.position+Vector3.UP*(height*0.28),"b49e7a")
 for x in [-11,11]:
  solid(Vector3(7.6,3,13.5),Vector3(x,1.5,-8.25),"877359")
  solid(Vector3(7.6,6,8.8),Vector3(x,3,-18.9),"99866a")
  _ramp(Vector3(x,0,9),Vector3(x,3,-1.52),4.25,"a59270")
  _ramp(Vector3(x,3,-5.25),Vector3(x,6,-14.52),4.25,"a59270")
 solid(Vector3(16,0.24,3),Vector3(0,2.88,-4),"52686b")
 _rail(Vector3(0,3,-2.56),15.1,true)
 _rail(Vector3(0,3,-5.44),15.1,true)
 for x in [-7,7]: solid(Vector3(0.4,2.76,2.6),Vector3(x,1.38,-4),"384e55")
 for i in 8:
  var x := -17+float(i%4)*0.72
  var z := 11+float(i/4)*6+float(i%4)*0.85
  var rock := solid(Vector3(1.4,1.1+(i%3)*0.4,1.5),Vector3(x,0.6,z),"ad9672")
  rock.rotation.y = i*0.7
  _shape_rock(rock,i+80)
 for i in 6: visual(Vector3(0.4,0.02,1.2),Vector3(7,0.02,7+i*1.6),"c5b17e")

func _sector() -> void:
 solid(Vector3(42,0.25,44),Vector3(0,7.1,0),"25343c")
 for x in [-21,21]: solid(Vector3(0.5,7,44),Vector3(x,3.5,0),"27363f")
 solid(Vector3(42,7,0.5),Vector3(0,3.5,-22),"27363f")
 for side in [-1,1]:
  solid(Vector3(0.4,4,15),Vector3(side*7,2,-7),"41525a")
  for z in [-16,-8,0,8]:
   solid(Vector3(0.4,6,0.4),Vector3(side*14,3,z),"65737a")
   visual(Vector3(2,0.05,0.10),Vector3(side*14,4,z),"bf4d48")
  for z in [-12,-6,0]:
   var machine := solid(Vector3(3,2.5,2.6),Vector3(side*11,1.25,z),"50626a")
   for child in machine.get_children():
    if child is MeshInstance3D: child.hide()
   visual(Vector3(3,0.45,2.8),Vector3(side*11,0.23,z),"384b54")
   var drum := JohnArt.cylinder(self,1.0,2.6,Vector3(side*11,1.55,z),Color("637c83"))
   drum.rotation.x = PI/2
   for ring in [-1,0,1]:
    var band := JohnArt.cylinder(self,1.04,0.10,Vector3(side*11,1.55,z+ring*0.9),Color("303f47"))
    band.rotation.x = PI/2
   visual(Vector3(0.65,0.12,0.05),Vector3(side*11,1.55,z+1.33),"bd6755").material_override = JohnArt.mat(Color("cc705b"),0,true)
 for x in range(-18,19,3): visual(Vector3(0.025,0.01,40),Vector3(x,0.015,0),"53626a")
 for z in range(-18,20,3): visual(Vector3(38,0.01,0.025),Vector3(0,0.015,z),"53626a")
 for x in [-4,4]:
  for z in range(-18,20,2): visual(Vector3(0.15,0.02,0.6),Vector3(x,0.02,z),"c9ac68")
 for x in [-17,17]:
  var pipe := JohnArt.cylinder(self,0.24,38,Vector3(x,5.3,0),Color("70828a"))
  pipe.rotation.x = PI/2
 solid(Vector3(12.4,0.24,3.5),Vector3(0,3.08,-17),"53646d")
 for x in [-4.5,4.5]:
  _ramp(Vector3(x,0,0.4),Vector3(x,3.20,-15.27),3.0,"63737b")
 _rail(Vector3(0,3.20,-15.25),5.75,true)
 _rail(Vector3(0,3.20,-18.7),12,true)
 for point in [Vector3(-3,5,-9),Vector3(3,5,7),Vector3(-11,4,11),Vector3(12,4,-15)]: _light(point,"a5ccdc")

func _shape_rock(body: StaticBody3D,seed: int) -> void:
 var visual_mesh: MeshInstance3D
 var collision: CollisionShape3D
 for child in body.get_children():
  if child is MeshInstance3D: visual_mesh = child
  elif child is CollisionShape3D: collision = child
 if not visual_mesh or not collision: return
 var arrays := visual_mesh.mesh.surface_get_arrays(0)
 var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
 var bounds: Vector3 = visual_mesh.mesh.get_aabb().size
 for i in vertices.size():
  var top := vertices[i].y/bounds.y+0.5
  var angle := atan2(vertices[i].z,vertices[i].x)
  vertices[i].x *= 1.0-top*(0.10+0.12*sin(seed+angle*3))
  vertices[i].z *= 1.0-top*(0.09+0.13*cos(seed+angle*3))
  vertices[i].y += top*sin(seed+angle*2)*0.30
 arrays[Mesh.ARRAY_VERTEX] = vertices
 var shaped := ArrayMesh.new()
 shaped.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 var tool := SurfaceTool.new()
 tool.create_from(shaped,0)
 tool.generate_normals()
 visual_mesh.mesh = tool.commit()
 collision.shape = visual_mesh.mesh.create_trimesh_shape()
