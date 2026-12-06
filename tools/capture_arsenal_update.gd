extends SceneTree
var game
func _initialize() -> void: capture.call_deferred()
func save_frame(filename: String) -> void:
 for i in 12: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
func capture() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 30: await physics_frame
 var args := OS.get_cmdline_user_args()
 if "--cut" in args:
  game.set_physics_process(false)
  game.set_process(false)
  game.avatar.hide()
  game.weapon.hide()
  for node in [game.header,game.action_row,game.bottom,game.touch_ui,game.crosshair,game.aim_dot,game.aimed_label]: node.hide()
  for john in game.subjects: john.hide()
  var target := JohnSubject.new()
  game.add_child(target)
  target.behavior_enabled = false
  target.set_physics_process(false)
  for body: RigidBody3D in target.bodies.values(): body.freeze = true
  target.clay_skin.slash("torso",Vector3(0.16,1.24,0.16),Vector3.FORWARD,29,Vector3(1,0.35,0))
  target._sync_skin(false)
  game.camera.top_level = true
  game.camera.global_position = Vector3(0.7,1.42,1.0)
  game.camera.look_at(Vector3(0.10,1.26,0.08))
  game.camera.fov = 32
  var light := OmniLight3D.new()
  game.add_child(light)
  light.global_position = Vector3(-0.4,1.6,0.7)
  light.omni_range = 3
  light.light_energy = 2
  await save_frame("ClayCut.png")
 elif "--scope" in args:
  game._equip_weapon(4)
  game._set_aim(true)
  for i in 35: await physics_frame
  await save_frame("SniperScope-Mobile.png" if game.mobile else "SniperScope.png")
 elif "--fire" in args:
  game._equip_weapon(8)
  game._ignite(Vector3(1,0,1))
  for i in 35: await physics_frame
  await save_frame("MolotovFire.png")
 else:
  game.set_physics_process(false)
  game.set_process(false)
  game.avatar.hide()
  game.weapon.hide()
  for node in [game.header,game.action_row,game.bottom,game.touch_ui,game.crosshair,game.aim_dot,game.aimed_label]:node.hide()
  for john in game.subjects: john.hide()
  game.camera.top_level = true
  game.camera.global_position = Vector3(0,3.6,8)
  game.camera.look_at(Vector3(0,1.5,3))
  game.camera.fov = 50
  var light := OmniLight3D.new()
  game.add_child(light)
  light.global_position = Vector3(0,4,5)
  light.omni_range = 10
  light.light_energy = 3
  var sizes := [1.3,2.0,5.0,3.0,3.0,3.0]
  for i in 6:
   var point := Vector3((float(i%3)-1.0)*1.65,1.9 if i<3 else 0.55,3)
   var stand := Node3D.new()
   game.add_child(stand)
   stand.position = point
   stand.rotation.y = -PI/2
   stand.scale = Vector3.ONE*float(sizes[i])
   JohnArt.model(JohnArsenal.ITEMS[i+4].id,stand,Color.WHITE)
   JohnArt.text(game,JohnArsenal.ITEMS[i+4].name,point+Vector3(0,-0.42,0),25)
  await save_frame("NewArsenal.png")
 paused = false
 game.free()
 await process_frame
 await process_frame
 quit()
