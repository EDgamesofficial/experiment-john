class_name JohnSandboxPanel
extends PanelContainer

signal close_requested
signal map_requested(index: int)
signal spawn_requested(kind: String,drop_height: float)
signal drop_selected_requested(height: float)
signal teleport_requested(high: bool)
signal cleanup_requested
signal restore_subjects_requested
signal save_layout_requested
signal load_layout_requested
signal speed_requested(index: int)
var map_picker: OptionButton
var item_picker: OptionButton
var height_picker: OptionButton
var speed_picker: OptionButton
var feedback: Label

func _ready() -> void:
 add_theme_stylebox_override("panel",JohnScanner.style(Color("0b1c24")))
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation",12)
 add_child(column)
 var head := HBoxContainer.new()
 column.add_child(head)
 var title := JohnScanner.label("ПЕСОЧНИЦА / ПОЛИГОН",26,Color("81ddc6"))
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 head.add_child(title)
 head.add_child(JohnScanner.button("Закрыть ×",func(): close_requested.emit()))
 var body := HBoxContainer.new()
 body.add_theme_constant_override("separation",24)
 body.size_flags_vertical = Control.SIZE_EXPAND_FILL
 column.add_child(body)
 var left := VBoxContainer.new()
 left.custom_minimum_size.x = 390
 left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 left.add_theme_constant_override("separation",9)
 body.add_child(left)
 left.add_child(JohnScanner.label("КАРТА",13,Color("8eb4b5")))
 map_picker = OptionButton.new()
 map_picker.custom_minimum_size.y = 44
 for i in JohnMapCatalog.ITEMS.size(): map_picker.add_item("%02d · %s" % [i+1,JohnMapCatalog.ITEMS[i].name])
 map_picker.item_selected.connect(func(index: int): map_requested.emit(index))
 left.add_child(map_picker)
 left.add_child(JohnScanner.label("ЧТО СОЗДАТЬ",13,Color("8eb4b5")))
 item_picker = OptionButton.new()
 item_picker.custom_minimum_size.y = 44
 item_picker.add_item("John · пластилиновая кожа")
 for item in JohnSandboxProp.ITEMS: item_picker.add_item("%s · %.0f кг" % [item.name,item.mass])
 left.add_child(item_picker)
 left.add_child(JohnScanner.label("МЕСТО ПОЯВЛЕНИЯ",13,Color("8eb4b5")))
 height_picker = OptionButton.new()
 height_picker.custom_minimum_size.y = 44
 for title_text in ["Перед собой / точка прицела","Сброс с 4 метров","Сброс с 8 метров","Сброс с 14 метров"]:
  height_picker.add_item(title_text)
 left.add_child(height_picker)
 left.add_child(JohnScanner.button("Создать и вернуться в игру",func():
  spawn_requested.emit("john" if item_picker.selected==0 else JohnSandboxProp.ITEMS[item_picker.selected-1].id,selected_height())))
 left.add_child(JohnScanner.button("Сбросить выбранного John",func(): drop_selected_requested.emit(maxf(4,selected_height()))))
 var travel := HBoxContainer.new()
 left.add_child(travel)
 for high in [false,true]:
  var b := JohnScanner.button("На башню 14 м" if high else "На землю",func(): teleport_requested.emit(high))
  b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  travel.add_child(b)
 var reset_row := HBoxContainer.new()
 left.add_child(reset_row)
 for action in [
  JohnScanner.button("Восстановить всех John",func(): restore_subjects_requested.emit()),
  JohnScanner.button("Очистить площадку",func(): cleanup_requested.emit())
 ]:
  action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  reset_row.add_child(action)
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 scroll.custom_minimum_size.x = 350
 scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.size_flags_stretch_ratio = 1.3
 body.add_child(scroll)
 var right := VBoxContainer.new()
 right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(right)
 right.add_child(JohnScanner.label("ПОВТОР ЭКСПЕРИМЕНТА",21,Color("81ddc6")))
 var files := HBoxContainer.new()
 right.add_child(files)
 for button in [
  JohnScanner.button("Сохранить расстановку",func(): save_layout_requested.emit()),
  JohnScanner.button("Загрузить расстановку",func(): load_layout_requested.emit())
 ]:
  button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  files.add_child(button)
 var hint := JohnScanner.label("Сохраняются карта, точки появления John и положения предметов. Загрузка заменит текущую сцену.",14,Color("b9cdca"))
 hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 right.add_child(hint)
 var speed := HBoxContainer.new()
 right.add_child(speed)
 speed.add_child(JohnScanner.label("Скорость симуляции [T]",17))
 speed_picker = OptionButton.new()
 speed_picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 speed_picker.custom_minimum_size.y = 42
 for title_text in ["100%","50%","25%"]: speed_picker.add_item(title_text)
 speed_picker.item_selected.connect(func(index: int): speed_requested.emit(index))
 speed.add_child(speed_picker)
 right.add_child(JohnScanner.label("DROP YARD / 02",24,Color("e3bb78")))
 var description := JohnScanner.label("Башня 14 м с открытой шахтой сброса.\nТри лестничных марша, вертикальная лестница, длинный спуск и ступенчатая полоса.\n\nF — схватить предмет или часть тела.\nF ещё раз — отпустить. G / огонь — бросить.\nПробел — прыгнуть. У вертикальной лестницы W / S — вверх / вниз.\n\nНа телефоне доступны кнопки «ВЗЯТЬ» и «ПРЫЖОК»; огонь бросает предмет в руках.\n\nСначала можно создать John на площадке, затем подтолкнуть или перенести его к краю. Выбор высоты в меню запускает свободное падение через шахту.\n\nСмена карты очищает текущую сцену.",17,Color("b9cdca"))
 description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 right.add_child(description)
 feedback = JohnScanner.label("До 8 John и 32 предметов одновременно.",14,Color("e4c185"))
 feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 column.add_child(feedback)

func selected_height() -> float:
 return [0.0,4.0,8.0,14.0][height_picker.selected]
