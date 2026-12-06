extends SceneTree

var game
const ARRANGEMENT := "user://layout-regression.cfg"
const SETTINGS := "user://touch-regression.cfg"

func _initialize() -> void:
 verify.call_deferred()

func verify() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game._front_launch(0,1,0)
 await process_frame
 var stick: Vector2 = game.joystick.get_global_rect().get_center()+Vector2(0,-50)
 touch(11,stick,true)
 var menu: Vector2 = game.touch_loadout_button.get_global_rect().get_center()
 touch(12,menu,true)
 touch(12,menu,false)
 await process_frame
 assert(game.touch_loadout.visible and game.movement.is_zero_approx())
 var weapon: Vector2 = game.touch_loadout.weapon_buttons[2].get_global_rect().get_center()
 touch(11,weapon,false)
 assert(game.touch_loadout.visible and game.weapon_index==0)
 touch(11,stick,true)
 touch(13,weapon,true)
 touch(13,weapon,false)
 assert(game.weapon_index==2 and not game.touch_loadout.visible and game.move_touch==-1)
 game._swap_weapon()
 assert(game.weapon_index==0 and game.last_weapon_index==2)
 game.touch_loadout.settings_path = SETTINGS
 game._set_menu("touch_loadout")
 game.touch_loadout.sensitivity.value = 140
 game.touch_loadout.joystick_scale.value = 115
 game._set_menu("")
 assert(is_equal_approx(game.touch_look_scale,1.4) and is_equal_approx(game.joystick.size.x,207))
 var verifier := JohnMobilePanel.new()
 verifier.settings_path = SETTINGS
 root.add_child(verifier)
 assert(verifier.sensitivity.value==140 and verifier.joystick_scale.value==115)
 verifier.queue_free()
 var materials := {"pallet":14.0,"tire":10.0,"cushion":2.0}
 for kind in materials:
  var prop = game._make_prop(kind,Vector3(3.0,1.0,0.0)+Vector3.FORWARD*(game.props.size()*1.3))
  assert(is_equal_approx(prop.mass,materials[kind]))
  assert(prop.get_children().any(func(node): return node is CollisionShape3D))
  assert(prop.get_children().any(func(node): return node is MeshInstance3D))
 for step in 40: await physics_frame
 for prop in game.props: assert(prop.global_position.y>0.02 and prop.global_position.y<0.7)
 var tire: RigidBody3D = game.props[1]
 var tire_before := tire.global_position
 tire.apply_central_impulse(Vector3.RIGHT*22.0)
 for step in 12: await physics_frame
 assert(tire.global_position.distance_to(tire_before)>0.08)
 var retained: RigidBody3D = game.props[0]
 var saved_pose := retained.global_transform
 var effect := JohnFirePatch.new()
 effect.game = game
 game.add_child(effect)
 game.fire_patches.append(effect)
 game.selected.limb_health.torso = 15.0
 game._restore_subjects()
 assert(game.selected.limb_health.torso==100.0 and game.props.has(retained))
 assert(game.fire_patches.is_empty() and effect.is_queued_for_deletion() and effect.process_mode==Node.PROCESS_MODE_DISABLED)
 game._save_arrangement(ARRANGEMENT)
 var saved := JohnArrangement.load_saved(ARRANGEMENT)
 assert(saved.props.size()==3 and saved.actors.size()==1)
 game._switch_map(2)
 assert(game.map_index==2 and game.props.size()==6)
 game._load_arrangement(ARRANGEMENT)
 assert(game.map_index==0 and game.subjects.size()==1 and game.props.size()==3)
 assert(game.props[0].kind=="pallet" and game.props[0].global_transform.is_equal_approx(saved_pose))
 var invalid: Array[Dictionary] = [{"kind":"unknown","pose":Transform3D.IDENTITY}]
 var none: Array[Dictionary] = []
 assert(JohnArrangement.save(0,none,invalid,ARRANGEMENT)==ERR_INVALID_DATA)
 assert(JohnArrangement.load_saved(ARRANGEMENT).props.size()==3)
 var damaged := ConfigFile.new()
 damaged.set_value("layout","schema",1)
 damaged.set_value("layout","map","broken")
 damaged.save(ARRANGEMENT)
 game._load_arrangement(ARRANGEMENT)
 assert(game.props.size()==3 and game.subjects.size()==1)
 game._set_simulation_speed(2)
 assert(is_equal_approx(Engine.time_scale,0.25))
 game._switch_map(0)
 assert(is_equal_approx(Engine.time_scale,1))
 print("PASS: finger ownership and weapon selection, quick swap, controls persistence, three props, restore, cross-map save/load, corrupt save safety, slow motion and reset")
 await game._quit_game()

func touch(index: int, pos: Vector2, down: bool) -> void:
 var event := InputEventScreenTouch.new()
 event.index = index
 event.position = pos
 event.pressed = down
 root.push_input(event,true)

