class_name JohnFragmentation
extends RefCounted

const Zombie = preload("res://scripts/zombie.gd")

# Stylized gameplay sampling, not a real grenade's fragment count or ballistics.
# Every sample is a ray: walls and physical objects stop it before a character.
static func scatter(game: Node3D,origin: Vector3) -> int:
 var directions: Array[Vector3] = []
 for i in 32:
  var y := 1.0-2.0*(float(i)+0.5)/32.0
  var r := sqrt(1-y*y)
  var angle := float(i)*2.399963
  directions.append(Vector3(cos(angle)*r,y,sin(angle)*r))
 var actors: Array = game._inspectable_subjects()
 actors.append(game.avatar.body)
 # Add body-sized coverage samples. They still use the same obstructed ray cast.
 for actor: JohnSubject in actors:
  if actor.bodies.torso.global_position.distance_to(origin)>6: continue
  var upper := "chest" if actor.bodies.has("chest") else "torso"
  for part in [upper,"pelvis","thigh_l","thigh_r","arm_l","arm_r"]:
   var aim: Vector3 = actor.bodies[part].global_position
   if part==upper: aim += actor.bodies[part].global_basis*Vector3(0.07,0.06,0)
   if part=="pelvis": aim += actor.bodies.pelvis.global_basis*Vector3(-0.08,0,0)
   directions.append((aim-origin).normalized())
  directions.append((actor.bodies.torso.global_transform*Vector3(-0.10,-0.06,0)-origin).normalized())
 var impacts := 0
 for direction in directions:
  if trace(game,origin,direction): impacts += 1
 return impacts

static func trace(game: Node3D,origin: Vector3,direction: Vector3) -> bool:
 var excluded: Array[RID] = []
 if direction.is_zero_approx(): return false
 var end := origin+direction*6.0
 for attempt in 18:
  var query := PhysicsRayQueryParameters3D.create(origin,end,23 | Zombie.DAMAGE_LAYERS)
  query.exclude = excluded
  var hit := game.get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty(): return false
  var collider: Object = hit.collider
  var actor: JohnSubject
  var part := "torso"
  if collider==game.player:
   actor = game.avatar.body
   var height: float = hit.position.y-game.player.global_position.y
   part = "head" if height>1.5 else ("torso" if height>1.0 else ("pelvis" if height>0.75 else "thigh_l"))
  elif collider.has_meta("john"):
   actor = collider.get_meta("john")
   part = collider.get_meta("part")
  if actor:
   var skin_hit := actor.clay_skin.surface_hit(part,hit.position,direction) if actor.clay_skin else {}
   if actor.clay_skin and skin_hit.is_empty():
    excluded.append(collider.get_rid())
    continue
   var entry: Vector3 = skin_hit.point if not skin_hit.is_empty() else hit.position
   if not skin_hit.is_empty():
    var cover := PhysicsRayQueryParameters3D.create(origin,entry,17)
    cover.hit_from_inside = true
    if not game.get_world_3d().direct_space_state.intersect_ray(cover).is_empty(): return false
   var damage := lerpf(24,10,clampf(origin.distance_to(entry)/6.0,0,1))
   if actor.is_player:
    game.avatar.fragment(part,entry,direction,damage)
    if game.avatar.knocked_down: game._player_downed()
   else:
    actor.receive_shot(part,entry,direction,damage,skin_hit,true,1.8,JohnArsenal.IMPACTS.grenade)
   spark(game,entry,-direction)
   return true
  if collider is RigidBody3D:
   collider.apply_impulse(direction*0.55,hit.position-collider.global_position)
  # Small neutral metal / stone chips, not persistent rays through obstacles.
  if is_instance_valid(game.audio): game.audio.play_at("hit_metal" if collider is RigidBody3D else "hit_stone",hit.position,0.35,"fragment_impact",0.12)
  spark(game,hit.position,hit.normal)
  return false
 return false

static func spark(game: Node3D,point: Vector3,normal: Vector3) -> void:
 var chip := JohnArt.box(game,Vector3(0.012,0.018,0.008),point,Color("bfaf8c"))
 var tween := game.create_tween()
 tween.tween_property(chip,"position",point+normal*0.12+Vector3.UP*0.05,0.12)
 tween.parallel().tween_property(chip,"scale",Vector3.ONE*0.1,0.16)
 tween.tween_callback(chip.queue_free)
