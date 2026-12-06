class_name JohnAudio
extends Node3D

const POOL_SIZE := 28
const GAIN := {"sniper":-11.0,"blade_swing":-20.0,"blade_hit":-17.0,"bottle_break":-15.0,"fire":-24.0,"pistol":-10.0,"ak44":-13.0,"shotgun":-9.0,"blast":-6.0,"pain":-9.0,"ui":-23.0,"scan_open":-20.0,"scan_close":-22.0,"restore":-20.0,"step_concrete":-23.0,"step_wood":-22.0,"step_metal":-26.0,"case":-28.0}
var bank: Dictionary = {}
var pool: Array[AudioStreamPlayer3D] = []
var ui_pool: Array[AudioStreamPlayer] = []
var ambience: AudioStreamPlayer
var subjects: Dictionary = {}
var cooldowns: Dictionary = {}
var variations: Dictionary = {}
var event_log: Array[Dictionary] = []
var actors_paused := false
var master := 0.75
var effects := 0.85
var voices := 0.80
var muted := false
var ambient_map := -1
var clock := 0.0
var step_distance := 0.0
var settings_popup: PopupPanel

func _ready() -> void:
 process_mode = Node.PROCESS_MODE_ALWAYS
 add_to_group("john_audio")
 for name in ["JohnSFX","JohnVoice","JohnUI","JohnAmbient"]:
  if AudioServer.get_bus_index(name)<0:
   AudioServer.add_bus()
   AudioServer.set_bus_name(AudioServer.bus_count-1,name)
 var master_index := AudioServer.get_bus_index("Master")
 if AudioServer.get_bus_effect_count(master_index)==0:
  var limiter := AudioEffectLimiter.new()
  limiter.threshold_db = -2
  limiter.ceiling_db = -0.5
  AudioServer.add_bus_effect(master_index,limiter)
 var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://audio/catalog.json"))
 for kind in catalog:
  bank[kind] = []
  for filename in catalog[kind]: bank[kind].append(load("res://audio/"+filename))
 for i in POOL_SIZE:
  var player := AudioStreamPlayer3D.new()
  _spatial_setup(player,"JohnSFX")
  add_child(player)
  pool.append(player)
 for i in 4:
  var player := AudioStreamPlayer.new()
  player.bus = "JohnUI"
  add_child(player)
  ui_pool.append(player)
 ambience = AudioStreamPlayer.new()
 ambience.bus = "JohnAmbient"
 ambience.volume_db = -30
 add_child(ambience)
 var config := ConfigFile.new()
 if config.load("user://audio.cfg")==OK:
  master = clampf(float(config.get_value("sound","master",master)),0,1)
  effects = clampf(float(config.get_value("sound","effects",effects)),0,1)
  voices = clampf(float(config.get_value("sound","voices",voices)),0,1)
  muted = bool(config.get_value("sound","muted",false))
 apply_levels()
 for actor in get_tree().get_nodes_in_group("john_subjects"): track(actor)

func _spatial_setup(player: AudioStreamPlayer3D,bus: String) -> void:
 player.bus = bus
 player.unit_size = 4
 player.max_distance = 45
 player.max_db = 0
 player.panning_strength = 0.8

func apply_levels(save := false) -> void:
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Master"),linear_to_db(maxf(master,0.00001)))
 AudioServer.set_bus_mute(AudioServer.get_bus_index("Master"),muted or master==0)
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("JohnSFX"),linear_to_db(maxf(effects,0.00001)))
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("JohnUI"),linear_to_db(maxf(effects,0.00001)))
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("JohnAmbient"),linear_to_db(maxf(effects,0.00001)))
 AudioServer.set_bus_volume_db(AudioServer.get_bus_index("JohnVoice"),linear_to_db(maxf(voices,0.00001)))
 if save:
  var config := ConfigFile.new()
  for pair in [["master",master],["effects",effects],["voices",voices],["muted",muted]]: config.set_value("sound",pair[0],pair[1])
  config.save("user://audio.cfg")

func toggle_mute() -> void:
 muted = not muted
 apply_levels(true)

func show_settings(parent: Control) -> void:
 if not is_instance_valid(settings_popup):
  settings_popup = PopupPanel.new()
  settings_popup.theme = preload("res://scripts/lab_button_skin.gd").theme()
  settings_popup.process_mode = Node.PROCESS_MODE_ALWAYS
  parent.add_child(settings_popup)
  var margin := MarginContainer.new()
  for edge in ["left","top","right","bottom"]: margin.add_theme_constant_override("margin_"+edge,18)
  settings_popup.add_child(margin)
  var column := VBoxContainer.new()
  column.add_theme_constant_override("separation",12)
  margin.add_child(column)
  column.add_child(JohnScanner.label("ЗВУК · M — выключить / включить",17))
  for pair in [["Общая громкость","master"],["Эффекты и окружение","effects"],["Голоса и дыхание","voices"]]:
   column.add_child(JohnScanner.label(pair[0],15))
   var slider := HSlider.new()
   slider.custom_minimum_size = Vector2(340,32)
   slider.min_value = 0
   slider.max_value = 1
   slider.step = 0.01
   slider.value = get(pair[1])
   slider.value_changed.connect(_level_changed.bind(pair[1]))
   column.add_child(slider)
  column.add_child(JohnScanner.button("Закрыть",settings_popup.hide))
 settings_popup.popup_centered()

func _level_changed(value: float,property: String) -> void:
 set(property,value)
 apply_levels(true)

func _stream(kind: String) -> AudioStream:
 if not bank.has(kind): return null
 var choices: Array = bank[kind]
 var index: int = variations.get(kind,0)
 variations[kind] = index+1
 return choices[index%choices.size()]

func _record(kind: String,point: Vector3) -> void:
 event_log.append({"kind":kind,"point":point,"time":clock})
 if event_log.size()>128: event_log.pop_front()

func play_ui(kind := "ui") -> void:
 if cooldowns.has("ui"): return
 cooldowns.ui = 0.07
 for player in ui_pool:
  if not player.playing:
   player.stream = _stream(kind)
   player.volume_db = GAIN.get(kind,-20.0)
   player.play()
   _record(kind,Vector3.ZERO)
   return

func play_at(kind: String,point: Vector3,strength := 1.0,key := "",gap := 0.06) -> AudioStreamPlayer3D:
 if actors_paused or not bank.has(kind): return null
 var id := key if not key.is_empty() else kind
 if cooldowns.has(id): return null
 var listener := get_viewport().get_camera_3d()
 if listener and listener.global_position.distance_to(point)>45: return null
 for player in pool:
  if player.playing: continue
  cooldowns[id] = gap
  player.global_position = point
  player.stream = _stream(kind)
  player.pitch_scale = 0.96+float(int(variations.get(kind,0))%5)*0.02
  player.volume_db = float(GAIN.get(kind,-18.0))+linear_to_db(clampf(strength,0.08,1.5))
  player.attenuation_filter_cutoff_hz = 20500
  if listener:
   var query := PhysicsRayQueryParameters3D.create(point,listener.global_position,17)
   if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
    player.volume_db -= 9
    player.attenuation_filter_cutoff_hz = 1800
  player.play()
  _record(kind,point)
  return player
 return null

func set_environment(map_index: int) -> void:
 if map_index==ambient_map: return
 ambient_map = map_index
 var stream: AudioStreamWAV = _stream("ambient_yard" if map_index==1 else "ambient_lab")
 stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
 stream.loop_end = int(stream.get_length()*stream.mix_rate)
 ambience.stream = stream
 ambience.play()

func track(actor: JohnSubject) -> void:
 var id := actor.get_instance_id()
 if subjects.has(id): return
 var voice := AudioStreamPlayer3D.new()
 _spatial_setup(voice,"JohnVoice")
 actor.bodies.head.add_child(voice)
 subjects[id] = {"ref":weakref(actor),"voice":voice,"step":0.0,"last_elapsed":actor.elapsed,"occlusion":0.0,"hurt_gap":0.0}
 actor.sound_event.connect(_subject_event.bind(weakref(actor)))

func _vocal(state: Dictionary,kind: String,actor: JohnSubject) -> void:
 var player: AudioStreamPlayer3D = state.voice
 if player.playing: return
 player.stream = _stream(kind)
 player.volume_db = GAIN.get(kind,-14.0)
 player.pitch_scale = 0.97+float(actor.number%4)*0.025
 player.play()
 _record(kind,actor.bodies.head.global_position)

func _subject_event(kind: String,point: Vector3,strength: float,actor_ref: WeakRef) -> void:
 var actor: JohnSubject = actor_ref.get_ref()
 if not is_instance_valid(actor): return
 var id := actor.get_instance_id()
 if not subjects.has(id): track(actor)
 var state: Dictionary = subjects[id]
 if kind=="reset":
  state.voice.stop()
  state.hurt_gap = clock
  return
 if kind=="jaw_break": play_at("impact_wood",point,strength,"jaw_%d" % id,1.0)
 elif kind=="body_impact": play_at("impact_body",point,strength,"body_%d" % id,0.22)
 elif kind=="hit_body": play_at("hit_body",point,strength,"hit_%d" % id,0.10)
 if kind in ["body_impact","hit_body","blast_hurt"] and not actor.dead and not actor.unconscious and clock>=state.hurt_gap:
  _vocal(state,"pain",actor)
  state.hurt_gap = clock+0.8

func step_actor(actor: JohnSubject,dt: float) -> void:
 var id := actor.get_instance_id()
 if not subjects.has(id): track(actor)
 var state: Dictionary = subjects[id]
 if actor.elapsed<state.last_elapsed:
  state.voice.stop()
  state.step = 0.0
 state.last_elapsed = actor.elapsed
 if actor.dead:
  state.voice.stop()
  return
 if actor.unconscious: state.voice.stop()
 if actor.behavior_enabled and not actor.ragdoll and not actor.unconscious and actor.walk_speed>0.1:
  state.step += dt*actor.walk_speed*2.0
  if state.step>=0.62:
   state.step = 0.0
   play_at("step_concrete",actor.bodies.foot_l.global_position,0.7,"walk_%d" % id,0.2)
 elif actor.ragdoll: state.step = 0.0
 state.occlusion -= dt
 if state.occlusion<=0:
  state.occlusion = 0.4
  var listener := get_viewport().get_camera_3d()
  if listener:
   var query := PhysicsRayQueryParameters3D.create(actor.bodies.head.global_position,listener.global_position,17)
   var blocked := not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
   var voice: AudioStreamPlayer3D = state.voice
   voice.attenuation_filter_cutoff_hz = 1600 if blocked else 20500
   voice.volume_db = float(GAIN.pain)-(9.0 if blocked else 0.0)

func player_motion(distance: float,point: Vector3,grounded: bool,climbing: bool,land_speed: float) -> void:
 if land_speed>2.5:
  play_at("impact_body" if land_speed>6 else "step_concrete",point,clampf(land_speed/9,0.4,1.3),"player_land",0.22)
 if not grounded and not climbing:
  step_distance = 0
  return
 step_distance += distance
 if step_distance>=0.8:
  step_distance = 0
  play_at("step_metal" if climbing else "step_concrete",point,1.0,"player_step",0.16)

func _process(dt: float) -> void:
 clock += dt
 for key in cooldowns.keys():
  cooldowns[key] -= dt
  if cooldowns[key]<=0: cooldowns.erase(key)
 for id in subjects.keys():
  var actor: JohnSubject = subjects[id].ref.get_ref()
  if not is_instance_valid(actor) or not actor.is_inside_tree() or actor.is_queued_for_deletion():
   subjects.erase(id)
   continue
  if not actors_paused: step_actor(actor,dt)

func set_front_menu(value: bool) -> void:
 actors_paused = value
 ambience.volume_db = -36 if value else -30
 if value:
  for player in pool: player.stop()
  for state in subjects.values():
   if is_instance_valid(state.voice): state.voice.stop()

func stop_all() -> void:
 actors_paused = true
 for player in pool:
  player.stop()
  player.stream = null
 for player in ui_pool:
  player.stop()
  player.stream = null
 if is_instance_valid(ambience):
  ambience.stop()
  ambience.stream = null
 for state in subjects.values():
  if is_instance_valid(state.voice): state.voice.stop()

func _exit_tree() -> void:
 stop_all()
 subjects.clear()
 bank.clear()
