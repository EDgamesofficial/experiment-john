extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func advance(count: int) -> void:
 for i in count: await physics_frame
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(35)
 game._show_front()
 await process_frame
 check(paused and game.front_menu.visible and game.menu_open,"The front menu pauses the simulation and owns input")
 var frozen_elapsed: float = game.selected.elapsed
 var animation_before: float = game.front_menu.time
 for i in 12: await process_frame
 check(game.selected.elapsed==frozen_elapsed and game.front_menu.time>animation_before,"Menu drips animate while John and gameplay remain paused")
 check(game.front_menu.buttons.size()==5 and game.front_menu.buttons.all(func(b: Button): return b.get_global_rect().end.x<game.ui.size.x and b.get_global_rect().end.y<game.ui.size.y),"The five redesigned menu buttons fit the viewport")
 check(game.audio.actors_paused,"Gameplay vocal channels are suspended in the front menu")
 game.front_menu.buttons[3].pressed.emit()
 check(game.front_menu.notes.visible,"The update button opens readable Halloween notes")
 game.front_menu.buttons[0].pressed.emit()
 check(paused and game.front_menu.setup_root.visible,"Start opens a second setup screen before running the world")
 game.front_menu.launch_button.pressed.emit()
 await advance(2)
 check(not paused and not game.front_menu.visible and not game.menu_open,"Play closes the menu and resumes the experiment")
 game._show_front()
 var escape := InputEventKey.new()
 escape.physical_keycode = KEY_ESCAPE
 escape.pressed = true
 game.front_menu.notes.hide()
 game.front_menu._unhandled_input(escape)
 check(not paused and game.game_started,"Escape resumes an existing experiment")
 var highest := 0.0
 for repeat in 4:
  game.jump_requested = true
  await advance(4)
  check(not game.player.is_on_floor(),"Jump leaves the floor")
  for i in 65:
   await physics_frame
   highest = maxf(highest,game.player.position.y)
  check(game.avatar.health==100 and game.avatar.body.impacts_received==0 and not game.avatar.knocked_down,"A normal jump lands without injury or ragdoll")
 check(highest>0.9 and highest<1.5,"The ordinary jump height is unchanged")
 game.player.position = Vector3(0,4.1,5)
 game.player.velocity = Vector3.ZERO
 game.avatar.reset_at(game.player.global_transform)
 await advance(180)
 check(game.avatar.health==100 and not game.avatar.knocked_down,"A four-metre player fall is harmless in 0.12.666")
 game._restore_player()
 await advance(40)
 var weight = game._make_prop("weight",game.avatar.body.bodies.head.global_position+Vector3.UP*5)
 await advance(120)
 check(game.avatar.health<100 and game.avatar.knocked_down,"A heavy falling prop retains its original impact damage")
 game._show_front()
 game._front_play()
 game.free()
 await process_frame
 print("HALLOWEEN AND JUMP RESULT: ",failures," failures")
 quit(1 if failures else 0)
