extends SceneTree
var game
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func advance(count: int) -> void:
 for i in count: await physics_frame
func _initialize() -> void:
 create_timer(30).timeout.connect(func(): push_error("Knife/spill test timed out"); quit(1))
 run.call_deferred()
func reset_target() -> void:
 game.selected.reset_condition()
 game.selected.behavior_enabled = false
 for body: RigidBody3D in game.selected.bodies.values(): body.freeze = true
func aim_target() -> void:
 var delta: Vector3 = game.selected.bodies.torso.global_position-game.camera.global_position
 game.look_yaw = atan2(-delta.x,-delta.z)
 game.look_pitch = atan2(delta.y,Vector2(delta.x,delta.z).length())
 game.player.rotation.y = game.look_yaw
 game._update_player_camera(1)
func run() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(25)
 game.game_started = true
 for index in [5,6,7,9]:
  reset_target()
  game._equip_weapon(index)
  game.player.position = Vector3(0,0.05,-2.05)
  game.player.velocity = Vector3.ZERO
  await advance(18)
  aim_target()
  check(game.avatar.blade_active and game.avatar.fist_blend>0.95,"A closed single-hand grip is enabled: "+JohnArsenal.ITEMS[index].id)
  var shape_ready := false
  for mesh in game.avatar.arm_nodes:
   if mesh is MeshInstance3D:
    var shape: int = mesh.find_blend_shape_by_name("KnifeFist")
    if shape>=0: shape_ready = mesh.get_blend_shape_value(shape)>0.95
  check(shape_ready,"The imported Blender fist morph is actually applied")
  var left: Vector3 = game.avatar.body.bodies.hand_l.global_position
  var right: Vector3 = game.avatar.body.bodies.hand_r.global_position
  check(left.distance_to(right)>0.25,"The off hand stays away from the knife grip")
  var ammo: int = game.magazine
  game._shoot()
  await advance(3)
  check(game.selected.cut_hits==0 and not game.melee_stab,"LMB starts a slash before damage is applied")
  await advance(15)
  check(game.selected.cut_hits==1 and game.magazine==ammo,"The slash lands once without consuming knives")
  reset_target()
  game.cooldown = 0
  game._secondary_action()
  await advance(3)
  check(game.selected.cut_hits==0 and game.melee_stab and not game.aim_requested,"RMB starts a thrust instead of firearm aim")
  await advance(13)
  check(game.selected.cut_hits==1 and game.magazine==ammo,"The delayed thrust also lands exactly once")
 var slash := JohnPlayerAvatar.blade_pose(0.58,false)
 var stab := JohnPlayerAvatar.blade_pose(0.58,true)
 check(slash.offset.x < -0.35 and stab.offset.z < -0.20,"Slash travels across the body; thrust extends forward")
 var smooth := true
 var old := JohnPlayerAvatar.blade_pose(0,false)
 for i in range(1,101):
  var pose := JohnPlayerAvatar.blade_pose(float(i)/100,false)
  if pose.offset.distance_to(old.offset)>0.04: smooth = false
  old = pose
 check(smooth,"The swing path has no teleporting hand steps")
 game._equip_weapon(0)
 await advance(18)
 check(not game.avatar.blade_active and game.avatar.fist_blend<0.05,"Switching to a firearm restores the normal hand pose")
 game.player.position = Vector3(7,0.05,5)
 var fire: JohnFirePatch = game._ignite(Vector3(2,0,1),Vector3(3,-2,0))
 check(fire.cells.size()>5 and fire.cells.size()<=25,"A broken bottle creates a bounded irregular surface footprint")
 var delays := 0
 for cell in fire.cells:
  if cell.delay>0.05: delays += 1
 check(delays>3,"Outer patches ignite after the central impact rather than appearing together")
 fire.age = 1
 check(fire.exposes(fire.global_position+Vector3.UP*0.7),"Only the burning footprint causes contact heat")
 check(not fire.exposes(fire.global_position+Vector3(2.6,0.7,0)),"Heat is absent outside the spill")
 var supported := true
 for cell in fire.cells:
  var point: Vector3 = fire.to_global(cell.point)
  var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.1,point-Vector3.UP*0.1,17)
  if game.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): supported = false
 check(supported and is_instance_valid(fire.smoke),"Flames follow solid ground and include smoke")
 var wall := JohnArt.static_box(game,Vector3(0.15,3,5),Vector3(4,1.4,0),Color.GRAY)
 await advance(3)
 fire = game._ignite(Vector3(3.5,0,0),Vector3(5,0,0))
 var confined := true
 for cell in fire.cells:
  if fire.to_global(cell.point).x>3.93: confined = false
 fire.age = 1
 check(confined and not fire.exposes(Vector3(4.2,0.7,0)),"Walls stop both the spreading footprint and heat")
 var platform := JohnArt.static_box(game,Vector3(1,0.2,1),Vector3(6,2,0),Color.GRAY)
 await advance(3)
 fire = game._ignite(Vector3(6,2.2,0))
 var on_top := true
 for cell in fire.cells:
  var point: Vector3 = fire.to_global(cell.point)
  if point.y<2 or absf(point.x-6)+float(cell.radius)>0.54 or absf(point.z)+float(cell.radius)>0.54: on_top = false
 check(on_top and not fire.cells.is_empty(),"A spill on a small platform stays on top instead of floating over its edge")
 var unsupported: JohnFirePatch = game._ignite(Vector3(7,9,0))
 check(unsupported.cells.is_empty(),"An unsupported impact cannot create a floating fire carpet")
 if game.mobile:
  game._equip_weapon(7)
  await advance(2)
  var finger := InputEventScreenTouch.new()
  finger.index = 42
  finger.pressed = true
  finger.position = game.aim_button.get_global_rect().get_center()
  game._input(finger)
  check(game.melee_stab and game.aim_button.text=="УКОЛ","The phone's secondary button performs a thrust")
 wall.queue_free()
 platform.queue_free()
 game.free()
 await process_frame
 await process_frame
 print("KNIFE/SPILL RESULT: ",failures," failures")
 quit(1 if failures else 0)
