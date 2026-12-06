extends SceneTree

func _initialize() -> void:
 verify.call_deferred()

func start_walk(john: JohnSubject, speed: float, goal: Vector3) -> void:
 john.walk_goal = goal
 john.walk_speed = speed
 john.action_time = 4.0

func verify() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 var john: JohnSubject = game.selected
 john.action_time = 100.0
 for frame in 28: await physics_frame
 start_walk(john,JohnSubject.WALK_PACE,Vector3(4.5,0,-3))
 for frame in 65: await physics_frame
 var walks := john.position.x>0.8 and john.gait_weight>0.9 and not john.ragdoll
 print("John walks: ",walks," displacement=",john.position.x)
 start_walk(john,JohnSubject.RUN_PACE,Vector3(-5,0,-3))
 for frame in 70: await physics_frame
 var runs := john.position.x<-1.5 and john.gait_run_mix>0.9 and not john.ragdoll
 print("John runs: ",runs," position=",john.position," ragdoll=",john.ragdoll," balance=",john.balance_lost," gait=",john.gait_run_mix," foot=",john.bodies.foot_l.position," tissue=",john.injuries)
 john.guard_time = 2.0
 for frame in 10: await physics_frame
 var protects := john.gait_weight==0.0 and john.walk_speed==0.0
 print("Guard overrides locomotion: ",protects)
 john.enable_ragdoll()
 for frame in 15: await physics_frame
 var physical: bool = john.ragdoll and not john.bodies.torso.freeze
 print("Ragdoll stays physical: ",physical)
 game.free()
 await process_frame
 await process_frame
 quit(0 if walks and runs and protects and physical else 1)


