extends SceneTree
var game
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void:
 create_timer(45).timeout.connect(func(): push_error("Field test timed out"); quit(1))
 run.call_deferred()
func advance(count: int) -> void:
 for i in count: await physics_frame
func aim_at(point: Vector3) -> void:
 var delta: Vector3 = point-game.camera.global_position
 game.look_yaw = atan2(-delta.x,-delta.z)
 game.look_pitch = atan2(delta.y,Vector2(delta.x,delta.z).length())
 game.player.rotation.y = game.look_yaw
 game._update_player_camera(1)
func run() -> void:
 game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(25)
 check(JohnMapCatalog.ITEMS.size()==6 and game.sandbox.map_picker.item_count==6,"Six maps are available in both selectors")
 game._show_front()
 game.front_menu.buttons[1].pressed.emit()
 check(paused and game.front_menu.setup_root.visible,"A dedicated map button opens staged selection and pauses the world")
 var original: int = game.map_index
 game.front_menu._select_map(4)
 check(game.map_index==original and game.front_menu.selected_map==4,"Choosing a card does not replace the experiment before Launch")
 var rect := Rect2(Vector2.ZERO,game.ui.size)
 check(game.front_menu.map_buttons.all(func(b: Button): return rect.encloses(b.get_global_rect())),"All five thumbnail cards fit the viewport")
 for index in [2,3,4]:
  game._front_launch(index,3,0)
  await advance(8)
  check(game.map_index==index and game.world_root is JohnExtraMap and game.world_root.surfaces.size()>25,"A distinct collidable new map is constructed: "+JohnMapCatalog.ITEMS[index].id)
  check(game.subjects.size()==3 and game.props.size()==6,"New maps retain character and physical prop spawning")
  var supported := true
  for point in game.spawn_sites:
   var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.3,point-Vector3.UP*0.3,1)
   if game.get_world_3d().direct_space_state.intersect_ray(query).is_empty(): supported = false
  check(supported and game._within_map(game.player.position),"Player and John spawn on valid ground inside the map")
  var route: bool = await game._walk_test_route(Vector2(4,12))
  route = route and await game._walk_test_route(Vector2(4,5))
  check(route,"The main map passage is actually traversable by the player")
 game._front_launch(0,1,0)
 await advance(8)
 for index in [0,1,2,4]:
  game._equip_weapon(index)
  game._shoot()
  check(game.recoil_velocity.x>0,"A firearm shot excites camera recoil: "+JohnArsenal.ITEMS[index].id)
  await advance(5)
  check(game.recoil_offset.x>0.002 and game.camera.rotation.x>game.look_pitch,"Recoil visibly raises the camera after the shot")
  for i in 100: game._step_recoil(1.0/60)
  check(game.recoil_offset.length()<0.0001,"The damped recoil spring returns without leaving an aim offset")
 game._equip_weapon(5)
 game._shoot()
 check(game.recoil_velocity==Vector2.ZERO,"Melee does not accidentally trigger gun camera recoil")
 var john: JohnSubject = game.selected
 john.reset_condition()
 john.behavior_enabled = false
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 game.player.position = Vector3(0,0.05,-1.3)
 game.player.velocity = Vector3.ZERO
 await advance(3)
 aim_at(john.bodies.torso.global_position)
 game._equip_weapon(2)
 game.aim_rng.seed = 1212666
 for body: RigidBody3D in john.bodies.values(): body.freeze = false
 var position_before: Vector3 = john.bodies.pelvis.global_position
 game._shoot()
 check(john.last_projectile_impulse.length()>20 and john.last_projectile_impulse.length()<=34.01,"A close shotgun blast applies one moderate combined impulse")
 check(john.shot_paths.size()>0 and john.shot_paths.size()<=6,"Each landed pellet records its own bounded anatomical path")
 var near := john.last_projectile_impulse.length()
 await advance(18)
 var displacement: Vector3 = john.bodies.pelvis.global_position-position_before
 check(Vector2(displacement.x,displacement.z).length()>0.01 and Vector2(displacement.x,displacement.z).length()<1.2,"The close blast physically shifts the ragdoll a modest distance")
 game.shot_impacts = {john.get_instance_id():{"john":john,"part":"torso","point":john.bodies.torso.global_position,"direction":Vector3.FORWARD,"count":6,"distance":22.0}}
 game._apply_firearm_impacts(JohnArsenal.ITEMS[2])
 check(john.last_projectile_impulse.length()<near*0.65,"The same landed pellet count produces less push at long range")
 game._equip_weapon(0)
 check(game.recoil_offset==Vector2.ZERO and game.recoil_velocity==Vector2.ZERO,"Changing weapons clears residual camera recoil")
 john.reset_condition()
 john.receive_shot("torso",john.bodies.torso.global_position+Vector3(0.055,0.02,0.16),Vector3.FORWARD,18)
 var path: Dictionary = john.shot_paths.back()
 check(path.points.size()>=3 and path.organs.has("heart"),"A saved trajectory identifies the actual organ calculation hit")
 var saved_points: PackedVector3Array = path.points.duplicate()
 john.bodies.torso.rotation.y = 0.6
 check(john.shot_paths.back().points==saved_points,"Stored anatomical paths remain stable when the physical body moves")
 game.scanner.bind_subject(john)
 game.scanner.internal_view.refresh()
 check(game.scanner.internal_view.path_root.get_child_count()>0 and "ПОПАДАНИЯ" in game.scanner.trauma_label.text,"The 3D scanner renders trajectories and lists their destinations")
 game.scanner.internal_view.show_paths = false
 game.scanner.internal_view.refresh()
 check(not game.scanner.internal_view.path_root.visible,"The trajectory layer can be hidden independently")
 for i in 30: john.receive_shot("torso",john.bodies.torso.global_transform*Vector3(0.13,0.02,0.16),-john.bodies.torso.global_basis.z,1)
 check(john.shot_paths.size()==24,"Repeated shooting keeps only the latest 24 paths")
 john.reset_condition()
 game.scanner.internal_view.refresh()
 check(john.shot_paths.is_empty() and game.scanner.internal_view.path_root.get_child_count()==0,"Restoring John removes old trajectory geometry")
 game._restore_player()
 game.player.position = Vector3(0,14,5)
 game.player.velocity = Vector3.ZERO
 game.avatar.reset_at(game.player.global_transform)
 await advance(180)
 check(game.avatar.health==100 and game.avatar.body.impacts_received==0 and not game.avatar.knocked_down,"A high player fall causes no injury or ragdoll")
 game.avatar.hit_cooldown = 0
 check(game.avatar.impact("head",10,game.avatar.body.bodies.head.global_position,Vector3.ZERO) and game.avatar.health<100,"External physical blows still damage the human player")
 game.free()
 await process_frame
 await process_frame
 print("FIELD UPDATE RESULT: ",failures," failures")
 quit(1 if failures else 0)
