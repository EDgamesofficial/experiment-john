class_name JohnTrauma
extends Node3D

# Bounded, stylized injury feedback. This is gameplay, not medical modelling.
const MAX_FLOWS := 5
var subject: JohnSubject
var support := 100.0
var jaw_health := 100.0
var jaw_angle := 0.0
var jaw_velocity := 0.0
var mouth: MeshInstance3D
var eye_health := {"l":100.0,"r":100.0}
var eye_redness := 0.0
var dead_time := 0.0
var drip_clock := 0.0
var drip_index := 0
var flows: Array[CPUParticles3D] = []
var ribbon: MeshInstance3D
var drop_material: StandardMaterial3D

func _ready() -> void:
 mouth = JohnArt.sphere(self,Vector3.ONE,Vector3.ZERO,Color("251c1a"))
 mouth.top_level = true
 mouth.visible = false
 mouth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ribbon = MeshInstance3D.new()
 ribbon.mesh = ImmediateMesh.new()
 var material := JohnArt.mat(Color("843b3a"))
 material.roughness = 0.9
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ribbon.material_override = material
 add_child(ribbon)
 ribbon.top_level = true
 ribbon.global_transform = Transform3D.IDENTITY
 drop_material = JohnArt.mat(Color("843b3a"),0,false,true)
 drop_material.no_depth_test = false
 drop_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 var gradient := Gradient.new()
 gradient.set_color(0,Color.WHITE)
 gradient.set_color(1,Color(1,1,1,0))
 var texture := GradientTexture2D.new()
 texture.gradient = gradient
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(0.5,0.5)
 texture.fill_to = Vector2(1,0.5)
 texture.width = 16
 texture.height = 16
 drop_material.albedo_texture = texture

func reset() -> void:
 support = 100
 jaw_health = 100
 jaw_angle = 0
 jaw_velocity = 0
 if mouth: mouth.visible = false
 eye_health = {"l":100.0,"r":100.0}
 eye_redness = 0
 dead_time = 0
 drip_clock = 0
 drip_index = 0
 for flow in flows: flow.queue_free()
 flows.clear()
 if ribbon: ribbon.mesh.clear_surfaces()

func _head_region(entry: Vector3,direction: Vector3,center: Vector3,radius: Vector3) -> bool:
 var head: RigidBody3D = subject.bodies.head
 var offset: Vector3 = JohnSubject.SEGMENTS.head.pos-center
 var a := (head.to_local(entry-direction*0.045)+offset)/radius
 var b := (head.to_local(entry+direction*0.20)+offset)/radius
 var delta := b-a
 var fraction := clampf(-a.dot(delta)/maxf(delta.length_squared(),0.000001),0,1)
 return (a+delta*fraction).length_squared()<=1

func ranged(part: String,entry: Vector3,direction: Vector3,damage: float,cavity: Dictionary) -> void:
 var factor := 0.90 if part in ["torso","chest"] else (0.75 if part=="pelvis" else (0.55 if part=="head" else 0.26))
 support = maxf(0,support-damage*factor)
 if part=="head":
  eye_redness = minf(0.85,eye_redness+damage*0.018)
  if _head_region(entry,direction,Vector3(0,1.588,0.085),Vector3(0.088,0.048,0.065)):
   var previous := jaw_health
   jaw_health = maxf(0,jaw_health-damage*1.1)
   jaw_velocity = minf(1.8,jaw_velocity+damage*0.025)
   subject.body_bleeding += minf(0.06,damage*0.001)
   if previous>60 and jaw_health<=60:
    subject._log("Челюсть: перелом; движение ограничено")
    subject.sound_event.emit("jaw_break",entry,0.65)
   else: subject._log("Челюсть: повторная травма" if jaw_health<=60 else "Челюсть: травма мягких тканей")
  for side in ["l","r"]:
   var x := -0.051 if side=="l" else 0.051
   if _head_region(entry,direction,Vector3(x,1.724,0.116),Vector3(0.023,0.018,0.026)):
    eye_health[side] = maxf(0,float(eye_health[side])-damage*2.0)
    subject._log(("Левый глаз" if side=="l" else "Правый глаз")+": травма; "+_vision(side))
  if subject.clay_skin: subject.clay_skin.face_trauma(100-jaw_health,eye_health,eye_redness)
 var wound: Dictionary = subject.wound_entries.back()
 wound["flow"] = clampf(damage*0.0015,0.005,0.07)
 wound["age"] = 0.0
 if not cavity.is_empty() and cavity.has("indices"):
  wound["indices"] = cavity.indices
  wound["bary"] = cavity.bary
  wound["depth"] = cavity.depth
 if not subject.ragdoll and (support<=45 or subject.trunk_health()<=35):
  subject.enable_ragdoll()
  subject._log("Опора утрачена: накопленная травма корпуса и конечностей")

func _vision(side: String) -> String:
 var health: float = eye_health[side]
 return "зрение утрачено" if health<30 else ("зрение снижено" if health<85 else "зрение сохранено")

func report() -> String:
 var visible_support := 0.0 if subject.dead or subject.unconscious else minf(support,minf(subject.limb_motor("shin_l"),subject.limb_motor("shin_r"))*100)
 var lines: Array[String] = ["Опора %.0f%% · грудь %.0f%%" % [visible_support,subject.limb_health.get("chest",subject.limb_health.torso)]]
 if subject.segments.has("chest"):
  lines.append("Шея %.0f%% · живот %.0f%%" % [subject.limb_health.neck,subject.limb_health.torso])
 if subject.cut_hits>0: lines.append("Порезы: %d" % subject.cut_hits)
 if subject.heat_damage>0: lines.append("Термическая травма: %.0f" % subject.heat_damage)
 if subject.burning and (subject.burning.active or subject.burning.consumed):
  lines.append("Пепел · горение завершено" if subject.burning.consumed else "Горит %.0f с · обугливание %.0f%%" % [subject.burning.elapsed,subject.burning.char_amount*100])
 if jaw_health<99: lines.append("Челюсть · "+("перелом" if jaw_health<=60 else "ушиб")+" · %.0f%%" % jaw_health)
 for side in ["l","r"]:
  if float(eye_health[side])<99: lines.append(("Левый глаз" if side=="l" else "Правый глаз")+" · "+_vision(side))
 if eye_redness>0: lines.append("Глаза: покраснение после травмы головы")
 return "\n".join(lines)

func _new_flow() -> CPUParticles3D:
 var flow := CPUParticles3D.new()
 var mesh := QuadMesh.new()
 mesh.size = Vector2(0.006,0.016)
 flow.mesh = mesh
 flow.material_override = drop_material
 flow.amount = 5
 flow.lifetime = 0.6
 flow.direction = Vector3.DOWN
 flow.spread = 6
 flow.initial_velocity_min = 0.08
 flow.initial_velocity_max = 0.22
 flow.gravity = Vector3(0,-7,0)
 flow.local_coords = false
 flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 flow.emitting = false
 add_child(flow)
 flow.top_level = true
 flows.append(flow)
 return flow

func wound_point(wound: Dictionary,interpolated := false) -> Vector3:
 var body: RigidBody3D = subject.bodies[wound.part]
 var world := body.get_global_transform_interpolated() if interpolated else body.global_transform
 var point := world*Vector3(wound.local)
 if subject.clay_skin and wound.has("indices"):
  var transforms := subject.clay_skin.bone_transforms(interpolated)
  var cache := {}
  var ids: PackedInt32Array = wound.indices
  var bary: Vector3 = wound.bary
  point = subject.clay_skin.posed_vertex(ids[0],transforms,cache)*bary.x+subject.clay_skin.posed_vertex(ids[1],transforms,cache)*bary.y+subject.clay_skin.posed_vertex(ids[2],transforms,cache)*bary.z
 return point

func step(dt: float) -> void:
 var target := lerpf(0.18,0.30,clampf((60-jaw_health)/60,0,1)) if jaw_health<=60 else 0.0
 if jaw_health<=60 and not subject.unconscious and not subject.dead: target += sin(subject.elapsed*2.4)*0.012*subject.muscle_tone
 var jaw_dt := minf(dt,1.0/30)
 jaw_velocity += ((target-jaw_angle)*90-jaw_velocity*14)*jaw_dt
 jaw_angle = clampf(jaw_angle+jaw_velocity*jaw_dt,0,0.34)
 dead_time = dead_time+dt if subject.dead else 0.0
 var pressure := clampf(subject.blood/65.0,0,1)*exp(-dead_time*0.8)
 var count := mini(MAX_FLOWS,subject.wound_entries.size())
 while flows.size()<count: _new_flow()
 for i in count:
  var wound: Dictionary = subject.wound_entries[subject.wound_entries.size()-1-i]
  wound.age = float(wound.get("age",0.0))+dt
 var points := render_flows(false)
 drip_clock += dt
 if drip_clock>=0.66 and not points.is_empty():
  drip_clock = 0
  drip_index = (drip_index+1)%points.size()
  subject.drip_event.emit(points[drip_index],0.028*pressure)

func render_flows(interpolated: bool) -> Array[Vector3]:
 var pressure := clampf(subject.blood/65.0,0,1)*exp(-dead_time*0.8)
 var count := mini(MAX_FLOWS,subject.wound_entries.size())
 if flows.size()<count: return []
 for i in range(count,flows.size()): flows[i].emitting = false
 var mesh: ImmediateMesh = ribbon.mesh
 mesh.clear_surfaces()
 var points: Array[Vector3] = []
 var vertices: Array[Vector3] = []
 for i in count:
  var wound: Dictionary = subject.wound_entries[subject.wound_entries.size()-1-i]
  var active: bool = pressure>0.04 and float(wound.get("flow",0.0))>=0.005 and subject.blood>3
  var flow := flows[i]
  flow.emitting = active
  if not active: continue
  var point := wound_point(wound,interpolated)
  var body: RigidBody3D = subject.bodies[wound.part]
  var world := body.get_global_transform_interpolated() if interpolated else body.global_transform
  var normal: Vector3 = (world.basis*Vector3(wound.normal)).normalized()
  flow.global_position = point+normal*0.003
  flow.scale_amount_min = 0.6*pressure
  flow.scale_amount_max = pressure
  points.append(point)
  var down := Vector3.DOWN-normal*Vector3.DOWN.dot(normal)
  if down.length()<0.15: continue
  down = down.normalized()
  var strength := clampf(float(wound.flow)/0.07,0.24,1.0)
  var tangent := normal.cross(down).normalized()
  var width := lerpf(0.0012,0.0035,strength)
  var start := point+normal*0.0025
  var length := minf(0.087,float(wound.age)*0.051)*pressure*sqrt(strength)
  var previous := start
  var previous_width := tangent*width
  for segment in range(1,5):
   var fraction := float(segment)/4.0
   var next := start+down*length*fraction+tangent*sin(fraction*4.2)*width*0.72
   var next_width := tangent*width*lerpf(1.0,0.12,fraction)
   vertices.append_array([previous-previous_width,previous+previous_width,next+next_width,previous-previous_width,next+next_width,next-next_width])
   previous = next
   previous_width = next_width
 if not vertices.is_empty():
  mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
  for vertex in vertices: mesh.surface_add_vertex(vertex)
  mesh.surface_end()
 return points

func jaw_transform(interpolated := false) -> Transform3D:
 var head: RigidBody3D = subject.bodies.head
 var world := head.get_global_transform_interpolated() if interpolated else head.global_transform
 return world*Transform3D(Basis(Vector3.RIGHT,jaw_angle),JohnClaySkin.JAW_REST-JohnSubject.SEGMENTS.head.pos)

func _process(_dt: float) -> void:
 if subject.burning and subject.burning.consumed:
  mouth.hide()
  return
 if not flows.is_empty(): render_flows(true)
 mouth.visible = jaw_angle>0.025 and not subject.is_player and (not subject.clay_skin or not subject.clay_skin.breakage.head_shattered)
 if mouth.visible:
  var head: RigidBody3D = subject.bodies.head
  var opening := clampf(jaw_angle*0.125,0.002,0.042)
  mouth.global_transform = head.get_global_transform_interpolated()*Transform3D(Basis.IDENTITY,Vector3(0,-0.053-opening*0.5,0.119))
  mouth.scale = Vector3(0.052,opening,0.006)
