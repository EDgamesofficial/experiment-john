extends CharacterBody3D

const IDLE := &"Zombie_Idle"
const WALK := &"Zombie_Walk_Fwd"
const RUN := &"Jog_Fwd"
const ATTACK := &"Zombie_Scratch"
const MOVEMENT_LAYER := 64
const HITBOX_LAYER := 128
const WALK_SPEED := 1.10
const RUN_SPEED := 3.0

var arena: Node3D
var target: CharacterBody3D
var avatar: JohnPlayerAvatar
var health := 62.0
var runner := false
var model: Node3D
var animator: AnimationPlayer
var john_body: JohnSubject
var donor: Skeleton3D
var bone_ids := {}
var donor_space := Transform3D.IDENTITY
var skin_material: StandardMaterial3D
var base_skin_color: Color
var heat_damage := 0.0
var skin_upload_queued := false
var hurt_materials: Array[StandardMaterial3D] = []
var hurt_time := 0.0
var dead := false
var death_time := 0.0
var attack_time := 0.0
var attack_landed := false
var repath_time := 0.0
var route := PackedVector2Array()
var walk_speed := 0.0

func _ready() -> void:
 collision_layer = MOVEMENT_LAYER
 collision_mask = 1 | 4 | MOVEMENT_LAYER
 floor_snap_length = 0.25
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.30
 capsule.height = 1.78
 var collision := CollisionShape3D.new()
 collision.shape = capsule
 collision.position.y = 0.89
 add_child(collision)
 model = load("res://models/zombie.glb").instantiate()
 add_child(model)
 model.hide()
 donor = model.find_children("*","Skeleton3D",true,false)[0]
 animator = model.find_child("AnimationPlayer",true,false)
 animator.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for clip in [IDLE,WALK,RUN]:
  animator.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
 animator.get_animation(ATTACK).loop_mode = Animation.LOOP_NONE
 john_body = JohnSubject.new()
 john_body.is_zombie_body = true
 add_child(john_body)
 for part: RigidBody3D in john_body.bodies.values():
  part.collision_layer = HITBOX_LAYER
  part.set_meta("zombie",self)
 for mesh: MeshInstance3D in john_body.skin_model.find_children("*","MeshInstance3D",true,false):
  mesh.extra_cull_margin = 1.5
  for surface in mesh.mesh.get_surface_count():
   var original := mesh.get_active_material(surface) as StandardMaterial3D
   if original==null: continue
   var material := original.duplicate() as StandardMaterial3D
   var tint := Color("8caa83") if not runner else Color("b8a486")
   material.albedo_color *= tint
   material.emission_enabled = true
   material.emission = Color("ff7557")
   material.emission_energy_multiplier = 0.0
   if mesh.skin and surface==0:
    skin_material = material
    base_skin_color = material.albedo_color
    material.vertex_color_use_as_albedo = true
   mesh.set_surface_override_material(surface,material)
   hurt_materials.append(material)
 _play(IDLE,1.0)
 _pose_john(0.0)

func _bone_position(key: String) -> Vector3:
 if not bone_ids.has(key): bone_ids[key] = donor.find_bone(key)
 return donor_space*donor.get_bone_global_pose(bone_ids[key]).origin

func _direction(first: String,second: String) -> Vector3:
 return (_bone_position(second)-_bone_position(first)).normalized()

func _segment_pose(poses: Dictionary,key: String,orientation: Basis) -> void:
 var spec: Dictionary = JohnSubject.SEGMENTS[key]
 var parent: Transform3D = poses[spec.parent]
 var basis := orientation
 var limits := JohnJoints.limits(key)
 if not limits.is_empty():
  var relative := (parent.basis.inverse()*basis).get_euler()
  basis = parent.basis*Basis.from_euler(relative.clamp(limits[0],limits[1]))
 var joint: Vector3 = parent*(spec.joint-JohnSubject.SEGMENTS[spec.parent].pos)
 poses[key] = Transform3D(basis,joint+basis*(spec.pos-spec.joint))

func _orient(direction: Vector3) -> Basis:
 return Basis(Quaternion(Vector3.DOWN,direction))

func _pose_john(delta: float) -> void:
 animator.advance(delta)
 donor.force_update_all_bone_transforms()
 john_body.skin_model.global_transform = global_transform
 donor_space = global_transform.affine_inverse()*donor.global_transform
 var torso := Basis(Quaternion(Vector3.UP,_direction("pelvis","spine_03")))
 var poses := {"torso":Transform3D(torso,JohnSubject.SEGMENTS.torso.pos)}
 _segment_pose(poses,"pelvis",torso)
 _segment_pose(poses,"head",torso)
 for side in ["l","r"]:
  var source := "_r" if side=="l" else "_l"
  var upper_arm := _direction("upperarm"+source,"lowerarm"+source)
  if attack_time<=0.0: upper_arm.x *= 0.43
  var arm := _orient(upper_arm.normalized())
  var elbow := _orient(_direction("lowerarm"+source,"hand"+source))
  var thigh := _orient(_direction("thigh"+source,"calf"+source))
  var calf := _orient(_direction("calf"+source,"foot"+source))
  var toe := _direction("ball"+source,"ball_leaf"+source)
  _segment_pose(poses,"arm_"+side,arm)
  _segment_pose(poses,"forearm_"+side,elbow)
  var forearm: Transform3D = poses["forearm_"+side]
  _segment_pose(poses,"hand_"+side,forearm.basis)
  _segment_pose(poses,"thigh_"+side,thigh)
  _segment_pose(poses,"shin_"+side,calf)
  _segment_pose(poses,"foot_"+side,Basis(Quaternion(Vector3.BACK,toe)))
 var bottom := INF
 for side in ["l","r"]:
  var key: String = "foot_"+side
  var foot: Transform3D = poses[key]
  var half: Vector3 = JohnSubject.SEGMENTS[key].size*0.5
  var radius := absf(foot.basis.x.y)*half.x+absf(foot.basis.y.y)*half.y+absf(foot.basis.z.y)*half.z
  bottom = minf(bottom,foot.origin.y-radius)
 for key in poses:
  var pose: Transform3D = poses[key]
  pose.origin.y -= bottom
  john_body.bodies[key].global_transform = global_transform*pose

func _play(clip: StringName, rate: float) -> void:
 if animator.current_animation != clip:
  animator.play(clip,0.20)
 animator.speed_scale = rate

func center() -> Vector3:
 return global_position+Vector3.UP*0.94

func _prepare_skin() -> JohnClaySkin:
 if john_body.clay_skin==null:
  john_body.trauma = JohnTrauma.new()
  john_body.trauma.subject = john_body
  john_body.add_child(john_body.trauma)
  john_body.trauma.set_process(false)
  john_body.clay_skin = JohnClaySkin.new()
  john_body.clay_skin.setup(john_body)
  john_body.clay_skin.reset()
 return john_body.clay_skin

func _queue_skin_update(skin: JohnClaySkin) -> void:
 if skin_upload_queued: return
 skin_upload_queued = true
 skin.begin_batch()
 _finish_skin_update.call_deferred()

func _finish_skin_update() -> void:
 skin_upload_queued = false
 john_body.clay_skin.end_batch()

func bullet_hit(part: String,entry: Vector3,direction: Vector3,amount: float,profile: Dictionary = {}) -> Dictionary:
 if dead: return {}
 var skin := _prepare_skin()
 var hit := skin.surface_hit(part,entry,direction)
 if hit.is_empty(): return {}
 _queue_skin_update(skin)
 hit = skin.penetrate(part,entry,direction,amount,hit,false,profile)
 take_damage(amount,direction)
 return hit

func blade_hit(part: String,entry: Vector3,direction: Vector3,amount: float,stroke: Vector3,stab: bool,profile: Dictionary = {}) -> void:
 if dead: return
 var skin := _prepare_skin()
 _queue_skin_update(skin)
 var wound := skin.slash(part,entry,direction,amount,stroke,stab,profile)
 if not wound.is_empty(): take_damage(amount,direction)

func blast_hit(origin: Vector3,amount: float) -> void:
 if dead: return
 var skin := _prepare_skin()
 _queue_skin_update(skin)
 for part in ["torso","pelvis","thigh_l","thigh_r"]:
  var point: Vector3 = john_body.bodies[part].global_position
  var direction := (point-origin).normalized()
  var hit := skin.surface_hit(part,point-direction*0.13,direction)
  if not hit.is_empty(): skin.paint_blast(hit,amount,0.085)
 take_damage(amount,center()-origin)

func burn(amount: float) -> void:
 if dead: return
 heat_damage += amount
 if skin_material: skin_material.albedo_color = base_skin_color.lerp(Color("292323"),clampf(heat_damage/52.0,0.0,0.86))
 take_damage(amount)

func take_damage(amount: float,direction := Vector3.ZERO) -> void:
 if dead: return
 health -= amount
 hurt_time = 0.15
 if health>0.0: return
 dead = true
 collision_layer = 0
 collision_mask = 0
 var momentum := velocity
 velocity = Vector3.ZERO
 death_time = 7.0
 animator.stop()
 john_body.ragdoll = true
 for part: RigidBody3D in john_body.bodies.values():
  part.collision_layer = 32
  part.collision_mask = 1
  part.freeze = false
  part.linear_velocity = momentum.limit_length(3.5)+direction.normalized()*1.3
 john_body.bodies.torso.apply_central_impulse(Vector3.UP*14.0)
 john_body.bodies.torso.apply_torque_impulse(global_basis.x*10.0)

func _physics_process(delta: float) -> void:
 hurt_time = move_toward(hurt_time,0.0,delta)
 for material in hurt_materials:
  material.emission_energy_multiplier = hurt_time*2.5
 if dead:
  john_body.skin_model.global_position = john_body.bodies.torso.global_position-Vector3.UP*0.90
  death_time -= delta
  if death_time<=0.0: queue_free()
  return
 if arena.suspended: return
 if avatar.knocked_down:
  _play(IDLE,1.0)
  _pose_john(delta)
  return
 var target_offset := target.global_position-global_position
 var distance := Vector2(target_offset.x,target_offset.z).length()
 var can_hit: bool = distance<1.42 and absf(target_offset.y)<0.9 and arena.clear_line(center(),target.global_position+Vector3.UP)
 if attack_time<=0.0 and can_hit:
  attack_time = maxf(0.8,animator.get_animation(ATTACK).length)
  attack_landed = false
  _play(ATTACK,1.0)
 var heading := Vector3.ZERO
 var speed := 0.0
 if attack_time>0.0:
  heading = Vector3(target_offset.x,0,target_offset.z).normalized()
  attack_time = move_toward(attack_time,0.0,delta)
  if not attack_landed and attack_time<=animator.get_animation(ATTACK).length*0.57:
   attack_landed = true
   if can_hit: avatar.zombie_strike(12.0 if runner else 9.0,heading)
 else:
  repath_time -= delta
  if repath_time<=0.0:
   repath_time = 0.30
   route = arena.path_between(global_position,target.global_position)
  var here := Vector2(global_position.x,global_position.z)
  while not route.is_empty() and route[0].distance_to(here)<0.28:
   route.remove_at(0)
  if not route.is_empty():
   var next := (route[0]-here).normalized()
   heading = Vector3(next.x,0,next.y)
   speed = RUN_SPEED if runner and distance>2.35 else WALK_SPEED
 if heading.length_squared()>0.01:
  # The visual rig is aligned with +Z.
  rotation.y = lerp_angle(rotation.y,atan2(heading.x,heading.z),1.0-exp(-delta*10.0))
 var step := Vector3(velocity.x,0,velocity.z).move_toward(heading*speed,delta*11.0)
 velocity = Vector3(step.x,maxf(velocity.y-delta*16.0,-12.0),step.z)
 var before := global_position
 move_and_slide()
 var traveled := Vector2(global_position.x-before.x,global_position.z-before.z).length()/delta
 walk_speed = lerpf(walk_speed,traveled,1.0-exp(-delta*12.0))
 if attack_time>0.0:
  _pose_john(delta)
  return
 if walk_speed>1.8: _play(RUN,clampf(walk_speed/RUN_SPEED,0.7,1.25))
 elif walk_speed>0.12: _play(WALK,clampf(walk_speed/WALK_SPEED,0.30,1.5))
 else: _play(IDLE,1.0)
 _pose_john(delta)


