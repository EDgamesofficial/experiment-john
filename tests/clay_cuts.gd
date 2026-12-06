extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var room := Node3D.new()
 root.add_child(room)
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
 var stroke := Vector3(1,0.35,0).normalized()
 john.receive_cut("torso",entry,Vector3.FORWARD,29,0.12,stroke)
 var current: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var minimum := INF
 var maximum := -INF
 var deepest := 0.0
 var lips := 0
 var count := 0
 for i in current.size():
  if current[i].distance_to(original[i])<0.00001: continue
  count += 1
  minimum = minf(minimum,original[i].dot(stroke))
  maximum = maxf(maximum,original[i].dot(stroke))
  deepest = maxf(deepest,original[i].z-current[i].z)
  if current[i].z>original[i].z+0.0002: lips += 1
 print("CUT: vertices=",count," length=",maximum-minimum," depth=",deepest," lips=",lips)
 check(skin.cut_count==1 and count>=8,"A blade changes the actual skin mesh")
 check(maximum-minimum>0.12,"The incision is elongated rather than a round bullet dent")
 check(deepest>0.012 and deepest<0.04,"The groove has measurable inward depth")
 check(lips>0,"Both sides include raised clay lips")
 check(john.wounds.is_empty() and john.embedded_bullets.is_empty(),"No overlay cylinder, PNG decal or bullet is used for the cut")
 check(other.clay_skin.arrays[0][Mesh.ARRAY_VERTEX]==original,"Other subjects keep their own unchanged skin")
 check(skin.arrays[0][Mesh.ARRAY_BONES]==JohnClaySkin.segmented_arrays[0][Mesh.ARRAY_BONES] and skin.arrays[0][Mesh.ARRAY_WEIGHTS]==JohnClaySkin.segmented_arrays[0][Mesh.ARRAY_WEIGHTS],"Cuts preserve ragdoll skin weights")
 var wound: Dictionary = john.wound_entries[0]
 var transforms := skin.bone_transforms()
 var point := skin.posed_vertex(wound.indices[0],transforms,{})
 john.bodies.torso.rotation.y = 0.45
 transforms = skin.bone_transforms()
 check(skin.posed_vertex(wound.indices[0],transforms,{}).distance_to(point)>0.02,"The cut follows the moving physical torso")
 for i in 20: skin.slash("torso",john.bodies.torso.global_transform*Vector3(0.16,0.01,0.16),-john.bodies.torso.global_basis.z,29)
 current = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var bounded := true
 for i in current.size():
  if not current[i].is_finite() or current[i].distance_to(original[i])>0.0851: bounded = false
 check(bounded,"Repeated cuts keep skin finite and deformation bounded")
 john.reset_condition()
 check(skin.cut_count==0 and skin.arrays[0][Mesh.ARRAY_VERTEX]==original,"Restoring John repairs the incision geometry")
 room.free()
 await process_frame
 print("CLAY CUT RESULT: ",failures," failures")
 quit(1 if failures else 0)
