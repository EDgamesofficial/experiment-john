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
 await advance(35)
 game.set_physics_process(false)
 var avatar: JohnPlayerAvatar = game.avatar
 for crouched in [false,true]:
  avatar.body.player_crouch = 1 if crouched else 0
  game.look_pitch = -1.42
  avatar.pose(game.player.global_transform,Vector3.ZERO,game.look_pitch,crouched,1)
  game._update_player_camera(1)
  var eye: Vector3 = game.camera.global_position
  var torso: RigidBody3D = avatar.body.bodies.torso
  var in_torso := torso.to_local(eye)
  check(absf(in_torso.z)>0.25 and eye.y>torso.global_position.y+0.18,"Standing/crouched eye is outside the chest while looking down")
  check(avatar.arm_nodes.all(func(n: Node3D): return n.visible) and not game.weapon_visual.visible,"Real arms render in first person without the old duplicate hands")
 game._toggle_player_view()
 game._toggle_player_view()
 game._update_player_camera(1)
 check(not game.camera.top_level and game.camera.position.z<= -0.299,"Returning from third person preserves the exterior eye offset")
 var john: JohnSubject = game.selected
 john.spawn_transform = Transform3D.IDENTITY
 john.reset_condition()
 john.behavior_enabled = false
 for part: RigidBody3D in john.bodies.values(): part.freeze = true
 var origin := Vector3(0.12,1.25,1.1)
 await advance(2)
 var direction: Vector3 = (john.bodies.torso.global_position+Vector3(0.12,0,0)-origin).normalized()
 var hit := JohnFragmentation.trace(game,origin,direction)
 check(hit and john.fragment_hits==1 and john.shots_received==0,"An actual skin intersection counts as a fragment, not a bullet")
 check(john.clay_skin.dent_count==1 and john.embedded_fragments.size()==1 and john.embedded_bullets.is_empty(),"A fragment indents the skin and retains its own metal shard")
 john.clay_skin.begin_batch()
 john.receive_blast(origin,55)
 john.clay_skin.end_batch()
 check(john.blast_hits==1 and john.blast_severity==55 and john.organ_health.lung_l<70,"Pressure causes separate internal blast trauma")
 check(john.clay_skin.blast_patches>=1,"Pressure also leaves persistent surface bruising/scorch marks")
 check(john.injuries.any(func(s: String): return s.contains("Взрывная волна")) and john.injuries.any(func(s: String): return s.contains("Осколок")),"The injury journal distinguishes pressure from fragments")
 game.scanner.set_subjects([john],john)
 game.scanner.refresh()
 check(game.scanner.vitals.text.contains("Пули / оск.") and game.scanner.vitals.text.contains("Взрывы"),"The scanner shows bullets, fragments and pressure separately")
 var original_hits := john.fragment_hits
 var cover := JohnArt.static_box(game.world_root,Vector3(2,3,0.15),Vector3(0,1.5,0.6),Color.GRAY)
 await advance(2)
 check(not JohnFragmentation.trace(game,origin,direction) and john.fragment_hits==original_hits,"A solid wall stops fragments before they reach the skin")
 cover.queue_free()
 await advance(2)
 var prop = game._make_prop("crate",Vector3(0,1.25,0.6))
 prop.freeze = true
 await advance(2)
 check(not JohnFragmentation.trace(game,origin,direction) and john.fragment_hits==original_hits,"A physical crate also blocks fragments")
 prop.queue_free()
 john.reset_condition()
 check(john.fragment_hits==0 and john.blast_hits==0 and john.embedded_fragments.is_empty() and john.clay_skin.blast_patches==0 and john.clay_skin.dent_count==0,"Restore clears both injury sources, metal and skin marks")
 await advance(2)
 game._explode_grenade(Vector3(0,0.8,1.1))
 check(john.blast_hits==1 and john.fragment_hits>0 and john.clay_skin.blast_patches>0,"A complete nearby explosion produces both visible fragment and pressure damage")
 print("EXPLOSION: fragments=",john.fragment_hits," dents=",john.clay_skin.dent_count," patches=",john.clay_skin.blast_patches)
 game.free()
 print("CAMERA AND FRAGMENTS RESULT: ",failures," failures")
 quit(1 if failures else 0)
