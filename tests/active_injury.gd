extends SceneTree

var failures := 0
var trace: Array = []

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
 JohnArt.static_box(room,Vector3(24,0.2,24),Vector3(0,-0.1,0),Color.GRAY)
 var john := JohnSubject.new()
 room.add_child(john)
 john.action_time = 1000
 await advance(john,90)
 var point: Vector3 = john.bodies.shin_l.global_transform*Vector3(0,0,0.09)
 john.receive_shot("shin_l",point,Vector3.FORWARD)
 var after_shot: Transform3D = john.bodies.pelvis.global_transform
 john.step(1.0/60)
 check(john.bodies.pelvis.global_transform==after_shot,"Active fall never writes a new physical pose")
 var angle_low := INF
 var angle_high := -INF
 var max_speed := 0.0
 var min_height := INF
 var max_height := 0.0
 var near_wound := 0
 for i in 1140:
  john.step(1.0/60)
  await physics_frame
  if i>240 and i<600:
   var relative: Basis = john.bodies.torso.global_basis.inverse()*john.bodies.pelvis.global_basis
   var angle := relative.get_euler().x
   angle_low = minf(angle_low,angle)
   angle_high = maxf(angle_high,angle)
   var hand_distance: float = minf(john.bodies.hand_l.global_position.distance_to(john._wound_target()),john.bodies.hand_r.global_position.distance_to(john._wound_target()))
   if hand_distance<0.30: near_wound += 1
   min_height = minf(min_height,john.bodies.torso.global_position.y)
   max_height = maxf(max_height,john.bodies.torso.global_position.y)
  for body: RigidBody3D in john.bodies.values():
   max_speed = maxf(max_speed,body.linear_velocity.length())
  if i%12==0:
   var frame := {"time":float(i)/60,"tone":john.muscle_tone,"bodies":{}}
   for key in john.bodies:
    var body: RigidBody3D = john.bodies[key]
    var p := body.global_position
    var q := body.global_basis.get_rotation_quaternion()
    frame.bodies[key] = {"p":[p.x,p.y,p.z],"q":[q.x,q.y,q.z,q.w]}
   trace.append(frame)
 print("ACTIVE: flexion_range=",angle_high-angle_low," hand_near_frames=",near_wound," torso_height=",min_height,"..",max_height," max_speed=",max_speed," tone_after_19s=",john.muscle_tone)
 check(john.ragdoll and max_height<0.85,"A conscious wounded subject falls and stays near the floor")
 check(angle_high-angle_low>0.08,"The fallen torso changes its relative flexion instead of freezing in one pose")
 check(near_wound>60,"Protective hands repeatedly remain close to the injured leg")
 check(john.guard_time==0 and john.muscle_tone>0.3 and john.last_muscle_work>0,"Protective muscle activity continues beyond the old twelve-second timeout")
 check(max_speed<9 and john.bodies.torso.global_position.length()<6,"Bounded muscle drives do not launch the body or cause runaway motion")
 var strong_tone := john.muscle_tone
 john.blood = 35
 john.oxygen = 55
 await advance(john,90)
 check(john.muscle_tone<strong_tone*0.5 and not john.unconscious,"Blood loss and low oxygen weaken movement while consciousness can remain")
 john.blood = 20
 await advance(john,3)
 check(john.unconscious and john.muscle_tone==0 and john.last_muscle_work==0,"Unconsciousness stops all protective and writhing drives")
 john.reset_condition()
 check(john.exertion==0 and john.muscle_tone==0 and john.limb_motor("shin_l")==1,"Restore resets fatigue, tension, nerves and bones")
 john.injure_organ("spine",100)
 john.step(0.1)
 check(john.ragdoll and not john.unconscious and john.limb_motor("shin_l")==0,"Spinal injury can remove leg control without forcing unconsciousness")
 john.reset_condition()
 var side_entry: Vector3 = john.bodies.shin_l.global_transform*Vector3(-0.063,0,0.09)
 john.receive_shot("shin_l",side_entry,Vector3.FORWARD,5)
 check(not john.ragdoll and john.limb_trauma.shin_l.bone==0,"A light peripheral tissue hit need not break a bone or collapse the body")
 john.reset_condition()
 var nerve_entry: Vector3 = john.bodies.shin_l.global_transform*Vector3(0.033,0,0.09)
 john.receive_shot("shin_l",nerve_entry,Vector3.FORWARD,80)
 check(john.limb_motor("shin_l")==0 and john.limb_trauma.shin_l.nerve==100,"A nerve-channel hit removes voluntary control of that leg segment")
 var f := FileAccess.open("res://tests/active_injury_trace.json",FileAccess.WRITE)
 f.store_string(JSON.stringify({"interval":0.2,"frames":trace}))
 f.close()
 room.free()
 print("ACTIVE INJURY RESULT: ",failures," failures")
 quit(1 if failures else 0)
