extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func advance(frames: int) -> void:
 for i in frames: await physics_frame
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(40)
 var audio: JohnAudio = game.audio
 check(audio.bank.size()>=35 and audio.pool.size()==28,"The audio bank loads recordings and a bounded spatial effect pool")
 check(audio.bank.pain[0].get_length()>0.2 and not audio.bank.has("breath") and not audio.bank.has("wheeze") and not audio.bank.has("gasp"),"The bank retains hit reactions without breathing or gasps")
 if not game.mobile:
  Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
  var right := InputEventMouseButton.new()
  right.button_index = MOUSE_BUTTON_RIGHT
  right.pressed = true
  game._unhandled_input(right)
  check(game.aim_requested,"Right mouse press enters held aiming")
  right.pressed = false
  game._unhandled_input(right)
  check(not game.aim_requested,"Releasing right mouse exits held aiming")
 game._set_aim(true)
 game._update_aim(0.05)
 check(game.aim_blend>0 and game.aim_blend<1,"Aiming moves smoothly rather than instantly")
 await advance(35)
 check(game.aim_requested and game.aim_blend>0.99 and game.camera.fov<49,"Held aim narrows the field of view")
 var eye: Transform3D = game.camera.global_transform
 var gun: Node3D = game.avatar.carried_weapon
 var sight := gun.to_global(Vector3(0,game.avatar.sight_height,0))
 var in_eye := eye.affine_inverse()*sight
 print("ADS SIGHT IN EYE: ",in_eye)
 check(absf(in_eye.x)<0.035 and absf(in_eye.y)<0.045 and in_eye.z< -0.18,"The real hand-held weapon rises to the line of sight")
 game._equip_weapon(1)
 check(not game.aim_requested,"Changing weapons releases aim")
 game._set_aim(true)
 await advance(20)
 game.magazine = 10
 game._reload()
 check(not game.aim_requested and game.reload_time>0,"Reloading releases aim and starts its sound sequence")
 game._set_aim(true)
 check(not game.aim_requested,"Reloading cannot re-enter aim")
 game._equip_weapon(3)
 game._set_aim(true)
 check(not game.aim_requested,"The grenade cannot enter gun aiming")
 game._equip_weapon(0)
 game._set_aim(true)
 game._set_menu("scanner")
 check(not game.aim_requested,"Opening a menu clears held aim")
 game._set_menu("")
 if game.mobile:
  var move := InputEventScreenTouch.new()
  move.index = 21
  move.pressed = true
  move.position = game.joystick.get_global_rect().get_center()+Vector2(0,-40)
  game._input(move)
  var aim := InputEventScreenTouch.new()
  aim.index = 22
  aim.pressed = true
  aim.position = game.aim_button.get_global_rect().get_center()
  game._input(aim)
  var look := InputEventScreenTouch.new()
  look.index = 23
  look.pressed = true
  look.position = Vector2(game.ui.size.x*0.6,game.ui.size.y*0.40)
  game._input(look)
  var fire := InputEventScreenTouch.new()
  fire.index = 24
  fire.pressed = true
  fire.position = game.fire_button.get_global_rect().get_center()
  game._input(fire)
  check(game.aim_requested and game.movement.y<0 and game.look_touch==23 and game.fire_touches.has(24),"Mobile aiming works with simultaneous movement, look and fire touches")
  for touch in [move,aim,look,fire]:
   touch.pressed = false
   game._input(touch)
  game._unlock()
  check(not game.aim_requested and game.fire_touches.is_empty(),"Releasing focus clears mobile aim and touch state")
 var actor: JohnSubject = game.selected
 actor.behavior_enabled = false
 actor.injure_organ("lung_l",48)
 await advance(260)
 check(not audio.event_log.any(func(e: Dictionary): return e.kind in ["breath","wheeze","gasp"]),"An injured lung does not start a breathing sound")
 var state: Dictionary = audio.subjects[actor.get_instance_id()]
 check(state.voice.get_parent()==actor.bodies.head and state.voice.bus=="JohnVoice","Direct pain reactions still follow the physical head")
 actor.sound_event.emit("hit_body",actor.bodies.torso.global_position,1.0)
 check(audio.event_log.any(func(e: Dictionary): return e.kind=="pain"),"A conscious injured John produces a nonverbal pain response")
 actor.unconscious = true
 await advance(2)
 check(not state.voice.playing,"An unconscious character stops deliberate pain vocals")
 actor.dead = true
 await advance(2)
 check(not state.voice.playing,"A dead character no longer breathes or vocalizes")
 actor.reset_condition()
 check(not state.voice.playing,"Restoring a character immediately stops old injury sounds")
 audio.play_at("impact_metal",game.camera.global_position,1.0,"rate_test",0.4)
 var before := audio.event_log.size()
 for i in 20: audio.play_at("impact_metal",game.camera.global_position,1.0,"rate_test",0.4)
 check(audio.event_log.size()==before,"Repeated contact events are rate-limited")
 var prop = game._make_prop("barrel",Vector3(1,4,5))
 await advance(90)
 print("BARREL EVENTS ",audio.event_log.filter(func(e: Dictionary): return e.kind=="impact_metal")," pos ",prop.global_position)
 check(audio.event_log.any(func(e: Dictionary): return e.kind=="impact_metal" and e.point.distance_to(Vector3(1,0.5,5))<2),"A falling physical barrel produces a positional metal impact")
 game.held_body = prop
 game._set_aim(true)
 check(not game.aim_requested,"Holding a physical object prevents gun aiming")
 game._release_grab()
 var source: Vector3 = game.camera.global_position+Vector3(3,0,0)
 var wall := JohnArt.static_box(game.world_root,Vector3(0.15,3,3),game.camera.global_position+Vector3(1.5,0,0),Color.GRAY)
 await advance(2)
 var muffled := audio.play_at("hit_wood",source,1.0,"cover_test")
 check(muffled!=null and muffled.attenuation_filter_cutoff_hz<2000,"A wall muffles a spatial sound between source and listener")
 check(audio.play_at("hit_wood",source+Vector3(100,0,0),1.0,"far_test")==null,"Sounds outside the audible range do not occupy effect voices")
 wall.queue_free()
 var moves_before: int = audio.variations.get("step_concrete",0)
 game.movement = Vector2(0,-1)
 await advance(45)
 game.movement = Vector2.ZERO
 check(int(audio.variations.get("step_concrete",0))>moves_before,"Player footsteps follow travelled ground distance")
 audio.show_settings(game.ui)
 await advance(2)
 check(audio.settings_popup.size.x>=340 and audio.settings_popup.size.y<game.ui.size.y,"Sound controls fit the viewport")
 audio.settings_popup.hide()
 game.free()
 await advance(3)
 print("AUDIO AND AIM RESULT: ",failures," failures")
 quit(1 if failures else 0)
