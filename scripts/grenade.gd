class_name JohnGrenade
extends RigidBody3D

signal detonated(point: Vector3)
var fuse := 2.4
var exploded := false
var last_velocity := Vector3.ZERO
var sound_cooldown := 0.0

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
 sound_cooldown = maxf(0,sound_cooldown-state.step)
 var floor_normal := Vector3.ZERO
 for i in state.get_contact_count():
  var normal := state.get_contact_local_normal(i)
  if normal.dot(Vector3.UP)>floor_normal.dot(Vector3.UP): floor_normal = normal
  var speed := maxf(0,-last_velocity.dot(normal))
  if speed>0.8 and sound_cooldown<=0:
   sound_cooldown = 0.17
   var audio := get_tree().get_first_node_in_group("john_audio")
   if audio: audio.call_deferred("play_at","grenade_bounce",state.transform.origin,clampf(speed/5,0.3,1.0),"grenade_%d" % get_instance_id(),0.17)
 if floor_normal.y>0.55:
  var vertical := floor_normal*state.linear_velocity.dot(floor_normal)
  var slide := state.linear_velocity-vertical
  state.linear_velocity = vertical+slide*exp(-state.step*5.2)
  state.angular_velocity *= exp(-state.step*8.0)
 last_velocity = state.linear_velocity


func _ready() -> void:
 contact_monitor = true
 max_contacts_reported = 6
 mass = 0.35
 collision_layer = 8
 collision_mask = 23
 continuous_cd = true
 linear_damp = 0.18
 angular_damp = 0.45
 var physics_material := PhysicsMaterial.new()
 physics_material.bounce = 0.12
 physics_material.friction = 0.92
 physics_material.rough = true
 physics_material_override = physics_material
 var shape := CollisionShape3D.new()
 var shell := ConvexPolygonShape3D.new()
 var points := PackedVector3Array()
 # Faceted game prop with a flat base and a smaller shoulder.
 for ring in [Vector2(-0.070,0.038),Vector2(-0.050,0.050),Vector2(0.026,0.050),Vector2(0.050,0.036),Vector2(0.072,0.028)]:
  for side in 8:
   var angle := TAU*float(side)/8.0+PI/8
   points.append(Vector3(cos(angle)*ring.y,ring.x,sin(angle)*ring.y*1.04))
 shell.points = points
 shape.shape = shell
 add_child(shape)
 JohnArt.model("grenade",self,Color("81965c"))

func _physics_process(dt: float) -> void:
 if exploded:
  return
 fuse -= dt
 if fuse<=0:
  exploded = true
  detonated.emit(global_position)
  queue_free()
