extends SceneTree

var game
var failures := 0

func _initialize() -> void:
 verify.call_deferred()

func check(ok: bool, message: String) -> void:
 if not ok:
  failures += 1
  push_error(message)

func tap(button: Button, pressed: bool) -> void:
 var event := InputEventScreenTouch.new()
 event.index = 4
 event.position = button.get_global_rect().get_center()
 event.pressed = pressed
 root.push_input(event,true)

func mouse(button: MouseButton) -> void:
 var event := InputEventMouseButton.new()
 event.button_index = button
 event.pressed = true
 game._unhandled_input(event)

func key(code: Key) -> void:
 var event := InputEventKey.new()
 event.physical_keycode = code
 event.pressed = true
 game._unhandled_input(event)

func verify() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game._front_launch(0,1,0)
 game._cleanup_sandbox()
 for i in 12: await physics_frame
 if game.mobile:
  game._set_menu("touch_loadout")
  game.touch_loadout.choose(JohnArsenal.PHYSGUN_INDEX)
 else:
  key(KEY_P)
 check(game._physgun_equipped() and game.magazine==0,"Physgun should equip without ammunition")
 check(game.avatar.carried_weapon.scene_file_path=="res://models/physgun.glb","The imported model should appear in the player's hand")
 var point: Vector3 = game.camera.global_position-game.camera.global_basis.z*7.0
 var prop: RigidBody3D = game._make_prop("crate",point)
 for i in 3: await physics_frame
 if game.mobile:
  await process_frame
  tap(game.fire_button,true)
 elif DisplayServer.get_name()=="headless":
  # The headless display driver cannot capture the mouse.
  game._shoot()
 else:
  mouse(MOUSE_BUTTON_LEFT)
 for i in 12: await physics_frame
 check(game.held_body==prop and game.physgun_beam.visible,"Ranged grab should stay active and display the beam")
 check(game.shot_count==0,"Physgun should never fire a round")
 if game.mobile: tap(game.fire_button,false)
 var distance: float = game.physgun_distance
 if game.mobile:
  tap(game.physgun_near_button,true)
  tap(game.physgun_near_button,false)
 else:
  mouse(MOUSE_BUTTON_WHEEL_UP)
 check(game._physgun_equipped() and game.physgun_distance<distance,"Distance control should keep the physgun equipped")
 for i in 18: await physics_frame
 if game.mobile:
  tap(game.aim_button,true)
  tap(game.aim_button,false)
 else:
  mouse(MOUSE_BUTTON_RIGHT)
 check(prop.freeze and not is_instance_valid(game.held_body) and not game.physgun_beam.visible,"Freeze should pin the prop and clear the beam")
 for i in 5: await physics_frame
 if game.mobile:
  tap(game.aim_button,true)
  tap(game.aim_button,false)
 else:
  mouse(MOUSE_BUTTON_RIGHT)
 check(not prop.freeze,"Secondary action should free a pinned prop")
 game._cleanup_sandbox()
 for i in 4: await physics_frame
 var john: JohnSubject = game.spawn_john(false)
 john.behavior_enabled = false
 john.action_time = 1000
 game._move_subject(john,Vector3(0,0,game.player.position.z-5.0))
 for i in 6: await physics_frame
 game._shoot()
 check(john.ragdoll and is_instance_valid(game.held_body),"Physgun should grab a live John and enable ragdoll")
 var pelvis: RigidBody3D = john.bodies.pelvis
 var old_height := pelvis.global_position.y
 game._look(Vector2(0,-110))
 for i in 36: await physics_frame
 check(pelvis.global_position.y>old_height+0.35,"Physgun should lift the whole ragdoll")
 var throw_start := pelvis.global_position.z
 if game.mobile:
  var throw_button: Button = game.touch_ui.get_node("Grab")
  tap(throw_button,true)
  tap(throw_button,false)
 else:
  key(KEY_G)
 check(not is_instance_valid(game.held_body) and not game.physgun_beam.visible,"Throw should clear the grab")
 for i in 6: await physics_frame
 check(pelvis.global_position.z<throw_start-0.18,"Throw should give the ragdoll forward momentum")
 game._cleanup_sandbox()
 for i in 4: await physics_frame
 point = game.camera.global_position-game.camera.global_basis.z*6.0
 prop = game._make_prop("crate",point)
 for i in 3: await physics_frame
 game._shoot()
 check(game.held_body==prop,"Physgun should be able to grab again after throwing")
 game._set_menu("sandbox")
 check(not is_instance_valid(game.held_body) and not game.physgun_beam.visible,"Opening a menu should clear the grab and beam")
 print("PHYSGUN %s: %d failures" % ["MOBILE" if game.mobile else "DESKTOP",failures])
 game.queue_free()
 await process_frame
 quit(int(failures>0))
