extends SceneTree

var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func run() -> void:
 var actor := JohnSubject.new()
 root.add_child(actor)
 actor.behavior_enabled = false
 for segment: RigidBody3D in actor.bodies.values(): segment.freeze = true
 await physics_frame
 await physics_frame
 for side in ["l","r"]:
  var sign_x := -1.0 if side=="l" else 1.0
  for angle in [1.43,-1.43]:
   pose_arm(actor,side,angle*sign_x)
   var maximum := shoulder_stretch(actor.clay_skin,sign_x)
   print("SHOULDER STRETCH: ",side," ",angle," => ",maximum)
   check(maximum<4.6,"The raised shoulder has no long, stretched skin triangles")
 actor.free()
 print("SHOULDER SKIN RESULT: %d failures" % failures)
 quit(int(failures>0))

func pose_arm(actor: JohnSubject,side: String,angle: float) -> void:
 var upper := "arm_"+side
 var lower := "forearm_"+side
 var palm := "hand_"+side
 var arm: RigidBody3D = actor.bodies[upper]
 var orientation := Basis(Vector3.BACK,angle)
 arm.global_transform = actor._joint_aligned_pose(upper,actor.bodies.chest.global_transform,orientation)
 var forearm: RigidBody3D = actor.bodies[lower]
 orientation *= Basis(Vector3.RIGHT,-1.38)
 forearm.global_transform = actor._joint_aligned_pose(lower,arm.global_transform,orientation)
 actor.bodies[palm].global_transform = actor._joint_aligned_pose(palm,forearm.global_transform,orientation)

func shoulder_stretch(skin: JohnClaySkin,sign_x: float) -> float:
 var vertices: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array = skin.arrays[0][Mesh.ARRAY_INDEX]
 var transforms := skin.bone_transforms()
 var cache := {}
 var maximum := 1.0
 for at in range(0,indices.size(),3):
  for j in 3:
   var a := indices[at+j]
   var b := indices[at+(j+1)%3]
   var center := (vertices[a]+vertices[b])*0.5
   if center.x*sign_x<0.15 or center.y<1.10 or center.y>1.52: continue
   var length := vertices[a].distance_to(vertices[b])
   if length<0.003: continue
   var posed := skin.posed_vertex(a,transforms,cache).distance_to(skin.posed_vertex(b,transforms,cache))
   maximum = maxf(maximum,posed/length)
 return maximum
