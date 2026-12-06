extends SceneTree
var game
func _initialize() -> void: capture.call_deferred()
func save_frame(filename: String) -> void:
 if game.mobile: filename = filename.trim_suffix(".png")+"-Mobile.png"
 for i in 8: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
func capture() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 25: await physics_frame
 game.set_physics_process(false)
 game.set_process(false)
 for john: JohnSubject in game.subjects:
  john.behavior_enabled = false
  for body: RigidBody3D in john.bodies.values(): body.freeze = true
 var args := OS.get_cmdline_user_args()
 if "--burn" in args:
  game.aimed_label.hide()
  game.avatar.hide()
  game.weapon.hide()
  var john: JohnSubject = game.selected
  john.behavior_enabled = false
  for body: RigidBody3D in john.bodies.values(): body.freeze = true
  game.camera.top_level = true
  game.camera.global_position = john.bodies.torso.global_position+Vector3(1.0,0.4,2.3)
  game.camera.look_at(john.bodies.torso.global_position)
  game.camera.fov = 50
  john.receive_heat("torso",john.bodies.torso.global_position,1)
  john.burning.step(16)
  john._sync_skin(false)
  await save_frame("JohnBurning-Early.png")
  john.burning.step(45)
  await save_frame("JohnBurning-Charred.png")
  john.burning.step(30)
  game.camera.look_at(john.burning.ashes.global_position)
  await save_frame("JohnBurning-Ashes.png")
 elif "--fire" in args:
  game._equip_weapon(8)
  game.look_pitch = -0.30
  game._update_player_camera(1)
  var fire: JohnFirePatch = game._ignite(Vector3(0,0,-0.4),Vector3(2,-2,-3))
  for i in 40: await physics_frame
  await save_frame("MolotovFire.png")
 else:
  for index in [5,6,7,9]:
   game._equip_weapon(index)
   game._process(0)
   game.look_pitch = -0.15
   game._update_player_camera(1)
   game.avatar.blade_phase = -1
   for i in 20: game.avatar.pose(game.player.global_transform,Vector3.ZERO,game.look_pitch,false,1.0/60)
   await save_frame("KnifeGrip-"+JohnArsenal.ITEMS[index].id+".png")
  game._equip_weapon(7)
  game.avatar.blade_phase = 0.58
  game.avatar.blade_stab = false
  game.avatar.pose(game.player.global_transform,Vector3.ZERO,game.look_pitch,false,1.0/60)
  await save_frame("KnifeSlash.png")
  game.avatar.blade_stab = true
  game.avatar.pose(game.player.global_transform,Vector3.ZERO,game.look_pitch,false,1.0/60)
  await save_frame("KnifeThrust.png")
 game.free()
 await process_frame
 await process_frame
 quit()
