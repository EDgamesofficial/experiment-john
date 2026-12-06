class_name JohnPlayerAvatar
extends Node3D

var body: JohnSubject
var health := 100.0
var knocked_down := false
var third_person := false
var hit_cooldown := 0.0
var head_nodes: Array[Node3D] = []
var arm_nodes: Array[Node3D] = []
var carried_weapon: Node3D
var weapon_tilt := 0.0
var weapon_roll := 0.0
var aim_blend := 0.0
var swing_blend := 0.0
var blade_active := false
var blade_stab := false
var blade_phase := -1.0
var fist_blend := 0.0
var aim_eye := Transform3D.IDENTITY
var sight_height := 0.12

func _ready() -> void:
 body = JohnSubject.new()
 body.is_player = true
 body.number = 0
 add_child(body)
 body.name_label.visible = false
 _find_head(body.skin_model)
 reset_at(Transform3D.IDENTITY)

func _find_head(node: Node) -> void:
 if node is Node3D and str(node.name).begins_with("PlayerHead"): head_nodes.append(node)
 if node is Node3D and str(node.name).begins_with("PlayerArms"): arm_nodes.append(node)
 for child in node.get_children(): _find_head(child)

func reset_at(character_transform: Transform3D) -> void:
 health = 100
 knocked_down = false
 hit_cooldown = 0.5
 body.spawn_transform = character_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
 body.reset_condition()
 body.behavior_enabled = false
 for part: RigidBody3D in body.bodies.values():
  part.freeze = true
  part.collision_layer = 0
  part.collision_mask = 0
  part.reset_physics_interpolation()
 set_view(third_person)

func step(dt: float) -> void:
 hit_cooldown = maxf(0,hit_cooldown-dt)
 body.step(dt)
 if body.burning.active:
  health = maxf(0,health-dt*0.9)
  if health<35 and not knocked_down: fall_over(Vector3.ZERO)
 if body.dead: health = 0
 if not knocked_down and (body.unconscious or body.dead): fall_over(Vector3.ZERO)

func pose(character_transform: Transform3D,velocity: Vector3,pitch: float,crouching: bool,dt: float) -> void:
 if knocked_down: return
 body.global_transform = character_transform*Transform3D(Basis(Vector3.UP,PI),Vector3.ZERO)
 body.walk_speed = clampf(Vector2(velocity.x,velocity.z).length()/3.2*0.65,0,1.1)
 body.walk_phase += dt*body.walk_speed*8.5
 body.player_crouch = move_toward(body.player_crouch,1 if crouching else 0,dt*5)
 body.player_look_pitch = pitch
 body.player_aim_blend = aim_blend
 body.player_swing_blend = swing_blend
 fist_blend = move_toward(fist_blend,1.0 if blade_active else 0.0,dt*9)
 for mesh in arm_nodes:
  if mesh is MeshInstance3D:
   var shape: int = mesh.find_blend_shape_by_name("KnifeFist")
   if shape>=0: mesh.set_blend_shape_value(shape,fist_blend)
 body.player_blade_active = blade_active
 var blade_motion := blade_pose(blade_phase,blade_stab)
 var grip_basis := character_transform.basis*Basis.from_euler(Vector3(pitch+blade_motion.rotation.x,blade_motion.rotation.y,blade_motion.rotation.z))
 var grip_position: Vector3 = character_transform*(Vector3(0.22,1.50-body.player_crouch*0.20,0)+Basis(Vector3.RIGHT,pitch)*(Vector3(0,0.09,-0.49)+blade_motion.offset))
 body.player_blade_hand = body.to_local(grip_position)
 body.player_blade_basis = body.global_basis.inverse()*grip_basis*Basis(Vector3.RIGHT,PI/2)
 body.player_ads_hand = body.to_local(aim_eye*Vector3(0,-sight_height-0.045,-0.30))
 body.player_ads_support = body.to_local(aim_eye*Vector3(0.035,-sight_height-0.065,-0.30-body.player_support_reach))
 body._pose_live(body.player_crouch*0.16,dt,true)
 if is_instance_valid(carried_weapon):
  carried_weapon.global_basis = grip_basis if blade_active else character_transform.basis*Basis.from_euler(Vector3(pitch+weapon_tilt,0,weapon_roll))
  carried_weapon.global_position = body.bodies.hand_l.global_position+(grip_basis*Vector3(0,0,0.015) if blade_active else Vector3(0,0.045,0))
 body._sync_skin(false)

func set_view(third: bool) -> void:
 third_person = third
 for head in head_nodes: head.visible = third or knocked_down
 for arms in arm_nodes: arms.visible = true
 if is_instance_valid(carried_weapon): carried_weapon.visible = not knocked_down

func equip(kind: String) -> void:
 blade_active = kind in ["machete","scalpel","kitchen_knife","throwing_knife"]
 body.player_support_reach = 0.28 if kind=="sniper" else (0.23 if kind in ["ak44","shotgun"] else (0.15 if kind=="physgun" else 0.025))
 if is_instance_valid(carried_weapon):
  carried_weapon.get_parent().remove_child(carried_weapon)
  carried_weapon.queue_free()
 carried_weapon = JohnArt.model(kind,body.bodies.hand_l,Color("647773"))
 carried_weapon.position = Vector3(0,-0.03,0)
 carried_weapon.rotation.y = PI
 set_view(third_person)

static func blade_pose(phase: float,stab: bool) -> Dictionary:
 if phase<0: return {"offset":Vector3.ZERO,"rotation":Vector3(0.95,0,-0.15)}
 var p := clampf(phase,0,1)
 var keys := [Vector3.ZERO,Vector3(0.10,0.04,0.09),Vector3(0.015,-0.015,-0.24),Vector3.ZERO] if stab else [Vector3.ZERO,Vector3(0.14,0.12,0.06),Vector3(-0.38,0.07,-0.10),Vector3.ZERO]
 var angles := [Vector3(0.95,0,-0.15),Vector3(0.18,0.06,-0.08),Vector3(0.02,-0.05,0.08),Vector3(0.95,0,-0.15)] if stab else [Vector3(0.95,0,-0.15),Vector3(1.25,-0.35,-0.65),Vector3(0.15,0.50,0.65),Vector3(0.95,0,-0.15)]
 var section := 0 if p<0.25 else (1 if p<0.58 else 2)
 var start: float = [0.0,0.25,0.58][section]
 var finish: float = [0.25,0.58,1.0][section]
 var weight := smoothstep(start,finish,p)
 return {"offset":keys[section].lerp(keys[section+1],weight),"rotation":angles[section].lerp(angles[section+1],weight)}

func land(speed: float,point: Vector3,velocity: Vector3,mass_factor := 1.0) -> bool:
 # Player falls are harmless; impacts from props and weapons still use impact().
 return false

func impact(part: String,speed: float,point: Vector3,velocity: Vector3,mass_factor := 1.0) -> bool:
 if hit_cooldown>0 or body.elapsed<0.4 or speed<5.5: return false
 hit_cooldown = 0.45
 var damage := clampf(pow(speed-5.5,1.35)*4.2*mass_factor,0,100)
 health = maxf(0,health-damage)
 body.receive_collision(part,speed,point)
 if health<=0: body.injure_organ("brain",100)
 elif health<35: body.unconscious = true
 if body.ragdoll or health<35: fall_over(velocity)
 return true

func zombie_strike(amount: float, direction: Vector3) -> void:
 if hit_cooldown>0.0 or knocked_down: return
 hit_cooldown = 0.42
 health = maxf(0.0,health-amount)
 if health<=0.0:
  body.injure_organ("brain",100)
  fall_over(direction*2.0)

func blast(origin: Vector3,damage: float,velocity: Vector3,radius := 0.0) -> void:
 var reaction := body.receive_blast(origin,damage,radius)
 if reaction<=0: return
 health = maxf(0,health-reaction)
 if health<=0: body.injure_organ("brain",100)
 elif health<35: body.unconscious = true
 var direction: Vector3 = (body.bodies.torso.global_position-origin).normalized()
 if body.ragdoll or health<35:
  fall_over(velocity+direction*reaction*0.06+Vector3.UP*reaction*0.02)

func fragment(part: String,entry: Vector3,direction: Vector3,damage: float) -> void:
 body.receive_shot(part,entry,direction,damage,{},true)
 health = maxf(0,health-damage*0.65)
 if health<=0: body.injure_organ("brain",100)
 elif health<35: body.unconscious = true
 if health<35 or body.ragdoll: fall_over(Vector3.ZERO)

func fall_over(velocity: Vector3) -> void:
 if knocked_down: return
 knocked_down = true
 body.behavior_enabled = true
 body.ragdoll = true
 for part: RigidBody3D in body.bodies.values():
  part.freeze = false
  part.collision_layer = 32
  part.collision_mask = 19
  part.linear_velocity = velocity
  part.previous_velocity = velocity
  part.reset_physics_interpolation()
 set_view(third_person)

func focus_point() -> Vector3:
 return body.bodies.torso.global_position+Vector3.UP*0.20
