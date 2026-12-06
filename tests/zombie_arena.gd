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
  if not enemy.dead: enemy.john_body.injure_organ("brain",100.0)
 for frame in 390:
  await physics_frame
 var runners := 0
 for enemy in arena.enemies:
  if not enemy.dead and enemy.animator.current_animation==enemy.RUN: runners += 1
 passed = check(arena.wave==2 and runners>0,"Next wave includes enemies using the run clip") and passed
 var runner = arena.enemies.filter(func(enemy): return not enemy.dead)[0]
 arena.suspended = true
 runner.global_position = game.player.global_position+Vector3(0,0,-3)
 runner._pose_john(0.0)
 for frame in 4: await physics_frame
 var rig: JohnSubject = runner.john_body
 var chest: Vector3 = rig.bodies.chest.global_position
 var direction: Vector3 = (chest-game.camera.global_position).normalized()
 game._cast_shot(direction,24.0)
 passed = check(rig.shots_received==1 and not rig.shot_paths.is_empty(),"A real shot records localized damage and a scanner trajectory") and passed
 passed = check(rig.clay_skin.dent_count>0 and rig.clay_skin.deformed_vertices>0,"A real shot deforms the original zombie skin") and passed
 rig.receive_cut("chest",chest-direction*0.14,direction,5.0,0.12,Vector3.RIGHT,false)
 passed = check(rig.cut_hits>0 and rig.clay_skin.cut_count>0,"A blade records a cut and damages the skin") and passed
 var grenade_point := chest-direction*1.1
 game._explode_grenade(grenade_point)
 passed = check(rig.blast_hits>0 and rig.fragment_hits>0 and rig.clay_skin.blast_patches>0,"A grenade records both blast and fragments") and passed
 if game.avatar.knocked_down: game._travel(false)
 game._select_subject(rig)
 game._toggle_scanner(true)
 passed = check(game.scanner.subject==rig and game.scanner.restore_button.disabled,"The scanner opens the zombie's condition and damage report") and passed
 game._toggle_scanner(false)
 game._cleanup_sandbox()
 for enemy in arena.enemies:
  enemy.queue_free()
 for frame in 5: await physics_frame
 arena.countdown = 100.0
 var critical = arena.spawn_enemy(Vector3(0,0,12),false)
 for frame in 30: await physics_frame
 var critical_body: JohnSubject = critical.john_body
 critical_body.injure_organ("brain",67.0)
 for frame in 2: await physics_frame
 passed = check(critical_body.condition()=="Критическое" and critical_body.name_label.text.ends_with("CRITICAL") and not critical.dead,"A critically injured zombie remains alive") and passed
 var torso: RigidBody3D = critical_body.bodies.torso
 var height := torso.global_position.y
 critical_body.injure_organ("brain",100.0)
 for frame in 75: await physics_frame
 passed = check(critical.dead and critical_body.name_label.text.ends_with("OFFLINE") and critical_body.ragdoll and critical.collision_layer==0 and arena.active_count()==0,"Loss of vital signs releases the rig and removes the zombie from the wave count") and passed
 passed = check(critical_body.joints.size()==JohnSubject.segmented_specs().size()-1 and not torso.freeze and torso.global_position.y<height-0.45 and torso.global_position.y>0.02,"The segmented corpse falls and stays above the arena floor") and passed

 var low = arena.spawn_enemy(Vector3(0,0.40,12),false)
 var high = arena.spawn_enemy(Vector3(4,8.0,12),false)
 for frame in 140: await physics_frame
 var falling: JohnSubject = high.john_body
 passed = check(low.john_body.impacts_received==0,"A short step down does not injure a zombie") and passed
 passed = check(falling.impacts_received>0 and falling.ragdoll and (falling.limb_trauma.shin_l.bone>0 or falling.limb_trauma.shin_r.bone>0),"A real fall records leg and bone damage and releases the live rig") and passed

 var struck = arena.spawn_enemy(Vector3(14,0,13),false)
 for frame in 30: await physics_frame
 var crate: RigidBody3D = game._make_prop("crate",struck.global_position+Vector3(3.0,0.8,0))
 crate.linear_velocity = Vector3.LEFT*13.0
 for frame in 35: await physics_frame
 passed = check(struck.john_body.impacts_received>0,"A fast physical prop injures a zombie without a projectile") and passed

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

