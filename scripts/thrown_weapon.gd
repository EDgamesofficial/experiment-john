class_name JohnThrownWeapon
extends RigidBody3D

const Zombie = preload("res://scripts/zombie.gd")

signal impact(projectile: JohnThrownWeapon,hit: Dictionary)
var kind := "throwing_knife"
var age := 0.0
var previous_position := Vector3.ZERO
var flight_velocity := Vector3.ZERO
var landed := false
var impact_pending := false
var owner_rid: RID
var skipped_surfaces: Array[RID] = []
func _ready() -> void:
 mass = 0.18 if kind=="throwing_knife" else 0.40
 collision_layer = 8
 collision_mask = 19 | Zombie.DAMAGE_LAYERS
 continuous_cd = true
 contact_monitor = true
 max_contacts_reported = 3
 var collision := CollisionShape3D.new()
 var sphere := SphereShape3D.new()
 sphere.radius = 0.025 if kind=="throwing_knife" else 0.065
 collision.shape = sphere
 add_child(collision)
 JohnArt.model(kind,self,Color.WHITE)
 body_entered.connect(_body_entered)
func arm(point: Vector3,velocity: Vector3,ignored: RID) -> void:
 global_position = point
 previous_position = point
 linear_velocity = velocity
 flight_velocity = velocity
 owner_rid = ignored
 _face_velocity()
 if kind=="molotov": angular_velocity = Vector3(2.7,0.8,0.4)
func _face_velocity() -> void:
 if flight_velocity.length_squared()>0.01:
  var up := Vector3.RIGHT if absf(flight_velocity.normalized().dot(Vector3.UP))>0.98 else Vector3.UP
  global_basis = Basis.looking_at(flight_velocity.normalized(),up)
func _physics_process(dt: float) -> void:
 age += dt
 if age>12: queue_free(); return
 if landed or impact_pending: return
 flight_velocity = linear_velocity if linear_velocity.length()>0.2 else flight_velocity
 if kind=="throwing_knife": _face_velocity()
 if previous_position.distance_squared_to(global_position)>0.000001:
  var query := PhysicsRayQueryParameters3D.create(previous_position,global_position,19 | Zombie.DAMAGE_LAYERS)
  var excluded: Array[RID] = [get_rid(),owner_rid]
  excluded.append_array(skipped_surfaces)
  query.exclude = excluded
  var hit := get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty(): _schedule_impact(hit)
 previous_position = global_position
func _body_entered(body: Node) -> void:
 if landed or impact_pending: return
 _schedule_impact({"collider":body,"position":global_position,"normal":-flight_velocity.normalized()})
func _schedule_impact(hit: Dictionary) -> void:
 impact_pending = true
 _resolve_impact.call_deferred(hit)
func _resolve_impact(hit: Dictionary) -> void:
 if landed or is_queued_for_deletion(): return
 if not is_instance_valid(hit.collider): impact_pending = false; return
 if kind=="throwing_knife" and hit.collider.has_meta("john"):
  var john: JohnSubject = hit.collider.get_meta("john")
  var skin_hit := john.clay_skin.surface_hit(hit.collider.get_meta("part"),hit.position,flight_velocity.normalized())
  if skin_hit.is_empty():
   add_collision_exception_with(hit.collider)
   skipped_surfaces.append(hit.collider.get_rid())
   previous_position = global_position
   linear_velocity = flight_velocity
   impact_pending = false
   return
  hit.position = skin_hit.point
  hit.skin_hit = skin_hit
 landed = true
 freeze = true
 collision_layer = 0
 collision_mask = 0
 impact.emit(self,hit)
