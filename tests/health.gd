extends SceneTree

var failures := 0
var subjects: Array[JohnSubject] = []

func check(value: bool, message: String) -> void:
 if value:
  print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)

func make_john() -> JohnSubject:
 var john := JohnSubject.new()
 john.number = subjects.size()+1
 root.add_child(john)
 john.behavior_enabled = false
 subjects.append(john)
 return john

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var john := make_john()
 check(john.condition()=="Стабильное" and john.blood==100 and john.organ_health.size()==12,"John starts healthy with twelve internal structures")
 var healthy_blood := john.blood
 for i in 600:
  john.step(1.0/60)
 check(john.blood==healthy_blood and john.oxygen>99,"Healthy subject stays stable over time")
 var hits := john.trace_organs(Vector3(0.055,1.26,0.4),Vector3(0.055,1.26,-0.4))
 check(hits.any(func(hit: Dictionary): return hit.key=="heart"),"A trajectory through the heart is detected")
 check(john.trace_organs(Vector3(1,1.26,0.4),Vector3(1,1.26,-0.4)).is_empty(),"An off-body trajectory misses every organ")
 var names := john.receive_shot("torso",Vector3(0.055,1.26,0.14),Vector3.FORWARD)
 check("Сердце" in names and john.organ_health.heart<100,"A chest hit damages the intersected heart")
 check(john.organ_health.brain==100 and john.organ_health.liver==100,"Unintersected organs keep their health")
 john.step(1.0)
 check(john.blood<100 and john.total_bleeding>0,"Injuries cause blood loss over time")
 check("поврежден" in john.organ_status("heart") or "ранение" in john.organ_status("heart"),"Organ report describes damage")
 var head := make_john()
 head.receive_shot("head",Vector3(0,1.73,0.13),Vector3.FORWARD)
 head.step(0.1)
 check(head.organ_health.brain<30 and head.unconscious and head.ragdoll,"Severe brain injury causes unconsciousness and ragdoll")
 var leg := make_john()
 for i in 2:
  leg.receive_shot("shin_l",Vector3(-0.12,0.25,0.09),Vector3.FORWARD)
 leg.step(0.1)
 check(leg.ragdoll and not leg.dead and leg.organ_health.heart==100,"Broken leg collapses without directly damaging the heart")
 var heart := make_john()
 heart.injure_organ("heart",100)
 for i in 240:
  heart.step(1.0/60)
 check(heart.dead and heart.pulse==0,"Destroyed heart eventually stops vital signs")
 var lungs := make_john()
 lungs.injure_organ("lung_l",100)
 lungs.injure_organ("lung_r",100)
 for i in 1800:
  lungs.step(1.0/60)
 check(lungs.oxygen<10 and lungs.unconscious and lungs.dead,"Loss of both lungs lowers oxygen and ends life signs")
 john.set_scan(true)
 check(john.organ_nodes.heart.visible and john.scan_enabled,"X-ray reveals internal organs")
 john.set_scan(false)
 check(not john.organ_nodes.heart.visible,"Turning off X-ray hides internal organs")
 head.reset_condition()
 check(not head.dead and not head.ragdoll and not head.unconscious and head.blood==100 and head.organ_health.brain==100,"Restore repairs organs, vitals, consciousness and ragdoll state")
 check(not head.bodies.head.freeze and head.bodies.head.position.distance_to(JohnSubject.SEGMENTS.head.pos)<0.001,"Restore returns dynamic body parts to their initial positions")
 for i in 30:
  john.injure_organ("stomach",0.1)
 check(john.injuries.size()<=12,"Event history remains bounded")
 # Organ intersections follow the same moving body transform used by ragdoll.
 john.bodies.torso.rotation.y = 0.8
 var heart_pos: Vector3 = john.bodies.torso.global_transform*(JohnSubject.ORGAN_SPECS.heart.pos-JohnSubject.SEGMENTS.torso.pos)
 check(john.organ_segment_hit(heart_pos+Vector3(0,0,0.4),heart_pos-Vector3(0,0,0.4),"heart")>=0,"Organ hit detection follows rotated body parts")
 for node in subjects:
  node.free()
 print("HEALTH RESULT: ",failures," failures")
 quit(1 if failures else 0)
