extends SceneTree

var failures := 0

func _initialize() -> void:
 call_deferred("run")

func check(condition: bool,label: String) -> void:
 if condition: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func hit_part(john: JohnSubject,y: float) -> String:
 var start := john.global_position+Vector3(0,y,2)
 var query := PhysicsRayQueryParameters3D.create(start,start+Vector3.FORWARD*4.0,2)
 var hit := john.get_world_3d().direct_space_state.intersect_ray(query)
 return hit.collider.get_meta("part","") if not hit.is_empty() else ""

func run() -> void:
 var john := JohnSubject.new()
 root.add_child(john)
 john.behavior_enabled = false
 await physics_frame
 await physics_frame
 check(john.bodies.size()==17 and john.joints.size()==16 and john.skin_bones.size()==17,"John uses seventeen bodies and skin bindings")
 check(hit_part(john,1.53)=="neck" and hit_part(john,1.36)=="chest" and hit_part(john,1.11)=="torso","Chest, abdomen, and neck have distinct ray targets")
 check(john.organ_nodes.heart.get_parent()==john.bodies.chest and john.organ_nodes.stomach.get_parent()==john.bodies.torso,"Chest and abdominal organs follow separate bodies")
 var skin := john.clay_skin
 var bones: PackedInt32Array = skin.arrays[0][Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = skin.arrays[0][Mesh.ARRAY_WEIGHTS]
 var total := {"chest":0.0,"neck":0.0}
 for i in range(0,weights.size(),4):
  for j in 4:
   var name := str(skin.mesh_node.skin.get_bind_name(bones[i+j]))
   if total.has(name): total[name] += weights[i+j]
 check(total.chest>1.0 and total.neck>1.0,"Both added bodies drive vertices in the visible skin")
 var viewer := JohnInternalView.new()
 viewer.subject = john
 root.add_child(viewer)
 var blood: Array[float] = []
 john.blood_event.connect(func(_point: Vector3,_direction: Vector3,amount: float): blood.append(amount))
 var entry: Vector3 = john.bodies.shin_l.global_position+Vector3.BACK*0.08
 john.receive_shot("shin_l",entry,Vector3.FORWARD,36,{},false,0)
 viewer.refresh()
 check(john.bone_displays.shin_l.stage==1 and viewer.bone_displays.shin_l.stage==1,"A concentrated hit displays a crack in both X-ray views")
 john.receive_shot("shin_l",entry,Vector3.FORWARD,28,{},false,0)
 viewer.refresh()
 check(john.bone_displays.shin_l.stage==2 and viewer.bone_displays.shin_l.stage==2,"A second hit exposes the separated bone ends")
 john.receive_shot("shin_l",entry,Vector3.FORWARD,32,{},false,0)
 viewer.refresh()
 check(viewer.bone_displays.shin_l.stage==3 and viewer.bone_displays.shin_l.fracture.get_child_count()==4,"Accumulated damage reveals several bone fragments")
 check(john.ragdoll and john.limb_motor("foot_l")<0.2 and john.limb_motor("foot_r")>0.85,"The injured leg loses support and the opposite leg keeps its strength")
 check(blood.size()==3 and blood[0]>blood[1],"Hit strength scales the spray")
 john.reset_condition()
 viewer.refresh()
 check(john.bone_displays.shin_l.stage==0 and viewer.bone_displays.shin_l.stage==0 and john.limb_motor("foot_l")==1.0,"Restore clears fractures and restores support")
 john._damage_bone("shin_l",90)
 john._update_scan_colors()
 check(john.bone_displays.shin_l.stage==2,"Fracture rendering can be recreated immediately after a reset")
 var player := JohnSubject.new()
 player.is_player = true
 root.add_child(player)
 var zombie := JohnSubject.new()
 zombie.is_zombie_body = true
 root.add_child(zombie)
 check(player.bodies.size()==15 and zombie.bodies.size()==15 and zombie.skin_bones.size()==15,"Player and zombie rigs retain the existing mappings")
 print("SEGMENTED JOHN RESULT: %d failures" % failures)
 quit(int(failures>0))
