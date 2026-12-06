extends SceneTree
var failures := 0
var game
var john: JohnSubject
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func advance(count: int) -> void:
 for i in count: await physics_frame
func _initialize() -> void:
 create_timer(30).timeout.connect(func(): push_error("Arsenal test timed out"); quit(1))
 run.call_deferred()
func reset_target() -> void:
 john.reset_condition()
 john.behavior_enabled = false
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 john._sync_skin(false)
func aim_at(point: Vector3) -> void:
 var delta: Vector3 = point-game.camera.global_position
 game.look_yaw = atan2(-delta.x,-delta.z)
 game.look_pitch = atan2(delta.y,Vector2(delta.x,delta.z).length())
 game.player.rotation.y = game.look_yaw
 game._update_player_camera(1)
func run() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(35)
 game.game_started = true
 john = game.selected
 reset_target()
 check(JohnArsenal.ITEMS.size()==10 and game.stored_ammo.size()==10,"All ten weapons have independent inventories")
 for i in range(4,10):
  game._equip_weapon(i)
  check(game.avatar.carried_weapon.get_child_count()>0 and ResourceLoader.exists("res://models/"+JohnArsenal.ITEMS[i].id+".glb"),"Downloaded model loads in hand: "+JohnArsenal.ITEMS[i].id)
 game._equip_weapon(4)
 game._set_aim(true)
 game._update_aim(0.05)
 check(game.aim_blend>0 and game.aim_blend<1,"Sniper aim transitions smoothly")
 await advance(35)
 check(game.scope_overlay.visible and game.camera.fov<20,"Sniper optics show a reticle over genuinely magnified scenery")
 var first_fov: float = game.camera.fov
 game._cycle_scope()
 await advance(5)
 check(game.scope_power==8 and game.camera.fov<first_fov*0.6,"Changing magnification narrows the actual camera field of view")
 var ammo: int = game.magazine
 var pellets: int = game.pellet_count
 game._shoot()
 check(game.magazine==ammo-1 and game.pellet_count==pellets+1,"A scoped sniper shot uses the same central camera ray")
 game.magazine = 1
 game._reload()
 check(not game.scope_overlay.visible and not game.aim_requested,"Reloading immediately exits the scope")
 game._equip_weapon(5)
 game._set_aim(true)
 check(not game.aim_requested,"Melee weapons cannot accidentally enter firearm aiming")
 game._shoot()
 await advance(15)
 check(john.cut_hits==0,"Melee cannot hit a distant John")
 for index in [5,6,7]:
  reset_target()
  game._equip_weapon(index)
  game.player.position = Vector3(0,0.05,-2.0 if index==6 else -1.45)
  game.player.velocity = Vector3.ZERO
  await advance(2)
  aim_at(john.bodies.torso.global_position)
  game._shoot()
  await advance(2)
  check(john.cut_hits==0,"A cut waits for the moving swing rather than the button press")
  await advance(12)
  check(john.cut_hits==1 and john.clay_skin.cut_count==1 and john.shots_received==0 and john.embedded_bullets.is_empty(),"A nearby blade makes one cut without creating a bullet: "+JohnArsenal.ITEMS[index].id)
  check(game.magazine==0 and game.reload_time==0,"Melee has no ammunition or automatic refill")
 reset_target()
 game.player.position = Vector3(0,0.05,-1.45)
 game.player.velocity = Vector3.ZERO
 await advance(2)
 aim_at(john.bodies.torso.global_position)
 var wall := JohnArt.static_box(game,Vector3(1.0,2.5,0.12),Vector3(0,1,-2.4),Color.GRAY)
 await advance(3)
 game._equip_weapon(5)
 game._shoot()
 await advance(15)
 check(john.cut_hits==0,"A wall blocks a melee strike")
 wall.queue_free()
 await advance(2)
 game._equip_weapon(5)
 game._shoot()
 game._equip_weapon(4)
 await advance(15)
 check(john.cut_hits==0,"Changing weapons cancels a pending swing")
 reset_target()
 game.player.position = Vector3(0,0.05,2.5)
 game.player.velocity = Vector3.ZERO
 await advance(3)
 aim_at(john.bodies.torso.global_position)
 game._equip_weapon(9)
 game._throw_knife()
 check(game.magazine==3 and game.thrown_weapons.size()==1,"Throwing a knife creates a physical projectile and consumes one knife")
 var knife: JohnThrownWeapon = game.thrown_weapons[0]
 var start := knife.global_position
 await advance(4)
 check(is_instance_valid(knife) and knife.global_position.distance_to(start)>0.25,"The knife travels through the world over time")
 await advance(45)
 check(game.throw_hits==1 and john.cut_hits==1 and is_instance_valid(knife) and knife.landed,"A flying knife damages John on contact and remains attached")
 check(john.embedded_bullets.is_empty(),"A thrown knife is not reported as an embedded bullet")
 reset_target()
 wall = JohnArt.static_box(game,Vector3(2,3,0.12),Vector3(0,1,0),Color.GRAY)
 await advance(3)
 check(not is_instance_valid(knife),"Restoring John removes an attached throwing knife")
 game._equip_weapon(9)
 game._throw_knife()
 var stopped: JohnThrownWeapon = game.thrown_weapons.back()
 await advance(35)
 check(is_instance_valid(stopped) and stopped.landed and john.cut_hits==0,"A solid wall stops a thrown knife before it reaches John")
 wall.queue_free()
 await advance(3)
 game._equip_weapon(8)
 game.look_pitch = -0.65
 game._update_player_camera(1)
 var previous_ignitions: int = game.ignitions
 game._shoot()
 await advance(120)
 check(game.ignitions==previous_ignitions+1 and game.fire_patches.size()==1,"Molotov breaks on collision and creates a temporary fire patch")
 for patch in game.fire_patches.duplicate(): patch.queue_free()
 await advance(3)
 reset_target()
 game.player.position = Vector3(4,0.05,5)
 var fire: JohnFirePatch = game._ignite(Vector3(0,0,-3))
 await advance(35)
 check(john.heat_damage>0 and john.shots_received==0,"Nearby fire applies thermal damage separately from bullets")
 game._show_front()
 var frozen: float = fire.remaining
 for i in 12: await process_frame
 check(fire.remaining==frozen,"The main menu pauses fire lifetime and damage")
 game._front_play()
 fire.queue_free()
 await advance(3)
 reset_target()
 wall = JohnArt.static_box(game,Vector3(2,3,0.12),Vector3(0,1,-2.5),Color.GRAY)
 await advance(3)
 fire = game._ignite(Vector3(0,0,-2))
 await advance(45)
 check(john.heat_damage==0,"A solid wall blocks fire damage")
 await advance(360)
 check(not is_instance_valid(fire),"Fire expires and removes its visual effect")
 wall.queue_free()
 var health_before: float = game.avatar.health
 fire = game._ignite(Vector3(4,0,5))
 await advance(35)
 check(game.avatar.health<health_before,"Standing in fire also damages the player")
 fire.queue_free()
 await advance(3)
 for i in 5: game._ignite(Vector3(5,0,0))
 for i in 13: game._throw_weapon("throwing_knife")
 check(game.fire_patches.size()<=4 and game.thrown_weapons.size()<=12,"Fire and projectile counts remain bounded during repeated spawning")
 game._switch_map(0)
 await advance(3)
 if game.mobile:
  game._equip_weapon(1)
  game._restore_player()
  game._set_menu("")
  await advance(3)
  var move := InputEventScreenTouch.new()
  move.index = 31
  move.pressed = true
  move.position = game.joystick.get_global_rect().get_center()+Vector2(0,-45)
  game._input(move)
  var finger := InputEventScreenTouch.new()
  finger.index = 32
  finger.pressed = true
  finger.position = game.fire_button.get_global_rect().get_center()
  game._input(finger)
  var yaw: float = game.look_yaw
  var drag := InputEventScreenDrag.new()
  drag.index = 32
  drag.position = finger.position+Vector2(-170,-100)
  drag.relative = Vector2(-170,-100)
  game._input(drag)
  var before_shots: int = game.shot_count
  await advance(20)
  check(game.look_yaw!=yaw and game.fire_touches.has(32) and game.movement.y<0,"One finger aims while holding fire, while another keeps the joystick moving")
  check(game.shot_count>before_shots,"Dragging outside the fire button continues firing")
  finger.pressed = false
  finger.position = drag.position
  game._input(finger)
  before_shots = game.shot_count
  await advance(12)
  check(game.fire_touches.is_empty() and game.shot_count==before_shots,"Releasing the fire finger outside the button stops shooting")
  move.pressed = false
  game._input(move)
  check(game.fire_button.size.x>=150 and game.fire_button.size.y>=100 and game.aim_button.size.y>=60 and game.joystick.size.x>=180,"Mobile controls have larger touch areas")
  game._equip_weapon(4)
  game._set_aim(true)
  await advance(30)
  var zoom := InputEventScreenTouch.new()
  zoom.index = 33
  zoom.pressed = true
  zoom.position = game.scope_zoom_button.get_global_rect().get_center()
  var old_power: int = game.scope_power
  game._input(zoom)
  check(game.scope_power!=old_power,"The mobile optics button switches magnification")
 game._switch_map(1)
 await advance(3)
 check(game.fire_patches.is_empty() and game.thrown_weapons.is_empty(),"Changing maps removes new projectiles and fire")
 check(game.weapon_picker.get_global_rect().end.x<=game.ui.size.x,"The expanded weapon selector fits the screen")
 game.free()
 await process_frame
 print("ARSENAL UPDATE RESULT: ",failures," failures")
 quit(1 if failures else 0)
