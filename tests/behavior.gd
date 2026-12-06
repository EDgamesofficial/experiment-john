extends SceneTree

var failures := 0

func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)

func _initialize() -> void:
 run.call_deferred()

func advance(john: JohnSubject,count: int) -> void:
 for i in count:
  john.step(1.0/60)
  await physics_frame

func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(18,0.2,22),Vector3(0,-0.1,0),Color.GRAY)
 var john := JohnSubject.new()
 room.add_child(john)
 var start := john.position
 await advance(john,240)
 check(john.position.distance_to(start)>0.5,"A healthy John starts walking around the room")
 check(john.walk_phase>0.1,"Walking advances the procedural leg and arm animation")
 check(not john.ragdoll and john.bodies.torso.global_position.distance_to(start)>0.5,"The dynamic body follows walking without losing its balance")
 check(absf(john.position.x)<=5.5 and john.position.z>=-7.5 and john.position.z<=5,"Wandering stays inside the room")
 var chest_point: Vector3 = john.bodies.torso.global_transform*Vector3(0.20,0.10,0.14)
 john.receive_shot("torso",chest_point,-john.global_basis.z)
 await advance(john,5)
 check(john.behavior.contains("Вздрагивает") and john.walk_speed==0,"A hit interrupts walking and causes a flinch")
 await advance(john,40)
 check(john.behavior.contains("прикрывает") and not john.ragdoll,"A conscious torso-injured John guards the wound")
 var chest_distance: float = minf(john.bodies.hand_l.global_position.distance_to(john._wound_target()),john.bodies.hand_r.global_position.distance_to(john._wound_target()))
 print("WALKING HIT REACH: hand_to_wound=",chest_distance)
 check(chest_distance<0.30,"The guarding pose brings a hand towards the wound after walking")
 var leg := JohnSubject.new()
 leg.number = 2
 leg.position = Vector3(3,0,0)
 room.add_child(leg)
 var point: Vector3 = leg.bodies.shin_l.global_transform*Vector3(0,0,0.09)
 leg.receive_shot("shin_l",point,-Vector3.BACK)
 leg.step(0.1)
 check(leg.ragdoll and not leg.unconscious and leg.leg_guard,"A single leg hit drops a conscious John")
 check(leg.behavior.contains("левую ногу"),"The behavior report identifies the injured leg")
 var initial_distance: float = leg.bodies.hand_l.global_position.distance_to(leg.bodies.shin_l.global_position)
 for i in 100:
  leg.step(1.0/60)
  await physics_frame
 var grasp_distance: float = minf(leg.bodies.hand_l.global_position.distance_to(leg.bodies.shin_l.global_position),leg.bodies.hand_r.global_position.distance_to(leg.bodies.shin_l.global_position))
 print("GRASP DISTANCE: initial=",initial_distance," final=",grasp_distance)
 check(grasp_distance<initial_distance,"The fallen John reaches towards his injured leg")
 leg.injure_organ("brain",100)
 leg.step(0.1)
 check(leg.behavior.contains("Нет реакции"),"Death stops conscious protective behavior")
 leg.reset_condition()
 check(not leg.ragdoll and not leg.leg_guard and leg.guard_time==0,"Restore resets movement and injury reactions")
 room.free()
 print("BEHAVIOR RESULT: ",failures," failures")
 quit(1 if failures else 0)
