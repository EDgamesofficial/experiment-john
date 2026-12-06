class_name JohnSandboxProp
extends RigidBody3D

const ITEMS = [
 {"id":"crate","name":"Деревянный ящик","mass":12.0},
 {"id":"barrel","name":"Металлическая бочка","mass":22.0},
 {"id":"ball","name":"Резиновый мяч","mass":4.0},
 {"id":"plank","name":"Длинная доска","mass":6.0},
 {"id":"brick","name":"Кирпич","mass":3.0},
 {"id":"ladder","name":"Переносная лестница","mass":9.0},
 {"id":"chair","name":"Стул","mass":7.0},
 {"id":"weight","name":"Тяжёлый блок","mass":35.0},
 {"id":"pallet","name":"Деревянный поддон","mass":14.0},
 {"id":"tire","name":"Резиновая шина","mass":10.0},
 {"id":"cushion","name":"Поролоновый блок","mass":2.0}
]
var kind := "crate"
var previous_velocity := Vector3.ZERO
var sound_cooldown := 0.4

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
 sound_cooldown = maxf(0,sound_cooldown-state.step)
 if sound_cooldown<=0:
  for i in state.get_contact_count():
   var normal := state.transform.basis*state.get_contact_local_normal(i)
   var speed := maxf(0,-(previous_velocity-state.get_contact_collider_velocity_at_position(i)).dot(normal))
   if speed>0.85:
    sound_cooldown = 0.22
    var audio := get_tree().get_first_node_in_group("john_audio")
    var material := "wood" if kind in ["crate","chair","plank","pallet"] else ("rubber" if kind in ["ball","tire","cushion"] else ("stone" if kind=="brick" else "metal"))
    if audio: audio.call_deferred("play_at","impact_"+material,state.get_contact_local_position(i),clampf(speed/7,0.2,1.4),"prop_%d" % get_instance_id(),0.18)
    break
 previous_velocity = state.linear_velocity

func _ready() -> void:
 contact_monitor = true
 max_contacts_reported = 4
 collision_layer = 16
 collision_mask = 23
 continuous_cd = true
 physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
 linear_damp = 0.12
 angular_damp = 0.22
 var item: Dictionary = ITEMS[0]
 for spec in ITEMS:
  if spec.id==kind: item = spec
 mass = item.mass
 set_meta("sandbox_prop",kind)
 set_meta("display_name",item.name)
 var surface := PhysicsMaterial.new()
 surface.friction = 0.65
 surface.bounce = float({"ball":0.55,"tire":0.34,"cushion":0.01}.get(kind,0.08))
 physics_material_override = surface
 match kind:
  "crate":
   _box(Vector3(0.85,0.85,0.85),Vector3.ZERO,Color("8f6542"))
   for side in [-1,1]:
    for i in 4:
     JohnArt.box(self,Vector3(0.84,0.17,0.025),Vector3(0,-0.30+i*0.20,side*0.44),Color("b38b58"))
    for x in [-0.32,0.32]: JohnArt.box(self,Vector3(0.09,0.86,0.035),Vector3(x,0,side*0.46),Color("5c4b3a"))
  "barrel":
   JohnArt.cylinder(self,0.34,0.95,Vector3.ZERO,Color("b06e3f"))
   var shape := CylinderShape3D.new()
   shape.radius = 0.34
   shape.height = 0.95
   _collision(shape,Vector3.ZERO)
   for y in [-0.44,-0.22,0.22,0.44]: JohnArt.cylinder(self,0.355,0.035,Vector3(0,y,0),Color("39494c"))
  "ball":
   JohnArt.sphere(self,Vector3.ONE*0.65,Vector3.ZERO,Color("d2a23e"))
   var shape := SphereShape3D.new()
   shape.radius = 0.325
   _collision(shape,Vector3.ZERO)
  "pallet":
   for x in [-0.38,0,0.38]:
    _box(Vector3(0.12,0.135,0.87),Vector3(x,-0.05,0),Color("7d6248"))
   for z in [-0.32,-0.16,0,0.16,0.32]:
    _box(Vector3(0.96,0.075,0.12),Vector3(0,0.048,z),Color("b38a5f"))
  "tire":
   var tread := TorusMesh.new()
   tread.inner_radius = 0.23
   tread.outer_radius = 0.43
   tread.rings = 24
   tread.ring_segments = 12
   var visual := MeshInstance3D.new()
   visual.mesh = tread
   visual.material_override = JohnArt.mat(Color("303837"),0.08)
   visual.scale.y = 1.36
   add_child(visual)
   for i in 12:
    var angle := TAU*float(i)/12.0
    var piece := BoxShape3D.new()
    piece.size = Vector3(0.205,0.27,0.198)
    _collision(piece,Vector3(cos(angle),0,sin(angle))*0.323)
  "cushion":
   _box(Vector3(0.88,0.38,0.67),Vector3.ZERO,Color("678f84"))
   JohnArt.box(self,Vector3(0.9,0.023,0.68),Vector3(0,0.125,0),Color("8fafa1"))
  "plank": _box(Vector3(0.36,0.12,2.8),Vector3.ZERO,Color("b09265"))
  "brick": _box(Vector3(0.45,0.22,0.24),Vector3.ZERO,Color("9e5e46"))
  "weight":
   _box(Vector3.ONE*0.75,Vector3.ZERO,Color("58696c"))
   for x in [-0.25,0.25]: JohnArt.box(self,Vector3(0.08,0.77,0.77),Vector3(x,0,0),Color("dab04c"))
  "ladder":
   for x in [-0.30,0.30]: _box(Vector3(0.075,3.0,0.10),Vector3(x,0,0),Color("849592"))
   for i in 9: _box(Vector3(0.6,0.05,0.08),Vector3(0,-1.30+i*0.325,0),Color("c8d1be"))
  "chair":
   _box(Vector3(0.60,0.12,0.60),Vector3(0,0.05,0),Color("9e7d51"))
   _box(Vector3(0.6,0.55,0.08),Vector3(0,0.37,-0.26),Color("9e7d51"))
   for x in [-0.23,0.23]:
    for z in [-0.23,0.23]: _box(Vector3(0.07,0.45,0.07),Vector3(x,-0.22,z),Color("374a4f"))

func _box(size: Vector3,point: Vector3,color: Color) -> void:
 JohnArt.box(self,size,point,color)
 var shape := BoxShape3D.new()
 shape.size = size
 _collision(shape,point)

func _collision(shape: Shape3D,point: Vector3) -> void:
 var node := CollisionShape3D.new()
 node.shape = shape
 node.position = point
 add_child(node)
