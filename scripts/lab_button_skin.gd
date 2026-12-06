extends RefCounted

const TEXTURE_PATH := "res://assets/ui/lab-button.png"
const STATES := ["normal","hover","pressed","hover_pressed","disabled"]
const BASE := [
 Color(1.10,1.15,1.19),Color(1.39,1.57,1.65),Color(0.83,1.31,1.28),
 Color(1.00,1.48,1.43),Color(0.63,0.65,0.68,0.68)
]
const PRIMARY := [
 Color(2.8,1.12,1.15),Color(3.3,1.38,1.32),Color(2.1,0.80,0.93),
 Color(2.6,0.95,1.08),Color(0.63,0.65,0.68,0.68)
]

static var lab_theme: Theme
static var standard: Dictionary
static var accent: Dictionary

static func _styles(primary: bool) -> Dictionary:
 if primary and not accent.is_empty(): return accent
 if not primary and not standard.is_empty(): return standard
 var texture: Texture2D = load(TEXTURE_PATH)
 var result := {}
 for i in STATES.size():
  var box := StyleBoxTexture.new()
  box.texture = texture
  box.modulate_color = (PRIMARY if primary else BASE)[i]
  for side in [SIDE_LEFT,SIDE_TOP,SIDE_RIGHT,SIDE_BOTTOM]:
   box.set_texture_margin(side,14)
   box.set_content_margin(side,12 if side in [SIDE_LEFT,SIDE_RIGHT] else 6)
  result[STATES[i]] = box
 var focus := StyleBoxFlat.new()
 focus.draw_center = false
 focus.border_color = Color("e38a82") if primary else Color("90dbd4")
 focus.set_border_width_all(1)
 focus.set_corner_radius_all(4)
 result["focus"] = focus
 if primary: accent = result
 else: standard = result
 return result

static func apply(button: BaseButton,primary := false) -> void:
 var styles := _styles(primary)
 for state in styles:
  button.add_theme_stylebox_override(state,styles[state])

static func theme() -> Theme:
 if lab_theme: return lab_theme
 lab_theme = Theme.new()
 var styles := _styles(false)
 for widget in ["Button","OptionButton","CheckButton","CheckBox"]:
  for state in styles: lab_theme.set_stylebox(state,widget,styles[state])
  lab_theme.set_color("font_color",widget,Color("e3eef0"))
  lab_theme.set_color("font_hover_color",widget,Color("ffffff"))
  lab_theme.set_color("font_pressed_color",widget,Color("e8ffff"))
  lab_theme.set_color("font_disabled_color",widget,Color("778789"))
 return lab_theme
