extends SceneTree
func _initialize() -> void: run.call_deferred()
func pause(seconds: float) -> void: await create_timer(seconds).timeout
func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 await pause(0.25)
 game.audio.master = 0.75
 game.audio.muted = false
 game.audio.apply_levels()
 game._move_subject(game.selected,game.player.global_position+Vector3(0,0,-2.5))
 game.selected.behavior_enabled = false
 var recorder := AudioEffectRecord.new()
 AudioServer.add_bus_effect(0,recorder)
 recorder.set_recording_active(true)
 game.audio.play_at("step_concrete",game.player.global_position,1.0,"qa_step")
 await pause(0.3)
 game.audio.play_at("reload",game.camera.global_position,1.0,"qa_reload")
 await pause(0.5)
 game.audio.play_at("pistol",game.camera.global_position-Vector3(0,0,0.5),1.0,"qa_gun")
 game.selected.injure_organ("lung_r",48)
 game.selected.sound_event.emit("hit_body",game.selected.bodies.torso.global_position,1.0)
 await pause(1.9)
 game.audio.play_at("impact_metal",game.player.global_position+Vector3(1.5,0,-1),1.0,"qa_prop")
 await pause(0.8)
 game.audio.play_at("grenade_bounce",game.player.global_position+Vector3(-2,0,-2),1.0,"qa_grenade")
 await pause(0.8)
 game.audio.play_at("blast",game.player.global_position+Vector3(-2,0,-3),0.8,"qa_blast")
 await pause(2.0)
 recorder.set_recording_active(false)
 var recording := recorder.get_recording()
 assert(recording and recording.data.size()>10000)
 var result := recording.save_to_wav(ProjectSettings.globalize_path("res://tests/AudioQA.wav"))
 assert(result==OK)
 print("AUDIO RENDER PASS: mixed ",recording.get_length()," seconds, PCM bytes=",recording.data.size())
 AudioServer.remove_bus_effect(0,AudioServer.get_bus_effect_count(0)-1)
 game.free()
 await process_frame
 await process_frame
 quit()
