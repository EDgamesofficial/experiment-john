extends SceneTree

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(10,0.2,10),Vector3(0,-0.1,0),Color.GRAY)
 var john := JohnSubject.new()
 room.add_child(john)
 john.injure_organ("brain",100)
 john.step(0.1)
 assert(john.ragdoll)
 for i in 65:
  await physics_frame
 assert(john.bodies.torso.position.y<JohnSubject.SEGMENTS.torso.pos.y)
 for body in john.bodies.values():
  assert(body.global_position.is_finite())
  assert(body.global_position.length()<10)
 john.reset_condition()
 await physics_frame
 assert(not john.bodies.torso.freeze)
 assert(john.bodies.torso.position.distance_to(JohnSubject.SEGMENTS.torso.pos)<0.02)
 print("RAGDOLL PASS: jointed body falls, remains finite, and resets")
 room.free()
 quit()
