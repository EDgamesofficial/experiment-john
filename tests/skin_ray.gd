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
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game.set_physics_process(false)
 var john: JohnSubject = game.selected
 john.behavior_enabled = false
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 await physics_frame
 await physics_frame
 game.camera.global_position = Vector3(0.132,1.82,-1)
 var broad: Dictionary = game._ray(Vector3.FORWARD)
 check(not broad.is_empty() and broad.collider.has_meta("john"),"The control ray crosses the conservative head collider")
 var destination: Vector3 = game._cast_shot(Vector3.FORWARD,46)
 check(john.shots_received==0 and john.embedded_bullets.is_empty() and destination.z < -10,"A ray outside the actual skin continues to the wall without a phantom injury")
 game.camera.global_position = Vector3(0.10,1.35,-1)
 destination = game._cast_shot(Vector3.FORWARD,46)
 check(john.shots_received==1 and john.embedded_bullets.size()==1 and destination.z > -4,"A ray through the actual clay skin creates one entry and one retained projectile")
 game.free()
 print("SKIN RAY RESULT: ",failures," failures")
 quit(1 if failures else 0)
