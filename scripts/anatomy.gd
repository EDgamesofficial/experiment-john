class_name JohnAnatomy
extends Control

signal organ_selected(key: String)
var subject: JohnSubject
var selected := "heart"
var zoom := 1.0
var show_paths := true

func point(v: Vector3) -> Vector2:
 var s := minf((size.y-38)/1.94,size.x/0.92)
 return Vector2(size.x*0.5-v.x*s,size.y-12-v.y*s)

func _draw() -> void:
 var s := minf((size.y-38)/1.94,size.x/0.92)
 draw_style_box(_background(),Rect2(Vector2.ZERO,size))
 for i in 12:
  var x := float(i)*size.x/11.0
  draw_line(Vector2(x,0),Vector2(x,size.y),Color(0.14,0.32,0.36,0.18))
 for i in 16:
  var y := float(i)*size.y/15.0
  draw_line(Vector2(0,y),Vector2(size.x,y),Color(0.14,0.32,0.36,0.18))
 var shell := Color(0.29,0.52,0.55,0.16)
 var outline := PackedVector2Array()
 var half := [Vector3(0.075,1.53,0),Vector3(0.24,1.49,0),Vector3(0.32,1.46,0),Vector3(0.39,1.34,0),Vector3(0.41,0.79,0),Vector3(0.40,0.67,0),Vector3(0.29,0.67,0),Vector3(0.27,1.21,0),Vector3(0.22,0.91,0),Vector3(0.23,0.73,0),Vector3(0.21,0.43,0),Vector3(0.20,0.15,0),Vector3(0.23,0.035,0),Vector3(0.055,0.035,0),Vector3(0.045,0.66,0)]
 for p in half:
  outline.append(point(p))
 for i in range(half.size()-1,-1,-1):
  var p: Vector3 = half[i]
  p.x = -p.x
  outline.append(point(p))
 draw_colored_polygon(outline,shell)
 outline.append(outline[0])
 draw_polyline(outline,Color(0.56,0.86,0.84,0.75),1.6,true)
 draw_set_transform(point(Vector3(0,1.695,0)),0,Vector2(0.135,0.165)*s)
 draw_circle(Vector2.ZERO,1,shell)
 draw_arc(Vector2.ZERO,1,0,TAU,48,Color(0.56,0.86,0.84,0.75),0.025,true)
 draw_set_transform(Vector2.ZERO)
 var rig := subject.segments if is_instance_valid(subject) else JohnSubject.SEGMENTS
 for key in rig:
  var spec: Dictionary = rig[key]
  var p := point(spec.pos)
  if spec.parent != "":
   draw_line(point(rig[spec.parent].pos),p,Color(0.70,0.86,0.80,0.22),2)
   draw_circle(point(spec.joint),3,Color(0.70,0.86,0.80,0.35))
  if is_instance_valid(subject) and subject.limb_trauma[key].bone>=42:
   draw_arc(p,5,0,TAU,16,Color("ee7663"),1.8,true)
 for side in [-1,1]:
  for i in 5:
   var y := 1.42-float(i)*0.068
   draw_line(point(Vector3(float(side)*0.02,y,0)),point(Vector3(float(side)*0.19,y-0.035,0)),Color(0.67,0.84,0.77,0.28),2)
 for key in JohnSubject.ORGAN_SPECS:
  var spec: Dictionary = JohnSubject.ORGAN_SPECS[key]
  var color := Color.html(spec.color)
  var health := float(subject.organ_health.get(key,100)) if is_instance_valid(subject) else 100.0
  if health < 99:
   color = Color("ec8a69") if health > 30 else Color("ee646b")
  var center := point(spec.pos)
  var radius: Vector2 = Vector2(spec.radius.x,spec.radius.y)*s
  draw_set_transform(center,0,radius)
  draw_circle(Vector2.ZERO,1,Color(color,0.78))
  draw_arc(Vector2.ZERO,1.0,0,TAU,32,color,0.035,true)
  draw_set_transform(Vector2.ZERO)
  if key == selected:
   var r := maxf(radius.x,radius.y)+7
   draw_arc(center,r,0,TAU,48,Color("f5bf7c"),1.5,true)
   draw_line(center+Vector2(r,0),center+Vector2(r+20,0),Color("f5bf7c"),1.5)
 if show_paths and is_instance_valid(subject):
  for i in subject.shot_paths.size():
   var path: Dictionary = subject.shot_paths[i]
   var points: PackedVector3Array = path.points
   var newest := i==subject.shot_paths.size()-1
   var color := Color("f7c17c") if newest else Color("64848b")
   for j in range(1,points.size()):
    draw_line(point(points[j-1]),point(points[j]),color,2.5 if newest else 1.0,true)
   draw_circle(point(points[1]),4 if newest else 2,Color("f0a36d"))
   draw_circle(point(points[-1]),3 if newest else 1.5,Color("f46869"))
   if newest:
    var at := point(points[-1])
    draw_string(ThemeDB.fallback_font,at+Vector2(9,-7),"#%d" % path.number,HORIZONTAL_ALIGNMENT_LEFT,-1,12,color)
 var font := ThemeDB.fallback_font
 draw_string(font,Vector2(12,20),"X-RAY / LIVE",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("76dbca"))
 draw_string(font,Vector2(12,size.y-9),"Нажми на орган",HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("83a5ad"))

func _background() -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color = Color("0a1821")
 s.set_corner_radius_all(10)
 return s

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
  var s := minf((size.y-38)/1.94,size.x/0.92)
  var best := ""
  var distance := INF
  for key in JohnSubject.ORGAN_SPECS:
   var spec: Dictionary = JohnSubject.ORGAN_SPECS[key]
   var radius: Vector2 = Vector2(spec.radius.x,spec.radius.y)*s+Vector2.ONE*8
   var delta: Vector2 = (event.position-point(spec.pos))/radius
   if delta.length()<1.3 and delta.length()<distance:
    best = key
    distance = delta.length()
  if best != "":
   selected = best
   organ_selected.emit(best)
   queue_redraw()
