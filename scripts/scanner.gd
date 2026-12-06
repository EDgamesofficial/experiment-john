class_name JohnScanner
extends PanelContainer

signal close_requested
signal restore_requested
signal subject_selected(index: int)
signal xray_toggled(enabled: bool)

var subject: JohnSubject
var picker: OptionButton
var diagram: JohnAnatomy
var condition_label: Label
var vitals: Label
var detail_title: Label
var detail: Label
var log_label: Label
var body_label: Label
var trauma_label: Label
var organ_buttons: Dictionary = {}
var selected := "heart"
var report_clock := 0.0
var xray_toggle: CheckButton
var report_scroll: ScrollContainer
var center_caption: Label
var detail_metric: Label
var detail_health: ProgressBar
var internal_view: JohnInternalView
var diagram_stack: Control
var view_mode: OptionButton
var focus_button: CheckButton
var restore_button: Button
var subject_title: Label

func _ready() -> void:
 add_theme_stylebox_override("panel",style(Color(0.035,0.065,0.085,0.98)))
 var column := VBoxContainer.new()
 column.add_theme_constant_override("separation",12)
 add_child(column)
 var header := HBoxContainer.new()
 column.add_child(header)
 var title := label("EXPERIMENT JOHN  /  СКАНЕР",24,Color("77dfc9"))
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 header.add_child(title)
 header.add_child(button("Закрыть  ×",func(): close_requested.emit()))
 var controls := HBoxContainer.new()
 column.add_child(controls)
 picker = OptionButton.new()
 picker.custom_minimum_size.y = 38
 picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 picker.item_selected.connect(func(index: int): subject_selected.emit(index))
 controls.add_child(picker)
 xray_toggle = CheckButton.new()
 xray_toggle.text = "Рентген тела"
 xray_toggle.button_pressed = true
 xray_toggle.toggled.connect(func(enabled: bool): xray_toggled.emit(enabled))
 controls.add_child(xray_toggle)
 var middle := HBoxContainer.new()
 middle.add_theme_constant_override("separation",16)
 middle.size_flags_vertical = Control.SIZE_EXPAND_FILL
 column.add_child(middle)
 var left := VBoxContainer.new()
 left.custom_minimum_size.x = 225
 middle.add_child(left)
 var empty := Control.new()
 empty.size_flags_vertical = Control.SIZE_EXPAND_FILL
 left.add_child(empty)
 var info_panel := PanelContainer.new()
 info_panel.add_theme_stylebox_override("panel",style(Color("102730")))
 left.add_child(info_panel)
 var info := VBoxContainer.new()
 info.add_theme_constant_override("separation",12)
 info_panel.add_child(info)
 subject_title = label("СОСТОЯНИЕ JOHN",12,Color("88a9b0"))
 info.add_child(subject_title)
 condition_label = label("",20,Color("77dfc9"))
 info.add_child(condition_label)
 vitals = label("",15)
 vitals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 vitals.custom_minimum_size.x = 190
 info.add_child(vitals)
 restore_button = button("Восстановить John",func(): restore_requested.emit())
 info.add_child(restore_button)
 var center := VBoxContainer.new()
 center.custom_minimum_size.x = 340
 center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 center.size_flags_stretch_ratio = 2.1
 middle.add_child(center)
 var view_controls := HBoxContainer.new()
 center.add_child(view_controls)
 view_mode = OptionButton.new()
 view_mode.add_item("3D · органы и кости")
 view_mode.add_item("Схема · выбор органов")
 view_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 view_mode.item_selected.connect(func(index: int):
  internal_view.visible = index==0
  diagram.visible = index==1)
 view_controls.add_child(view_mode)
 focus_button = CheckButton.new()
 focus_button.text = "Крупно"
 focus_button.toggled.connect(func(value: bool): internal_view.focus_selected(value))
 view_controls.add_child(focus_button)
 var layers := HBoxContainer.new()
 center.add_child(layers)
 for layer_title in ["Органы","Кости","Кожа","Попадания"]:
  var toggle := CheckButton.new()
  toggle.text = layer_title
  toggle.add_theme_font_size_override("font_size",13)
  toggle.button_pressed = layer_title!="Кожа"
  toggle.toggled.connect(func(value: bool):
   match layer_title:
    "Органы": internal_view.show_organs = value
    "Кости": internal_view.show_bones = value
    "Кожа": internal_view.show_skin = value
    "Попадания":
     internal_view.show_paths = value
     diagram.show_paths = value
     diagram.queue_redraw()
   internal_view.refresh())
  layers.add_child(toggle)
 diagram_stack = Control.new()
 diagram_stack.custom_minimum_size = Vector2(340,340)
 diagram_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
 center.add_child(diagram_stack)
 diagram = JohnAnatomy.new()
 diagram_stack.add_child(diagram)
 diagram.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 diagram.visible = false
 diagram.organ_selected.connect(select_organ)
 internal_view = JohnInternalView.new()
 diagram_stack.add_child(internal_view)
 internal_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 internal_view.organ_selected.connect(select_organ)
 var angles := HBoxContainer.new()
 center.add_child(angles)
 for i in 3:
  var b := button(["Спереди","Сбоку","Сзади"][i],func(): internal_view.set_angle(float(i)*PI/2))
  b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  angles.add_child(b)
 center_caption = label("Нажми на орган, чтобы посмотреть его состояние",14,Color("a1c8c5"))
 center_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 center_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 center.add_child(center_caption)
 var right_scroll := ScrollContainer.new()
 report_scroll = right_scroll
 right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 right_scroll.custom_minimum_size.x = 310
 right_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 middle.add_child(right_scroll)
 var right := VBoxContainer.new()
 right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 right.add_theme_constant_override("separation",6)
 right_scroll.add_child(right)
 right.add_child(label("СОСТОЯНИЕ ОРГАНА",12,Color("88a9b0")))
 detail_title = label("",24,Color("efb877"))
 right.add_child(detail_title)
 detail_metric = label("",14,Color("aad7cb"))
 right.add_child(detail_metric)
 detail_health = ProgressBar.new()
 detail_health.custom_minimum_size.y = 10
 detail_health.show_percentage = false
 detail_health.add_theme_stylebox_override("background",style(Color("0b1c25")))
 detail_health.add_theme_stylebox_override("fill",style(Color("62bca5")))
 right.add_child(detail_health)
 detail = label("",14)
 detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 detail.custom_minimum_size.y = 100
 right.add_child(detail)
 right.add_child(HSeparator.new())
 right.add_child(label("ТРАВМЫ / ОПОРА",12,Color("88a9b0")))
 trauma_label = label("",14,Color("d5b299"))
 trauma_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 right.add_child(trauma_label)
 right.add_child(HSeparator.new())
 right.add_child(label("ОРГАНЫ / СОХРАННОСТЬ",12,Color("88a9b0")))
 for key in JohnSubject.ORGAN_SPECS:
  var b := button("",select_organ.bind(key))
  b.add_theme_font_size_override("font_size",14)
  b.alignment = HORIZONTAL_ALIGNMENT_LEFT
  b.custom_minimum_size.y = 31
  right.add_child(b)
  organ_buttons[key] = b
 right.add_child(HSeparator.new())
 right.add_child(label("ЖУРНАЛ ИЗМЕНЕНИЙ",12,Color("88a9b0")))
 log_label = label("",13,Color("9bb7bb"))
 log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 right.add_child(log_label)
 right.add_child(label("ЧАСТИ ТЕЛА",12,Color("88a9b0")))
 body_label = label("",13,Color("9bb7bb"))
 body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 right.add_child(body_label)
 column.add_child(label("Линии — попадания · оранжевая точка — вход · красная — конечная точка · 3D можно повернуть · Tab / Esc — закрыть",12,Color("6b8a94")))

static func style(color: Color) -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color = color
 s.border_color = Color("31505a")
 s.set_border_width_all(1)
 s.set_corner_radius_all(12)
 s.content_margin_left = 17
 s.content_margin_right = 17
 s.content_margin_top = 13
 s.content_margin_bottom = 13
 return s

static func label(text: String, size := 16, color := Color("dbe6e2")) -> Label:
 var l := Label.new()
 l.text = text
 l.add_theme_font_size_override("font_size",size)
 l.add_theme_color_override("font_color",color)
 return l

static func button(text: String, action: Callable) -> Button:
 var b := Button.new()
 b.text = text
 b.custom_minimum_size.y = 39
 preload("res://scripts/lab_button_skin.gd").apply(b)
 b.add_theme_font_size_override("font_size",15)
 b.focus_mode = Control.FOCUS_NONE
 b.pressed.connect(action)
 return b

func set_subjects(subjects: Array, current: JohnSubject) -> void:
 picker.clear()
 for john in subjects:
  picker.add_item("Игрок · Ты" if john.is_player else john.display_name())
  if john == current:
   picker.select(picker.item_count-1)
 bind_subject(current)

func bind_subject(john: JohnSubject) -> void:
 subject = john
 if is_instance_valid(john):
  subject_title.text = "СОСТОЯНИЕ ИГРОКА" if john.is_player else "СОСТОЯНИЕ "+john.display_name()
  restore_button.disabled = john.is_zombie_body
  restore_button.text = "Восстановить игрока" if john.is_player else "Восстановить John"
 diagram.subject = john
 internal_view.subject = john
 refresh()

func select_organ(key: String) -> void:
 selected = key
 diagram.selected = key
 internal_view.selected = key
 internal_view.focus_selected(focus_button.button_pressed)
 refresh()
 report_scroll.set_deferred("scroll_vertical",0)

func _process(dt: float) -> void:
 if not visible:
  return
 report_clock += dt
 if report_clock > 0.15:
  report_clock = 0
  refresh()

func refresh() -> void:
 if not is_instance_valid(subject) or not is_instance_valid(diagram):
  return
 trauma_label.text = subject.trauma.report()
 if not subject.shot_paths.is_empty():
  trauma_label.text += "\n\nПОПАДАНИЯ · последние %d" % subject.shot_paths.size()
  for i in range(maxi(0,subject.shot_paths.size()-3),subject.shot_paths.size()):
   var path: Dictionary = subject.shot_paths[i]
   var names: Array[String] = []
   for key in path.organs: names.append(JohnSubject.ORGAN_SPECS[key].name)
   trauma_label.text += "\n#%d · %s → %s" % [path.number,JohnSubject.region_name(path.part),", ".join(names) if not names.is_empty() else "мягкие ткани"]
 var state := subject.condition()
 var color := Color("79ddbd") if state == "Стабильное" else (Color("efb478") if state == "Ранен" else Color("f17e75"))
 condition_label.text = state.to_upper()
 condition_label.add_theme_color_override("font_color",color)
 vitals.text = "Пульс        %03.0f уд/мин\nДыхание      %.0f /мин\nКислород     %03.0f%%\nКровь        %03.0f%%\nКровопотеря  %.2f /с\nСознание     %s\nНапряжение   %.0f%%\nПули / оск.  %d / %d\nВнутри       %d п. / %d оск.\nВзрывы       %d · %.0f%%\nУдары        %d\n%s" % [subject.pulse,subject.breathing_rate,subject.oxygen,subject.blood,subject.total_bleeding,"нет" if subject.unconscious else "есть",subject.muscle_tone*100,subject.shots_received,subject.fragment_hits,subject.embedded_bullets.size(),subject.embedded_fragments.size(),subject.blast_hits,subject.blast_severity,subject.impacts_received,subject.behavior]
 vitals.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 for key in organ_buttons:
  var health := float(subject.organ_health[key])
  organ_buttons[key].text = "%s   %03.0f%%" % [JohnSubject.ORGAN_SPECS[key].name,health]
  organ_buttons[key].add_theme_color_override("font_color",Color("f0bf82") if key == selected else (Color("eb8b7d") if health < 70 else Color("bdd0cf")))
 detail_title.text = JohnSubject.ORGAN_SPECS[selected].name
 detail_metric.text = "СОХРАННОСТЬ  ·  %.0f%%" % subject.organ_health[selected]
 detail_health.value = subject.organ_health[selected]
 center_caption.text = "%s · %s" % [JohnSubject.ORGAN_SPECS[selected].name,subject.organ_status(selected)]
 detail.text = subject.organ_detail(selected)
 var logs: Array[String] = []
 for i in mini(5,subject.injuries.size()):
  logs.append(subject.injuries[i])
 log_label.text = "\n".join(logs)
 var damage: Array[String] = []
 for key in subject.limb_health:
  var health := float(subject.limb_health[key])
  if health < 99 or subject.limb_trauma[key].bone>0:
   damage.append("%s · %.0f%% · %s" % [JohnSubject.region_name(key),health,subject.limb_detail(key)])
 body_label.text = "\n".join(damage) if not damage.is_empty() else "Травм частей тела не обнаружено."
 diagram.queue_redraw()
 internal_view.refresh()
