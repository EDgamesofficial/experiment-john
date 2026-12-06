extends SceneTree

var failures := 0

func _initialize() -> void:
 run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func line(actor: JohnSubject,part: String,offset: Vector3,direction := Vector3.FORWARD) -> Dictionary:
 var body: RigidBody3D = actor.bodies[part]
 return actor.clay_skin.surface_hit(part,body.global_position+offset,direction)

func run() -> void:
 var actor := JohnSubject.new()
 root.add_child(actor)
 actor.behavior_enabled = false
 for body: RigidBody3D in actor.bodies.values(): body.freeze = true
 await physics_frame
 await physics_frame
 var skin := actor.clay_skin
 var original: int = skin.mesh_node.mesh.surface_get_array_index_len(0)
 for part in ["arm_l","forearm_l","hand_l"]:
  var hit := line(actor,part,Vector3(0,0,0.12))
  actor.receive_clay_break(part,hit,Vector3.FORWARD)
  check(not hit.is_empty() and skin.breakage.cut_heights.has("l") and actor.ragdoll,"Actual skin point produces a cut in "+part)
  check(skin.mesh_node.mesh.surface_get_array_index_len(0)<original and skin.breakage.pieces.size()>=6,"Cut removes real skinned triangles and creates physical clay pieces")
  if not skin.breakage.caps.is_empty() and is_instance_valid(skin.breakage.caps[0]):
   var cross_section: MeshInstance3D = skin.breakage.caps[0]
   check(cross_section.mesh.get_aabb().size.length()<0.36,"The cut cap stays near the cross-section")
   var bones := 2 if part=="forearm_l" else 1
   check(cross_section.get_child_count()==bones and cross_section.get_child(0).name=="FracturedBone","Visible broken bone is modeled inside the cut")
   var detached: RigidBody3D = skin.breakage.pieces[0]
   check(detached.get_node_or_null("LayeredArmCut/FracturedBone")!=null,"The detached section also has a layered surface and bone")
  else: check(false,"The cut has visible geometry")
  if part!="hand_l":
   check(actor.bodies.hand_l.collision_layer==0 and actor.joints.hand_l.node_b.is_empty(),"Distal parts leave the target's collision chain")
  var removed: int = skin.mesh_node.mesh.surface_get_array_index_len(0)
  actor.receive_clay_break(part,hit,Vector3.FORWARD)
  check(skin.mesh_node.mesh.surface_get_array_index_len(0)==removed,"Same cut cannot generate debris repeatedly")
  actor.reset_condition()
  for body: RigidBody3D in actor.bodies.values(): body.freeze = true
  check(skin.mesh_node.mesh.surface_get_array_index_len(0)==original and actor.bodies.hand_l.collision_layer==2 and not actor.joints.hand_l.node_b.is_empty(),"Restore repairs the mesh, colliders and joints")
 var entry := line(actor,"head",Vector3(0,0.075,0.20))
 actor.receive_shot("head",entry.get("point",Vector3.ZERO),Vector3.FORWARD,46,entry,false,0)
 actor.receive_clay_break("head",entry,Vector3.FORWARD)
 check(skin.breakage.head_broken and actor.organ_health.brain==0 and skin.breakage.caps.size()==1,"Head impact removes the opposite clay patch")
 var cap: MeshInstance3D = skin.breakage.caps[0]
 check(is_instance_valid(cap) and cap.get_node_or_null("ExposedBrain")!=null and cap.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR].size()>0,"The skull rim has layered material and an exposed 3D brain")
 actor.set_scan(true)
 check(not cap.visible,"World X-ray hides the cut overlay")
 actor.set_scan(false)
 check(cap.visible,"Normal vision restores the cut overlay")
 var remaining_entry := line(actor,"head",Vector3(0,0.075,0.20))
 check(not remaining_entry.is_empty() and Vector3(remaining_entry.point).distance_to(entry.get("point",Vector3.ZERO))<0.08,"The entry surface remains visible")
 actor.step(0.01)
 check(actor.dead,"Head break updates the simulation state")
 actor.free()
 await verify_weapon_path()
 await process_frame
 print("CLAY BREAKAGE RESULT: %d failures" % failures)
 quit(int(failures>0))


func verify_weapon_path() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._front_launch(0,1,0)
 game.set_physics_process(false)
 var john: JohnSubject = game.selected
 john.behavior_enabled = false
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 await physics_frame
 await physics_frame
 var arm: RigidBody3D = john.bodies.forearm_r
 game.camera.global_position = arm.global_position+Vector3.BACK*3.0
 game.camera.look_at(arm.global_position)
 game._equip_weapon(2)
 game.aim_blend = 1.0
 game.aim_rng.seed = 6129
 game._shoot()
 check(john.shots_received>0 and john.clay_skin.breakage.cut_heights.is_empty(),"A distant shotgun shot damages clay without disconnecting the arm")
 john.reset_condition()
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 await physics_frame
 await physics_frame
 game.camera.global_position = arm.global_position+Vector3.BACK*0.9
 game.camera.look_at(arm.global_position)
 game._equip_weapon(2)
 game.aim_blend = 1.0
 game.aim_rng.seed = 6129
 game._shoot()
 check(john.clay_skin.breakage.cut_heights.has("r") and john.bodies.hand_r.collision_layer==0,"A real close shotgun volley disconnects the struck forearm")
 john.reset_condition()
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 await physics_frame
 await physics_frame
 var target: Vector3 = john.bodies.head.global_position+Vector3.UP*0.075
 game.camera.global_position = target+Vector3.BACK*0.8
 game.camera.look_at(target)
 game._equip_weapon(0)
 game.aim_blend = 1.0
 game.aim_rng.seed = 6129
 game._shoot()
 check(john.clay_skin.breakage.head_broken,"A real firearm shot creates a head break on the far side")
 game.free()
