extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func advance(count: int) -> void:
 for i in count: await physics_frame
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await advance(45)
 var avatar: JohnPlayerAvatar = game.avatar
 check(avatar.body.skin_skeleton!=null and avatar.body.skin_bones.size()==15 and avatar.body.clay_skin==null,"Player has a dressed human model, fifteen bone bindings and natural skin")
 check(avatar.head_nodes.size()>0 and avatar.head_nodes.all(func(n: Node3D): return not n.visible),"First-person view hides only the player's own head")
 check(avatar.arm_nodes.size()>0 and avatar.arm_nodes.all(func(n: Node3D): return n.visible) and not game.weapon_visual.visible,"First-person view shows the real arms and one shared weapon")
 check(avatar.body.bodies.values().all(func(b: RigidBody3D): return b.freeze and b.collision_layer==0),"Standing body animation uses the character capsule without duplicate physical collisions")
 game._toggle_player_view()
 await advance(15)
 check(game.camera.top_level and game.camera.global_position.distance_to(game.player.global_position)>2 and avatar.head_nodes.all(func(n: Node3D): return n.visible),"Third-person view shows the whole human and moves the camera behind the player")
 game.movement = Vector2(0,-1)
 await advance(45)
 game.movement = Vector2.ZERO
 var pelvis: Vector3 = avatar.body.bodies.pelvis.global_position
 check(Vector2(pelvis.x-game.player.position.x,pelvis.z-game.player.position.z).length()<0.15,"Visible human body follows player movement")
 var npc: JohnSubject = game.selected
 game._open_player_scan()
 check(game.scanner.subject==avatar.body and game.scanner.picker.get_item_text(0).contains("Игрок"),"Own scanner displays the player rather than replacing the selected John")
 game._set_menu("")
 check(game.selected==npc,"Closing the own scanner preserves the selected John")
 game._restore_player()
 game.player.position = Vector3(0,4.1,5)
 avatar.reset_at(game.player.global_transform)
 await advance(180)
 print("PLAYER FALL: hp=",avatar.health," down=",avatar.knocked_down," condition=",avatar.body.condition())
 check(avatar.health==100 and avatar.body.impacts_received==0,"Landing after a four-metre player fall is harmless")
 check(not avatar.knocked_down and game.player.collision_layer==4 and avatar.body.bodies.values().all(func(b: RigidBody3D): return b.freeze),"A harmless landing keeps normal character control")
 check(game.camera.top_level and avatar.head_nodes.all(func(n: Node3D): return n.visible),"Third-person view remains available after a harmless fall")
 game._restore_player()
 await advance(45)
 check(avatar.health==100 and not avatar.knocked_down and game.player.collision_layer==4,"Restore repairs player health and returns normal movement")
 var weight = game._make_prop("weight",avatar.body.bodies.head.global_position+Vector3.UP*5)
 await advance(120)
 check(avatar.health<100 and avatar.knocked_down,"A falling heavy physical object can injure and knock down the player")
 weight.queue_free()
 game._restore_player()
 await advance(45)
 var point: Vector3 = avatar.body.bodies.torso.global_position+Vector3(0,0,1.2)
 var wall := JohnArt.static_box(game.world_root,Vector3(2,3,0.15),point-Vector3(0,0,0.6),Color.GRAY)
 await advance(2)
 game._explode_grenade(point)
 await advance(2)
 check(avatar.health==100 and not avatar.knocked_down,"A wall blocks grenade damage to the player")
 check(game.player.collision_layer==4 and game.player.collision_mask!=0,"A blocked explosion cannot disable the standing player's capsule")
 wall.queue_free()
 await advance(2)
 var floor_height: float = game.player.global_position.y
 game._explode_grenade(game.player.global_position+Vector3(0,0.2,8.0))
 await advance(80)
 check(not avatar.knocked_down and game.player.collision_layer==4 and absf(game.player.global_position.y-floor_height)<0.14,"A distant grenade cannot make the standing player fall through the floor")
 game._explode_grenade(avatar.body.bodies.torso.global_position+Vector3(0,0,0.12))
 await advance(5)
 check(avatar.health<35 and avatar.knocked_down and avatar.body.unconscious,"A close blast causes a severe injury and loss of consciousness")
 var head_distance := 0.0
 var neck_angle := 0.0
 for i in 120:
  await physics_frame
  var head: RigidBody3D = avatar.body.bodies.head
  var torso: RigidBody3D = avatar.body.bodies.torso
  head_distance = maxf(head_distance,head.global_position.distance_to(torso.global_position))
  neck_angle = maxf(neck_angle,acos(clampf(head.global_basis.y.dot(torso.global_basis.y),-1,1)))
 print("PLAYER NECK: separation=",head_distance," swing=",neck_angle)
 check(head_distance<0.58 and neck_angle<0.80,"The neck remains connected and bounded during the blast ragdoll")
 check(avatar.body.bodies.torso.global_position.y>=floor_height-0.18 and game.camera.global_position.y>floor_height-0.1,"A knocked-down player and recovery camera stay above the floor")
 game._restore_player()
 check(not avatar.body.dead and not avatar.body.unconscious and avatar.health==100,"Player recovery also resets unconsciousness and fatal injuries")
 game.free()
 print("PLAYER SURVIVAL RESULT: ",failures," failures")
 quit(1 if failures else 0)
