extends SceneTree
var game
var destination := "D:/Игры Codex/Публикация/ExperimentJohn-0.12.666/Скриншоты-планшет/"
func _initialize() -> void: capture.call_deferred()
func save_frame(filename: String) -> void:
 for i in 8: await process_frame
 await RenderingServer.frame_post_draw
 var picture := root.get_texture().get_image()
 assert(picture.get_size()==Vector2i(1920,1080))
 assert(picture.save_png(destination+filename)==OK)
func capture() -> void:
 DirAccess.make_dir_recursive_absolute(destination)
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 root.content_scale_mode = Window.CONTENT_SCALE_MODE_VIEWPORT
 root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_IGNORE
 root.content_scale_size = Vector2i(1920,1080)
 for i in 20: await physics_frame
 game._show_front()
 await save_frame("01-Главное-меню.png")
 game.front_menu.show_setup()
 await save_frame("02-Выбор-карты.png")
 game._front_launch(0,1,0)
 for i in 20: await physics_frame
 game._set_aim(true)
 for i in 20: await physics_frame
 await save_frame("03-Лаборатория.png")
 print("TABLET SCREENSHOTS: three native game renders at 1920x1080; hardware testing not performed")
 quit()
