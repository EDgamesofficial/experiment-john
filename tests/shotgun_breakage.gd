extends SceneTree

var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func restore(actor: JohnSubject) -> void:
 actor.reset_condition()
 actor.behavior_enabled = false
 for segment: RigidBody3D in actor.bodies.values(): segment.freeze = true
 await physics_frame
 await physics_frame

func shoot(game: Node3D,target: Vector3,distance: float,index: int) -> void:
 game.camera.global_position = target+Vector3.BACK*distance
 game.camera.look_at(target)
 game._equip_weapon(index)
 game.aim_blend = 1.0
 game.aim_rng.seed = 6129
 game._shoot()

func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._front_launch(0,1,0)
 game.set_physics_process(false)
 var actor: JohnSubject = game.selected
 var effects := actor.clay_skin.breakage
 for part in ["thigh_l","shin_r"]:
  await restore(actor)
  shoot(game,actor.bodies[part].global_position,0.88,2)
  var side: String = part.get_slice("_",1)
  check(effects.cut_heights.has("leg_"+side) and effects.disconnected.has("foot_"+side),"A close shotgun shot separates the struck section: "+part)
  check(effects.caps.size()==1 and effects.caps[0].name=="LayeredLegCut" and actor.ragdoll,"The visible leg cut has a physical limb reaction")
  check(actor.bodies["foot_"+side].collision_layer==0 and actor.joints["foot_"+side].node_b.is_empty(),"The removed foot cannot collide or hang from the original rig")
  await restore(actor)
  check(effects.cut_heights.is_empty() and actor.bodies["foot_"+side].collision_layer==2 and not actor.joints["foot_"+side].node_b.is_empty(),"Restore reattaches the leg and clears debris")

 var sizes: Array[int] = []
 for firearm in [0,1,4]:
  await restore(actor)
  var target: Vector3 = actor.bodies.head.global_position+Vector3.UP*0.075
  shoot(game,target,1.10,firearm)
  sizes.append(actor.clay_skin.missing_triangles.size())
  check(effects.head_broken and not effects.head_shattered,"Standard firearm creates a localized exit crater")
 print("EXIT GEOMETRY: ",sizes)
 check(sizes[0]>0 and sizes[0]<sizes[1] and sizes[1]<sizes[2],"Weaker firearm profiles remove a smaller area at the exit")

 await restore(actor)
 var upper_head: Vector3 = actor.bodies.head.global_position+Vector3.UP*0.04
 shoot(game,upper_head,0.76,2)
 var pieces := effects.pieces.filter(func(node: Node3D): return str(node.name).begins_with("HeadPiece") or node.has_meta("head_fragment"))
 check(effects.head_shattered and pieces.size()>=4,"A close shotgun shot produces several separate head meshes")
 check(pieces.all(func(chunk: Node3D): return chunk is RigidBody3D and chunk.linear_velocity.length()>0.5),"The large head pieces move as independent rigid bodies")
 check(actor.clay_skin.mesh_node.mesh.get_surface_count()==1 and actor.bodies.head.collision_layer==0,"Removed facial surfaces and the old head collider are cleared")
 await restore(actor)
 check(not effects.head_shattered and actor.clay_skin.mesh_node.mesh.get_surface_count()==6 and actor.bodies.head.collision_layer==2,"Restore brings back the original head mesh and collider")
 game.free()
 await process_frame
 print("SHOTGUN BREAKAGE RESULT: %d failures" % failures)
 quit(int(failures>0))
