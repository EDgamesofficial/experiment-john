class_name JohnPlayground
extends Node3D

const DROP := Vector3(0,0,-12)
const BOUNDS := Rect2(-21,-25,42,50)
var ladder_center := Vector3(-7.65,0,-12)
var ladder_top := Vector3(-6.4,14.15,-12)
var stairs: Array[StaticBody3D] = []
var decks: Array[StaticBody3D] = []

func _ready() -> void:
 var environment := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("577d8f")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("d6e4e1")
 env.ambient_light_energy = 0.65
 environment.environment = env
 add_child(environment)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-52,-28,0)
 sun.light_color = Color("ffddac")
 sun.light_energy = 1.15
 sun.shadow_enabled = true
 add_child(sun)
 _solid(Vector3(48,0.5,56),Vector3(0,-0.25,0),Color("66726c"))
 for x in [-24,24]: _solid(Vector3(0.4,1.2,56),Vector3(x,0.6,0),Color("43565b"))
 for z in [-28,28]: _solid(Vector3(48,1.2,0.4),Vector3(0,0.6,z),Color("43565b"))
 for x in range(-22,23,2): JohnArt.box(self,Vector3(0.018,0.008,54),Vector3(x,0.005,0),Color("78847a"))
 for z in range(-26,27,2): JohnArt.box(self,Vector3(46,0.008,0.018),Vector3(0,0.005,z),Color("78847a"))
 _tower()
 _stairs(-15,0,3,-1,4.5,20)
 _stairs(-11,4.5,-5,1,4.5,20)
 _stairs(-7,9,3,-1,5.0,22)
 _deck(Vector3(7.6,0.22,1.6),Vector3(-13,4.39,-5.7))
 _deck(Vector3(7.6,0.22,1.6),Vector3(-9,8.89,3.7))
 _deck(Vector3(3.4,0.22,4.4),Vector3(-7,13.89,-7.8))
 _ladder()
 # A long slide, a stepped impact course, and low balancing platforms.
 var ramp := JohnArt.walkway(self,Vector3(13,0,-2),Vector3(13,4.1,-13.02),3.4,Color("62878b"))
 _deck(Vector3(3.4,0.24,3.6),Vector3(13,3.98,-14.8))
 for side in [-1,1]:
  JohnArt.static_box(ramp,Vector3(0.10,0.60,11.5),Vector3(side*1.68,0.40,0),Color("a3b8ab"))
 for i in 6:
  _solid(Vector3(2.5,0.35+i*0.32,2.2),Vector3(-3+i*3.5,(0.35+i*0.32)/2,8),Color("647f7b"))
 for x in [-4,0,4]:
  JohnArt.box(self,Vector3(0.07,0.01,6),Vector3(x,0.015,17),Color("dfb345"))
 _sign("EXPERIMENT JOHN",Vector3(0,5,-26.7),125,Color("dce6cd"))
 _sign("DROP YARD / 02",Vector3(0,3.9,-26.65),55,Color("d7ba63"))
 _sign("STAIRS / 14 m",Vector3(-15,2.1,4.0),34,Color("e4d08c"))
 _sign("OBJECT TEST LANES",Vector3(0,0.04,20),45,Color("d5c996")).rotation.x = -PI/2

func _solid(size: Vector3,point: Vector3,color: Color) -> StaticBody3D:
 return JohnArt.static_box(self,size,point,color)

func _deck(size: Vector3,point: Vector3) -> void:
 var deck := _solid(size,point,Color("394f57"))
 decks.append(deck)

func _tower() -> void:
 for x in [-7.2,7.2]:
  for z in [-15.3,-8.7]: _solid(Vector3(0.34,14,0.34),Vector3(x,7,z),Color("344d57"))
 for x in [-4.1,4.1]:
  _deck(Vector3(6.2,0.30,6.4),Vector3(x,13.85,-12))
 _deck(Vector3(14.8,0.30,0.9),Vector3(0,13.85,-15.6))
 for x in [-7.2,7.2]:
  _solid(Vector3(0.10,0.10,6.8),Vector3(x,15,-12),Color("cfb66c"))
  for z in [-15.4,-12,-8.6]: _solid(Vector3(0.09,1.05,0.09),Vector3(x,14.5,z),Color("cfb66c"))
 # Deliberately open central shaft; a painted landing pad remains unobstructed.
 JohnArt.box(self,Vector3(2.05,0.01,6.2),DROP+Vector3(0,0.015,0),Color("93834c"))
 for i in 10:
  var stripe := JohnArt.box(self,Vector3(0.18,0.015,1.7),DROP+Vector3(-0.8+i*0.18,0.03,0),Color("3b4542"))
  stripe.rotation.y = 0.45
 _sign("14 m / DROP SHAFT",Vector3(0,15.0,-15.05),38,Color("e5c575"))

func _stairs(x: float,base: float,z: float,direction: float,rise: float,count: int) -> void:
 var run := float(count)*0.4
 for i in count:
  var height := rise*float(i+1)/count
  var step := _solid(Vector3(3.2,0.22,0.42),Vector3(x,base+height-0.11,z+direction*(float(i)+0.5)*0.4),Color("8b9a91"))
  stairs.append(step)
  JohnArt.box(self,Vector3(3.18,0.018,0.055),step.position+Vector3(0,0.12,-direction*0.17),Color("d6b75a"))
 # Player-only slope follows stair noses. Ragdolls/props collide with real treads.
 var walk_ramp := StaticBody3D.new()
 walk_ramp.collision_layer = 8
 walk_ramp.collision_mask = 4
 add_child(walk_ramp)
 var lead := 0.60
 walk_ramp.position = Vector3(x,base+rise/2+0.21-lead*rise/run/2,z+direction*(run-lead)/2)
 walk_ramp.rotation.x = -direction*atan2(rise,run)
 var shape := BoxShape3D.new()
 shape.size = Vector3(3.15,0.08,sqrt(run*run+rise*rise)*(run+lead)/run)
 var collision := CollisionShape3D.new()
 collision.shape = shape
 walk_ramp.add_child(collision)
 for side in [-1,1]:
  var rail := _solid(Vector3(0.08,0.08,run+0.4),Vector3(x+side*1.65,base+rise/2+1,z+direction*run/2),Color("d4b863"))
  rail.rotation.x = walk_ramp.rotation.x

func _ladder() -> void:
 for x in [-0.36,0.36]: _solid(Vector3(0.07,14.6,0.10),ladder_center+Vector3(x,7.1,0),Color("cad1b7"))
 for i in 36: _solid(Vector3(0.72,0.05,0.09),ladder_center+Vector3(0,0.20+i*0.4,0),Color("b4c2ae"))
 _sign("W / S\nCLIMB",ladder_center+Vector3(0,1.3,0.12),25,Color("e8d48b"))

func _sign(text: String,point: Vector3,font_size: int,color: Color) -> Label3D:
 return JohnArt.text(self,text,point,font_size,color)

func near_ladder(point: Vector3) -> bool:
 return Vector2(point.x-ladder_center.x,point.z-ladder_center.z).length()<0.85 and point.y>=-0.1 and point.y<14.3
