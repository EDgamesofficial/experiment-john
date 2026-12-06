extends SceneTree

var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func joint_gap(actor: JohnSubject,key: String,poses: Dictionary) -> float:
 var spec: Dictionary = actor.segments[key]
 var parent: Transform3D = poses[spec.parent]
 var child: Transform3D = poses[key]
 var on_parent: Vector3 = parent*(spec.joint-actor.segments[spec.parent].pos)
 var on_child: Vector3 = child*(spec.joint-spec.pos)
 return on_parent.distance_to(on_child)

func run() -> void:
 var actor := JohnSubject.new()
 root.add_child(actor)
 var forearm: RigidBody3D = actor.bodies.forearm_r
 var hand: RigidBody3D = actor.bodies.hand_r
 forearm.global_position += Vector3(0.12,0.06,0.22)
 forearm.rotate_x(0.36)
 hand.global_position += Vector3(0.24,0.03,0.35)
 var hand_before := hand.global_transform
 var rendered := actor.skin_body_transforms()
 for key in ["arm_r","forearm_r","hand_r"]:
  check(joint_gap(actor,key,rendered)<0.014,"The visible joint stays together: "+key)
 check(hand.global_transform==hand_before,"Skin correction leaves the rigid hand and collisions untouched")
 var world_to_skin := actor.skin_skeleton.global_transform.affine_inverse()
 actor._sync_skin(false)
 var rendered_hand: Transform3D = rendered.hand_r
 var pose := actor.skin_skeleton.get_bone_pose(actor.skin_bones.hand_r)
 check(pose.origin.distance_to(world_to_skin*rendered_hand.origin)<0.0001,"The visible hand uses the corrected world pose")
 var bind_index := -1
 for binding in actor.clay_skin.mesh_node.skin.get_bind_count():
  if actor.clay_skin.mesh_node.skin.get_bind_name(binding)==&"hand_r": bind_index = binding
 var transforms := actor.clay_skin.bone_transforms()
 var expected := rendered_hand*actor.clay_skin.mesh_node.skin.get_bind_pose(bind_index)
 check(transforms[bind_index].is_equal_approx(expected),"Skin tracing uses the same pose as rendering")
 actor.clay_skin.breakage.cut_heights.r = 1.15
 check(actor.skin_body_transforms().hand_r.is_equal_approx(hand_before),"Separated arms keep independent physical motion")
 actor.free()
 print("ARM REACH RESULT: %d failures" % failures)
 quit(int(failures>0))
