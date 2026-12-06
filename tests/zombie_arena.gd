extends SceneTree

func _initialize() -> void:
 verify.call_deferred()

func check(value: bool,message: String) -> bool:
 print(("PASS: " if value else "FAIL: ")+message)
 return value

func verify() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._show_front()
 game.front_menu.show_setup()
 game.front_menu.map_buttons[5].pressed.emit()
 game.front_menu.launch_button.pressed.emit()
 var arena = game.zombie_arena
 var passed := check(game.map_index==5 and is_instance_valid(arena) and not paused,"Arena launches from the sixth card")
 var walkers := 0
 for frame in 2750:
  await physics_frame
  if frame==275:
   passed = check(arena.wave==1 and arena.active_count()==2,"First wave spawns") and passed
  for enemy in arena.enemies:
   if is_instance_valid(enemy) and enemy.animator.current_animation==enemy.WALK: walkers += 1
  if game.avatar.health<99.0: break
 passed = check(walkers>0 and game.avatar.health<99.0,"Walking zombies navigate obstacles and reach the player") and passed
 for enemy in arena.enemies:
  if not enemy.dead: enemy.take_damage(999.0)
 for frame in 390:
  await physics_frame
 var runners := 0
 for enemy in arena.enemies:
  if not enemy.dead and enemy.animator.current_animation==enemy.RUN: runners += 1
 passed = check(arena.wave==2 and runners>0,"Next wave includes enemies using the run clip") and passed
 var runner = arena.enemies.filter(func(enemy): return not enemy.dead)[0]
 for enemy in arena.enemies:
  enemy.set_physics_process(false)
 runner.global_position = game.player.global_position+Vector3(0,0,-3)
 runner._pose_john(0.0)
 for frame in 4: await physics_frame
 var before: float = runner.health
 var chest: Vector3 = runner.john_body.bodies.torso.global_position
 game._cast_shot((chest-game.camera.global_position).normalized(),24.0)
 passed = check(runner.health<before,"Existing shots hit the animated enemy") and passed
 var rig: JohnSubject = runner.john_body
 passed = check(rig.clay_skin!=null and rig.clay_skin.dent_count>0 and rig.clay_skin.deformed_vertices>0,"A regular shot dents and colours the original zombie skin") and passed
 var direction: Vector3 = (chest-game.camera.global_position).normalized()
 runner.blade_hit("torso",chest-direction*0.14,direction,5.0,Vector3.RIGHT,false)
 passed = check(rig.clay_skin!=null and rig.clay_skin.cut_count>0,"A blade leaves a cut in the zombie skin") and passed
 runner.blast_hit(game.camera.global_position,5.0)
 passed = check(rig.clay_skin!=null and rig.clay_skin.blast_patches>0,"An explosion leaves dark surface marks") and passed
 var skin_color: Color = runner.skin_material.albedo_color
 runner.burn(5.0)
 passed = check(runner.skin_material.albedo_color!=skin_color,"Fire darkens the skin") and passed
 passed = check(not runner.model.visible and rig.skin_bones.size()==JohnSubject.SEGMENTS.size() and rig.skin_model.scene_file_path=="res://models/human.glb","The live enemy draws the original John skin") and passed
 var torso: RigidBody3D = rig.bodies.torso
 var height := torso.global_position.y
 game._cast_shot((chest-game.camera.global_position).normalized(),200.0)
 passed = check(runner.dead and rig.ragdoll and rig.joints.size()==JohnSubject.SEGMENTS.size()-1 and not torso.freeze and runner.collision_layer==0,"A hit releases the same John rig with all physical joints") and passed
 for frame in 75: await physics_frame
 passed = check(torso.global_position.y<height-0.45 and torso.global_position.y>0.02,"The corpse falls and is supported by the arena floor") and passed

 passed = check(rig.clay_skin!=null and rig.clay_skin.dent_count>0 and rig.clay_skin.mesh_node.get_surface_override_material(0).vertex_color_use_as_albedo,"Damage remains visible after the ragdoll settles") and passed
 game._restore_player()
 await physics_frame
 passed = check(game.zombie_arena.wave==0 and game.zombie_arena.enemies.is_empty() and game.avatar.health==100.0,"Restart resets the arena and player") and passed
 game._switch_map(0)
 await physics_frame
 passed = check(not is_instance_valid(game.zombie_arena) and game.subjects.size()==1,"Leaving the arena restores the sandbox") and passed
 game.queue_free()
 for frame in 30: await process_frame
 # Headless fixed FPS can finish before the audio and renderer worker threads drain.
 OS.delay_msec(250)
 quit(0 if passed else 1)

