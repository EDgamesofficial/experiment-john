extends SceneTree

func _initialize() -> void:
 verify.call_deferred()

func path(game, points: Array, name: String) -> bool:
 game.player.position = points[0]+Vector3.UP*0.08
 game.player.velocity = Vector3.ZERO
 game.player.reset_physics_interpolation()
 for i in 12: await physics_frame
 for i in range(1,points.size()):
  var target: Vector3 = points[i]
  for frame in 900:
   var offset: Vector3 = target-game.player.position
   var horizontal := Vector2(offset.x,offset.z)
   if horizontal.length()<0.18: break
   game.movement = horizontal.normalized()
   await physics_frame
  game.movement = Vector2.ZERO
  for frame in 16: await physics_frame
  var position: Vector3 = game.player.position
  if position.distance_to(target)>0.42 or not game.player.is_on_floor():
   print("FAIL: ",name," target=",target," actual=",position)
   return false
 print("PASS: ",name)
 return true

func verify() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 var cases := [
  [1,"yard slide", [Vector3(13,0,-1),Vector3(13,4.1,-14.8),Vector3(13,0,-0.8)]],
  [1,"yard tower stairs", [Vector3(-15,0,3.9),Vector3(-15,4.5,-5.8),Vector3(-11,4.5,-5.8),Vector3(-11,9,3.8),Vector3(-7,9,3.8),Vector3(-7,14,-6.7),Vector3(-5,14,-9.5)]],
  [2,"warehouse both ramps", [Vector3(16.7,0,2.1),Vector3(16.7,3.12,-16),Vector3(-16.7,3.12,-16),Vector3(-16.7,0,2.1)]],
  [3,"quarry two terrace levels", [Vector3(11,0,10.5),Vector3(11,3,-2.1),Vector3(11,6,-16),Vector3(11,3,-4)]],
  [3,"quarry bridge", [Vector3(-11,0,10.5),Vector3(-11,3,-4),Vector3(11,3,-4),Vector3(11,0,10.5)]],
  [4,"sector two ramps and bridge", [Vector3(4.5,0,2),Vector3(4.5,3.2,-17),Vector3(-4.5,3.2,-17),Vector3(-4.5,0,2)]]
 ]
 var passed := true
 for entry in cases:
  game._switch_map(entry[0])
  for john in game.subjects: john.behavior_enabled = false
  for frame in 12: await physics_frame
  passed = (await path(game,entry[2],entry[1])) and passed
 game.free()
 await process_frame
 await process_frame
 quit(0 if passed else 1)
