extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 30: await physics_frame
 game._show_front()
 var menu = game.front_menu
 check(menu.artwork.visible and menu.artwork.texture.get_width()>1000 and menu.map_buttons.size()==6,"The native map preview and all six map choices are loaded")
 menu.buttons[0].pressed.emit()
 check(paused and menu.setup_root.visible and not menu.artwork.visible,"Start opens setup and keeps the scene paused")
 check(menu.buttons.all(func(b: Button): return not b.visible),"Main buttons are hidden while setup owns input")
 check(menu.count_picker.item_count==8 and menu.starting_weapon.item_count==JohnArsenal.ITEMS.size(),"Setup offers 1–8 John and all starting weapons")
 var rect := Rect2(Vector2.ZERO,game.ui.size)
 for button in menu.map_buttons+[menu.launch_button,menu.back_button,menu.count_picker,menu.starting_weapon]:
  check(rect.encloses(button.get_global_rect()),"Setup control fits the desktop or mobile viewport")
 var before: float = game.selected.elapsed
 menu._select_map(1)
 menu.count_picker.select(7)
 menu.starting_weapon.select(2)
 for i in 10: await process_frame
 check(game.map_index==0 and game.subjects.size()==1 and game.selected.elapsed==before,"Changing selection neither rebuilds nor advances the paused world")
 check(menu.map_buttons[1].button_pressed and not menu.map_buttons[0].button_pressed,"Map selection is exclusive and visibly selected")
 menu.back_button.pressed.emit()
 check(paused and not menu.setup_root.visible and menu.artwork.visible,"Back returns to the illustration without starting the experiment")
 menu.buttons[0].pressed.emit()
 check(menu.selected_map==1 and menu.count_picker.selected==7,"Back preserves the chosen setup values")
 var escape := InputEventKey.new()
 escape.physical_keycode = KEY_ESCAPE
 escape.pressed = true
 menu._unhandled_input(escape)
 check(not menu.setup_root.visible and paused,"Escape goes back from setup without resuming")
 menu.buttons[0].pressed.emit()
 var enter := InputEventKey.new()
 enter.physical_keycode = KEY_ENTER
 enter.pressed = true
 menu._input(enter)
 for i in 3: await physics_frame
 check(game.game_started and not paused and not menu.visible,"Launch enters the game and resumes simulation")
 check(game.map_index==1 and game.arena!=null and game.props.size()==6,"The selected Drop Yard and its physical props were built")
 check(game.subjects.size()==8 and game.subjects[0].number==1 and game.subjects[7].number==8,"Launch creates exactly eight uniquely numbered John")
 check(game.weapon_index==2 and game.magazine==6,"The selected shotgun starts equipped with a full magazine")
 check(game.avatar.health==100 and not game.avatar.knocked_down,"The player starts healthy at the map spawn")
 var existing = game.selected
 game._show_front()
 menu.buttons[0].pressed.emit()
 check(not paused and game.selected==existing and game.subjects.size()==8,"Continue resumes the same experiment without rebuilding the map")
 game.free()
 await process_frame
 print("MENU SETUP RESULT: ",failures," failures")
 quit(1 if failures else 0)
