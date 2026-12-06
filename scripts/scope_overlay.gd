class_name JohnScopeOverlay
extends Control

var zoom_power := 4
var touch_controls := false
func _ready() -> void:
 mouse_filter = Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 resized.connect(queue_redraw)
 hide()
func _draw() -> void:
 var center := size*0.5
 var radius := minf(size.x,size.y)*0.43
 var outer := size.length()*2
 for i in 96:
  var a := Vector2.from_angle(float(i)*TAU/96)
  var b := Vector2.from_angle(float(i+1)*TAU/96)
  draw_colored_polygon(PackedVector2Array([center+a*radius,center+b*radius,center+b*outer,center+a*outer]),Color("080b0d"))
 draw_arc(center,radius,0,TAU,128,Color("303c3c"),5,true)
 var ink := Color("15201d")
 draw_line(center-Vector2(radius,0),center+Vector2(radius,0),ink,1.6,true)
 draw_line(center-Vector2(0,radius),center+Vector2(0,radius),ink,1.6,true)
 for i in range(-4,5):
  if i==0: continue
  var t := float(i)*radius*0.12
  draw_line(center+Vector2(t,-5),center+Vector2(t,5),ink,1.5,true)
  draw_line(center+Vector2(-5,t),center+Vector2(5,t),ink,1.5,true)
 draw_circle(center,2,Color("bc5347"))
 var hint := "%d×  ·  ОПТИКА — сменить кратность" if touch_controls else "%d×  ·  Z / колесо — кратность"
 draw_string(ThemeDB.fallback_font,center+Vector2(-radius*0.47,radius*0.67),hint % zoom_power,HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("80b5a0"))
