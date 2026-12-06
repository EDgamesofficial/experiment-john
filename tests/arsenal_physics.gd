extends SceneTree

var failures := 0

func _initialize() -> void:
 run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func wait_ticks(count: int) -> void:
 for i in count: await physics_frame

func run() -> void:
 await verify_floor()
 await verify_arsenal()
 print("ARSENAL PHYSICS RESULT: %d failures" % failures)
 quit(int(failures>0))

func verify_floor() -> void:
 var stage := Node3D.new()
 root.add_child(stage)
 JohnArt.static_box(stage,Vector3(24,0.2,12),Vector3(0,-0.1,0),Color.GRAY)
 var grenade := JohnGrenade.new()
 grenade.fuse = 9.0
 stage.add_child(grenade)
 grenade.global_position = Vector3(0,0.8,0)
 grenade.linear_velocity = Vector3(4.0,0.5,0.0)
 grenade.angular_velocity = Vector3(3.0,2.4,-5.0)
 await wait_ticks(85)
 var early_position := grenade.global_position
 var shell: CollisionShape3D = grenade.get_child(0)
 check(shell.shape is ConvexPolygonShape3D,"Grenade uses a faceted solid collider")
 check(early_position.x>0.6 and early_position.y>0.03 and early_position.y<0.20,"Grenade travels through the air and lands above the floor")
 await wait_ticks(42)
 var travel := Vector2(early_position.x-grenade.global_position.x,early_position.z-grenade.global_position.z).length()
 print("Coast after settling: ",travel," speed: ",grenade.linear_velocity.length())
 check(travel<0.20 and grenade.linear_velocity.length()<0.20 and grenade.angular_velocity.length()<1.0,"On a level floor it stops coasting and spinning")
 stage.free()
 await process_frame

func place_camera(game: Node3D,john: JohnSubject,distance: float) -> void:
 var target: Vector3 = john.bodies.chest.global_position+Vector3(0.135,0,0)
 game.camera.global_position = target+Vector3.BACK*distance
 game.camera.look_at(target)

func restore_actor(john: JohnSubject) -> void:
 john.reset_condition()
 john.behavior_enabled = false
 for segment: RigidBody3D in john.bodies.values(): segment.freeze = true
 await wait_ticks(3)

func verify_arsenal() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._front_launch(0,1,0)
 game.set_physics_process(false)
 var john: JohnSubject = game.selected
 await restore_actor(john)
 var impulses: Array[float] = []
 for index in [0,1,2,4]:
  await restore_actor(john)
  place_camera(game,john,0.85)
  game._equip_weapon(index)
  game.aim_blend = 1.0
  game.aim_rng.seed = 6129
  game._shoot()
  var name: String = JohnArsenal.ITEMS[index].id
  check(john.shots_received>0 and john.clay_skin.dent_count>0 and john.last_projectile_impulse.length()>0.0,"Firearm applies a clay wound and physical impulse: "+name)
  impulses.append(john.last_projectile_impulse.length())
 check(impulses[0]<impulses[1] and impulses[1]<impulses[3] and impulses[3]<impulses[2],"Firearm profiles give distinct physical reactions")
 var blade_pushes: Array[float] = []
 for index in [5,6,7,9]:
  var name: String = JohnArsenal.ITEMS[index].id
  for stab in [false,true]:
   await restore_actor(john)
   place_camera(game,john,0.75)
   game._equip_weapon(index)
   game._start_melee(stab)
   game._step_melee(0.27)
   check(john.cut_hits==1 and john.clay_skin.cut_count==1 and john.last_impulse.length()>0,"Blade reaches the skin and moves the limb: "+name+(" thrust" if stab else " slash"))
   if not stab: blade_pushes.append(john.last_impulse.length())
 check(blade_pushes[1]<blade_pushes[2] and blade_pushes[2]<blade_pushes[3] and blade_pushes[3]<blade_pushes[0],"Light and heavy blades transfer different impulses")
 await restore_actor(john)
 place_camera(game,john,1.10)
 var knife: JohnThrownWeapon = game._throw_weapon("throwing_knife")
 await wait_ticks(10)
 check(is_instance_valid(knife) and knife.has_meta("embedded_throwing_knife") and john.cut_hits==1,"A thrown knife punctures and embeds after real flight")
 await restore_actor(john)
 place_camera(game,john,1.16)
 game.camera.look_at(john.bodies.chest.global_position)
 game._throw_weapon("molotov")
 await wait_ticks(15)
 check(john.heat_damage>0 and john.burning.active and game.ignitions>0,"A bottle contact produces impact, direct ignition and a spill")
 game.free()
 await process_frame
