extends SceneTree

var failures := 0

func _initialize() -> void: run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func wait_ticks(count: int) -> void:
 for i in count: await physics_frame

func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._front_launch(0,1,0)
 game.set_physics_process(false)
 await wait_ticks(4)
 var john: JohnSubject = game.selected
 john.spawn_transform = Transform3D.IDENTITY
 john.behavior_enabled = false
 hold(john)
 var origin := Vector3(0,1.34,1.2)
 var cover := JohnArt.static_box(game.world_root,Vector3(1.3,0.30,0.14),Vector3(0,1.34,0.53),Color.GRAY)
 await wait_ticks(3)
 var reaction := john.receive_blast(origin,100,4.5)
 check(reaction>0 and john.limb_health.thigh_l<100 and john.limb_health.head<100,"Parts outside partial cover still receive the blast")
 check(john.limb_health.chest==100 and john.organ_health.heart==100 and john.organ_health.lung_l==100,"The covered chest and its organs stay protected")
 cover.queue_free()
 hold(john)
 var wall := JohnArt.static_box(game.world_root,Vector3(2.4,2.4,0.2),Vector3(0,1.2,0.52),Color.GRAY)
 await wait_ticks(3)
 check(john.receive_blast(origin,100,4.5)==0 and john.blast_hits==0 and not john.ragdoll,"Fully blocked pressure does not injure or knock John down")
 check(not JohnFragmentation.trace(game,origin,Vector3.FORWARD),"A solid wall also stops fragments")
 wall.queue_free()
 hold(john)
 await wait_ticks(3)
 var edge := john.receive_blast(Vector3(0,1.34,4.02),100,4.5)
 check(edge>0 and edge<15 and not john.ragdoll,"Weak pressure at the outer edge causes a reaction without forcing ragdoll")
 hold(john)
 await wait_ticks(3)
 game._explode_grenade(Vector3(0,0.30,0.92))
 check(john.fragment_hits>0 and john.blast_hits==1 and john.ragdoll,"An open nearby explosion applies separate pressure and fragment damage")
 var burst: Node = game.combat_effects.find_child("GrenadeBurst",false,false)
 check(is_instance_valid(burst) and burst.find_child("GroundWave",false,false)!=null,"A ground explosion produces a short expanding wave effect")
 game._clear_effects()
 check(game.combat_effects.get_child_count()==0,"Reset and map cleanup remove transient effects")
 game.free()
 await process_frame
 print("GRENADE EXPOSURE RESULT: %d failures" % failures)
 quit(int(failures>0))

func hold(john: JohnSubject) -> void:
 john.reset_condition()
 for part: RigidBody3D in john.bodies.values(): part.freeze = true
