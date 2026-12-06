extends SceneTree
var canvas: Control
var icon_texture: Texture2D
var destination := "D:/Игры Codex/Публикация/ExperimentJohn-0.12.666/"
func _initialize() -> void: render.call_deferred()
func render() -> void:
 DirAccess.make_dir_recursive_absolute(destination)
 root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
 root.size = Vector2i(630,500)
 icon_texture = load("res://icon.svg")
 canvas = Control.new()
 root.add_child(canvas)
 canvas.draw.connect(paint)
 canvas.queue_redraw()
 for i in 4: await process_frame
 await RenderingServer.frame_post_draw
 var result := root.get_texture().get_image().save_png(destination+"Cover-630x500.png")
 assert(result==OK)
 var svg := FileAccess.get_file_as_string("res://icon.svg")
 svg = svg.replace('<rect width="256" height="256" rx="50"','<rect width="256" height="256" fill="#101f29"/><rect width="256" height="256" rx="50"')
 var icon := Image.new()
 assert(icon.load_svg_from_string(svg,2.0)==OK)
 assert(icon.get_width()==512 and icon.get_height()==512 and icon.get_pixel(0,0).a==1.0)
 assert(icon.save_png(destination+"Icon-512x512.png")==OK)
 print("STORE ART: native project logo rendered to 630x500 cover and opaque 512x512 icon")
 quit()
func paint() -> void:
 canvas.draw_rect(Rect2(0,0,630,500),Color("0a1119"))
 canvas.draw_rect(Rect2(26,26,578,448),Color("25424c"),false,2)
 for side in [-1,1]:
  var x: float = 315.0+float(side)*289
  canvas.draw_line(Vector2(x,26),Vector2(x-side*45,26),Color("68e0c7"),4)
  canvas.draw_line(Vector2(x,474),Vector2(x-side*45,474),Color("68e0c7"),4)
 canvas.draw_texture_rect(icon_texture,Rect2(214,50,202,202),false)
 var font := ThemeDB.fallback_font
 canvas.draw_string(font,Vector2(35,320),"EXPERIMENT",HORIZONTAL_ALIGNMENT_CENTER,560,52,Color("e4eeeb"))
 canvas.draw_string(font,Vector2(35,405),"JOHN",HORIZONTAL_ALIGNMENT_CENTER,560,83,Color("68e0c7"))
 canvas.draw_string(font,Vector2(35,449),"0.12.666  /  HALLOWEEN",HORIZONTAL_ALIGNMENT_CENTER,560,17,Color("eca76f"))
