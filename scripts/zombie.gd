extends CharacterBody3D

const IDLE := &"Zombie_Idle"
const WALK := &"Zombie_Walk_Fwd"
const RUN := &"Jog_Fwd"
const ATTACK := &"Zombie_Scratch"
const MOVEMENT_LAYER := 64
const HITBOX_LAYER := 128
const RAGDOLL_LAYER := 32
const DAMAGE_LAYERS := HITBOX_LAYER | RAGDOLL_LAYER
const WALK_SPEED := 1.10
const RUN_SPEED := 3.0

var arena: Node3D
var target: CharacterBody3D
var avatar: JohnPlayerAvatar
var number := 1
var runner := false
var model: Node3D
var animator: AnimationPlayer
var john_body: JohnSubject
var donor: Skeleton3D
var bone_ids := {}
var donor_space := Transform3D.IDENTITY
var dead: bool:
 get: return is_instance_valid(john_body) and john_body.dead
var death_time := 0.0
var attack_time := 0.0
var attack_landed := false
var repath_time := 0.0
var route := PackedVector2Array()
var walk_speed := 0.0

func _ready() -> void:
 collision_layer = MOVEMENT_LAYER
 collision_mask = 1 | 4 | 16 | MOVEMENT_LAYER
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
 john_body.number = number
 add_child(john_body)
 john_body.ragdoll_started.connect(_release_animation)
 for part: RigidBody3D in john_body.bodies.values():
  part.collision_layer = HITBOX_LAYER
  part.collision_mask = 0
  part.freeze = true
 john_body.clay_skin.base_color *= Color("b8a486") if runner else Color("8caa83")
 john_body.clay_skin.set_burn_tint(0.0)
 for mesh: MeshInstance3D in john_body.skin_model.find_children("*","MeshInstance3D",true,false):
  mesh.extra_cull_margin = 1.5
 _play(IDLE,1.0)
 _pose_john(0.0)

func _bone_position(key: String) -> Vector3:
 if not bone_ids.has(key): bone_ids[key] = donor.find_bone(key)
 return donor_space*donor.get_bone_global_pose(bone_ids[key]).origin

func _direction(first: String,second: String) -> Vector3:
 return (_bone_position(second)-_bone_position(first)).normalized()

func _segment_pose(poses: Dictionary,key: String,orientation: Basis) -> void:
 var spec: Dictionary = john_body.segments[key]
 var parent: Transform3D = poses[spec.parent]
 var basis := orientation
 var limits := JohnJoints.limits(key)
 if not limits.is_empty():
  var relative := (parent.basis.inverse()*basis).get_euler()
  basis = parent.basis*Basis.from_euler(relative.clamp(limits[0],limits[1]))
 var joint: Vector3 = parent*(spec.joint-john_body.segments[spec.parent].pos)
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
 _segment_pose(poses,"chest",torso)
 _segment_pose(poses,"neck",torso)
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

func _release_animation() -> void:
 collision_layer = 0
 collision_mask = 0
 animator.stop()
 for part: RigidBody3D in john_body.bodies.values():
  if part.collision_layer==0: continue
  part.collision_layer = RAGDOLL_LAYER
  part.collision_mask = 1 | 16
  part.freeze = false
  part.linear_velocity = velocity.limit_length(12.0)
  part.previous_velocity = part.linear_velocity
 velocity = Vector3.ZERO

func _register_movement_impact(incoming: Vector3) -> void:
 var speed := 4.5
 var strongest: KinematicCollision3D
 for i in get_slide_collision_count():
  var contact := get_slide_collision(i)
  var other_velocity := contact.get_collider_velocity()
  var other := contact.get_collider()
  if other is JohnSandboxProp and other.previous_velocity.length_squared()>other_velocity.length_squared():
   other_velocity = other.previous_velocity
  var impact_speed := -(incoming-other_velocity).dot(contact.get_normal())
  if impact_speed>speed:
   speed = impact_speed
   strongest = contact
 if not strongest: return
 _pose_john(0.0)
 var point := strongest.get_position()
 var height := point.y-global_position.y
 var part := "head" if height>1.5 else ("chest" if height>1.12 else ("pelvis" if height>0.72 else "shin_l"))
 if strongest.get_normal().y>0.55:
  part = "shin_l" if john_body.bodies.foot_l.global_position.y<=john_body.bodies.foot_r.global_position.y else "shin_r"
 john_body.receive_collision(part,speed,point)

func _physics_process(delta: float) -> void:
 if arena.suspended: return
 john_body.step(delta)
 if john_body.ragdoll or dead:
  john_body.skin_model.global_position = john_body.bodies.torso.global_position-Vector3.UP*1.24
  if dead:
   death_time += delta
   if death_time>=15.0: queue_free()
  return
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
  john_body.behavior = "Атакует"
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
 var leg_motor: float = minf(john_body.limb_motor("shin_l"),john_body.limb_motor("shin_r"))
 speed *= clampf(leg_motor,0.3,1.0)
 if john_body.flinch_time>0.08: speed *= 0.30
 if heading.length_squared()>0.01:
  # The visual rig is aligned with +Z.
  rotation.y = lerp_angle(rotation.y,atan2(heading.x,heading.z),1.0-exp(-delta*10.0))
 var step := Vector3(velocity.x,0,velocity.z).move_toward(heading*speed,delta*11.0)
 velocity = Vector3(step.x,maxf(velocity.y-delta*16.0,-25.0),step.z)
 var before := global_position
 var incoming := velocity
 move_and_slide()
 _register_movement_impact(incoming)
 if john_body.ragdoll: return
 var traveled := Vector2(global_position.x-before.x,global_position.z-before.z).length()/delta
 walk_speed = lerpf(walk_speed,traveled,1.0-exp(-delta*12.0))
 if attack_time>0.0:
  _pose_john(delta)
  return
 john_body.behavior = "Хромает" if leg_motor<0.7 else ("Преследует" if walk_speed>0.12 else "Стоит")
 if walk_speed>1.8: _play(RUN,clampf(walk_speed/RUN_SPEED,0.7,1.25))
 elif walk_speed>0.12: _play(WALK,clampf(walk_speed/WALK_SPEED,0.30,1.5))
 else: _play(IDLE,1.0)
 _pose_john(delta)
