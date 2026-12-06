extends SceneTree
var game
func _initialize() -> void: capture.call_deferred()
func save_frame(path: String) -> void:
 for i in 10: await process_frame
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
func capture() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 25: await physics_frame
 var args := OS.get_cmdline_user_args()
 if "--previews" in args:
  game.set_process(false)
  game.set_physics_process(false)
  DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/menu/"))
  for index in JohnMapCatalog.ITEMS.size():
   if "--arena-only" in args and index!=JohnMapCatalog.ZOMBIE_ARENA: continue
   if "--lab-only" in args and index!=0: continue
   game._switch_map(index)
   game.ui.hide()
   game.avatar.hide()
   game.weapon.hide()
   for john in game.subjects: john.hide()
   for i in 90: await physics_frame
   for prop in game.props: prop.freeze = true
   game.camera.top_level = true
   game.camera.global_position = JohnMapCatalog.ITEMS[index].eye
   game.camera.look_at(JohnMapCatalog.ITEMS[index].target)
   game.camera.fov = 65
   await save_frame("res://assets/menu/map-%d.png" % index)
   print("PREVIEW: ",index)
 elif "--scanner" in args:
  var john: JohnSubject = game.selected
  john.behavior_enabled = false
  for body: RigidBody3D in john.bodies.values(): body.freeze = true
  john.receive_shot("torso",Vector3(0.055,1.26,0.16)+john.global_position,Vector3.FORWARD,18)
  john.receive_shot("torso",Vector3(-0.14,1.34,0.16)+john.global_position,Vector3(0.16,-0.04,-1).normalized(),14)
  john.receive_shot("thigh_l",john.bodies.thigh_l.global_position+Vector3(0,0,0.14),Vector3(0.2,-0.3,-1).normalized(),8)
  for body: RigidBody3D in john.bodies.values(): body.freeze = true
  game._toggle_scanner(true)
  game.scanner.internal_view.set_angle(0.70)
  await save_frame("res://tests/TrajectoryScanner-Mobile.png" if game.mobile else "res://tests/TrajectoryScanner.png")
 else:
  game._show_front()
  if "--setup" in args: game.front_menu.show_setup()
  var name := "FieldMapSelect" if "--setup" in args else "FieldMenu"
  await save_frame("res://tests/"+name+("-Mobile" if game.mobile else "")+".png")
 game.free()
 await process_frame
 await process_frame
 quit()
