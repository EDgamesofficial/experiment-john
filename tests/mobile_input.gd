extends SceneTree

var game
const MOVE := 11
const LOOK := 12
const FIRE := 13
const UI_FINGER := 14

func _initialize() -> void:
 verify.call_deferred()

func touch(index: int, pos: Vector2, down: bool, canceled := false) -> void:
 var event := InputEventScreenTouch.new()
 event.index = index
 event.position = pos
 event.pressed = down
 event.canceled = canceled
 root.push_input(event,true)

func verify() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 assert(game.mobile)
 game._front_launch(0,1,0)
 await process_frame
 var stick: Vector2 = game.joystick.get_global_rect().get_center()
 var forward := stick+Vector2(0,-50)
 touch(MOVE,forward,true)
 touch(LOOK,Vector2(game.ui.size.x*0.68,game.ui.size.y*0.42),true)
 touch(FIRE,game.fire_button.get_global_rect().get_center(),true)
 assert(game.movement.y < -0.5 and game.look_touch==LOOK and game.fire_touches.has(FIRE))
 var loadout: Vector2 = game.touch_loadout_button.get_global_rect().get_center()
 touch(UI_FINGER,loadout,true)
 assert(game.touch_loadout.visible and not game.touch_ui.visible)
 assert(game.movement == Vector2.ZERO and game.move_touch==-1 and game.look_touch==-1 and game.fire_touches.is_empty())
 # No release is sent for the movement finger while a selector is open.
 game.touch_loadout.choose(2)
 assert(game.weapon_index == 2 and not game.touch_loadout.visible)
 for i in 4: await physics_frame
 assert(Vector2(game.player.velocity.x,game.player.velocity.z).is_zero_approx())
 touch(UI_FINGER,loadout,false)
 touch(MOVE,forward,true)
 assert(game.move_touch==MOVE and game.movement.y<0)
 touch(MOVE,forward,false,true)
 assert(game.movement.is_zero_approx() and game.move_touch==-1)
 assert(game.joystick_knob.get_global_rect().get_center().is_equal_approx(game.joystick.get_global_rect().get_center()))

 game._swap_weapon()
 assert(game.weapon_index==0 and game.last_weapon_index==2)
 game._set_touch_settings(1.3,1.20)
 assert(is_equal_approx(game.touch_look_scale,1.3) and is_equal_approx(game.joystick.size.x,216))
 game._set_touch_settings(1.0,1.0)
 var prop = game._make_prop("tire",Vector3(2,0.7,-3))
 assert(prop.get_meta("sandbox_prop")=="tire" and is_equal_approx(prop.mass,10.0))
 assert(prop.get_children().filter(func(node): return node is CollisionShape3D).size()==12)
 game.selected.limb_health.torso = 10.0
 game._restore_subjects()
 assert(game.selected.limb_health.torso==100.0 and game.props.has(prop))
 print("PASS: real viewport touch input, held move + look + fire, opening weapon list with another finger, release lost, cancellation, quick swap, scaling, tire and restore")
 quit()
