class_name JohnSubject
extends Node3D

signal sound_event(kind: String,point: Vector3,strength: float)
signal drip_event(point: Vector3,amount: float)
signal condition_changed
signal ragdoll_started
signal blood_event(point: Vector3, direction: Vector3, amount: float)

const Gait = preload("res://scripts/john_gait_samples.gd")
const WALK_PACE := 1.05
const RUN_PACE := 2.65
const GAIT_PARTS := [
 "thigh_l","shin_l","foot_l","arm_l","forearm_l",
 "thigh_r","shin_r","foot_r","arm_r","forearm_r"
]

const SKIN := Color("bd8d6b")
const SEGMENTS = {
 "pelvis": {"model":"pelvis","pos":Vector3(0,0.88,0),"size":Vector3(0.40,0.25,0.25),"parent":"torso","joint":Vector3(0,1.0,0)},
 "torso": {"model":"torso","pos":Vector3(0,1.24,0),"size":Vector3(0.48,0.52,0.28),"parent":"","joint":Vector3.ZERO},
 "head": {"model":"head","pos":Vector3(0,1.68,0),"size":Vector3(0.27,0.33,0.26),"parent":"torso","joint":Vector3(0,1.50,0)},
 "arm_l": {"model":"limb","pos":Vector3(-0.34,1.27,0),"size":Vector3(0.15,0.36,0.17),"parent":"torso","joint":Vector3(-0.28,1.43,0)},
 "arm_r": {"model":"limb","pos":Vector3(0.34,1.27,0),"size":Vector3(0.15,0.36,0.17),"parent":"torso","joint":Vector3(0.28,1.43,0)},
 "forearm_l": {"model":"limb","pos":Vector3(-0.35,0.96,0.02),"size":Vector3(0.13,0.30,0.15),"parent":"arm_l","joint":Vector3(-0.35,1.10,0)},
 "forearm_r": {"model":"limb","pos":Vector3(0.35,0.96,0.02),"size":Vector3(0.13,0.30,0.15),"parent":"arm_r","joint":Vector3(0.35,1.10,0)},
 "hand_l": {"model":"hand","pos":Vector3(-0.35,0.75,0.02),"size":Vector3(0.13,0.16,0.12),"parent":"forearm_l","joint":Vector3(-0.35,0.82,0.02)},
 "hand_r": {"model":"hand","pos":Vector3(0.35,0.75,0.02),"size":Vector3(0.13,0.16,0.12),"parent":"forearm_r","joint":Vector3(0.35,0.82,0.02)},
 "thigh_l": {"model":"limb","pos":Vector3(-0.12,0.61,0),"size":Vector3(0.19,0.40,0.21),"parent":"pelvis","joint":Vector3(-0.12,0.81,0)},
 "thigh_r": {"model":"limb","pos":Vector3(0.12,0.61,0),"size":Vector3(0.19,0.40,0.21),"parent":"pelvis","joint":Vector3(0.12,0.81,0)},
 "shin_l": {"model":"limb","pos":Vector3(-0.12,0.25,0),"size":Vector3(0.15,0.37,0.17),"parent":"thigh_l","joint":Vector3(-0.12,0.43,0)},
 "shin_r": {"model":"limb","pos":Vector3(0.12,0.25,0),"size":Vector3(0.15,0.37,0.17),"parent":"thigh_r","joint":Vector3(0.12,0.43,0)},
 "foot_l": {"model":"foot","pos":Vector3(-0.12,0.075,0.07),"size":Vector3(0.18,0.14,0.32),"parent":"shin_l","joint":Vector3(-0.12,0.09,0)},
 "foot_r": {"model":"foot","pos":Vector3(0.12,0.075,0.07),"size":Vector3(0.18,0.14,0.32),"parent":"shin_r","joint":Vector3(0.12,0.09,0)}
}
static func segmented_specs() -> Dictionary:
 var specs := SEGMENTS.duplicate(true)
 specs.torso.size = Vector3(0.40,0.25,0.26)
 specs.torso.offset = Vector3(0,-0.12,0)
 specs.chest = {"model":"torso","pos":Vector3(0,1.365,0),"size":Vector3(0.48,0.29,0.28),"parent":"torso","joint":Vector3(0,1.245,0)}
 specs.neck = {"model":"limb","pos":Vector3(0,1.535,0),"size":Vector3(0.14,0.13,0.15),"parent":"chest","joint":Vector3(0,1.47,0)}
 specs.head.size = Vector3(0.27,0.29,0.26)
 specs.head.offset = Vector3(0,0.025,0)
 specs.head.parent = "neck"
 specs.head.joint = Vector3(0,1.585,0)
 specs.arm_l.parent = "chest"
 specs.arm_r.parent = "chest"
 return specs

const ORGAN_SPECS = {
 "brain":{"name":"Головной мозг","model":"brain","body":"head","pos":Vector3(0,1.73,0),"radius":Vector3(0.105,0.10,0.095),"color":"dfb7c6","bleed":0.3,"damage":1.6},
 "heart":{"name":"Сердце","model":"heart","body":"torso","pos":Vector3(0.055,1.26,0.065),"radius":Vector3(0.06,0.075,0.05),"color":"ec776d","bleed":2.4,"damage":1.35},
 "lung_l":{"name":"Левое лёгкое","model":"lung","body":"torso","pos":Vector3(-0.125,1.33,0),"radius":Vector3(0.09,0.14,0.075),"color":"94c4dc","bleed":0.8,"damage":1.0},
 "lung_r":{"name":"Правое лёгкое","model":"lung","body":"torso","pos":Vector3(0.125,1.33,0),"radius":Vector3(0.09,0.14,0.075),"color":"94c4dc","bleed":0.8,"damage":1.0},
 "liver":{"name":"Печень","model":"liver","body":"torso","pos":Vector3(-0.10,1.075,0.025),"radius":Vector3(0.11,0.06,0.075),"color":"ba9767","bleed":1.5,"damage":1.0},
 "stomach":{"name":"Желудок","model":"stomach","body":"torso","pos":Vector3(0.11,1.065,0.035),"radius":Vector3(0.075,0.065,0.055),"color":"dbad91","bleed":0.5,"damage":1.1},
 "kidney_l":{"name":"Левая почка","model":"kidney","body":"torso","pos":Vector3(-0.115,1.02,-0.06),"radius":Vector3(0.04,0.055,0.035),"color":"c986ab","bleed":0.7,"damage":1.1},
 "kidney_r":{"name":"Правая почка","model":"kidney","body":"torso","pos":Vector3(0.115,1.02,-0.06),"radius":Vector3(0.04,0.055,0.035),"color":"c986ab","bleed":0.7,"damage":1.1},
 "bowel":{"name":"Кишечник","model":"bowel","body":"pelvis","pos":Vector3(0,0.93,0.045),"radius":Vector3(0.14,0.085,0.075),"color":"d4a58c","bleed":0.4,"damage":0.9},
 "spine":{"name":"Позвоночник","model":"spine","body":"torso","pos":Vector3(0,1.23,-0.10),"radius":Vector3(0.022,0.25,0.025),"color":"e3e9cd","bleed":0.1,"damage":1.3},
 "spleen":{"name":"Селезёнка","model":"spleen","body":"torso","pos":Vector3(0.16,1.105,-0.025),"radius":Vector3(0.035,0.065,0.045),"color":"985d8f","bleed":1.7,"damage":1.1},
 "bladder":{"name":"Мочевой пузырь","model":"bladder","body":"pelvis","pos":Vector3(0,0.825,0.045),"radius":Vector3(0.055,0.045,0.045),"color":"cbb98a","bleed":0.25,"damage":1.0}
}

var number := 1
var segments := SEGMENTS
var bone_displays: Dictionary = {}
var bodies: Dictionary = {}
var visuals: Dictionary = {}
var organ_nodes: Dictionary = {}
var organ_health: Dictionary = {}
var organ_bleeding: Dictionary = {}
var limb_health: Dictionary = {}
var injuries: Array[String] = []
var shot_paths: Array[Dictionary] = []
var path_revision := 0
var last_projectile_impulse := Vector3.ZERO
var wounds: Array[Node3D] = []
var bone_nodes: Array[Node3D] = []
var scan_enabled := false
var selected_organ := "heart"
var blood := 100.0
var oxygen := 100.0
var pulse := 72.0
var pain := 0.0
var body_bleeding := 0.0
var elapsed := 0.0
var cardiac_time := 0.0
var hypoxia_time := 0.0
var dead := false
var unconscious := false
var ragdoll := false
var shots_received := 0
var cut_hits := 0
var heat_damage := 0.0
var fragment_hits := 0
var blast_hits := 0
var blast_severity := 0.0
var embedded_fragments: Array[Node3D] = []
var name_label: Label3D
var last_impulse := Vector3.ZERO
var total_bleeding := 0.0
var bleed_clock := 0.0
var wound_entries: Array = []
var observer: Node3D
var neighbors: Array = []
var behavior := "Стоит и осматривается"
var behavior_enabled := true
var walk_goal := Vector3.ZERO
var walk_speed := 0.0
var walk_phase := 0.0
var gait_phase := 0.0
var gait_weight := 0.0
var gait_run_mix := 0.0
var action_time := 1.5
var guard_time := 0.0
var flinch_time := 0.0
var injured_part := ""
var leg_guard := false
var walk_rng := RandomNumberGenerator.new()
const MASSES := {"torso":18.0,"pelvis":10.0,"head":4.2,"arm_l":1.8,"arm_r":1.8,"forearm_l":1.2,"forearm_r":1.2,"hand_l":0.6,"hand_r":0.6,"thigh_l":7.0,"thigh_r":7.0,"shin_l":4.0,"shin_r":4.0,"foot_l":1.0,"foot_r":1.0}
var drive_targets: Dictionary = {}
var reaction_blend := 0.0
var muscle_time := 0.0
var spawn_transform := Transform3D.IDENTITY
var balance_lost := false
var skin_model: Node3D
var skin_skeleton: Skeleton3D
var skin_bones: Dictionary = {}
var limb_trauma: Dictionary = {}
var muscle_tone := 0.0
var exertion := 0.0
var breathing_rate := 14.0
var struggle_phase := 0.0
var last_muscle_work := 0.0
var clay_skin: JohnClaySkin
var embedded_bullets: Array[Node3D] = []
var impacts_received := 0
var last_impact_time := -10.0
var wander_bounds := Rect2(-5.5,-7.5,11,12.5)
var joints: Dictionary = {}
var is_player := false
var is_zombie_body := false
var player_crouch := 0.0
var player_look_pitch := 0.0
var player_support_reach := 0.04
var player_aim_blend := 0.0
var player_swing_blend := 0.0
var player_blade_active := false
var player_blade_hand := Vector3.ZERO
var player_blade_basis := Basis.IDENTITY
var player_ads_hand := Vector3.ZERO
var player_ads_support := Vector3.ZERO
var impact_severity := 0.0
var trauma: JohnTrauma
var burning: JohnBurnState

func _ready() -> void:
 spawn_transform = global_transform
 if not is_player: segments = segmented_specs()
 _make_body()
 _make_skin()
 if not is_zombie_body: add_to_group("john_subjects")
 if not is_player:
  clay_skin = JohnClaySkin.new()
  clay_skin.setup(self)
 trauma = JohnTrauma.new()
 trauma.subject = self
 add_child(trauma)
 burning = JohnBurnState.new()
 burning.subject = self
 reset_condition()

func _make_skin() -> void:
 var kind := "player" if is_player else "human"
 var path := "res://models/"+kind+".glb"
 if not ResourceLoader.exists(path):
  return
 if not JohnArt.model_cache.has(kind):
  JohnArt.model_cache[kind] = load(path)
 var packed: PackedScene = JohnArt.model_cache[kind]
 skin_model = packed.instantiate()
 add_child(skin_model)
 skin_model.top_level = true
 skin_model.global_transform = spawn_transform
 skin_model.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 skin_skeleton = _find_skeleton(skin_model)
 if skin_skeleton:
  for i in skin_skeleton.get_bone_count():
   var key := skin_skeleton.get_bone_name(i)
   if bodies.has(key): skin_bones[key]=i

func _find_skeleton(node: Node) -> Skeleton3D:
 if node is Skeleton3D: return node
 for child in node.get_children():
  var found := _find_skeleton(child)
  if found: return found
 return null

func _process(_dt: float) -> void:
 _sync_skin(true)

func _sync_skin(interpolated := false) -> void:
 if not is_instance_valid(skin_skeleton): return
 var inv := skin_skeleton.global_transform.affine_inverse()
 var poses := skin_body_transforms(interpolated)
 for key in skin_bones:
  skin_skeleton.set_bone_pose(skin_bones[key],inv*poses[key])
 if clay_skin and trauma and clay_skin.jaw_bone>=0:
  skin_skeleton.set_bone_pose(clay_skin.jaw_bone,inv*trauma.jaw_transform(interpolated))

func skin_body_transforms(interpolated := false) -> Dictionary:
 var poses := {}
 for key in skin_bones:
  var body: RigidBody3D = bodies[key]
  poses[key] = body.get_global_transform_interpolated() if interpolated else body.global_transform
 if not segments.has("chest"): return poses
 for side in ["l","r"]:
  # A breakaway has its own mesh and collider; do not reattach it in the skin.
  if clay_skin and clay_skin.breakage and clay_skin.breakage.cut_heights.has(side): continue
  for key in ["arm_"+side,"forearm_"+side,"hand_"+side]:
   var parent: String = segments[key].parent
   if not poses.has(key) or not poses.has(parent): continue
   var pose: Transform3D = poses[key]
   var anchored := _joint_aligned_pose(key,poses[parent],pose.basis)
   var separation := pose.origin-anchored.origin
   # Contacts can momentarily pull a rigid joint open. Keep the rendered
   # joint together without moving or disabling the physical bodies.
   pose.origin = anchored.origin+separation.limit_length(0.013)
   poses[key] = pose
 return poses

func _make_body() -> void:
 for key in segments:
  var spec: Dictionary = segments[key]
  var body := JohnPhysicsPart.new()
  body.name = key
  body.mass = MASSES.get(key,0.8)
  if segments.has("chest"):
   if key=="torso": body.mass = 10.0
   if key=="chest": body.mass = 8.0
  body.collision_layer = 0 if is_zombie_body else 2
  body.collision_mask = 0 if is_zombie_body else 19
  body.freeze = is_zombie_body
  body.max_contacts_reported = 4
  body.linear_damp = 0.35
  body.angular_damp = 0.8
  body.continuous_cd = true
  body.can_sleep = false
  body.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
  body.set_meta("john",self)
  body.set_meta("part",key)
  add_child(body)
  body.top_level = true
  body.global_transform = global_transform*Transform3D(Basis.IDENTITY,spec.pos)
  var shape := CollisionShape3D.new()
  var box := BoxShape3D.new()
  box.size = spec.size
  shape.name = "Hitbox"
  shape.shape = box
  shape.position = spec.get("offset",Vector3.ZERO)
  body.add_child(shape)
  bodies[key] = body
  if not ResourceLoader.exists("res://models/human.glb"):
   var visual := JohnArt.model(spec.model,body,SKIN)
   visual.scale = spec.size
   visual.position = shape.position
   visuals[key] = visual
 for key in segments:
  var spec: Dictionary = segments[key]
  if spec.parent == "":
   continue
  joints[key] = JohnJoints.create(self,key,bodies,global_transform,spec)
 for key in ORGAN_SPECS:
  var spec: Dictionary = ORGAN_SPECS[key]
  var organ := Node3D.new()
  var attachment := organ_attachment(key)
  bodies[attachment].add_child(organ)
  organ.position = spec.pos-segments[attachment].pos
  var mesh := JohnArt.model(spec.model,organ,Color.html(spec.color))
  mesh.scale = spec.radius*2.0
  organ_nodes[key] = organ
  organ.visible = false
 for key in segments:
  var bone := JohnBoneDisplay.new()
  bodies[key].add_child(bone)
  bone.setup(key,segments,Color("d3d7bc"))
  bone.visible = false
  bone_nodes.append(bone)
  bone_displays[key] = bone
 name_label = JohnArt.text(self,display_name(),Vector3(0,2.06,0),35,Color("74dbc6"))
 name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
 name_label.no_depth_test = false

func reset_condition() -> void:
 if burning: burning.reset()
 global_transform = spawn_transform
 drive_targets.clear()
 for key in ORGAN_SPECS:
  organ_health[key] = 100.0
  organ_bleeding[key] = 0.0
 for key in segments:
  limb_health[key] = 100.0
  limb_trauma[key] = {"bone":0.0,"nerve":0.0,"vessel":0.0}
  var body: RigidBody3D = bodies[key]
  for child in body.get_children():
   if child.has_meta("embedded_throwing_knife"): child.queue_free()
   elif child is Node3D and not child is CollisionShape3D: child.show()
  var box: CollisionShape3D = body.get_node("Hitbox")
  box.shape.size = segments[key].size
  box.position = segments[key].get("offset",Vector3.ZERO)
  if joints.has(key) and joints[key].node_b.is_empty(): joints[key].node_b = joints[key].get_path_to(body)
  body.freeze = false
  if body.has_meta("physgun_frozen"): body.remove_meta("physgun_frozen")
  body.collision_layer = 0 if is_player else 2
  body.collision_mask = 0 if is_player else 19
  body.linear_velocity = Vector3.ZERO
  body.angular_velocity = Vector3.ZERO
  body.previous_velocity = Vector3.ZERO
  body.impact_cooldown = 0.5
  body.global_transform = global_transform*Transform3D(Basis.IDENTITY,segments[key].pos)
  body.reset_physics_interpolation()
  drive_targets[key] = body.global_transform
 blood = 100
 oxygen = 100
 pulse = 72
 pain = 0
 body_bleeding = 0
 elapsed = 0
 cardiac_time = 0
 hypoxia_time = 0
 dead = false
 unconscious = false
 ragdoll = false
 shots_received = 0
 shot_paths.clear()
 path_revision += 1
 last_projectile_impulse = Vector3.ZERO
 cut_hits = 0
 heat_damage = 0.0
 fragment_hits = 0
 blast_hits = 0
 blast_severity = 0
 for fragment in embedded_fragments: fragment.queue_free()
 embedded_fragments.clear()
 impacts_received = 0
 last_impact_time = -10
 impact_severity = 0
 total_bleeding = 0
 bleed_clock = 0
 wound_entries.clear()
 walk_rng.seed = number*3917+12
 action_time = 1.5+number*0.3
 guard_time = 0
 flinch_time = 0
 walk_speed = 0
 walk_phase = 0
 gait_phase = 0.0
 gait_weight = 0.0
 gait_run_mix = 0.0
 injured_part = ""
 leg_guard = false
 balance_lost = false
 reaction_blend = 0
 muscle_time = 0
 muscle_tone = 0
 exertion = 0
 breathing_rate = 14
 struggle_phase = float(number)*0.71
 last_muscle_work = 0
 behavior = "Стоит и осматривается"
 injuries.clear()
 injuries.append("00:00 · Исходное состояние: отклонений нет")
 for node in wounds:
  node.queue_free()
 wounds.clear()
 for bullet in embedded_bullets: bullet.queue_free()
 embedded_bullets.clear()
 if clay_skin: clay_skin.reset()
 if trauma: trauma.reset()
 for node in organ_nodes.values(): node.visible = scan_enabled
 for node in bone_nodes: node.visible = scan_enabled
 _update_scan_colors()
 _sync_skin(false)
 sound_event.emit("reset",bodies.head.global_position,0.0)
 condition_changed.emit()

func receive_contact_sound(speed: float,point: Vector3) -> void:
 if elapsed>0.4: sound_event.emit("body_impact",point,clampf(speed/10,0.15,1.4))

func set_scan(enabled: bool) -> void:
 if burning and burning.consumed: return
 if enabled == scan_enabled:
  return
 scan_enabled = enabled
 if is_instance_valid(skin_model):
  JohnArt.set_scan(skin_model,enabled)
 for visual in visuals.values():
  JohnArt.set_scan(visual,enabled)
 for key in organ_nodes:
  organ_nodes[key].visible = enabled and (key!="brain" or not clay_skin or not clay_skin.breakage.head_shattered)
 for marker in embedded_bullets: marker.visible = enabled
 for marker in embedded_fragments: marker.visible = enabled
 for key in bone_displays:
  bone_displays[key].visible = enabled and (not clay_skin or not clay_skin.breakage.disconnected.has(key))
 if clay_skin:
  for cap in clay_skin.breakage.caps: cap.visible = not enabled
 _update_scan_colors()

func _update_scan_colors() -> void:
 for key in organ_nodes:
  var health := float(organ_health.get(key,100.0))
  var color := Color.html(ORGAN_SPECS[key].color)
  if health < 99:
   color = color.lerp(Color("ff725f"),1.0-health/100.0)
  JohnArt.paint(organ_nodes[key],color)
 for key in bone_displays:
  bone_displays[key].set_damage(limb_trauma[key].bone)

func organ_attachment(key: String) -> String:
 if segments.has("chest") and key in ["heart","lung_l","lung_r"]: return "chest"
 return ORGAN_SPECS[key].body

func trunk_health() -> float:
 return minf(limb_health.torso,limb_health.get("chest",100.0))

func organ_segment_hit(start: Vector3, end: Vector3, key: String) -> float:
 var spec: Dictionary = ORGAN_SPECS[key]
 var attachment := organ_attachment(key)
 var inv: Transform3D = bodies[attachment].global_transform.affine_inverse()
 var offset: Vector3 = spec.pos-segments[attachment].pos
 var a: Vector3 = (inv*start-offset)/spec.radius
 var b: Vector3 = (inv*end-offset)/spec.radius
 var d := b-a
 var aa := d.dot(d)
 if aa < 0.000001:
  return -1
 var bb := 2*a.dot(d)
 var cc := a.dot(a)-1.0
 var discriminant := bb*bb-4*aa*cc
 if discriminant < 0:
  return -1
 var t := (-bb-sqrt(discriminant))/(2*aa)
 if t < 0 and cc <= 0:
  return 0
 return t if t >= 0 and t <= 1 else -1.0

func trace_organs(start: Vector3, end: Vector3) -> Array:
 var hits: Array = []
 for key in ORGAN_SPECS:
  var fraction := organ_segment_hit(start,end,key)
  if fraction >= 0:
   hits.append({"key":key,"t":fraction})
 hits.sort_custom(func(a: Dictionary,b: Dictionary): return a.t < b.t)
 return hits

func receive_shot(part: String, entry: Vector3, direction: Vector3, damage := 46.0,skin_hit: Dictionary = {},fragment := false,impact_strength := 2.5,profile: Dictionary = {}) -> Array:
 if not bodies.has(part):
  return []
 if clay_skin: clay_skin.begin_batch()
 var cavity := clay_skin.penetrate(part,entry,direction,damage,skin_hit,fragment,profile) if clay_skin else {}
 if not cavity.is_empty(): entry = cavity.point
 if fragment: fragment_hits += 1
 else: shots_received += 1
 limb_health[part] = maxf(0.0,float(limb_health[part])-damage)
 pain = minf(100,pain+damage*0.65)
 body_bleeding += damage*0.0015
 var travel := float(profile.get("travel",0.65))
 _trace_limb_trauma(part,entry,direction,damage*float(profile.get("bone",1.0)),minf(travel,0.40))
 var hits := trace_organs(entry-direction*0.04,entry+direction*travel)
 var names: Array[String] = []
 var index := 0
 for hit in hits:
  var key: String = hit.key
  var amount := damage*float(ORGAN_SPECS[key].damage)*pow(0.72,index)
  injure_organ(key,amount)
  names.append(ORGAN_SPECS[key].name)
  index += 1
  if index >= 3:
   break
 if names.is_empty():
  _log(region_name(part)+": "+limb_detail(part))
 _record_shot_path(part,entry,direction,hits.slice(0,3),fragment,travel)
 # The skin itself is displaced inward; the projectile finishes below its surface.
 var body: RigidBody3D = bodies[part]
 if not cavity.is_empty(): _embed_bullet(body,entry,direction,float(cavity.depth),fragment,cavity.normal)
 if fragment: _log("Осколок · "+region_name(part)+(" · "+", ".join(names) if not names.is_empty() else ": "+limb_detail(part)))
 var surface_normal: Vector3 = cavity.get("normal",-direction)
 wound_entries.append({"part":part,"local":body.to_local(entry),"normal":body.global_basis.inverse()*surface_normal})
 if wound_entries.size()>20:
  wound_entries.pop_front()
 trauma.ranged(part,entry,direction,damage,cavity)
 if clay_skin: clay_skin.end_batch()
 if wounds.size()>40:
  wounds.pop_front().queue_free()
 last_impulse = direction*impact_strength
 injured_part = part
 guard_time = 12.0
 flinch_time = 0.18
 walk_speed = 0
 if part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot"):
  leg_guard = true
  if damage>=25 or limb_motor(part)<0.65:
   enable_ragdoll()
  behavior = "Упал; держится за "+("левую ногу" if part.ends_with("_l") else "правую ногу")
 else:
  leg_guard = false
  behavior = "Вздрагивает от попадания"
 sound_event.emit("hit_body",entry,clampf(damage/40.0,0.3,1.0))
 blood_event.emit(entry,-direction,clampf(damage/42.0,0.28,1.45)*(0.65 if fragment else 1.0))
 if impact_strength>0: body.apply_impulse(direction*impact_strength,entry-body.global_position)
 _update_scan_colors()
 condition_changed.emit()
 return names

func receive_projectile_impact(part: String,entry: Vector3,direction: Vector3,strength: float,contacts: Dictionary = {}) -> void:
 if not bodies.has(part) or (burning and burning.consumed): return
 var impulse := direction.normalized()*clampf(strength,0,42)
 last_projectile_impulse = impulse
 last_impulse = impulse
 if impulse.length()>=18 and not ragdoll: enable_ragdoll()
 var mass := 0.0
 var moving_parts: Array[RigidBody3D] = []
 for body: RigidBody3D in bodies.values():
  if body.freeze: continue
  moving_parts.append(body)
  mass += body.mass
 for body in moving_parts:
  body.apply_central_impulse(impulse*0.70*body.mass/mass)
 if contacts.is_empty():
  bodies[part].apply_impulse(impulse*0.30,(entry-bodies[part].global_position).limit_length(0.25))
  return
 var count := 0
 for contact: Dictionary in contacts.values(): count += int(contact.count)
 for key in contacts:
  var contact: Dictionary = contacts[key]
  var body: RigidBody3D = bodies[key]
  var impulse_at_part: Vector3 = Vector3(contact.direction).normalized()*impulse.length()*0.30*float(contact.count)/count
  body.apply_impulse(impulse_at_part,(Vector3(contact.point)-body.global_position).limit_length(0.25))

func receive_clay_break(part: String,hit: Dictionary,direction: Vector3,exit_radius := 0.098,shatter := false) -> void:
 if not clay_skin or (burning and burning.consumed): return
 var result := clay_skin.breakage.apply(part,hit,direction,exit_radius,shatter)
 if result.is_empty(): return
 _damage_bone(part,100)
 if part=="head":
  injure_organ("brain",100)
  if clay_skin.breakage.head_shattered:
   limb_health.head = 0.0
   bone_displays.head.hide()
   organ_nodes.brain.hide()
   wound_entries = wound_entries.filter(func(wound: Dictionary): return wound.part!="head")
   _log("Голова · распад пластилиновой оболочки")
  else:
   _log("Пластилиновый разлом · "+region_name(part))
 else:
  limb_health[part] = 0.0
  _log("Пластилиновый срез · "+region_name(part))
  body_bleeding += 0.22
  var stump: RigidBody3D = bodies[part]
  var disconnected := clay_skin.breakage.disconnected
  wound_entries = wound_entries.filter(func(wound: Dictionary): return not disconnected.has(wound.part))
  wound_entries.append({"part":part,"local":stump.to_local(result.point),"normal":Vector3.DOWN,"flow":0.07,"age":0.0})
  if wound_entries.size()>20: wound_entries.pop_front()
 enable_ragdoll()
 blood_event.emit(result.point,result.axis,1.25)
 _update_scan_colors()
 condition_changed.emit()

func _record_shot_path(part: String,entry: Vector3,direction: Vector3,hits: Array,fragment: bool,travel: float) -> void:
 var body: RigidBody3D = bodies[part]
 var rest: Vector3 = segments[part].pos+body.to_local(entry)
 var axis: Vector3 = (body.global_basis.inverse()*direction).normalized()
 var points := PackedVector3Array([rest-axis*0.20,rest])
 var keys: Array[String] = []
 for hit in hits:
  var key: String = hit.key
  var attachment := organ_attachment(key)
  var organ_body: RigidBody3D = bodies[attachment]
  var world: Vector3 = (entry-direction*0.04).lerp(entry+direction*travel,hit.t)
  points.append(segments[attachment].pos+organ_body.to_local(world))
  keys.append(key)
 if points.size()==2: points.append(rest+axis*0.065)
 shot_paths.append({"number":shots_received+fragment_hits,"part":part,"points":points,"organs":keys,"fragment":fragment})
 if shot_paths.size()>24: shot_paths.pop_front()
 path_revision += 1

func receive_cut(part: String,entry: Vector3,direction: Vector3,damage: float,depth := 0.12,stroke_world := Vector3.ZERO,stab := false,profile: Dictionary = {},skin_hit: Dictionary = {}) -> void:
 if not bodies.has(part) or (burning and burning.consumed): return
 cut_hits += 1
 limb_health[part] = maxf(0,float(limb_health[part])-damage)
 pain = minf(100,pain+damage*0.6)
 body_bleeding += damage*0.001
 var body: RigidBody3D = bodies[part]
 var hit := clay_skin.slash(part,entry,direction,damage,stroke_world,stab,profile,skin_hit) if clay_skin else {}
 if not hit.is_empty(): entry = hit.point
 var surface_normal: Vector3 = hit.get("normal",-direction)
 var wound: Dictionary = {"part":part,"local":body.to_local(entry),"normal":body.global_basis.inverse()*surface_normal,"flow":clampf(damage*0.0009,0.004,0.03),"age":0.0}
 if not hit.is_empty():
  wound["indices"] = hit.indices
  wound["bary"] = hit.bary
  wound["depth"] = 0.0
 wound_entries.append(wound)
 if wound_entries.size()>20: wound_entries.pop_front()
 for organ in trace_organs(entry,entry+direction*depth).slice(0,1):
  injure_organ(organ.key,damage*0.55)
 if stab and not profile.is_empty(): _trace_limb_trauma(part,entry,direction,damage*0.55,depth)
 trauma.support = maxf(0,trauma.support-damage*(0.65 if part in ["torso","chest","pelvis"] else 0.25))
 injured_part = part
 leg_guard = part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot")
 guard_time = 10
 flinch_time = 0.18
 var stroke := direction if stab or stroke_world.is_zero_approx() else (direction*0.46+stroke_world.normalized()*0.86).normalized()
 last_impulse = stroke*float(profile.get("push",0.7))
 if trauma.support<=45 or (leg_guard and limb_health[part]<45): enable_ragdoll()
 body.apply_impulse(last_impulse,(entry-body.global_position).limit_length(0.25))
 _log(("Колотая рана · " if stab else "Порез · ")+region_name(part))
 sound_event.emit("hit_body",entry,0.6)
 blood_event.emit(entry,-direction,clampf(damage*0.012,0.10,0.45))
 _update_scan_colors()
 condition_changed.emit()

func receive_heat(part: String,point: Vector3,damage: float) -> void:
 if not bodies.has(part): return
 if burning and burning.consumed: return
 if burning: burning.ignite()
 if heat_damage==0:
  _log("Термическое повреждение · "+region_name(part))
  if clay_skin:
   var center: Vector3 = bodies[part].global_position
   var outward := (point-center).normalized()
   if outward.is_zero_approx(): outward = bodies[part].global_basis.z
   var surface := clay_skin.surface_hit(part,center+outward*0.15,-outward)
   if not surface.is_empty(): clay_skin.paint_blast(surface,26.0,0.11,Color("68483e"))
 heat_damage += damage
 limb_health[part] = maxf(0,float(limb_health[part])-damage)
 pain = minf(100,pain+damage*0.7)
 trauma.support = maxf(0,trauma.support-damage*0.65)
 injured_part = part
 guard_time = 4
 flinch_time = 0.15
 if trauma.support<=65: enable_ragdoll()
 sound_event.emit("hit_body",point,0.35)
 _update_scan_colors()
 condition_changed.emit()

func _embed_bullet(body: RigidBody3D,entry: Vector3,direction: Vector3,depth: float,fragment := false,surface_normal := Vector3.ZERO) -> void:
 var bullet := Node3D.new()
 bullet.name = "EmbeddedFragment" if fragment else "EmbeddedBullet"
 body.add_child(bullet)
 bullet.position = body.to_local(entry-direction*0.004)
 bullet.visible = scan_enabled
 var local_axis := (body.global_basis.inverse()*direction).normalized()
 bullet.basis = _segment_pose(Vector3.ZERO,local_axis).basis
 if fragment:
  var shard := JohnArt.box(bullet,Vector3(0.009,0.016,0.006),Vector3.ZERO,Color("716d61"))
  shard.rotation = Vector3(0.3,0.6,0.4)
  embedded_fragments.append(bullet)
  if embedded_fragments.size()>32: embedded_fragments.pop_front().queue_free()
 else:
  var metal := JohnArt.cylinder(bullet,0.0045,0.020,Vector3.ZERO,Color("ad8250"))
  metal.material_override = JohnArt.mat(Color("ad8250"),0.65)
  embedded_bullets.append(bullet)
 var tween := create_tween()
 var inward := -surface_normal if not surface_normal.is_zero_approx() else direction
 tween.tween_property(bullet,"position",body.to_local(entry+direction*depth+inward*0.013),0.065)
 if embedded_bullets.size()>40: embedded_bullets.pop_front().queue_free()

func receive_collision(part: String,speed: float,point: Vector3) -> void:
 if elapsed<0.4 or elapsed-last_impact_time<0.22 or speed<4.5: return
 if clay_skin and clay_skin.breakage.disconnected.has(part): return
 sound_event.emit("body_impact",point,clampf(speed/10,0.3,1.5))
 last_impact_time = elapsed
 impacts_received += 1
 impact_severity = maxf(impact_severity,speed)
 var damage := clampf(pow(speed-4.5,1.25)*4.0,0,82)
 trauma.support = maxf(0,trauma.support-damage*0.6)
 limb_health[part] = maxf(0,float(limb_health[part])-damage)
 _damage_bone(part,damage)
 pain = minf(100,pain+damage*0.65)
 injured_part = part
 leg_guard = part.begins_with("thigh") or part.begins_with("shin") or part.begins_with("foot")
 guard_time = 12
 if part=="head":
  injure_organ("brain",damage*0.7)
  if speed>=9:
   unconscious = true
   _log("Тяжёлая травма головы; потеря сознания")
 if part=="chest" or (part=="torso" and not segments.has("chest")):
  injure_organ("lung_l",damage*0.20)
  injure_organ("lung_r",damage*0.20)
 if damage>18: enable_ragdoll()
 if clay_skin and damage>=8:
  var center: Vector3 = bodies[part].global_transform*segments[part].get("offset",Vector3.ZERO)
  var outward := (point-center).normalized()
  if not outward.is_zero_approx():
   var surface := clay_skin.surface_hit(part,center+outward*0.19,-outward)
   if not surface.is_empty(): clay_skin.paint_impact(surface,damage)
 _log(region_name(part)+": удар при падении / столкновении (%.1f м/с)" % speed)
 _update_scan_colors()
 condition_changed.emit()

func _trace_limb_trauma(part: String,entry: Vector3,direction: Vector3,damage: float,reach := 0.4) -> void:
 var inv: Transform3D = bodies[part].global_transform.affine_inverse()
 var a := inv*(entry-direction*0.02)
 var b := inv*(entry+direction*reach)
 var sz: Vector3 = segments[part].size
 # Separate narrow internal channels: a tissue hit need not break a bone or nerve.
 for tissue in ["bone","nerve","vessel"]:
  var center: Vector3 = segments[part].get("offset",Vector3.ZERO)
  var radius := Vector3(sz.x*0.22,sz.y*0.46,sz.z*0.22)
  if part=="chest": radius *= Vector3(2.2,0.92,1.6)
  if tissue != "bone":
   center += Vector3(sz.x*(0.22 if tissue=="nerve" else -0.22),0,-sz.z*0.20)
   radius = Vector3(sz.x*0.10,sz.y*0.46,sz.z*0.10)
  var start := (a-center)/radius
  var delta := (b-a)/radius
  var fraction := clampf(-start.dot(delta)/maxf(delta.length_squared(),0.000001),0,1)
  if (start+delta*fraction).length_squared()<=1:
   if tissue=="bone": _damage_bone(part,damage*1.25)
   else: limb_trauma[part][tissue] = minf(100,float(limb_trauma[part][tissue])+damage*1.25)
   if tissue == "vessel": body_bleeding += damage*0.004

func _damage_bone(part: String,amount: float) -> void:
 var before: float = limb_trauma[part].bone
 var after := minf(100,before+amount)
 limb_trauma[part].bone = after
 var old_stage := JohnBoneDisplay.stage_for(before)
 var stage := JohnBoneDisplay.stage_for(after)
 if stage>old_stage:
  _log(region_name(part)+" · "+JohnBoneDisplay.stage_name(stage))

func _local_motor(part: String) -> float:
 var injury: Dictionary = limb_trauma[part]
 return clampf(1.0-float(injury.nerve)/100,0,1)*[1.0,0.82,0.28,0.10][JohnBoneDisplay.stage_for(injury.bone)]

func limb_motor(part: String) -> float:
 var motor := _local_motor(part)
 var chain := part.split("_")[0]
 var side := part.get_slice("_",1)
 if chain in ["thigh","shin","foot"]:
  motor *= clampf(float(organ_health.get("spine",100))/45.0,0,1)
  if chain!="thigh": motor *= _local_motor("thigh_"+side)
  if chain=="foot": motor *= _local_motor("shin_"+side)
 if chain in ["forearm","hand"]: motor *= _local_motor("arm_"+side)
 if chain=="hand": motor *= _local_motor("forearm_"+side)
 if part=="head" and segments.has("neck"): motor *= _local_motor("neck")
 return motor

func limb_detail(part: String) -> String:
 var t: Dictionary = limb_trauma[part]
 var info := "ранение мягких тканей"
 var stage := JohnBoneDisplay.stage_for(t.bone)
 if stage>0: info += "; "+JohnBoneDisplay.stage_name(stage)
 elif float(t.bone)>0: info += "; повреждение кости"
 if float(t.nerve)>0: info += "; повреждение нерва"
 if float(t.vessel)>0: info += "; повреждение сосуда"
 return info+"; движение %.0f%%" % (limb_motor(part)*100)

func injure_organ(key: String, amount: float) -> void:
 organ_health[key] = maxf(0,float(organ_health[key])-amount)
 organ_bleeding[key] = minf(2.5,float(organ_bleeding[key])+amount*0.004*float(ORGAN_SPECS[key].bleed))
 _log(ORGAN_SPECS[key].name+": "+organ_status(key))

func receive_blast(origin: Vector3,damage: float,radius := 0.0) -> float:
 if burning and burning.consumed: return 0.0
 var exposure := {}
 var strongest := 0.0
 var closest_part := "torso"
 var space := get_world_3d().direct_space_state
 for key in bodies:
  var body: RigidBody3D = bodies[key]
  if clay_skin and clay_skin.breakage.disconnected.has(key): continue
  var offset: Vector3 = (body.global_transform*segments[key].get("offset",Vector3.ZERO))-origin
  var distance := offset.length()
  if radius>0 and distance>=radius: continue
  var cover := PhysicsRayQueryParameters3D.create(origin,origin+offset,17)
  cover.hit_from_inside = true
  if not space.intersect_ray(cover).is_empty(): continue
  var intensity := damage
  if radius>0: intensity = damage*pow(1.0-distance/radius,1.35)
  if intensity<0.7: continue
  exposure[key] = intensity
  if intensity>strongest:
   strongest = intensity
   closest_part = key
  var incoming := offset.normalized()
  limb_health[key] = maxf(0,float(limb_health[key])-intensity*0.65)
  if intensity>50: _damage_bone(key,(intensity-50.0)*0.62)
  if clay_skin and intensity>=9 and key in ["head","chest","torso","pelvis","thigh_l","thigh_r","arm_l","arm_r"]:
   var hit := clay_skin.surface_hit(key,body.global_position-incoming*0.13,incoming)
   if not hit.is_empty(): clay_skin.paint_blast(hit,intensity,0.13 if key in ["chest","torso"] else 0.074)
 if exposure.is_empty(): return 0.0

 var chest: float = exposure.get("chest" if segments.has("chest") else "torso",0.0)
 var head: float = exposure.get("head",0.0)
 var leg := maxf(exposure.get("thigh_l",0.0),exposure.get("thigh_r",0.0))
 var severity := minf(damage,strongest)
 var core := maxf(chest,exposure.get("torso",0.0))
 var reaction := clampf(core*0.62+leg*0.20+severity*0.18,0.0,100.0)
 trauma.support = maxf(0,trauma.support-reaction)
 pain = minf(100,pain+reaction)
 blast_hits += 1
 blast_severity = maxf(blast_severity,severity)
 if chest>=10:
  injure_organ("lung_l",chest*0.60)
  injure_organ("lung_r",chest*0.60)
  injure_organ("heart",chest*0.35)
 if head>85: injure_organ("brain",head*1.1)
 if reaction>=72: unconscious = true
 body_bleeding += chest*0.003
 injured_part = closest_part
 leg_guard = closest_part.begins_with("thigh") or closest_part.begins_with("shin") or closest_part.begins_with("foot")
 guard_time = lerpf(1.0,10.0,clampf(reaction/60,0,1))
 flinch_time = 0.18
 walk_speed = 0
 if reaction>=23 or strongest>=58 or trauma.support<=45: enable_ragdoll()
 for key in exposure:
  var body: RigidBody3D = bodies[key]
  var toward := (body.global_position-origin).normalized()
  body.apply_central_impulse((toward+Vector3.UP*0.16)*body.mass*float(exposure[key])*0.026)
 sound_event.emit("blast_hurt",bodies[closest_part].global_position,clampf(severity/55,0.25,1.0))
 _log("Взрывная волна %.0f%% · открытых зон %d · %s" % [severity,exposure.size(),region_name(closest_part)])
 _update_scan_colors()
 condition_changed.emit()
 return reaction

func _log(text: String) -> void:
 injuries.push_front("%02d:%02d · %s" % [int(elapsed)/60,int(elapsed)%60,text])
 if injuries.size()>12:
  injuries.resize(12)

func step(dt: float) -> void:
 if burning:
  burning.step(dt)
  if burning.consumed: return
 elapsed += dt
 total_bleeding = body_bleeding
 for amount in organ_bleeding.values():
  total_bleeding += float(amount)
 trauma.step(dt)

 if dead:
  _update_status_label()
  pulse = 0
  oxygen = move_toward(oxygen,0,dt*9)
  blood = maxf(0,blood-total_bleeding*dt*0.15)
  _update_behavior(dt)
  return
 blood = maxf(0,blood-total_bleeding*dt)
 var lungs := (float(organ_health.lung_l)+float(organ_health.lung_r))*0.5
 var oxygen_target := clampf(lungs*1.1,0,100)*clampf(blood/55.0,0,1)
 oxygen_target *= clampf(float(organ_health.heart)/25.0,0,1)
 oxygen = lerpf(oxygen,oxygen_target,1-exp(-dt*0.35))
 pulse = clampf(72+pain*0.35+(100-blood)*0.7,0,180)*clampf(blood/25.0,0,1)
 if organ_health.heart < 25:
  pulse *= clampf(float(organ_health.heart)/25.0,0,1)
 pain = maxf(0,pain-dt*0.2)
 cardiac_time = cardiac_time+dt if organ_health.heart <= 0 else 0.0
 hypoxia_time = hypoxia_time+dt if oxygen < 10 else 0.0
 if organ_health.brain <= 0 or cardiac_time > 3 or blood < 3 or hypoxia_time > 10:
  dead = true
  unconscious = true
  pulse = 0
  _log("Жизненные показатели отсутствуют")
 elif organ_health.brain < 30 or oxygen < 30 or blood < 25:
  if not unconscious:
   unconscious = true
   _log("Потеря сознания / опоры")
 if not ragdoll and (trauma.support<=45 or trunk_health()<=35 or unconscious or dead or organ_health.spine<10 or limb_motor("shin_l")<0.3 or limb_motor("shin_r")<0.3):
  enable_ragdoll()
 _update_status_label()
 _update_behavior(dt)

func display_name() -> String:
 return "%s #%d" % ["ZOMBIE" if is_zombie_body else "JOHN",number]

func _update_status_label() -> void:
 var critical := condition()=="Критическое" or (is_zombie_body and unconscious)
 name_label.text = display_name()+(" · OFFLINE" if dead else (" · CRITICAL" if critical else ""))
 name_label.modulate = Color("ee9983") if dead or critical else Color("74dbc6")

func _update_behavior(dt: float) -> void:
 name_label.global_position = bodies.head.global_position+Vector3.UP*0.38
 if not behavior_enabled:
  return
 last_muscle_work = 0
 guard_time = maxf(0,guard_time-dt)
 flinch_time = maxf(0,flinch_time-dt)
 var protecting := guard_time>0 or (ragdoll and pain>8 and not injured_part.is_empty())
 reaction_blend = move_toward(reaction_blend,1.0 if protecting else 0.0,dt/0.12)
 breathing_rate = 14+pain*0.16+maxf(0,90-blood)*0.16+maxf(0,90-oxygen)*0.12
 var reserve := clampf((blood-25)/50,0,1)*clampf((oxygen-30)/50,0,1)
 var tone_goal := reaction_blend*reserve*clampf(pain/18,0,1)*(1-exertion*0.65)
 muscle_tone = move_toward(muscle_tone,tone_goal,dt*3)
 struggle_phase += dt*(1.7+pain*0.006)
 exertion = clampf(exertion+dt*(muscle_tone*0.0035-0.0008),0,1)
 if dead:
  muscle_tone = 0
  behavior = "Нет реакции; жизненные показатели отсутствуют"
  return
 if unconscious:
  muscle_tone = 0
  behavior = "Без сознания; на внешние воздействия не реагирует"
  return
 if ragdoll:
  if muscle_tone>0.01:
   behavior = "Напряжён; корчится и держится за "+("левую ногу" if injured_part.ends_with("_l") else "правую ногу") if leg_guard else "Напряжён; сгибается и прикрывает повреждение"
   if reserve<0.55: behavior = "Слабеет; с трудом прикрывает рану"
   _hold_wound(dt)
   _struggle(dt)
  else: behavior = "Лежит; движения ослаблены" if (shots_received+fragment_hits+blast_hits+cut_hits+int(heat_damage))>0 else "Лежит; потерял равновесие"
  return
 if is_zombie_body: return # The arena owns the standing animation.
 var lean := 0.0
 if flinch_time>0:
  behavior = "Вздрагивает и отшатывается"
  lean = -sin(flinch_time/0.18*PI)*0.14
  walk_speed = 0
 elif guard_time>0:
  walk_speed = 0
  lean = 0.12
  behavior = "Сгибается и прикрывает корпус" if injured_part in ["torso","chest","pelvis"] else ("Держится за голову" if injured_part == "head" else ("Бережёт раненую ногу" if leg_guard else "Держится за раненую руку"))
 else:
  action_time -= dt
  if walk_speed>0:
   var delta := walk_goal-position
   delta.y = 0
   var direction := delta.normalized()
   for other in neighbors:
    if other == self or not is_instance_valid(other):
     continue
    var separation: Vector3 = position-other.position
    separation.y = 0
    if separation.length()<1.2 and separation.length()>0.05:
     direction += separation.normalized()*(1.2-separation.length())*1.5
   if is_instance_valid(observer):
    var away := position-observer.global_position
    away.y = 0
    if away.length()<1.2:
     direction += away.normalized()*2.0
   if delta.length()<0.25 or action_time<=0:
    walk_speed = 0
    action_time = walk_rng.randf_range(1.3,3.5)
   else:
    direction = direction.normalized()
    if _path_blocked(direction):
     walk_speed = 0.0
     action_time = walk_rng.randf_range(0.8,1.4)
    position += direction*walk_speed*dt
    position.x = clampf(position.x,wander_bounds.position.x,wander_bounds.end.x)
    position.z = clampf(position.z,wander_bounds.position.y,wander_bounds.end.y)
    rotation.y = lerp_angle(rotation.y,atan2(direction.x,direction.z),1-exp(-dt*3))
   behavior = "Медленно ходит; бережёт раненое место" if walk_speed==0.38 else ("Бежит" if walk_speed>WALK_PACE else "Ходит по комнате")
  elif action_time<=0:
   walk_goal = Vector3(walk_rng.randf_range(wander_bounds.position.x+0.5,wander_bounds.end.x-0.5),position.y,walk_rng.randf_range(wander_bounds.position.y+0.5,wander_bounds.end.y-0.5))
   var injured := (shots_received+fragment_hits+blast_hits+cut_hits+int(heat_damage))>0
   walk_speed = 0.38 if injured else (RUN_PACE if walk_rng.randf()<0.3 else WALK_PACE)
   action_time = walk_rng.randf_range(4,8)
   behavior = "Начинает идти"
  else:
   behavior = "Стоит и осматривается"
 if walk_speed>0:
  walk_phase += dt*walk_speed*8.5
 muscle_time += dt
 if muscle_time>0.2 and (not _feet_near_floor() or bodies.torso.global_basis.y.dot(Vector3.UP)<0.25):
  balance_lost = true
  enable_ragdoll()
  return
 _pose_live(lean,dt)

func _path_blocked(direction: Vector3) -> bool:
 var ahead := direction*0.45
 var side := direction.cross(Vector3.UP)*0.25
 for offset in [-side,Vector3.ZERO,side]:
  var start: Vector3 = global_position+Vector3.UP*0.58+offset
  var query := PhysicsRayQueryParameters3D.create(start,start+ahead,1)
  if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return true
 return false

func _feet_near_floor() -> bool:
 for foot in ["foot_l","foot_r"]:
  var p: Vector3 = bodies[foot].global_position
  var query := PhysicsRayQueryParameters3D.create(p+Vector3.UP*0.04,p+Vector3.DOWN*0.32,17)
  if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
   return true
 return false

func _pose_live(lean: float,dt: float,kinematic := false) -> void:
 var moving := walk_speed>0 and guard_time<=0
 var phase := sin(walk_phase) if moving else 0.0
 var rotations: Dictionary = {}
 rotations.torso = Vector3(lean,0,sin(elapsed*1.4)*0.012)
 rotations.pelvis = Vector3(-lean*0.35,0,0)
 rotations.thigh_l = Vector3(phase*0.42,0,0)
 rotations.thigh_r = Vector3(-phase*0.42,0,0)
 rotations.shin_l = Vector3(maxf(0,-phase)*0.48,0,0)
 rotations.shin_r = Vector3(maxf(0,phase)*0.48,0,0)
 rotations.arm_l = Vector3(-phase*0.28,0,-0.06)
 rotations.arm_r = Vector3(phase*0.28,0,0.06)
 rotations.forearm_l = Vector3(-0.12,0,0)
 rotations.forearm_r = Vector3(-0.12,0,0)
 if is_player:
  rotations.head = Vector3(-clampf(player_look_pitch,-0.40,0.40),0,0)
  rotations.thigh_l.x -= player_crouch*0.65
  rotations.thigh_r.x -= player_crouch*0.65
  rotations.shin_l.x += player_crouch*1.20
  rotations.shin_r.x += player_crouch*1.20
 if is_instance_valid(observer):
  var local_observer := to_local(observer.global_position)
  rotations.head = Vector3(-0.03,clampf(atan2(local_observer.x,local_observer.z),-0.55,0.55)* (0.35 if moving else 1.0),0)
 var poses: Dictionary = {}
 var order := ["torso","pelvis","head","arm_l","forearm_l","hand_l","arm_r","forearm_r","hand_r","thigh_l","shin_l","foot_l","thigh_r","shin_r","foot_r"]
 if segments.has("chest"):
  order.insert(2,"chest")
  order.insert(3,"neck")
  rotations.chest = Vector3(lean*0.22,sin(walk_phase)*0.036 if moving else 0.0,0)
  rotations.neck = Vector3(-lean*0.18,0,0)
 var bob := absf(phase)*0.024 if moving else sin(elapsed*2.1)*0.004
 if not is_player:
  bob = _apply_gait(rotations,bob,dt)
 for key in order:
  var spec: Dictionary = segments[key]
  var basis := Basis.from_euler(rotations.get(key,Vector3.ZERO))
  if spec.parent == "":
   poses[key] = Transform3D(basis,spec.pos+Vector3.UP*bob)
  else:
   var parent_pose: Transform3D = poses[spec.parent]
   poses[key] = _joint_aligned_pose(key,parent_pose,parent_pose.basis*basis)
 if is_player and kinematic:
  var aim := Vector3(0,1.43-player_crouch*0.20+sin(player_look_pitch)*0.42,0.08+cos(player_look_pitch)*0.42)
  aim += Vector3(player_swing_blend*0.12,-player_swing_blend*0.04,player_swing_blend*0.17)
  if player_blade_active:
   _arm_pose(poses,"l",player_blade_hand)
   poses.hand_l.basis = player_blade_basis
   _arm_pose(poses,"r",Vector3(0.28,0.97,0.12))
  else:
   _arm_pose(poses,"r",(aim+Vector3(-0.10,-0.04+sin(player_look_pitch)*player_support_reach,cos(player_look_pitch)*player_support_reach)).lerp(player_ads_support,player_aim_blend))
   _arm_pose(poses,"l",(aim+Vector3(-0.17,0,0)).lerp(player_ads_hand,player_aim_blend))
 elif guard_time>0:
  var target := to_local(_wound_target())
  var rest := poses.duplicate()
  if injured_part in ["torso","chest","pelvis"]:
   _arm_pose(poses,"l",target+Vector3(-0.08,0,0))
   _arm_pose(poses,"r",target+Vector3(0.08,0,0))
  else:
   _arm_pose(poses,"r" if injured_part.ends_with("_l") else "l",target)
  var weight := reaction_blend*reaction_blend*(3.0-2.0*reaction_blend)
  for key in ["arm_l","arm_r","forearm_l","forearm_r","hand_l","hand_r"]:
   poses[key] = rest[key].interpolate_with(poses[key],weight)
 var lowest := 1.0
 for foot in ["foot_l","foot_r"]:
  var pose: Transform3D = poses[foot]
  var sz: Vector3 = segments[foot].size*0.5
  var radius := absf(pose.basis.x.y)*sz.x+absf(pose.basis.y.y)*sz.y+absf(pose.basis.z.y)*sz.z
  lowest = minf(lowest,pose.origin.y-radius)
 var lift := -lowest if kinematic else maxf(-0.12*gait_weight,-lowest)
 for key in order:
  var pose: Transform3D = poses[key]
  pose.origin.y += lift
  if kinematic:
   bodies[key].global_transform = global_transform*pose
  else: _drive_body(key,global_transform*pose,dt)

func _clip_value(clip: Array,index: int) -> float:
 var frame := gait_phase*clip.size()
 var current := int(frame)%clip.size()
 return lerpf(clip[current][index],clip[(current+1)%clip.size()][index],fposmod(frame,1.0))

func _gait_value(index: int) -> float:
 return lerpf(_clip_value(Gait.WALK,index),_clip_value(Gait.RUN,index),gait_run_mix)

func _apply_gait(rotations: Dictionary,bob: float,dt: float) -> float:
 if guard_time>0.0 or flinch_time>0.0:
  gait_weight = 0.0
  return bob
 gait_weight = move_toward(gait_weight,1.0 if walk_speed>0.0 else 0.0,dt*6.0)
 if gait_weight<=0.0: return bob
 gait_run_mix = move_toward(gait_run_mix,1.0 if walk_speed>WALK_PACE else 0.0,dt*5.0)
 var cadence := lerpf(Gait.WALK_DURATION,Gait.RUN_DURATION,gait_run_mix)
 var nominal := lerpf(WALK_PACE,RUN_PACE,gait_run_mix)
 gait_phase = fposmod(gait_phase+dt*clampf(walk_speed/nominal,0.0,1.3)/cadence,1.0)
 rotations.torso.x = lerpf(rotations.torso.x,_gait_value(0),gait_weight)
 for i in GAIT_PARTS.size():
  var key: String = GAIT_PARTS[i]
  var rotation: Vector3 = rotations.get(key,Vector3.ZERO)
  var amplitude := lerpf(0.90,0.64,gait_run_mix)
  rotation.x = lerpf(rotation.x,_gait_value(i+2)*amplitude,gait_weight)
  rotations[key] = rotation
 return lerpf(bob,_gait_value(1),gait_weight)

func _drive_body(key: String, target: Transform3D,dt: float) -> void:
 var body: RigidBody3D = bodies[key]
 var arm := key.begins_with("arm") or key.begins_with("forearm") or key.begins_with("hand")
 var previous: Transform3D = drive_targets.get(key,body.global_transform)
 # These are muscle targets only. Physical body transforms are never written.
 var tracking_speed := (3.8 if arm else 2.6)+gait_run_mix*gait_weight*2.2
 previous.origin = previous.origin.move_toward(target.origin,maxf(dt,0)*tracking_speed)
 previous.basis = previous.basis.slerp(target.basis,1-exp(-dt*(30 if arm else 22)))
 drive_targets[key] = previous
 var acceleration := (previous.origin-body.global_position)*(230.0 if arm else 150.0)-body.linear_velocity*(27.0 if arm else 23.0)
 acceleration = acceleration.limit_length(50.0 if arm else 36.0)
 var motor := limb_motor(key)
 body.apply_central_force(body.mass*(acceleration+Vector3.UP*9.8*0.92)*motor)
 _rotate_muscle(body,previous.basis,(125.0 if arm else 95.0)*motor,22.0 if arm else 19.5)

func _rotate_muscle(body: RigidBody3D, target: Basis, strength: float,damping: float) -> void:
 body.apply_torque(_muscle_torque(body,target,strength,damping))

func _muscle_torque(body: RigidBody3D,target: Basis,strength: float,damping: float) -> Vector3:
 var error := (target.get_rotation_quaternion()*body.global_basis.get_rotation_quaternion().inverse()).normalized()
 if error.w<0:
  error = -error
 var imaginary := Vector3(error.x,error.y,error.z)
 if imaginary.length_squared()<0.000001:
  return Vector3.ZERO
 var angle := 2.0*atan2(imaginary.length(),clampf(error.w,0,1))
 var angular_acc := (imaginary.normalized()*angle*strength-body.angular_velocity*damping).limit_length(100)
 var sz: Vector3 = segments[body.get_meta("part")].size
 var inertia := Vector3(sz.y*sz.y+sz.z*sz.z,sz.x*sz.x+sz.z*sz.z,sz.x*sz.x+sz.y*sz.y)*body.mass/12.0
 var torque := body.global_basis*(inertia*(body.global_basis.inverse()*angular_acc))
 return torque

func _joint_muscle(key: String,relative: Basis,strength: float,tone: float) -> void:
 var parent: RigidBody3D = bodies[segments[key].parent]
 var body: RigidBody3D = bodies[key]
 # Joint leverage includes adjacent segments, unlike a free segment's inertia.
 var leverage := 12.0 if key=="pelvis" else (4.0 if key.begins_with("thigh") or key.begins_with("shin") else 2.0)
 var limit := 120.0 if key=="pelvis" else (55.0 if key.begins_with("thigh") else (4.0 if key=="head" else 28.0))
 var torque := (_muscle_torque(body,parent.global_basis*relative,strength,12.0)*leverage).limit_length(limit)*tone
 body.apply_torque(torque)
 parent.apply_torque(-torque)
 last_muscle_work += torque.length()

func _struggle(_dt: float) -> void:
 # Bounded joint torques: no world-space pose pins while lying on the floor.
 # Asymmetric waves are a game interpretation of guarding/restlessness, not seizures.
 var p := struggle_phase
 var wave := sin(p)*0.65+sin(p*1.37+0.8)*0.35
 var effort := muscle_tone*(0.65+0.35*pow(0.5+0.5*sin(p*0.43),2))
 var side := -1.0 if injured_part.ends_with("_l") else 1.0
 _joint_muscle("pelvis",Basis.from_euler(Vector3(-0.70-0.23*wave,0.12*sin(p*0.73),side*0.14*sin(p))),180,effort)
 _joint_muscle("head",Basis.from_euler(Vector3(0.16+0.16*sin(p*0.8),0.25*sin(p*0.63),side*0.10)),32,effort*limb_motor("head"))
 if segments.has("chest"):
  _joint_muscle("chest",Basis(Vector3.RIGHT,-0.19-wave*0.06),52,effort*limb_motor("chest"))
  _joint_muscle("neck",Basis(Vector3.RIGHT,0.10+wave*0.07),35,effort*limb_motor("neck"))
 var healthy := "r" if injured_part.ends_with("_l") else "l"
 var leg_strength := limb_motor("shin_"+healthy)
 _joint_muscle("thigh_"+healthy,Basis.from_euler(Vector3(-0.36-0.26*sin(p*0.83),0,side*0.13)),45,effort*leg_strength)
 _joint_muscle("shin_"+healthy,Basis(Vector3.RIGHT,0.60+0.28*sin(p*0.83+0.4)),42,effort*leg_strength)

func _joint_aligned_pose(key: String,parent_pose: Transform3D,orientation: Basis) -> Transform3D:
 var spec: Dictionary = segments[key]
 var anchor: Vector3 = parent_pose*(spec.joint-segments[spec.parent].pos)
 return Transform3D(orientation,anchor+orientation*(spec.pos-spec.joint))

func _arm_pose(poses: Dictionary, side: String, goal: Vector3) -> void:
 var arm := "arm_"+side
 var forearm := "forearm_"+side
 var hand := "hand_"+side
 var parent: String = segments[arm].parent
 var parent_pose: Transform3D = poses[parent]
 var shoulder: Vector3 = parent_pose*(segments[arm].joint-segments[parent].pos)
 var offset := goal-shoulder
 var reach := clampf(offset.length(),0.15,0.60)
 var direction: Vector3 = offset.normalized() if offset.length_squared()>0.000001 else parent_pose.basis.z
 goal = shoulder+direction*reach
 var a := (0.32*0.32-0.30*0.30+reach*reach)/(2*reach)
 var height := sqrt(maxf(0.32*0.32-a*a,0.001))
 var front: Vector3 = -parent_pose.basis.y if is_player else parent_pose.basis.z
 var bend := front-direction*front.dot(direction)
 if bend.length_squared()<0.000001:
  bend = parent_pose.basis.y-direction*parent_pose.basis.y.dot(direction)
 bend = bend.normalized()
 var elbow := shoulder+direction*a+bend*height
 var hinge_axis := -(elbow-shoulder).cross(goal-elbow).normalized()
 if hinge_axis.length_squared()<0.1: hinge_axis = parent_pose.basis.x
 poses[arm] = _arm_segment_pose(shoulder,elbow,hinge_axis)
 poses[forearm] = _arm_segment_pose(elbow,goal,hinge_axis)
 poses[hand] = Transform3D(poses[forearm].basis,goal)

func _arm_segment_pose(start: Vector3,end: Vector3,axis: Vector3) -> Transform3D:
 if start.distance_squared_to(end)<0.000001: return Transform3D(Basis.IDENTITY,start)
 var up := (start-end).normalized()
 var right := axis-up*up.dot(axis)
 if right.length_squared()<0.000001:
  right = up.cross(Vector3.BACK if absf(up.z)<0.9 else Vector3.RIGHT)
 right = right.normalized()
 return Transform3D(Basis(right,up,right.cross(up).normalized()),(start+end)*0.5)

func _segment_pose(start: Vector3,end: Vector3) -> Transform3D:
 var up := (start-end).normalized()
 var right := up.cross(Vector3.BACK).normalized()
 if right.length_squared()<0.01:
  right = Vector3.RIGHT
 var forward := right.cross(up).normalized()
 return Transform3D(Basis(right,up,forward),(start+end)*0.5)

func _hold_injured_leg(_dt: float) -> void:
 _hold_wound(_dt)

func _wound_target() -> Vector3:
 if not wound_entries.is_empty():
  var wound: Dictionary = wound_entries.back()
  var body: RigidBody3D = bodies[wound.part]
  var normal: Vector3 = wound.normal.normalized()
  var local: Vector3 = wound.local+normal*0.085
  # Keep the palm centre outside the physical body envelope, even where the
  # rounded clay surface lies inside its conservative box collision shape.
  var half: Vector3 = segments[wound.part].size*0.5
  var center: Vector3 = segments[wound.part].get("offset",Vector3.ZERO)
  var clearance := center.dot(normal)+absf(normal.x)*half.x+absf(normal.y)*half.y+absf(normal.z)*half.z+0.08
  local += normal*maxf(0,clearance-local.dot(normal))
  return body.global_transform*local
 if bodies.has(injured_part):
  return bodies[injured_part].global_position+bodies[injured_part].global_basis.z*0.10
 return bodies.torso.global_position+bodies.torso.global_basis.z*0.22

func _hold_wound(dt: float) -> void:
 var tone := muscle_tone
 if leg_guard:
  var side := "l" if injured_part.ends_with("_l") else "r"
  var shin: RigidBody3D = bodies["shin_"+side]
  var pelvis: RigidBody3D = bodies.pelvis
  var knee_goal := pelvis.global_position+pelvis.global_basis.z*(0.30+sin(struggle_phase)*0.045)
  var knee_force := ((knee_goal-shin.global_position)*170.0-shin.linear_velocity*14.0).limit_length(115)
  var motor := limb_motor("shin_"+side)
  shin.apply_central_force(knee_force*tone*motor)
  pelvis.apply_central_force(-knee_force*tone*motor)
  _joint_muscle("thigh_"+side,Basis(Vector3.RIGHT,-1.45+sin(struggle_phase)*0.10),85,tone*motor)
  _joint_muscle("shin_"+side,Basis(Vector3.RIGHT,1.75+sin(struggle_phase+0.5)*0.10),80,tone*motor)
 var goal := _wound_target()
 goal.y = maxf(goal.y,0.10)
 for side in ["l","r"]:
  if clay_skin and clay_skin.breakage.cut_heights.has(side): continue
  var hand: RigidBody3D = bodies["hand_"+side]
  for segment in ["arm_"+side,"forearm_"+side,"hand_"+side]:
   bodies[segment].apply_central_force(Vector3.UP*bodies[segment].mass*9.8*0.85*tone*limb_motor(segment))
  var target: Vector3 = goal+bodies.torso.global_basis.x*(-0.035 if side == "l" else 0.035)
  var parent: String = segments["arm_"+side].parent
  var arm_pose := {parent:bodies[parent].global_transform}
  _arm_pose(arm_pose,side,target)
  for segment in ["arm_"+side,"forearm_"+side]:
   var segment_body: RigidBody3D = bodies[segment]
   var desired: Transform3D = arm_pose[segment]
   _rotate_muscle(segment_body,desired.basis,110*tone*limb_motor(segment),21*tone*limb_motor(segment))
   var acceleration := ((desired.origin-segment_body.global_position)*70-segment_body.linear_velocity*13).limit_length(28)
   segment_body.apply_central_force(acceleration*segment_body.mass*tone*limb_motor(segment))
  var previous: Transform3D = drive_targets.get("hand_"+side,hand.global_transform)
  previous.origin = previous.origin.move_toward(target,maxf(dt,0)*2.6)
  drive_targets["hand_"+side] = previous
  var force := ((previous.origin-hand.global_position)*150.0-hand.linear_velocity*13.0).limit_length(90)
  hand.apply_central_force(force*tone*limb_motor("hand_"+side))
  last_muscle_work += force.length()*tone*limb_motor("hand_"+side)

func enable_ragdoll() -> void:
 if ragdoll:
  return
 ragdoll = true
 ragdoll_started.emit()
 # Keep the current physical pose and velocities when balance is lost.
 bodies.torso.apply_central_impulse(Vector3(0,0,-0.4))

func condition() -> String:
 if burning and burning.consumed: return "Пепел"
 if dead:
  return "Погиб"
 if unconscious:
  return "Без сознания"
 if blood < 45 or oxygen < 55 or organ_health.heart < 35 or organ_health.brain < 40:
  return "Критическое"
 if shots_received+fragment_hits+blast_hits+cut_hits+int(heat_damage) > 0 or impacts_received>0:
  return "Ранен"
 return "Стабильное"

func organ_status(key: String) -> String:
 var health := float(organ_health[key])
 if health <= 0:
  return "функция утрачена" if key != "spine" else "разрушение; опора утрачена"
 if health < 30:
  return "тяжёлое повреждение; функция резко снижена"
 if health < 70:
  return "ранение; функция снижена"
 if health < 99:
  return "лёгкое повреждение"
 return "без повреждений"

func organ_detail(key: String) -> String:
 var h := float(organ_health[key])
 var detail := organ_status(key).capitalize()+"."
 if h < 99:
  if organ_bleeding[key] > 0.05:
   detail += "\nЕсть внутреннее кровотечение."
  match key:
   "brain": detail += "\nНарушение сознания и управления телом."
   "heart": detail += "\nПадает эффективность кровообращения."
   "lung_l","lung_r": detail += "\nСнижается насыщение крови кислородом."
   "spine": detail += "\nВозможна потеря опоры и движений."
   "spleen": detail += "\nКровопотеря может быстро ухудшать состояние."
   "bladder": detail += "\nНарушена целостность стенки мочевого пузыря."
   _: detail += "\nПовреждение тканей влияет на общее состояние."
 else:
  detail += "\nФункция сохранена; признаков травмы нет."
 return detail

static func region_name(key: String) -> String:
 return {"head":"Голова","neck":"Шея","chest":"Грудь","torso":"Живот / нижняя часть торса","pelvis":"Таз","arm_l":"Левое плечо","arm_r":"Правое плечо","forearm_l":"Левое предплечье","forearm_r":"Правое предплечье","hand_l":"Левая кисть","hand_r":"Правая кисть","thigh_l":"Левое бедро","thigh_r":"Правое бедро","shin_l":"Левая голень","shin_r":"Правая голень","foot_l":"Левая стопа","foot_r":"Правая стопа"}.get(key,"Ткани")

static func bone_size(key: String,rig := SEGMENTS) -> Vector3:
 var size: Vector3 = rig[key].size
 if key.begins_with("arm") or key.begins_with("forearm") or key.begins_with("thigh") or key.begins_with("shin"):
  return size*Vector3(0.48,0.94,0.48)
 return size*0.9

