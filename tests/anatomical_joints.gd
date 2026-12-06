extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func probe(key: String,torque: Vector3) -> Vector3:
 var room := Node3D.new()
 root.add_child(room)
 var parent_key: String = JohnSubject.SEGMENTS[key].parent
 var bodies := {}
 for name in [parent_key,key]:
  var body := RigidBody3D.new()
  room.add_child(body)
  body.position = JohnSubject.SEGMENTS[name].pos
  body.mass = JohnSubject.MASSES[name]
  body.gravity_scale = 0
  body.collision_layer = 0
  body.collision_mask = 0
  body.freeze = name==parent_key
  var collision := CollisionShape3D.new()
  var shape := BoxShape3D.new()
  shape.size = JohnSubject.SEGMENTS[name].size
  collision.shape = shape
  body.add_child(collision)
  bodies[name] = body
 var joint := JohnJoints.create(room,key,bodies,Transform3D.IDENTITY)
 for i in 120:
  bodies[key].apply_torque(torque)
  await physics_frame
 var relative: Basis = bodies[parent_key].global_basis.inverse()*bodies[key].global_basis
 var angle := relative.get_euler()
 angle.x = atan2(relative.y.z,relative.y.y)
 print("PROBE ",key," torque=",torque," angle=",angle," type=",joint.get_class())
 room.free()
 await physics_frame
 return angle
func run() -> void:
 var knee_forward: Vector3 = await probe("shin_l",Vector3(8,0,0))
 var knee_backward: Vector3 = await probe("shin_l",Vector3(-8,0,0))
 var elbow_forward: Vector3 = await probe("forearm_r",Vector3(-4,0,0))
 var elbow_backward: Vector3 = await probe("forearm_r",Vector3(4,0,0))
 check(knee_forward.x>1.5 and knee_forward.x<2.6,"A knee bends in its permitted direction and stops at its limit")
 check(knee_backward.x > -0.12 and knee_backward.x<0.12,"A knee resists reverse bending")
 check(elbow_forward.x < -1.5 and elbow_forward.x > -2.6,"An elbow bends forward and stops at its limit")
 check(elbow_backward.x > -0.12 and elbow_backward.x<0.12,"An elbow resists reverse bending")
 var knee_twist: Vector3 = await probe("shin_r",Vector3(0,10,0))
 check(absf(knee_twist.y)<0.12 and absf(knee_twist.z)<0.12,"A knee does not swivel or twist under an off-axis torque")
 var hip: Vector3 = await probe("thigh_l",Vector3(0,9,0))
 check(absf(hip.y)<0.60,"Hip twisting has a bounded range")
 var flex: Vector3 = await probe("pelvis",Vector3(-15,0,0))
 var extension: Vector3 = await probe("pelvis",Vector3(15,0,0))
 check(flex.x < -0.75 and flex.x > -1.10 and extension.x<0.50 and extension.x>0.20,"The spine permits more forward flexion than backward extension")
 print("ANATOMICAL JOINTS RESULT: ",failures," failures")
 quit(1 if failures else 0)
