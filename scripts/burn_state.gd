class_name JohnBurnState
extends RefCounted

# A deliberately slow, stylised game transition, not a biological model.
const DURATION := 90.0
var subject: JohnSubject
var active := false
var consumed := false
var elapsed := 0.0
var char_amount := 0.0
var tick := 0.0
var sound_tick := 0.0
var flames: Array[MeshInstance3D] = []
var smoke: CPUParticles3D
var ashes: Node3D
var player_materials: Array[Dictionary] = []

func ignite() -> void:
 if active or consumed: return
 active = true
 subject._log("Горение · поверхность тела загорелась")
 JohnFirePatch.prepare_shader()
 for key in ["torso","pelvis","arm_l","arm_r","thigh_l","thigh_r"]:
  var flame := MeshInstance3D.new()
  flame.name = "BodyFlame"
  var mesh := QuadMesh.new()
  mesh.size = Vector2(0.30,0.58)
  flame.mesh = mesh
  var material := ShaderMaterial.new()
  material.shader = JohnFirePatch.flame_shader
  material.set_shader_parameter("phase",float(flames.size())*7.17)
  material.set_shader_parameter("strength",0.7)
  flame.material_override = material
  flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  subject.bodies[key].add_child(flame)
  flame.position = Vector3(0,0.16,0.035)
  flames.append(flame)
 if subject.is_player: _collect_materials(subject.skin_model)
 smoke = CPUParticles3D.new()
 smoke.name = "BodySmoke"
 var quad := QuadMesh.new()
 quad.size = Vector2(0.42,0.42)
 smoke.mesh = quad
 smoke.amount = 8
 smoke.lifetime = 1.5
 smoke.local_coords = false
 smoke.direction = Vector3.UP
 smoke.initial_velocity_min = 0.4
 smoke.initial_velocity_max = 0.7
 smoke.gravity = Vector3(0.06,0.15,0)
 var gradient := Gradient.new()
 gradient.set_color(0,Color(0.14,0.13,0.12,0))
 gradient.set_color(1,Color(0.19,0.18,0.17,0))
 gradient.add_point(0.3,Color(0.14,0.13,0.12,0.04))
 smoke.color_ramp = gradient
 var mat := JohnArt.mat(Color.WHITE,0,true,true)
 mat.no_depth_test = false
 mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 mat.vertex_color_use_as_albedo = true
 var texture := GradientTexture2D.new()
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(0.5,0.5)
 texture.fill_to = Vector2(1,0.5)
 var alpha := Gradient.new()
 alpha.set_color(0,Color.WHITE)
 alpha.set_color(1,Color(1,1,1,0))
 texture.gradient = alpha
 mat.albedo_texture = texture
 smoke.material_override = mat
 smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 subject.bodies.torso.add_child(smoke)

func _collect_materials(node: Node) -> void:
 if node is MeshInstance3D and node.mesh:
  for i in node.mesh.get_surface_count():
   var source: Material = node.get_active_material(i)
   if source is StandardMaterial3D:
    var material: StandardMaterial3D = source.duplicate()
    node.set_surface_override_material(i,material)
    player_materials.append({"material":material,"color":material.albedo_color})
 for child in node.get_children(): _collect_materials(child)

func step(dt: float) -> void:
 if not active: return
 elapsed += dt
 char_amount = smoothstep(2.0,82.0,elapsed)
 if subject.clay_skin: subject.clay_skin.set_burn_tint(char_amount)
 for item in player_materials: item.material.albedo_color = item.color.lerp(Color("211d19"),char_amount)
 var fade := 1-smoothstep(80.0,DURATION,elapsed)
 for flame in flames:
  if is_instance_valid(flame): flame.material_override.set_shader_parameter("strength",fade*(0.65+0.08*sin(elapsed*8)))
 tick -= dt
 sound_tick -= dt
 if sound_tick<=0:
  sound_tick = 0.9
  subject.sound_event.emit("fire",subject.bodies.torso.global_position,0.4*fade)
 if tick<=0:
  tick = 0.8
  subject.receive_heat("torso",subject.bodies.torso.global_position,1.15)
 if elapsed>=DURATION: _consume()

func _consume() -> void:
 active = false
 consumed = true
 char_amount = 1
 subject.dead = true
 subject.unconscious = true
 subject.pulse = 0
 subject.blood = 0
 subject.oxygen = 0
 subject.body_bleeding = 0
 for key in subject.organ_health:
  subject.organ_health[key] = 0.0
  subject.organ_bleeding[key] = 0.0
 for key in subject.limb_health: subject.limb_health[key] = 0.0
 subject.skin_model.hide()
 if subject.clay_skin:
  for cap in subject.clay_skin.breakage.caps: cap.hide()
 for node in subject.organ_nodes.values(): node.hide()
 for node in subject.bone_nodes: node.hide()
 var point: Vector3 = subject.bodies.pelvis.global_position
 var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.2,point-Vector3.UP*4,17)
 var hit := subject.get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty(): point = hit.position
 ashes = Node3D.new()
 ashes.name = "Ashes"
 subject.add_child(ashes)
 ashes.top_level = true
 ashes.global_position = point+Vector3.UP*0.025
 var mound := ImmediateMesh.new()
 mound.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var rings: Array = []
 for row in 5:
  var ring := PackedVector3Array()
  for i in 20:
   var angle := TAU*float(i)/20
   var radius := float(row)*0.12*(1+sin(angle*7+subject.number)*0.10)
   var height := pow(maxf(0,1-radius/0.53),1.4)*0.095+sin(angle*11+row)*0.006*float(row)/4
   ring.append(Vector3(cos(angle)*radius,height,sin(angle)*radius*0.80))
  rings.append(ring)
 for row in 4:
  for i in 20:
   var next := (i+1)%20
   for vertex in [rings[row][i],rings[row+1][next],rings[row+1][i],rings[row][i],rings[row][next],rings[row+1][next]]:
    mound.surface_set_normal(Vector3.UP)
    mound.surface_set_color(Color("302b25").lerp(Color("171612"),0.5+0.35*sin(float(i)*7+row)))
    mound.surface_add_vertex(vertex)
 mound.surface_end()
 var pile := MeshInstance3D.new()
 pile.mesh = mound
 var material := JohnArt.mat(Color.WHITE)
 material.roughness = 1
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
 material.vertex_color_use_as_albedo = true
 pile.material_override = material
 ashes.add_child(pile)
 for body: RigidBody3D in subject.bodies.values():
  for child in body.get_children():
   if child is Node3D and not child is CollisionShape3D: child.hide()
  body.freeze = true
  body.collision_layer = 0
  body.collision_mask = 0
 for flame in flames:
  if is_instance_valid(flame): flame.queue_free()
 flames.clear()
 if is_instance_valid(smoke): smoke.queue_free()
 subject.wound_entries.clear()
 for flow in subject.trauma.flows: flow.queue_free()
 subject.trauma.flows.clear()
 subject.trauma.ribbon.mesh.clear_surfaces()
 subject.trauma.mouth.hide()
 subject._log("Горение завершено · остался пепел")
 subject.name_label.text = "JOHN #%d · ПЕПЕЛ" % subject.number
 subject.name_label.global_position = point+Vector3.UP*0.35
 subject.condition_changed.emit()

func reset() -> void:
 active = false
 consumed = false
 elapsed = 0
 char_amount = 0
 tick = 0
 sound_tick = 0
 for flame in flames:
  if is_instance_valid(flame): flame.queue_free()
 flames.clear()
 if is_instance_valid(smoke): smoke.queue_free()
 if is_instance_valid(ashes): ashes.queue_free()
 for item in player_materials: item.material.albedo_color = item.color
 player_materials.clear()
 if is_instance_valid(subject.skin_model): subject.skin_model.show()
