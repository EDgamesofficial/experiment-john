class_name JohnHalloweenMenu
extends Control

signal experiment_requested(map_index: int,count: int,starting_weapon: int)
signal play_requested
signal sound_requested
signal mute_requested
signal exit_requested
var buttons: Array[Button] = []
var titles: Array[Label] = []
var artwork: TextureRect
var hero_shade: ColorRect
var hero_name: Label
var hero_tag: Label
var setup_root: Control
var map_buttons: Array[Button] = []
var count_picker: OptionButton
var count_title: Label
var starting_weapon: OptionButton
var launch_button: Button
var back_button: Button
var selected_map := 0
var notes: Label
var time := 0.0
var continued := false
var ratio := 1.0
var origin := Vector2.ZERO
const CREAM := Color("e8e5db")
const RED := Color("cf4b4e")
const MUTED := Color("929da3")

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 mouse_filter = Control.MOUSE_FILTER_STOP
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 for entry in [["EXPERIMENT",44,CREAM],["JOHN",108,CREAM],["ФИЗИЧЕСКАЯ ПЕСОЧНИЦА",16,MUTED]]:
  var label := JohnScanner.label(entry[0],entry[1],entry[2])
  label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  add_child(label)
  titles.append(label)
 for i in 5:
  var button := Button.new()
  button.text = ["НАЧАТЬ ЭКСПЕРИМЕНТ","ВЫБРАТЬ КАРТУ","НАСТРОЙКИ ЗВУКА","ОБ ОБНОВЛЕНИИ","ВЫЙТИ"][i]
  button.alignment = HORIZONTAL_ALIGNMENT_LEFT
  button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
  _theme_button(button,i==0)
  button.pressed.connect(_button.bind(i))
  add_child(button)
  buttons.append(button)
 artwork = TextureRect.new()
 artwork.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 artwork.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
 artwork.clip_contents = true
 artwork.mouse_filter = Control.MOUSE_FILTER_IGNORE
 artwork.modulate = Color("d0d7db")
 add_child(artwork)
 hero_shade = ColorRect.new()
 hero_shade.color = Color(0.035,0.05,0.065,0.90)
 hero_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
 artwork.add_child(hero_shade)
 hero_tag = JohnScanner.label("",14,RED)
 hero_name = JohnScanner.label("",30,CREAM)
 for label in [hero_tag,hero_name]:
  label.mouse_filter = Control.MOUSE_FILTER_IGNORE
  artwork.add_child(label)
 notes = JohnScanner.label("0.14 / ЗОМБИ-РЕЖИМ\n\nАрена с укрытиями и пятью волнами.\nЗомби обходят препятствия, ходят и бегают.\nH — повторить попытку.\n\nWASD — движение · ЛКМ — огонь / взмах\nПКМ — прицел / укол · G — метнуть нож\nB — карты и предметы · Tab — сканер\nEsc — меню · M — звук",21,CREAM)
 notes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 notes.mouse_filter = Control.MOUSE_FILTER_IGNORE
 notes.hide()
 add_child(notes)
 _make_setup()
 resized.connect(_layout)
 _layout()

func _theme_button(button: Button,primary := false) -> void:
 preload("res://scripts/lab_button_skin.gd").apply(button,primary)
 button.add_theme_color_override("font_color",CREAM)
 button.add_theme_color_override("font_hover_color",Color.WHITE)

func _preview(index: int) -> Texture2D:
 var path := "res://assets/menu/map-%d.png" % index
 return load(path) if ResourceLoader.exists(path) else preload("res://assets/menu/halloween-illustration.png")

func _layout() -> void:
 ratio = minf(size.x/1440.0,size.y/900.0)
 origin = (size-Vector2(1440,900)*ratio)*0.5
 for i in titles.size():
  titles[i].position = origin+[Vector2(88,212),Vector2(80,252),Vector2(90,386)][i]*ratio
  titles[i].add_theme_font_size_override("font_size",int([44,108,16][i]*ratio))
 for i in buttons.size():
  buttons[i].position = origin+Vector2(88,444+i*71)*ratio
  buttons[i].size = Vector2(440,58)*ratio
  buttons[i].add_theme_font_size_override("font_size",maxi(15,int((20 if i==0 else 17)*ratio)))
 artwork.position = origin+Vector2(620,128)*ratio
 artwork.size = Vector2(740,664)*ratio
 hero_shade.position = Vector2(0,artwork.size.y-128*ratio)
 hero_shade.size = Vector2(artwork.size.x,128*ratio)
 hero_tag.position = Vector2(28,artwork.size.y/ratio-102)*ratio
 hero_name.position = Vector2(28,artwork.size.y/ratio-72)*ratio
 hero_tag.add_theme_font_size_override("font_size",maxi(12,int(14*ratio)))
 hero_name.add_theme_font_size_override("font_size",maxi(18,int(29*ratio)))
 setup_root.position = origin
 setup_root.scale = Vector2.ONE*ratio
 notes.position = origin+Vector2(665,237)*ratio
 notes.size = Vector2(630,520)*ratio
 notes.add_theme_font_size_override("font_size",maxi(15,int(21*ratio)))
 queue_redraw()

func set_continue(value: bool) -> void:
 continued = value
 show_main()
 buttons[0].text = "ПРОДОЛЖИТЬ ЭКСПЕРИМЕНТ" if value else "НАЧАТЬ ЭКСПЕРИМЕНТ"

func _button(index: int) -> void:
 match index:
  0: play_requested.emit()
  1: show_setup()
  2: sound_requested.emit()
  3: notes.visible = not notes.visible; artwork.visible = not notes.visible; queue_redraw()
  4: exit_requested.emit()

func _input(event: InputEvent) -> void:
 if not is_visible_in_tree() or not setup_root.visible: return
 if count_picker.get_popup().visible or starting_weapon.get_popup().visible: return
 if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ENTER:
  _launch()
  get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
 if not visible: return
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_ESCAPE:
   if setup_root.visible: show_main()
   elif notes.visible: notes.hide(); artwork.show()
   elif continued: play_requested.emit()
   get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_ENTER:
   if setup_root.visible: _launch()
   else: play_requested.emit()
   get_viewport().set_input_as_handled()
  elif event.physical_keycode==KEY_M: mute_requested.emit()

func _process(dt: float) -> void:
 if visible:
  time += dt
  queue_redraw()

func _setup_label(text: String,point: Vector2,font_size: int,color: Color) -> Label:
 var label := JohnScanner.label(text,font_size,color)
 label.position = point
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 setup_root.add_child(label)
 return label

func _setup_button(text: String,point: Vector2,dimensions: Vector2,primary := false) -> Button:
 var button := Button.new()
 button.text = text
 button.position = point
 button.size = dimensions
 button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 button.add_theme_font_size_override("font_size",22)
 _theme_button(button,primary)
 setup_root.add_child(button)
 return button

func _make_setup() -> void:
 setup_root = Control.new()
 setup_root.size = Vector2(1440,900)
 setup_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(setup_root)
 _setup_label("ВЫБОР ПЛОЩАДКИ",Vector2(88,103),40,CREAM)
 _setup_label("Пять карт песочницы и отдельная арена для выживания.",Vector2(90,162),19,MUTED)
 for i in JohnMapCatalog.ITEMS.size():
  var spec: Dictionary = JohnMapCatalog.ITEMS[i]
  var button := _setup_button("",Vector2(88+(i%3)*424,212+int(i/3)*210),Vector2(400,192))
  button.name = "Map_"+spec.id
  button.tooltip_text = spec.name+" · "+spec.detail
  button.toggle_mode = true
  button.clip_contents = true
  var frame := Control.new()
  frame.position = Vector2(8,8)
  frame.size = Vector2(384,112)
  frame.clip_contents = true
  frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
  button.add_child(frame)
  var picture := TextureRect.new()
  picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
  picture.texture = _preview(i)
  picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
  picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
  frame.add_child(picture)
  picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
  for row in [["%02d  %s" % [i+1,spec.name],Vector2(14,127),20,CREAM],[spec.detail,Vector2(14,158),14,MUTED]]:
   var label := JohnScanner.label(row[0],row[2],row[3])
   label.position = row[1]
   label.mouse_filter = Control.MOUSE_FILTER_IGNORE
   button.add_child(label)
  button.pressed.connect(_select_map.bind(i))
  map_buttons.append(button)
 count_title = _setup_label("JOHN / 01–08",Vector2(90,655),14,MUTED)
 _setup_label("НАЧАЛЬНОЕ ОРУЖИЕ",Vector2(732,655),14,MUTED)
 count_picker = OptionButton.new()
 for i in range(1,9): count_picker.add_item(str(i)+" John")
 starting_weapon = OptionButton.new()
 for item in JohnArsenal.ITEMS: starting_weapon.add_item(item.name)
 for entry in [[count_picker,Vector2(88,686)],[starting_weapon,Vector2(732,686)]]:
  var picker: OptionButton = entry[0]
  picker.position = entry[1]
  picker.size = Vector2(620,56)
  picker.add_theme_font_size_override("font_size",23)
  picker.get_popup().add_theme_font_size_override("font_size",23)
  setup_root.add_child(picker)
 back_button = _setup_button("← НАЗАД",Vector2(88,775),Vector2(300,62))
 back_button.pressed.connect(show_main)
 launch_button = _setup_button("ЗАПУСТИТЬ ЭКСПЕРИМЕНТ →",Vector2(732,775),Vector2(620,62),true)
 launch_button.pressed.connect(_launch)
 _select_map(0)
 setup_root.hide()

func _select_map(index: int) -> void:
 selected_map = JohnMapCatalog.valid(index)
 var survival := selected_map==JohnMapCatalog.ZOMBIE_ARENA
 count_picker.visible = not survival
 count_title.text = "ВЫЖИВАНИЕ / 5 ВОЛН" if survival else "JOHN / 01–08"
 launch_button.text = "НАЧАТЬ ВЫЖИВАНИЕ →" if survival else "ЗАПУСТИТЬ ЭКСПЕРИМЕНТ →"
 artwork.texture = _preview(selected_map)
 hero_tag.text = JohnMapCatalog.ITEMS[selected_map].tag
 hero_name.text = JohnMapCatalog.ITEMS[selected_map].name
 for i in map_buttons.size():
  map_buttons[i].set_pressed_no_signal(i==selected_map)
  _theme_button(map_buttons[i],i==selected_map)

func _launch() -> void:
 if setup_root.visible: experiment_requested.emit(selected_map,count_picker.selected+1,starting_weapon.selected)

func show_setup() -> void:
 notes.hide()
 artwork.hide()
 for node in titles+buttons: node.hide()
 setup_root.show()
 map_buttons[selected_map].grab_focus()
 queue_redraw()

func show_main() -> void:
 setup_root.hide()
 for node in titles+buttons: node.show()
 notes.hide()
 artwork.show()
 queue_redraw()

func _draw() -> void:
 draw_rect(Rect2(Vector2.ZERO,size),Color("0d1218"))
 draw_set_transform(origin,0,Vector2.ONE*ratio)
 var font := ThemeDB.fallback_font
 for x in range(600,1440,70): draw_line(Vector2(x,95),Vector2(x,815),Color(0.16,0.22,0.26,0.20))
 draw_line(Vector2(88,75),Vector2(1360,75),Color("39434a"))
 draw_circle(Vector2(92,53),4,RED)
 draw_string(font,Vector2(110,59),"EXPERIMENTAL SANDBOX",HORIZONTAL_ALIGNMENT_LEFT,-1,13,MUTED)
 draw_string(font,Vector2(1224,59),"0.14",HORIZONTAL_ALIGNMENT_LEFT,-1,16,CREAM)
 if not setup_root.visible:
  draw_rect(Rect2(88,146,4,36),RED)
  draw_string(font,Vector2(108,170),"CONTAINMENT / 0.14",HORIZONTAL_ALIGNMENT_LEFT,-1,15,RED)
  draw_line(Vector2(90,415),Vector2(528,415),Color("39434a"))
  draw_rect(Rect2(618,126,744,668),Color("566068"),false,1)
  if notes.visible: draw_rect(Rect2(620,128,740,664),Color("172027"))
  for i in buttons.size():
   if buttons[i].is_hovered() or buttons[i].has_focus(): draw_rect(Rect2(78,444+i*71,3,58),RED)
 draw_line(Vector2(88,856),Vector2(1360,856),Color("39434a"))
 draw_string(font,Vector2(88,880),"PC / ANDROID   ·   PHYSICS LAB",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
 draw_string(font,Vector2(1010,880),"Esc — назад   /   Enter — начать",HORIZONTAL_ALIGNMENT_LEFT,-1,12,MUTED)
 draw_set_transform(Vector2.ZERO)
