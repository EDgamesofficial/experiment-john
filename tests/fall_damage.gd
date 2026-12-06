extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(35,0.3,35),Vector3(0,-0.15,0),Color.GRAY)
 var subjects: Array[JohnSubject] = []
 for i in 3:
  var john := JohnSubject.new()
  john.number = i+1
  john.position = Vector3(float(i-1)*9,[0.0,5.0,14.0][i],0)
  room.add_child(john)
  john.action_time = 1000
  if i>0: john.enable_ragdoll()
  subjects.append(john)
 var knee_twist := 0.0
 var head_separation := 0.0
 for frame in 420:
  for john in subjects: john.step(1.0/60)
  await physics_frame
  for john in subjects:
   head_separation = maxf(head_separation,john.bodies.head.global_position.distance_to(john.bodies.torso.global_position))
   for side in ["l","r"]:
    var axis_a: Vector3 = john.bodies["thigh_"+side].global_basis.x
    var axis_b: Vector3 = john.bodies["shin_"+side].global_basis.x
    knee_twist = maxf(knee_twist,acos(clampf(axis_a.dot(axis_b),-1,1)))
 var low := subjects[1]
 var high := subjects[2]
 print("FALL SEVERITY: 5m=",low.impact_severity," 14m=",high.impact_severity," knee_off_axis=",knee_twist," head_separation=",head_separation)
 check(subjects[0].impacts_received==0 and subjects[0].condition()=="Стабильное","Standing on the floor does not create spurious fall damage")
 check(low.impacts_received>0 and low.limb_health.values().any(func(h: float): return h<100),"A five-metre physical fall injures the subject")
 check(high.impacts_received>0 and high.impact_severity>low.impact_severity,"A fourteen-metre fall registers a stronger collision than a five-metre fall")
 check(knee_twist<0.25,"Knees keep their hinge axes aligned throughout severe falls")
 check(head_separation<0.60,"The neck retains its physical attachment throughout the falls")
 high.receive_blast(high.bodies.torso.global_position+Vector3(0,0,1),100)
 for frame in 120:
  high.step(1.0/60)
  await physics_frame
 check(high.unconscious and high.bodies.values().all(func(b: RigidBody3D): return b.global_position.is_finite()),"A severe blast disables consciousness without breaking the physical rig")
 room.free()
 print("FALL DAMAGE RESULT: ",failures," failures")
 quit(1 if failures else 0)
