extends SceneTree

var failures := 0
var record: Array = []

func check(value: bool,description: String) -> void:
 if value: print("PASS: "+description)
 else:
  failures += 1
  push_error("FAIL: "+description)

func _initialize() -> void:
 run.call_deferred()

func sample(john: JohnSubject,phase: String) -> void:
 var frame := {"phase":phase,"bodies":{}}
 for key in john.bodies:
  var body: RigidBody3D = john.bodies[key]
  var p := body.global_position
  var q := body.global_basis.get_rotation_quaternion()
  frame.bodies[key] = {"p":[p.x,p.y,p.z],"q":[q.x,q.y,q.z,q.w]}
 record.append(frame)

func advance(john: JohnSubject,count: int,phase := "idle") -> void:
 for i in count:
  john.step(1.0/60)
  await physics_frame
  sample(john,phase)

func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(18,0.2,22),Vector3(0,-0.1,0),Color.GRAY)
 var john := JohnSubject.new()
 room.add_child(john)
 john.action_time = 1000
 await advance(john,120)
 print("STANDING: torso=",john.bodies.torso.global_position," head=",john.bodies.head.global_position)
 check(john.bodies.torso.global_position.y>1.0 and john.bodies.head.global_position.y>1.4,"Active ragdoll holds a standing pose under gravity")
 check(john.bodies.values().all(func(b: RigidBody3D): return not b.freeze),"All fifteen body parts remain dynamic while standing")
 var before: Vector3 = john.bodies.hand_r.global_position
 var point: Vector3 = john.bodies.torso.global_transform*Vector3(0.18,0.02,0.14)
 john.receive_shot("torso",point,-john.bodies.torso.global_basis.z,15)
 john.step(1.0/60)
 check(john.bodies.hand_r.global_position.distance_to(before)<0.00001,"A shot changes forces and targets without teleporting the hand")
 var initial: float = minf(john.bodies.hand_l.global_position.distance_to(john._wound_target()),john.bodies.hand_r.global_position.distance_to(john._wound_target()))
 var largest_step := 0.0
 var best_distance := initial
 var reached_after := -1.0
 for i in 90:
  var previous: Vector3 = john.bodies.hand_r.global_position
  john.step(1.0/60)
  await physics_frame
  largest_step = maxf(largest_step,john.bodies.hand_r.global_position.distance_to(previous))
  var distance: float = minf(john.bodies.hand_l.global_position.distance_to(john._wound_target()),john.bodies.hand_r.global_position.distance_to(john._wound_target()))
  best_distance = minf(best_distance,distance)
  if distance<0.14 and reached_after<0:
   reached_after = float(i+1)/60
  sample(john,"chest")
 print("REACH: initial=",initial," best=",best_distance," max_frame_step=",largest_step," reached_after=",reached_after)
 check(best_distance<initial*0.65,"A physical hand reaches towards the wound")
 check(reached_after>0 and reached_after<=0.75,"The protective reach is quick but takes measurable time")
 check(largest_step<0.12,"No frame moves the hand by a teleport-sized distance")
 check(john.bodies.torso.global_position.y>0.85,"Protecting the torso keeps the conscious subject upright")
 var before_impulse := {}
 for key in ["arm_r","forearm_r","hand_r"]: before_impulse[key] = john.bodies[key].global_position
 john.bodies.hand_r.apply_central_impulse(Vector3(0.8,0,0))
 var response := 0.0
 for i in 4:
  await advance(john,1,"external_impulse")
  var displacement := 0.0
  for key in before_impulse: displacement += john.bodies[key].global_position.distance_to(before_impulse[key])
  response = maxf(response,displacement)
 check(response>0.005,"A constrained guarding arm transmits and responds to an external impulse")
 john.reset_condition()
 john.action_time = 1000
 var barrier := JohnArt.static_box(room,Vector3(1.3,1.1,0.08),Vector3(0,1.15,0.21),Color.GRAY)
 await advance(john,30,"barrier")
 var blocked_point: Vector3 = john.bodies.torso.global_transform*Vector3(0.18,0.02,0.14)
 john.receive_shot("torso",blocked_point,Vector3.FORWARD,15)
 await advance(john,60,"barrier")
 print("BARRIER: hand_z=",john.bodies.hand_r.global_position.z," target_z=",john.drive_targets.hand_r.origin.z)
 check(john.bodies.hand_r.global_position.z<0.15 and john.drive_targets.hand_r.origin.z>0.18,"A solid obstacle blocks the reaching hand instead of being crossed by the pose")
 barrier.queue_free()
 await physics_frame
 john.reset_condition()
 john.action_time = 1000
 await advance(john,60)
 var leg_point: Vector3 = john.bodies.shin_l.global_transform*Vector3(0,0,0.09)
 var before_collapse: Transform3D = john.bodies.torso.global_transform
 john.receive_shot("shin_l",leg_point,Vector3.FORWARD)
 john.step(1.0/60)
 check(john.bodies.torso.global_position.distance_to(before_collapse.origin)<0.00001,"Loss of balance preserves the current physical pose")
 await advance(john,120,"leg")
 var hand_distance: float = minf(john.bodies.hand_l.global_position.distance_to(john._wound_target()),john.bodies.hand_r.global_position.distance_to(john._wound_target()))
 print("FALL: torso=",john.bodies.torso.global_position," hand_to_wound=",hand_distance)
 check(john.ragdoll and john.bodies.torso.global_position.y<0.8,"Leg injury releases balance and the body physically falls")
 check(hand_distance<0.45,"While fallen and conscious, a hand still reaches for the injured leg")
 john.injure_organ("brain",100)
 await advance(john,90,"unconscious")
 check(john.dead and john.behavior.contains("Нет реакции"),"Loss of consciousness disables protective muscle forces")
 check(john.bodies.values().all(func(b: RigidBody3D): return b.global_position.is_finite() and b.global_position.length()<15),"The physical rig remains finite after falling")
 var f := FileAccess.open("res://tests/reaction_trace.json",FileAccess.WRITE)
 var specs := {}
 for key in JohnSubject.SEGMENTS:
  var sz: Vector3 = JohnSubject.SEGMENTS[key].size
  specs[key] = {"model":JohnSubject.SEGMENTS[key].model,"size":[sz.x,sz.y,sz.z]}
 f.store_string(JSON.stringify({"fps":60,"specs":specs,"frames":record}))
 f.close()
 room.free()
 print("PHYSICAL REACTIONS RESULT: ",failures," failures")
 quit(1 if failures else 0)
