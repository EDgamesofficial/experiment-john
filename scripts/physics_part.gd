class_name JohnPhysicsPart
extends RigidBody3D

var previous_velocity := Vector3.ZERO
var impact_cooldown := 0.0
var sound_cooldown := 0.0

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
 sound_cooldown = maxf(0,sound_cooldown-state.step)
 impact_cooldown = maxf(0,impact_cooldown-state.step)
 if impact_cooldown<=0 and has_meta("john"):
  for i in state.get_contact_count():
   var other: Object = state.get_contact_collider_object(i)
   if other==null or (other.has_meta("john") and other.get_meta("john")==get_meta("john")): continue
   var normal := state.transform.basis*state.get_contact_local_normal(i)
   var other_velocity := state.get_contact_collider_velocity_at_position(i)
   var speed := maxf(0,-(previous_velocity-other_velocity).dot(normal))
   if speed>1.1 and sound_cooldown<=0:
    sound_cooldown = 0.3
    get_meta("john").call_deferred("receive_contact_sound",speed,state.get_contact_local_position(i))
   if speed>4.5:
    impact_cooldown = 0.55
    var point := state.get_contact_local_position(i)
    get_meta("john").call_deferred("receive_collision",String(get_meta("part")),speed,point)
    break
 previous_velocity = state.linear_velocity
