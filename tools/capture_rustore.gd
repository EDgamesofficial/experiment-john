extends SceneTree
var game
var output := "D:/Игры Codex/Публикация/ExperimentJohn-0.12.666/RuStore-кадры/"
func _initialize() -> void: capture.call_deferred()
func save_frame(filename: String) -> void:
 for i in 12: await process_frame
 await RenderingServer.frame_post_draw
 var image := root.get_texture().get_image()
 assert(image.get_size()==Vector2i(1920,1080))
 assert(image.save_png(output+filename)==OK)
func capture() -> void:
 DirAccess.make_dir_recursive_absolute(output)
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
 root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
 root.content_scale_size=Vector2i(1920,1080)
 game=load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 35: await physics_frame
 game._show_front()
 await save_frame("01-Главное-меню.png")
 game.front_menu.show_setup()
 await save_frame("02-Выбор-карты.png")
 game._front_launch(2,1,0)
 for i in 35: await physics_frame
 await save_frame("03-Грузовой-терминал.png")
 game._front_launch(3,1,0)
 for i in 35: await physics_frame
 await save_frame("04-Каменный-карьер.png")
 var john: JohnSubject=game.selected
 john.behavior_enabled=false
 for body: RigidBody3D in john.bodies.values(): body.freeze=true
 john.receive_shot("torso",Vector3(0.055,1.26,0.16)+john.global_position,Vector3.FORWARD,18)
 john.receive_shot("torso",Vector3(-0.14,1.34,0.16)+john.global_position,Vector3(0.16,-0.04,-1).normalized(),14)
 john.receive_shot("thigh_l",john.bodies.thigh_l.global_position+Vector3(0,0,0.14),Vector3(0.2,-0.3,-1).normalized(),8)
 for body: RigidBody3D in john.bodies.values(): body.freeze=true
 game._toggle_scanner(true)
 game.scanner.internal_view.set_angle(0.70)
 await save_frame("05-Сканер-попаданий.png")
 print("RUSTORE CAPTURES: five 1920x1080 screenshots ready")
 quit()
