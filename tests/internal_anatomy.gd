extends SceneTree

var failures := 0

func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var john := JohnSubject.new()
 root.add_child(john)
 john.behavior_enabled = false
 check(john.organ_nodes.size()==12 and john.bone_nodes.size()==17,"Twelve internal structures and seventeen bone assemblies are instantiated")
 var distinct := true
 for key in JohnSubject.ORGAN_SPECS:
  var spec: Dictionary = JohnSubject.ORGAN_SPECS[key]
  distinct = distinct and ResourceLoader.exists("res://models/"+spec.model+".glb")
 check(distinct and JohnSubject.ORGAN_SPECS.bowel.model!="stomach","Every organ uses an exported Blender model; intestines are separate geometry")
 john.set_scan(true)
 check(john.organ_nodes.values().all(func(n: Node3D): return n.visible),"World X-ray reveals all internal organ models")
 var local_heart: Vector3 = john.organ_nodes.heart.position
 john.bodies.chest.rotation = Vector3(0.4,0.3,0.7)
 check(john.organ_nodes.heart.global_position.distance_to(john.bodies.chest.global_transform*local_heart)<0.0001,"The heart follows the separate physical chest")
 john.injure_organ("spleen",70)
 john.step(1)
 check(john.blood<100 and john.organ_detail("spleen").contains("кровотечение"),"New spleen damage participates in blood loss and organ reporting")
 var scanner := JohnScanner.new()
 root.add_child(scanner)
 scanner.size = Vector2(1400,860)
 scanner.bind_subject(john)
 await process_frame
 await physics_frame
 var viewer := scanner.internal_view
 check(viewer.organs.size()==12 and viewer.visible and not scanner.diagram.visible,"Scanner opens with a dedicated three-dimensional internal view")
 var p: Vector3 = viewer.pivot.global_transform*(JohnSubject.ORGAN_SPECS.heart.pos-Vector3(0,0.95,0))
 var screen := viewer.camera.unproject_position(p)/Vector2(viewer.view.size)*viewer.size
 check(viewer.pick_organ(screen)=="heart","A projected heart can be selected by a ray through the 3D view")
 var click := InputEventMouseButton.new()
 click.button_index = MOUSE_BUTTON_LEFT
 click.position = viewer.global_position+screen
 click.pressed = true
 root.push_input(click,true)
 click.pressed = false
 root.push_input(click,true)
 check(scanner.selected=="heart","A real GUI mouse click reaches the 3D organ selector")
 var initial_yaw := viewer.yaw
 var touch := InputEventScreenTouch.new()
 touch.index = 7
 touch.pressed = true
 touch.position = viewer.global_position+viewer.size*0.5
 root.push_input(touch,true)
 var drag := InputEventScreenDrag.new()
 drag.index = 7
 drag.position = touch.position+Vector2(40,0)
 drag.relative = Vector2(40,0)
 root.push_input(drag,true)
 touch.pressed = false
 touch.position = drag.position
 root.push_input(touch,true)
 check(viewer.yaw>initial_yaw+0.3 and viewer.touch_index==-1,"A GUI touch drag rotates anatomy and releases the finger")
 var old_angle := viewer.yaw
 viewer._drag(Vector2(50,0))
 check(absf(viewer.yaw-old_angle)>0.4,"Dragging rotates the internal anatomy")
 scanner.select_organ("kidney_l")
 check(viewer.selected=="kidney_l" and scanner.detail_title.text=="Левая почка","3D selection and organ report stay synchronized")
 viewer.show_bones = false
 viewer.show_skin = true
 viewer.refresh()
 check(not viewer.bone_root.visible and viewer.skin.visible,"Bone and transparent skin layers can be switched independently")
 viewer.focus_selected(true)
 check(viewer.camera.size<1 and absf(viewer.camera.position.y-JohnSubject.ORGAN_SPECS.kidney_l.pos.y)<0.01,"Close view centers on the selected organ")
 john.set_scan(false)
 check(john.organ_nodes.values().all(func(n: Node3D): return not n.visible),"Turning off world X-ray conceals internal models")
 scanner.free()
 john.free()
 print("INTERNAL ANATOMY RESULT: ",failures," failures")
 quit(1 if failures else 0)
