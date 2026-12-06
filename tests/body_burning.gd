extends SceneTree
var failures := 0
func check(value: bool,message: String) -> void:
 if value: print("PASS: "+message)
 else:
  failures += 1
  push_error("FAIL: "+message)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 for i in 20: await physics_frame
 game.set_physics_process(false)
 var john: JohnSubject = game.selected
 john.trauma.jaw_angle = 0.4
 john.behavior_enabled = false
 for body: RigidBody3D in john.bodies.values(): body.freeze = true
 var other: JohnSubject = game.spawn_john(false)
 var skin: StandardMaterial3D = john.clay_skin.mesh_node.mesh.surface_get_material(0)
 var original := skin.albedo_color
 john.receive_heat("pelvis",john.bodies.pelvis.global_position,3.6)
 check(john.burning.active and john.burning.flames.size()==6,"Contact with fire ignites bounded flames attached to John's body")
 john.burning.step(1)
 check(john.burning.char_amount==0 and skin.albedo_color==original,"The skin does not become black instantly")
 for i in 30: john.burning.step(0.5)
 check(john.burning.char_amount>0 and john.burning.char_amount<0.15,"Darkening develops slowly over many seconds")
 var lighter := skin.albedo_color
 var other_skin: StandardMaterial3D = other.clay_skin.mesh_node.mesh.surface_get_material(0)
 check(other_skin.albedo_color==original,"Burning one John does not darken another")
 john.receive_heat("torso",john.bodies.torso.global_position,1)
 check(john.burning.elapsed>=16 and john.burning.flames.size()==6,"Further heat neither resets burn progress nor duplicates flames")
 var flame: MeshInstance3D = john.burning.flames[0]
 var before := flame.global_position
 john.bodies.torso.global_position += Vector3(0.2,0.1,0)
 check(flame.global_position.distance_to(before)>0.20,"Attached fire follows physical body motion")
 john.dead = true
 for i in 68: john.step(0.5)
 check(john.burning.active and john.burning.elapsed>=50 and john.burning.char_amount>0.6,"Burning continues on a fallen or dead body")
 check(skin.albedo_color.get_luminance()<lighter.get_luminance(),"Longer exposure makes the actual material darker")
 check("обугливание" in john.trauma.report(),"The scanner reports ongoing burning and darkening")
 game.game_started = true
 game.set_physics_process(true)
 var running := john.burning.elapsed
 for i in 3: await physics_frame
 check(john.burning.elapsed>running,"Normal game physics advances combustion")
 game._show_front()
 var saved := john.burning.elapsed
 for i in 12: await process_frame
 check(john.burning.elapsed==saved,"Opening the menu pauses combustion")
 game._front_play()
 for i in 3: await physics_frame
 check(john.burning.elapsed>saved,"Resuming the experiment resumes combustion")
 game.set_physics_process(false)
 for i in 82: john.burning.step(0.5)
 check(john.burning.consumed and not john.burning.active and john.dead,"Only prolonged burning completes the transition to ashes")
 check(not john.skin_model.visible and is_instance_valid(john.burning.ashes) and john.burning.flames.is_empty(),"The final ash pile replaces the body and removes fire emitters")
 await process_frame
 check(not john.trauma.mouth.visible and john.trauma.flows.is_empty(),"Facial overlays and wound particles cannot remain floating above ashes")
 var no_collision := true
 for body: RigidBody3D in john.bodies.values():
  if body.collision_layer!=0 or not body.freeze: no_collision = false
 check(no_collision and john.condition()=="Пепел","Invisible former limbs cannot collide after the ash transition")
 check(john.organ_health.brain==0 and john.blood==0 and john.oxygen==0,"The scanner cannot report intact living organs in the final ashes")
 john.set_scan(true)
 check(not john.skin_model.visible,"X-ray cannot accidentally reveal a consumed body")
 john.reset_condition()
 await process_frame
 check(not john.burning.active and not john.burning.consumed and john.skin_model.visible and not is_instance_valid(john.burning.ashes),"Restoring John removes ashes and repairs the visible body")
 skin = john.clay_skin.mesh_node.mesh.surface_get_material(0)
 check(skin.albedo_color==original and john.bodies.torso.collision_layer==2,"Restore also repairs skin color and physical collision")
 game.avatar.body.receive_heat("torso",game.avatar.body.bodies.torso.global_position,1)
 var health: float = game.avatar.health
 game.avatar.step(1)
 check(game.avatar.body.burning.active and game.avatar.health<health,"The human player can catch fire too")
 game.avatar.reset_at(game.player.global_transform)
 check(not game.avatar.body.burning.active,"Player restoration extinguishes attached fire")
 game.free()
 await process_frame
 await process_frame
 print("BODY BURN RESULT: ",failures," failures")
 quit(1 if failures else 0)
