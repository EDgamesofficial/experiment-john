class_name JohnInternalView
extends SubViewportContainer

signal organ_selected(key: String)
var subject: JohnSubject
var selected := "heart"
var view: SubViewport
var pivot: Node3D
var camera: Camera3D
var organs: Dictionary = {}
var bone_root: Node3D
var bone_displays: Dictionary = {}
var skin: Node3D
var yaw := 0.0
var zoom := 1.0
var dragging := false
var drag_distance := 0.0
var press_point := Vector2.ZERO
var touch_index := -1
var show_bones := true
var show_organs := true
var show_skin := false
var animation_time := 0.0
var show_paths := true
var path_root: Node3D
var path_signature := ""

func _ready() -> void:
 stretch = true
 mouse_filter = Control.MOUSE_FILTER_STOP
 view = SubViewport.new()
 view.size = Vector2i(480,640)
 view.own_world_3d = true
 view.handle_input_locally = false
 view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
 add_child(view)
 var world := Node3D.new()
 view.add_child(world)
 var environment := WorldEnvironment.new()
 environment.environment = Environment.new()
 environment.environment.background_mode = Environment.BG_COLOR
 environment.environment.background_color = Color("0a1821")
 environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 environment.environment.ambient_light_color = Color("b6d7da")
 environment.environment.ambient_light_energy = 0.65
 world.add_child(environment)
 var light := DirectionalLight3D.new()
 light.rotation_degrees = Vector3(-35,-30,0)
 light.light_energy = 1.3
 world.add_child(light)
 camera = Camera3D.new()
 camera.projection = Camera3D.PROJECTION_ORTHOGONAL
 camera.size = 2.02
 camera.position = Vector3(0,0.95,3)
 world.add_child(camera)
 camera.look_at(Vector3(0,0.95,0))
 pivot = Node3D.new()
 world.add_child(pivot)
 pivot.position.y = 0.95
 for key in JohnSubject.ORGAN_SPECS:
  var spec: Dictionary = JohnSubject.ORGAN_SPECS[key]
  var organ := Node3D.new()
  pivot.add_child(organ)
  organ.position = spec.pos-Vector3(0,0.95,0)
  JohnArt.model(spec.model,organ,Color.html(spec.color)).scale = spec.radius*2
  organs[key] = organ
 bone_root = Node3D.new()
 pivot.add_child(bone_root)
 skin = load("res://models/human.glb").instantiate()
 pivot.add_child(skin)
 skin.position.y = -0.95
 JohnArt.set_scan(skin,true)
 skin.visible = false
 path_root = Node3D.new()
 pivot.add_child(path_root)
 set_angle(0.32)
 refresh()

func _process(dt: float) -> void:
 if not is_visible_in_tree() or not is_instance_valid(subject): return
 animation_time += dt
 var breath := sin(animation_time*subject.breathing_rate/60*TAU)*0.025
 var beat := maxf(0,sin(animation_time*subject.pulse/60*TAU))*0.035 if subject.pulse>0 else 0.0
 organs.heart.scale = Vector3.ONE*(1+beat)
 for key in ["lung_l","lung_r"]:
  organs[key].scale = Vector3(1+breath,1+breath*0.5,1+breath)

func refresh() -> void:
 if not is_instance_valid(pivot): return
 for key in organs:
  var health := float(subject.organ_health[key]) if is_instance_valid(subject) else 100.0
  var color := Color.html(JohnSubject.ORGAN_SPECS[key].color)
  if health<99: color = color.lerp(Color("fa6556"),1-health/100)
  if key==selected: color = color.lightened(0.24)
  JohnArt.paint(organs[key],color)
  organs[key].visible = show_organs
 _refresh_bones()
 bone_root.visible = show_bones
 skin.visible = show_skin
 _refresh_paths()

func _refresh_bones() -> void:
 var rig := subject.segments if is_instance_valid(subject) else JohnSubject.SEGMENTS
 if rig.size()!=bone_displays.size():
  for bone in bone_displays.values():
   bone_root.remove_child(bone)
   bone.queue_free()
  bone_displays.clear()
  for key in rig:
   var bone := JohnBoneDisplay.new()
   bone_root.add_child(bone)
   bone.setup(key,rig,Color("b6c5b6"))
   bone.position += rig[key].pos-Vector3(0,0.95,0)
   bone_displays[key] = bone
 for key in bone_displays:
  bone_displays[key].visible = not is_instance_valid(subject) or not subject.clay_skin or not subject.clay_skin.breakage.disconnected.has(key)
  bone_displays[key].set_damage(subject.limb_trauma[key].bone if is_instance_valid(subject) else 0.0)

func _refresh_paths() -> void:
 if not is_instance_valid(path_root): return
 path_root.visible = show_paths
 var signature := "%d/%d" % [subject.get_instance_id(),subject.path_revision] if is_instance_valid(subject) else "none"
 if signature==path_signature: return
 path_signature = signature
 for child in path_root.get_children():
  path_root.remove_child(child)
  child.queue_free()
 if not is_instance_valid(subject): return
 for i in subject.shot_paths.size():
  var path: Dictionary = subject.shot_paths[i]
  var points: PackedVector3Array = path.points
  var newest := i==subject.shot_paths.size()-1
  var color := Color("f7c17c") if newest else Color("cf9d67")
  for j in range(1,points.size()):
   var start := points[j-1]-Vector3(0,0.95,0)
   var end := points[j]-Vector3(0,0.95,0)
   if start.distance_to(end)<0.001: continue
   var line := JohnArt.cylinder(path_root,0.0045 if newest else 0.0030,start.distance_to(end),(start+end)*0.5,color)
   line.basis = Basis(Quaternion(Vector3.UP,(end-start).normalized()))
   line.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
   line.material_override.no_depth_test = true
  for j in [1,points.size()-1]:
   var dot := JohnArt.sphere(path_root,Vector3.ONE*(0.024 if newest else 0.012),points[j]-Vector3(0,0.95,0),Color("f0a36d") if j==1 else Color("f46869"))
   dot.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
   dot.material_override.no_depth_test = true
  if newest:
   JohnArt.text(path_root,"#%d" % path.number,points[-1]-Vector3(0,0.91,0),15,Color("f7c17c"))

func set_angle(value: float) -> void:
 yaw = value
 pivot.rotation.y = yaw

func focus_selected(close: bool) -> void:
 zoom = 2.5 if close else 1.0
 camera.size = 2.02/zoom
 camera.position.y = JohnSubject.ORGAN_SPECS[selected].pos.y if close else 0.95

func pick_organ(screen: Vector2) -> String:
 if not show_organs: return ""
 var pixel := screen/size*Vector2(view.size)
 var start := camera.project_ray_origin(pixel)
 var end := start+camera.project_ray_normal(pixel)*6
 var inv := pivot.global_transform.affine_inverse()
 start = inv*start+Vector3(0,0.95,0)
 end = inv*end+Vector3(0,0.95,0)
 var best := ""
 var distance := INF
 for key in JohnSubject.ORGAN_SPECS:
  var spec: Dictionary = JohnSubject.ORGAN_SPECS[key]
  var a: Vector3 = (start-spec.pos)/spec.radius
  var d: Vector3 = (end-start)/spec.radius
  var aa := d.dot(d)
  var bb := 2*a.dot(d)
  var disc := bb*bb-4*aa*(a.dot(a)-1)
  if disc<0 or aa<0.000001: continue
  var t := (-bb-sqrt(disc))/(2*aa)
  if t>=0 and t<=1 and t<distance:
   distance = t
   best = key
 return best

func _select_at(point: Vector2) -> void:
 var key := pick_organ(point)
 if not key.is_empty():
  selected = key
  organ_selected.emit(key)

func _drag(delta: Vector2) -> void:
 drag_distance += delta.length()
 set_angle(yaw+delta.x*0.012)

func _gui_input(event: InputEvent) -> void:
 if event is InputEventMouseButton:
  if event.button_index==MOUSE_BUTTON_LEFT:
   dragging = event.pressed
   if event.pressed:
    drag_distance = 0
    press_point = event.position
   elif drag_distance<8: _select_at(event.position)
  elif event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   zoom = clampf(zoom*(1.12 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.0/1.12),0.85,3)
   camera.size = 2.02/zoom
 elif event is InputEventMouseMotion and dragging: _drag(event.relative)
 elif event is InputEventScreenTouch:
  if event.pressed and touch_index<0:
   touch_index = event.index
   drag_distance = 0
  elif not event.pressed and event.index==touch_index:
   if drag_distance<8: _select_at(event.position)
   touch_index = -1
 elif event is InputEventScreenDrag and event.index==touch_index: _drag(event.relative)
 accept_event()
