class_name JohnMobilePanel
extends PanelContainer

signal weapon_selected(index: int)
signal close_requested
signal controls_changed(sensitivity: float, joystick_scale: float)

const SETTINGS_PATH := "user://touch-controls.cfg"
var settings_path := SETTINGS_PATH
var weapon_taps: Dictionary = {}
var weapon_buttons: Array[Button] = []
var sensitivity: HSlider
var joystick_scale: HSlider
var scroll_region: ScrollContainer

func _ready() -> void:
 add_theme_stylebox_override("panel",JohnScanner.style(Color("0b1c24")))
 visibility_changed.connect(func(): weapon_taps.clear())
 var root := VBoxContainer.new()
 root.add_theme_constant_override("separation",10)
 add_child(root)
 var bar := HBoxContainer.new()
 root.add_child(bar)
 var title := JohnScanner.label("ОРУЖИЕ И УПРАВЛЕНИЕ",24,Color("81ddc6"))
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 bar.add_child(title)
 bar.add_child(JohnScanner.button("Закрыть ×",func(): close_requested.emit()))

 scroll_region = ScrollContainer.new()
 scroll_region.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll_region.size_flags_vertical = Control.SIZE_EXPAND_FILL
 root.add_child(scroll_region)
 var contents := VBoxContainer.new()
 contents.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 contents.add_theme_constant_override("separation",12)
 scroll_region.add_child(contents)
 var arsenal := GridContainer.new()
 arsenal.columns = 2
 arsenal.add_theme_constant_override("h_separation",10)
 arsenal.add_theme_constant_override("v_separation",8)
 contents.add_child(arsenal)
 for index in JohnArsenal.ITEMS.size():
  var button := JohnScanner.button(JohnArsenal.ITEMS[index].name,choose.bind(index))
  button.custom_minimum_size.y = 54
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  weapon_buttons.append(button)
  arsenal.add_child(button)

 var settings := ConfigFile.new()
 settings.load(settings_path)
 sensitivity = add_control(contents,"Скорость обзора",50,175,clampf(float(settings.get_value("touch","sensitivity",100)),50,175))
 joystick_scale = add_control(contents,"Размер джойстика",80,120,clampf(float(settings.get_value("touch","joystick_scale",100)),80,120))
 sensitivity.value_changed.connect(func(_value: float): apply_changes())
 joystick_scale.value_changed.connect(func(_value: float): apply_changes())
 contents.add_child(JohnScanner.button("Сбросить настройки управления",restore_defaults))

func add_control(contents: VBoxContainer, title: String, low: int, high: int, initial: float) -> HSlider:
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",12)
 contents.add_child(row)
 var label := JohnScanner.label(title,17)
 label.custom_minimum_size.x = 190
 row.add_child(label)
 var slider := HSlider.new()
 slider.min_value = low
 slider.max_value = high
 slider.step = 5
 slider.value = initial
 slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 slider.custom_minimum_size.y = 40
 row.add_child(slider)
 var percent := JohnScanner.label("%d%%" % initial,16)
 percent.custom_minimum_size.x = 65
 row.add_child(percent)
 slider.value_changed.connect(func(value: float): percent.text = "%d%%" % value)
 return slider

func _input(event: InputEvent) -> void:
 if not is_visible_in_tree():
  return
 if event is InputEventScreenDrag and weapon_taps.has(event.index):
  if event.position.distance_to(weapon_taps[event.index].start)>20.0: weapon_taps.erase(event.index)
 elif event is InputEventScreenTouch:
  var tap: Dictionary = weapon_taps.get(event.index,{})
  weapon_taps.erase(event.index)
  if event.canceled:
   return
  if not scroll_region.get_global_rect().has_point(event.position):
   return
  if event.pressed:
   for index in weapon_buttons.size():
    if weapon_buttons[index].get_global_rect().has_point(event.position):
     weapon_taps[event.index] = {"index":index,"start":event.position}
     return
  elif not tap.is_empty() and weapon_buttons[tap.index].get_global_rect().has_point(event.position):
   get_viewport().set_input_as_handled()
   choose(tap.index)

func choose(index: int) -> void:
 mark_selected(index)
 weapon_selected.emit(index)

func mark_selected(index: int) -> void:
 for slot in weapon_buttons.size():
  var title: String = JohnArsenal.ITEMS[slot].name
  weapon_buttons[slot].text = "✓  "+title if slot==index else title

func restore_defaults() -> void:
 sensitivity.value = 100
 joystick_scale.value = 100

func apply_changes() -> void:
 controls_changed.emit(sensitivity.value/100.0,joystick_scale.value/100.0)

func save_settings() -> void:
 var settings := ConfigFile.new()
 settings.set_value("touch","sensitivity",sensitivity.value)
 settings.set_value("touch","joystick_scale",joystick_scale.value)
 settings.save(settings_path)
