extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
 JohnArt.static_box(room,Vector3(20,0.2,20),Vector3(0,-0.1,0),Color.GRAY)
 var john := JohnSubject.new()
 room.add_child(john)
 john.behavior_enabled = false
 var other := JohnSubject.new()
 other.position.x = 4
 room.add_child(other)
 other.behavior_enabled = false
 var skin := john.clay_skin
 var original: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX].duplicate()
 var entry := Vector3(0.16,1.24,0.16)
 var started := Time.get_ticks_usec()
 john.receive_shot("torso",entry,Vector3.FORWARD,46)
 var milliseconds := float(Time.get_ticks_usec()-started)/1000
 print("PENETRATION: vertices=",skin.deformed_vertices," depth=",skin.last_depth," duration_ms=",milliseconds)
 check(skin.dent_count==1 and skin.deformed_vertices>=6,"A shot displaces actual skin vertices instead of adding a surface bubble")
 check(skin.last_depth>0.007 and skin.last_depth<0.023,"The entry forms a measurable inward cavity")
 check(john.wounds.is_empty() and john.embedded_bullets.size()==1,"No red sphere mark is created; a projectile is retained")
 var current: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var max_offset := 0.0
 var inward := 0
 for i in current.size():
  max_offset = maxf(max_offset,current[i].distance_to(original[i]))
  if current[i].z<original[i].z-0.003: inward += 1
 check(inward>=6 and max_offset<0.086,"Surface changes go into the clay and remain bounded")
 check(other.clay_skin.arrays[0][Mesh.ARRAY_VERTEX]==original,"Wounding one John leaves another John's skin unchanged")
 check(skin.arrays[0][Mesh.ARRAY_BONES]==JohnClaySkin.segmented_arrays[0][Mesh.ARRAY_BONES] and skin.arrays[0][Mesh.ARRAY_WEIGHTS]==JohnClaySkin.segmented_arrays[0][Mesh.ARRAY_WEIGHTS],"Deformation preserves the segmented ragdoll skin weights")
 for i in 12: await process_frame
 var bullet: Node3D = john.embedded_bullets[0]
 check(bullet.position.z<john.bodies.torso.to_local(entry).z-0.02,"The projectile travels through the entry and stops below the skin")
 john.bodies.torso.rotation.y = 0.6
 var heart_point: Vector3 = john.bodies.torso.global_transform*Vector3(-0.16,0.07,0.15)
 var hit := skin.surface_hit("torso",heart_point,-john.bodies.torso.global_basis.z)
 check(not hit.is_empty(),"Skin intersection follows a rotated physical torso")
 for i in 16:
  john.receive_shot("torso",heart_point,-john.bodies.torso.global_basis.z,46)
 current = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var bounded := true
 for i in current.size():
  if not current[i].is_finite() or current[i].distance_to(original[i])>0.0851: bounded = false
 check(bounded and john.embedded_bullets.size()<=40,"Repeated shots keep the surface finite and its displacement bounded")
 john.set_scan(true)
 john.reset_condition()
 check(skin.dent_count==0 and skin.arrays[0][Mesh.ARRAY_VERTEX]==original and john.embedded_bullets.is_empty(),"Restore repairs the geometry and removes retained bullets")
 john.set_scan(false)
 var clay: StandardMaterial3D = skin.mesh_node.mesh.surface_get_material(0)
 check(clay.roughness>0.9 and clay.albedo_texture==null,"Clay skin uses a matte material without the old glossy skin texture")
 room.free()
 print("CLAY PENETRATION RESULT: ",failures," failures")
 quit(1 if failures else 0)
