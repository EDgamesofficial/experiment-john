extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func hold(actor: JohnSubject) -> void:
 actor.behavior_enabled = false
 for part: RigidBody3D in actor.bodies.values(): part.freeze = true
func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(20,0.2,20),Vector3(0,-0.1,0),Color.GRAY)
 var actor := JohnSubject.new()
 room.add_child(actor)
 hold(actor)
 actor.receive_shot("torso",Vector3(0.19,1.28,0.15),Vector3.FORWARD,32)
 check(not actor.ragdoll,"One ordinary torso hit can leave John guarding while standing")
 actor.receive_shot("torso",Vector3(-0.19,1.28,0.15),Vector3.FORWARD,32)
 check(actor.ragdoll and not actor.unconscious and actor.trauma.support<=45,"Two rifle-strength chest hits remove support immediately without requiring unconsciousness")
 for part: RigidBody3D in actor.bodies.values(): part.freeze = false
 for i in 150:
  actor.step(1.0/60)
  await physics_frame
 check(actor.bodies.torso.global_position.y<0.85,"A wounded John physically falls to the floor after the second chest hit")
 actor.reset_condition()
 hold(actor)
 var drips: Array[Vector3] = []
 actor.drip_event.connect(func(point: Vector3,_amount: float): drips.append(point))
 actor.receive_shot("torso",Vector3(0.18,1.27,0.15),Vector3.FORWARD,15)
 actor.receive_shot("torso",Vector3(-0.18,1.19,0.15),Vector3.FORWARD,15)
 for i in 125:
  actor.step(1.0/60)
  await physics_frame
 check(actor.trauma.flows.size()==2 and actor.trauma.flows.all(func(n: CPUParticles3D): return n.emitting),"Multiple wounds have persistent small drop emitters")
 check(actor.trauma.ribbon.mesh.get_surface_count()==1 and actor.trauma.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size()==48,"Two tapered skin rivulets are rendered from their wound entries")
 check(drips.size()>=2 and drips[0].distance_to(drips[1])>0.15,"Floor drips alternate between wounds rather than using only the last wound")
 var wound: Dictionary = actor.wound_entries.back()
 var old_point := actor.trauma.wound_point(wound)
 actor.bodies.torso.rotation.y = 0.6
 actor.step(1.0/60)
 var new_point := actor.trauma.wound_point(wound)
 var ribbon_vertices: PackedVector3Array = actor.trauma.ribbon.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var ribbon_start := (ribbon_vertices[0]+ribbon_vertices[1])*0.5
 check(new_point.distance_to(old_point)>0.02 and ribbon_start.distance_to(new_point)<0.01,"A wound and its rivulet follow the actual deformed skin during torso rotation")
 actor.reset_condition()
 hold(actor)
 var head: RigidBody3D = actor.bodies.head
 var vertices: PackedVector3Array = actor.clay_skin.arrays[0][Mesh.ARRAY_VERTEX]
 var chin_index := 0
 var chin_distance := INF
 for i in vertices.size():
  var distance := vertices[i].distance_squared_to(Vector3(0,1.58,0.10))
  if distance<chin_distance:
   chin_distance = distance
   chin_index = i
 var closed_chin := actor.clay_skin.posed_vertex(chin_index,actor.clay_skin.bone_transforms(),{})
 actor.receive_shot("head",head.global_transform*Vector3(0,-0.09,0.13),-head.global_basis.z,46)
 check(actor.trauma.jaw_health<=60 and actor.trauma.report().contains("перелом"),"A localized lower-face hit records a jaw fracture")
 check(actor.organ_health.brain==100 and actor.trauma.eye_health.l==100 and actor.trauma.eye_health.r==100,"A jaw hit does not automatically damage the eyes or brain")
 actor.step(0.1)
 check(actor.clay_skin.jaw_bone>=0 and actor.clay_skin.mesh_node.skin.get_bind_count()==18 and actor.trauma.jaw_angle>0 and actor.trauma.jaw_angle<=0.34,"Jaw injury drives a separate bounded lower-jaw bone with no detached parts")
 for i in 90: actor.step(1.0/60)
 actor._sync_skin(false)
 actor.trauma._process(0)
 var open_chin := actor.clay_skin.posed_vertex(chin_index,actor.clay_skin.bone_transforms(),{})
 check(open_chin.y<closed_chin.y-0.012 and open_chin.distance_to(closed_chin)<0.07,"The actual weighted chin lowers visibly while staying connected")
 check(actor.trauma.mouth.visible,"A simple dark mouth opening follows the jaw reaction")
 actor.reset_condition()
 hold(actor)
 actor.receive_shot("head",head.global_transform*Vector3(-0.051,0.044,0.14),-head.global_basis.z,20)
 check(actor.trauma.eye_health.l<100 and actor.trauma.eye_health.r==100 and actor.trauma.jaw_health==100,"A localized eye hit affects the matching eye")
 var eye_colors: PackedColorArray = actor.clay_skin.arrays[1][Mesh.ARRAY_COLOR]
 check(actor.trauma.eye_redness>0 and eye_colors[0]!=Color.WHITE,"Head impacts visibly tint the existing eye whites")
 var other := JohnSubject.new()
 other.position.x = 4
 room.add_child(other)
 check(other.clay_skin.arrays[1][Mesh.ARRAY_COLOR][0]==Color.WHITE,"Eye changes are independent for each John")
 actor.reset_condition()
 hold(actor)
 var hit := actor.clay_skin.surface_hit("torso",Vector3(0.19,1.25,0.15),Vector3.FORWARD)
 actor.clay_skin.begin_batch()
 for i in 1000: actor.receive_shot("torso",Vector3(0.19,1.25,0.15),Vector3.FORWARD,1.0,hit)
 actor.clay_skin.end_batch()
 actor.step(1.0/60)
 check(actor.ragdoll and actor.trauma.support==0,"A thousand low-power hits cannot leave a standing invulnerable torso")
 check(actor.wound_entries.size()<=20 and actor.embedded_bullets.size()<=40 and actor.trauma.flows.size()<=5,"Repeated damage keeps wound records, retained projectiles and flow emitters bounded")
 actor.dead = true
 for i in 300: actor.step(1.0/60)
 check(actor.trauma.flows.all(func(n: CPUParticles3D): return not n.emitting),"Flow fades after loss of circulation instead of running indefinitely")
 actor.reset_condition()
 check(actor.trauma.support==100 and actor.trauma.jaw_health==100 and actor.trauma.eye_health.l==100 and actor.trauma.flows.is_empty() and actor.trauma.jaw_angle==0,"Restore repairs support, facial trauma, geometry and wound flows")
 check(actor.clay_skin.arrays[1][Mesh.ARRAY_COLOR][0]==Color.WHITE,"Restore also removes eye redness")
 room.free()
 await process_frame
 print("WOUNDS AND COLLAPSE RESULT: ",failures," failures")
 quit(1 if failures else 0)
