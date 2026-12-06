extends Node3D

const MINT := Color("78ddc8")
const TEXT := Color("e1e8e3")
const GOLD := Color("f0bb7b")
const MAX_SUBJECTS := 8
var subjects: Array[JohnSubject] = []
var selected: JohnSubject
var next_number := 1
var player: CharacterBody3D
var camera: Camera3D
var weapon: Node3D
var combat_effects: JohnCombatEffects
var ui: Control
var header: PanelContainer
var bottom: PanelContainer
var scanner: JohnScanner
var aim_dot: ColorRect
var crosshair: Label
var aimed_label: Label
var status: Label
var ammo_label: Label
var total_label: Label
var touch_ui: Control
var joystick: PanelContainer
var joystick_knob: PanelContainer
var fire_button: Button
var audio: JohnAudio
var aim_requested := false
var aim_blend := 0.0
var aim_button: Button
var reload_serial := 0
var weapon_visual: Node3D
var support_hand: Node3D
var weapon_picker: OptionButton
var touch_loadout_button: Button
var touch_loadout: JohnMobilePanel
var last_weapon_index := 0
var weapon_index := 0
var stored_ammo: Array[int] = JohnArsenal.full_magazines()
var scope_overlay: JohnScopeOverlay
var scope_zoom_button: Button
var scope_power := 4
var melee_elapsed := -1.0
var melee_pending := false
var melee_hits := 0
var melee_stab := false
var melee_duration := 0.5
var throw_hits := 0
var ignitions := 0
var thrown_weapons: Array[JohnThrownWeapon] = []
var fire_patches: Array[JohnFirePatch] = []
var pellet_count := 0
var blast_count := 0
var live_grenades: Array[JohnGrenade] = []
var aim_rng := RandomNumberGenerator.new()
var mobile := false
var menu_open := false
var magazine := 12
var reload_time := 0.0
var cooldown := 0.0
var recoil := 0.0
var recoil_offset := Vector2.ZERO
var recoil_velocity := Vector2.ZERO
var shot_impacts: Dictionary = {}
var toast_time := 0.0
var shot_count := 0
var move_touch := -1
var look_touch := -1
var fire_touches: Dictionary = {}
var movement := Vector2.ZERO
var move_origin := Vector2.ZERO
var look_sensitivity := 0.0027
var touch_look_scale := 1.0
var touch_joystick_scale := 1.0
var look_pitch := -0.045
var look_yaw := 0.0
var paused := false
var impact_marks: Array[Node3D] = []
var blood_pools: Array[JohnBloodPool] = []
var blood_drop_mesh: QuadMesh
var blood_drop_material: StandardMaterial3D
var blood_particles: Array[CPUParticles3D] = []
var inspect_clock := 0.0
var aim_hit: Dictionary = {}
var help: AcceptDialog
const LAB_SITES = [Vector3(0,0,-3),Vector3(-3.2,0,-3),Vector3(3.2,0,-3),Vector3(-5,0,0),Vector3(5,0,0),Vector3(-3.2,0,-6.5),Vector3(3.2,0,-6.5),Vector3(0,0,-7)]
var spawn_sites: Array[Vector3] = []
var world_root: Node3D
var arena: JohnPlayground
var map_index := 0
var sandbox: JohnSandboxPanel
const SIMULATION_SPEEDS := [1.0,0.5,0.25]
var simulation_speed := 0
var props: Array[JohnSandboxProp] = []
const PHYSGUN_RANGE := 12.0
const PHYSGUN_FROZEN := &"physgun_frozen"
var held_body: RigidBody3D
var held_local := Vector3.ZERO
var physgun_distance := 2.4
var physgun_beam: MeshInstance3D
var physgun_near_button: Button
var physgun_far_button: Button
var jump_requested := false
var action_row: PanelContainer
var avatar: JohnPlayerAvatar
var player_scan := false
var player_health_button: Button
var recovery_panel: PanelContainer
var recovery_text: Label
var recovery_button: Button
var camera_third := false
var player_down_handled := false
var front_menu: JohnHalloweenMenu
var game_started := false
var quitting := false
var player_hit_area: Area3D
const ZombieArena = preload("res://scripts/zombie_arena.gd")
const Zombie = preload("res://scripts/zombie.gd")
var zombie_arena: ZombieArena

func _ready() -> void:
 mobile = OS.has_feature("android") or OS.has_feature("ios") or "--mobile-preview" in OS.get_cmdline_user_args()
 if mobile:
  get_tree().root.content_scale_size = Vector2i(1280,720)
 if DisplayServer.get_name()=="headless": get_tree().root.size = Vector2i(1280,720) if mobile else Vector2i(1440,900)
 _make_room()
 _make_player()
 _make_ui()
 if "--yard" in OS.get_cmdline_user_args(): _switch_map(1)
 else: spawn_john(false)
 _make_sound()
 _make_front_menu()
 get_tree().auto_accept_quit = false
 _layout()
 _toast("Нажми по комнате для обзора · WASD: идти · ЛКМ: выстрел · Tab: сканер",7)
 if "--smoke" in OS.get_cmdline_user_args() or "--arsenal-smoke" in OS.get_cmdline_user_args():
  get_tree().create_timer(30).timeout.connect(func(): push_error("Scene smoke timed out"); get_tree().quit(1))
 if "--field-smoke" in OS.get_cmdline_user_args():
  _field_smoke.call_deferred()
 elif "--smoke" in OS.get_cmdline_user_args():
  _smoke.call_deferred()
 elif "--new-arsenal-smoke" in OS.get_cmdline_user_args():
  _new_arsenal_smoke.call_deferred()
 elif "--arsenal-smoke" in OS.get_cmdline_user_args():
  _arsenal_smoke.call_deferred()
 elif "--capture" in OS.get_cmdline_user_args():
  _capture.call_deferred()
 elif "--sandbox-smoke" in OS.get_cmdline_user_args():
  _sandbox_smoke.call_deferred()
 elif "--script" not in OS.get_cmdline_args() or "--show-menu" in OS.get_cmdline_user_args():
  _show_front()
 if "--startup-smoke" in OS.get_cmdline_user_args(): _startup_smoke.call_deferred()

func _make_front_menu() -> void:
 front_menu = JohnHalloweenMenu.new()
 ui.add_child(front_menu)
 front_menu.hide()
 front_menu.play_requested.connect(_front_play)
 front_menu.experiment_requested.connect(_front_launch)
 front_menu.sound_requested.connect(func(): audio.show_settings(front_menu))
 front_menu.mute_requested.connect(audio.toggle_mute)
 front_menu.exit_requested.connect(_quit_game)
 _hook_audio_buttons(front_menu)

func _show_front() -> void:
 if _physgun_equipped(): _release_grab()
 Engine.time_scale = 1.0
 _set_menu("")
 _unlock()
 jump_requested = false
 menu_open = true
 for node in [header,action_row,bottom,touch_ui,crosshair,aimed_label,aim_dot,recovery_panel]: node.hide()
 weapon.hide()
 front_menu.set_continue(game_started)
 front_menu.show()
 front_menu.move_to_front()
 audio.set_front_menu(true)
 get_tree().paused = true

func _front_play() -> void:
 if not game_started:
  front_menu.show_setup()
  return
 _front_resume()

func _front_launch(index: int,count: int,starting_weapon: int) -> void:
 # Selection is staged in the paused menu; build the world only on Launch.
 next_number = 1
 _switch_map(JohnMapCatalog.valid(index))
 if not is_instance_valid(zombie_arena):
  for i in range(1,clampi(count,1,MAX_SUBJECTS)): spawn_john(false)
 stored_ammo = JohnArsenal.full_magazines()
 magazine = stored_ammo[weapon_index]
 _equip_weapon(starting_weapon)
 _front_resume()

func _front_resume() -> void:
 get_tree().paused = false
 _set_simulation_speed(simulation_speed,false)
 game_started = true
 front_menu.hide()
 audio.set_front_menu(false)
 _set_menu("")

func _startup_smoke() -> void:
 for i in 10: await get_tree().process_frame
 if not front_menu.visible or not get_tree().paused:
  push_error("Startup did not show the paused main menu")
  get_tree().quit(1)
  return
 front_menu.buttons[0].pressed.emit()
 if not front_menu.setup_root.visible or not get_tree().paused:
  push_error("Start did not open the paused experiment setup")
  get_tree().quit(1)
  return
 front_menu.launch_button.pressed.emit()
 await get_tree().physics_frame
 if front_menu.visible or get_tree().paused or not game_started:
  push_error("Play did not resume the experiment")
  get_tree().quit(1)
  return
 print("STARTUP PASS: initial menu, paused setup, Launch, running experiment")
 get_tree().quit()

func _holiday_decor() -> void:
 for point in ([Vector3(-10,0,16),Vector3(10,0,16)] if map_index==1 else [Vector3(-6.5,0,-7.6),Vector3(6.5,0,-7.6)]):
  var pumpkin := JohnHalloweenDecor.new()
  pumpkin.position = point
  world_root.add_child(pumpkin)

func _make_room() -> void:
 spawn_sites.assign(LAB_SITES)
 world_root = Node3D.new()
 world_root.name = "ObservationRoom"
 add_child(world_root)
 _build_lab()
 _holiday_decor()

func _build_lab() -> void:
 var environment := WorldEnvironment.new()
 var env := Environment.new()
 env.background_mode = Environment.BG_COLOR
 env.background_color = Color("101b23")
 env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color = Color("b8d3cd")
 env.ambient_light_energy = 0.45
 environment.environment = env
 world_root.add_child(environment)
 JohnArt.static_box(world_root,Vector3(18,0.25,22),Vector3(0,-0.145,0),Color("253943"))
 JohnArt.static_box(world_root,Vector3(18,4.5,0.25),Vector3(0,2.2,-11),Color("4d6269"))
 JohnArt.static_box(world_root,Vector3(18,4.5,0.25),Vector3(0,2.2,11),Color("42585e"))
 JohnArt.static_box(world_root,Vector3(0.25,4.5,22),Vector3(-9,2.2,0),Color("496269"))
 JohnArt.static_box(world_root,Vector3(0.25,4.5,22),Vector3(9,2.2,0),Color("496269"))
 JohnArt.box(world_root,Vector3(18,0.2,22),Vector3(0,4.5,0),Color("1e3039"))
 for x in range(-8,9,2):
  JohnArt.box(world_root,Vector3(0.015,0.008,22),Vector3(x,-0.01,0),Color("3a5058"))
 for z in range(-10,11,2):
  JohnArt.box(world_root,Vector3(18,0.008,0.015),Vector3(0,-0.01,z),Color("3a5058"))
 for x in [-6,0,6]:
  for z in [-6,3]:
   var strip := JohnArt.box(world_root,Vector3(2.4,0.04,0.55),Vector3(x,4.34,z),Color("b7e6d9"))
   strip.material_override = JohnArt.mat(Color("c3f0dd"),0,true)
   var light := OmniLight3D.new()
   light.position = Vector3(x,3.7,z)
   light.light_color = Color("c2dfd9")
   light.light_energy = 1.1
   light.omni_range = 9
   world_root.add_child(light)
 for x in [-6,-3,0,3,6]:
  JohnArt.box(world_root,Vector3(2.75,2.6,0.08),Vector3(x,2.0,-10.82),Color("1a303b"))
  JohnArt.box(world_root,Vector3(0.025,3.5,0.05),Vector3(x-1.4,2.0,-10.7),Color("557c80"))
 var sign := JohnArt.text(world_root,"EXPERIMENT JOHN",Vector3(0,3.45,-10.67),105,MINT)
 sign.pixel_size = 0.007
 JohnArt.text(world_root,"OBSERVATION ROOM  /  01",Vector3(0,2.85,-10.66),38,Color("8badaf"))
 for i in range(3):
  var x := float(i-1)*3.2
  JohnArt.box(world_root,Vector3(2.0,0.012,2.0),Vector3(x,0,-3),Color("304e56"))
  for side in [-1,1]:
   var line := JohnArt.box(world_root,Vector3(0.025,0.015,2.0),Vector3(x+side,0.01,-3),MINT)
   line.material_override = JohnArt.mat(MINT,0,true)
  var tag := JohnArt.text(world_root,"BAY 0%d" % (i+1),Vector3(x,0.025,-1.75),32,Color("6faaa7"))
  tag.rotation_degrees.x = -90
 # Observation glass and a workbench give the room a recognisable laboratory layout.
 JohnArt.box(world_root,Vector3(0.06,1.8,6),Vector3(-8.80,2.2,1),Color("163d48"))
 for z in [-1.8,1.0,3.8]:
  JohnArt.box(world_root,Vector3(0.10,2.0,0.05),Vector3(-8.70,2.2,z),Color("9bbeb7"))
 JohnArt.static_box(world_root,Vector3(2.4,0.15,1),Vector3(-6.7,0.95,4),Color("455f65"))
 for x in [-7.7,-5.7]:
  JohnArt.box(world_root,Vector3(0.12,0.9,0.8),Vector3(x,0.45,4),Color("273d47"))
 JohnArt.box(world_root,Vector3(0.95,0.65,0.08),Vector3(-6.7,1.50,4.2),Color("0c202b"))
 JohnArt.text(world_root,"SUBJECT TELEMETRY\nSYSTEM ONLINE",Vector3(-6.7,1.50,4.27),23,MINT)
 for i in 3:
  JohnArt.static_box(world_root,Vector3(0.75,1.4,0.8),Vector3(7.8,0.7,float(i)*1.1+4),Color("3b535a"))
  JohnArt.box(world_root,Vector3(0.45,0.05,0.02),Vector3(7.8,1.1,float(i)*1.1+4.41),MINT)
 var door := JohnArt.box(world_root,Vector3(2,3,0.08),Vector3(0,1.5,10.82),Color("1c303b"))
 JohnArt.box(world_root,Vector3(0.025,2.8,0.03),door.position+Vector3(0,0,-0.05),Color("74988f"))
 JohnArt.text(world_root,"01",Vector3(6.1,1.8,-10.68),160,Color("416572"))

func _make_player() -> void:
 player = CharacterBody3D.new()
 player.collision_layer = 4
 player.collision_mask = 27 | Zombie.MOVEMENT_LAYER
 # Keep the capsule grounded while walking up the shallow map ramps and stair ramps.
 player.floor_snap_length = 0.42
 player.floor_max_angle = deg_to_rad(52.0)
 player.floor_stop_on_slope = false
 add_child(player)
 player.position = Vector3(0,0.05,6.5)
 var collision := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.height = 1.75
 capsule.radius = 0.27
 collision.shape = capsule
 collision.position.y = 0.90
 player.add_child(collision)
 player_hit_area = Area3D.new()
 player_hit_area.collision_layer = 0
 player_hit_area.collision_mask = 16
 player_hit_area.monitorable = false
 player.add_child(player_hit_area)
 var hit_shape := CollisionShape3D.new()
 var hit_capsule := CapsuleShape3D.new()
 hit_capsule.height = 1.9
 hit_capsule.radius = 0.32
 hit_shape.shape = hit_capsule
 hit_shape.position.y = 0.90
 player_hit_area.add_child(hit_shape)
 camera = Camera3D.new()
 camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
 camera.position.y = 1.66
 camera.rotation.x = look_pitch
 camera.near = 0.035
 camera.far = 130
 camera.fov = 68
 player.add_child(camera)
 weapon = Node3D.new()
 camera.add_child(weapon)
 weapon.position = Vector3(0.25,-0.25,-0.48)
 var legacy_hands := Node3D.new()
 weapon.add_child(legacy_hands)
 legacy_hands.visible = false
 JohnArt.sphere(legacy_hands,Vector3(0.11,0.12,0.17),Vector3(0,-0.11,0.07),Color("bd8d6b"))
 var arm := JohnArt.sphere(legacy_hands,Vector3(0.12,0.14,0.4),Vector3(0.02,-0.16,0.25),Color("bd8d6b"))
 arm.rotation.x = -0.2
 support_hand = Node3D.new()
 legacy_hands.add_child(support_hand)
 JohnArt.sphere(support_hand,Vector3(0.105,0.115,0.15),Vector3(0,-0.03,-0.25),Color("bd8d6b"))
 var support_arm := JohnArt.sphere(support_hand,Vector3(0.105,0.12,0.38),Vector3(-0.11,-0.16,-0.12),Color("bd8d6b"))
 support_arm.rotation.z = -0.5
 combat_effects = JohnCombatEffects.new()
 combat_effects.mobile = mobile
 add_child(combat_effects)
 physgun_beam = JohnArt.cylinder(self,0.014,1.0,Vector3.ZERO,Color("79f6ff"))
 physgun_beam.material_override = JohnArt.mat(Color("79f6ff"),0.0,true)
 physgun_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 physgun_beam.hide()
 _equip_weapon(0)
 avatar = JohnPlayerAvatar.new()
 add_child(avatar)
 avatar.reset_at(player.global_transform)
 avatar.equip(JohnArsenal.ITEMS[weapon_index].id)
 avatar.body.blood_event.connect(_blood_effect)
 avatar.body.drip_event.connect(_blood_pool)

func _equip_weapon(index: int) -> void:
 _clear_recoil()
 melee_pending = false
 melee_elapsed = -1.0
 stored_ammo[weapon_index] = magazine
 var next := JohnArsenal.valid_index(index)
 if next!=weapon_index:
  if _physgun_equipped() or next==JohnArsenal.PHYSGUN_INDEX: _release_grab()
  last_weapon_index = weapon_index
 weapon_index = next
 var item: Dictionary = JohnArsenal.ITEMS[weapon_index]
 magazine = stored_ammo[weapon_index]
 reload_time = 0
 cooldown = 0
 if is_instance_valid(weapon_visual):
  weapon.remove_child(weapon_visual)
  weapon_visual.queue_free()
 weapon_visual = JohnArt.model(item.id,weapon,Color("647773"))
 weapon_visual.visible = false
 weapon.position = item.position
 support_hand.visible = item.id in ["ak44","shotgun","sniper"]
 if is_instance_valid(weapon_picker): weapon_picker.select(weapon_index)
 if is_instance_valid(touch_loadout_button): touch_loadout_button.text = "Оружие · "+item.name
 if is_instance_valid(touch_loadout): touch_loadout.mark_selected(weapon_index)
 _set_aim(false)
 reload_serial += 1
 if is_instance_valid(audio): audio.play_at("equip",camera.global_position,0.7,"equip",0.16)
 if is_instance_valid(avatar): avatar.equip(item.id)
 if _physgun_equipped():
  _toast(_physgun_controls(),8)
  return
 _toast(("%s · ЛКМ — взмах · ПКМ — укол"+ (" · G — метнуть" if item.id=="throwing_knife" else "")) % item.name if JohnArsenal.mode(weapon_index)=="melee" else "%s · колесо / список — оружие · ЛКМ — действие" % item.name)

func _panel(parent: Control) -> PanelContainer:
 var p := PanelContainer.new()
 p.add_theme_stylebox_override("panel",JohnScanner.style(Color(0.035,0.065,0.085,0.95)))
 parent.add_child(p)
 return p

func _make_ui() -> void:
 var lens_layer := CanvasLayer.new()
 lens_layer.layer = 0
 add_child(lens_layer)
 scope_overlay = JohnScopeOverlay.new()
 scope_overlay.touch_controls = mobile
 lens_layer.add_child(scope_overlay)
 var layer := CanvasLayer.new()
 add_child(layer)
 ui = Control.new()
 ui.theme = preload("res://scripts/lab_button_skin.gd").theme()
 ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
 layer.add_child(ui)
 ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 header = _panel(ui)
 var row := HBoxContainer.new()
 row.add_theme_constant_override("separation",10)
 header.add_child(row)
 var brand := VBoxContainer.new()
 row.add_child(brand)
 brand.add_child(JohnScanner.label("EXPERIMENT JOHN",25,TEXT))
 brand.add_child(JohnScanner.label("S U B J E C T   O B S E R V A T I O N   /   0 1",10,MINT))
 var gap := Control.new()
 gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(gap)
 total_label = JohnScanner.label("",14,MINT)
 row.add_child(total_label)
 player_health_button = JohnScanner.button("Игрок · 100%",_open_player_scan)
 row.add_child(player_health_button)
 weapon_picker = OptionButton.new()
 weapon_picker.custom_minimum_size = Vector2(195,42)
 for i in JohnArsenal.ITEMS.size():
  weapon_picker.add_item("%s · %s" % ["P" if i==JohnArsenal.PHYSGUN_INDEX else str((i+1)%10),JohnArsenal.ITEMS[i].name])
 weapon_picker.item_selected.connect(_equip_weapon)
 row.add_child(weapon_picker)
 weapon_picker.visible = not mobile
 if mobile:
  touch_loadout_button = JohnScanner.button("Оружие · "+JohnArsenal.ITEMS[weapon_index].name,func(): _set_menu("touch_loadout"))
  touch_loadout_button.custom_minimum_size = Vector2(192,48)
  row.add_child(touch_loadout_button)
  var swap := JohnScanner.button("↔",_swap_weapon)
  swap.tooltip_text = "Предыдущее оружие"
  swap.custom_minimum_size = Vector2(53,48)
  row.add_child(swap)
 action_row = _panel(ui)
 var actions := HBoxContainer.new()
 actions.add_theme_constant_override("separation",8)
 action_row.add_child(actions)
 actions.add_child(JohnScanner.button("+ John [E]",func(): spawn_john(true)))
 actions.add_child(JohnScanner.button("Сканер [Tab]",func(): _toggle_scanner()))
 actions.add_child(JohnScanner.button("Карта / предметы [B]",func(): _toggle_sandbox()))
 actions.add_child(JohnScanner.button("Убрать кровь",_clear_blood))
 actions.add_child(JohnScanner.button("Меню",_show_front))
 actions.add_child(JohnScanner.button("Вид [V]",_toggle_player_view))
 actions.add_child(JohnScanner.button("Звук",func(): _unlock(); audio.show_settings(ui)))
 actions.add_child(JohnScanner.button("?",func(): _unlock(); help.popup_centered(Vector2i(650,480))))
 var action_hint := JohnScanner.label("F — взять · G — бросить",12,Color("a6c0bd"))
 action_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 action_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
 actions.add_child(action_hint)
 bottom = _panel(ui)
 var b_row := HBoxContainer.new()
 b_row.add_theme_constant_override("separation",20)
 bottom.add_child(b_row)
 var description := VBoxContainer.new()
 description.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 b_row.add_child(description)
 status = JohnScanner.label("",15,Color("96b0b5"))
 status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 description.add_child(status)
 description.add_child(JohnScanner.label("WASD — идти · ЛКМ — огонь · ПКМ — прицел · 1–0 / колесо — оружие · R — перезарядка · P — физик-ган · X — рентген",12,Color("6b929c")))
 ammo_label = JohnScanner.label("12 / ∞",21,GOLD)
 b_row.add_child(ammo_label)
 crosshair = JohnScanner.label("+",30,Color("b1e7d9"))
 crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
 ui.add_child(crosshair)
 aim_dot = ColorRect.new()
 aim_dot.color = Color(0.02,0.03,0.03,0.9)
 aim_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
 aim_dot.size = Vector2(6,6)
 ui.add_child(aim_dot)
 var dot := ColorRect.new()
 dot.color = MINT
 dot.size = Vector2(2,2)
 dot.position = Vector2(2,2)
 dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
 aim_dot.add_child(dot)
 aimed_label = JohnScanner.label("",14,MINT)
 aimed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 aimed_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 ui.add_child(aimed_label)
 scanner = JohnScanner.new()
 ui.add_child(scanner)
 scanner.visible = false
 scanner.close_requested.connect(func(): _toggle_scanner(false))
 scanner.restore_requested.connect(_restore_selected)
 scanner.subject_selected.connect(_select_index)
 scanner.xray_toggled.connect(func(enabled: bool):
  if player_scan: avatar.body.set_scan(enabled)
  elif is_instance_valid(selected): selected.set_scan(enabled))
 sandbox = JohnSandboxPanel.new()
 ui.add_child(sandbox)
 sandbox.visible = false
 sandbox.close_requested.connect(func(): _set_menu(""))
 sandbox.map_requested.connect(_switch_map)
 sandbox.spawn_requested.connect(_sandbox_spawn)
 sandbox.drop_selected_requested.connect(_drop_selected)
 sandbox.teleport_requested.connect(_travel)
 sandbox.cleanup_requested.connect(_cleanup_sandbox)
 sandbox.restore_subjects_requested.connect(_restore_subjects)
 sandbox.save_layout_requested.connect(_save_arrangement)
 sandbox.load_layout_requested.connect(_load_arrangement)
 sandbox.speed_requested.connect(_set_simulation_speed)
 if mobile:
  touch_loadout = JohnMobilePanel.new()
  ui.add_child(touch_loadout)
  touch_loadout.hide()
  touch_loadout.weapon_selected.connect(func(index: int):
   _equip_weapon(index)
   _set_menu(""))
  touch_loadout.close_requested.connect(func(): _set_menu(""))
  touch_loadout.controls_changed.connect(_set_touch_settings)
  touch_loadout.apply_changes()
  touch_loadout.mark_selected(weapon_index)
 touch_ui = Control.new()
 touch_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
 ui.add_child(touch_ui)
 joystick = _panel(touch_ui)
 joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
 joystick.modulate.a = 0.65
 joystick_knob = _panel(touch_ui)
 joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
 joystick_knob.modulate = MINT
 fire_button = JohnScanner.button("ОГОНЬ",func():
  if not OS.has_feature("android"): _shoot())
 fire_button.custom_minimum_size = Vector2(112,90)
 touch_ui.add_child(fire_button)
 aim_button = JohnScanner.button("ПРИЦЕЛ",_secondary_action)
 touch_ui.add_child(aim_button)
 scope_zoom_button = JohnScanner.button("ОПТИКА 4×",_cycle_scope)
 touch_ui.add_child(scope_zoom_button)
 scope_zoom_button.hide()
 var reload := JohnScanner.button("R · ПЕРЕЗАРЯДКА",_reload)
 reload.name = "Reload"
 touch_ui.add_child(reload)
 physgun_near_button = JohnScanner.button("Ближе",_change_physgun_distance.bind(-0.65))
 physgun_far_button = JohnScanner.button("Дальше",_change_physgun_distance.bind(0.65))
 for button in [physgun_near_button,physgun_far_button]:
  touch_ui.add_child(button)
  button.hide()
 var scan_button := JohnScanner.button("РЕНТГЕН",_toggle_xray)
 scan_button.name = "XRay"
 touch_ui.add_child(scan_button)
 var grab_button := JohnScanner.button("ВЗЯТЬ / ОТПУСТИТЬ",func():
  if _physgun_equipped(): _throw_held()
  elif JohnArsenal.ITEMS[weapon_index].id=="throwing_knife" and not is_instance_valid(held_body): _throw_knife()
  else: _toggle_grab())
 grab_button.name = "Grab"
 touch_ui.add_child(grab_button)
 var jump_button := JohnScanner.button("ПРЫЖОК",func(): jump_requested=true)
 jump_button.name = "Jump"
 touch_ui.add_child(jump_button)
 for control in touch_ui.get_children():
  if control is Button: control.add_theme_font_size_override("font_size",18)
 fire_button.add_theme_font_size_override("font_size",22)
 jump_button.add_theme_font_size_override("font_size",20)
 recovery_panel = _panel(ui)
 recovery_panel.visible = false
 var recovery_column := VBoxContainer.new()
 recovery_panel.add_child(recovery_column)
 recovery_text = JohnScanner.label("",20,Color("e4bc92"))
 recovery_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
 recovery_column.add_child(recovery_text)
 recovery_button = JohnScanner.button("Восстановить игрока [H]",_restore_player)
 recovery_column.add_child(recovery_button)
 help = AcceptDialog.new()
 help.theme = ui.theme
 help.title = "Experiment John · Управление"
 help.about_to_popup.connect(func():
  _reset_touches()
  if _physgun_equipped(): _release_grab())
 help.dialog_text = "ТЫ В КОМНАТЕ НАБЛЮДЕНИЙ\n\nWASD — ходьба, Shift — быстрее, C — присесть.\nНажми по комнате, чтобы включить обзор мышью.\nЛКМ — действие оружия. R — перезарядка.\nПКМ — прицел; Z / колесо в оптике — 4× / 8×.\nE или кнопка + John — создать нового John, до 8 тел.\nПри взгляде на свободный пол John появится в точке прицела.\n\nTab — сканер выбранного John.\nНаведи прицел на другого John, чтобы выбрать его.\nВ сканере также есть список всех John и кнопка восстановления.\nВыбери орган на схеме или в списке: справа появится описание.\nX — включить рентген тела в комнате.\nEsc — закрыть сканер / освободить мышь.\n\nНа телефоне: левый круг — ходьба, правая часть экрана —\nобзор, кнопки — огонь, перезарядка и рентген.\n\nПопадания, потеря крови и повреждения органов\nизменяют состояние. Тело может потерять опору и упасть.\nВосстановление возвращает выбранного John в исходное состояние."
 ui.add_child(help)
 help.dialog_text += "\n\nОРУЖИЕ\n1 — пистолет, 2 — АК-44, 3 — дробовик, 4 — граната.\nКолесо мыши и список сверху также переключают оружие.\nАК-44 стреляет при удержании ЛКМ. Дробовик даёт дробь.\nДля гранаты выбери слот 4 и нажми огонь; взрыв через 2,4 с.\nR пополняет магазин или выдаёт следующую гранату."
 help.dialog_text += "\n\nПОЛИГОН\nB — выбор карты, создание предметов и сбросы с высоты.\nF — схватить / отпустить; G или огонь — бросить.\nПробел — прыгнуть. У вертикальной лестницы W / S — вверх / вниз.\nСмена карты очищает текущую сцену.\n\nФИЗИК-ГАН [P]\nЛКМ — поднять / отпустить. G — бросить. Колесо — расстояние.\nПКМ — закрепить в воздухе или освободить закреплённый объект."
 help.dialog_text += "\n\nИГРОК\nV или кнопка «Вид» — первое / третье лицо.\nКнопка «Игрок» показывает собственные органы и состояние.\nПадения, тяжёлые предметы и взрывы повреждают игрока.\nH / «Восстановить игрока» — здоровье и возврат на землю."
 help.dialog_text += "\n\nВЗРЫВЫ\nВолна и осколки учитываются отдельно в сканере.\nОсколки оставляют углубления; стены и предметы их останавливают.\nНа коже остаются следы взрывного воздействия.\n\nМодели пистолета, автомата и дробовика: Quaternius,\nUltimate Guns Pack · CC0 · quaternius.com"
 get_viewport().size_changed.connect(_layout)

func _layout() -> void:
 var sz := ui.size
 header.position = Vector2(14,12)
 header.size = Vector2(sz.x-28,78)
 action_row.position = Vector2(14,96)
 action_row.size = Vector2(sz.x-28,48)
 action_row.visible = not menu_open
 bottom.position = Vector2(14,sz.y-92)
 bottom.size = Vector2(sz.x-28,78)
 aim_dot.position = sz*0.5-Vector2(3,3)
 crosshair.position = sz*0.5-Vector2(9,23)
 aimed_label.position = Vector2(sz.x*0.5-200,sz.y*0.5+26)
 aimed_label.size = Vector2(400,58)
 scanner.position = Vector2(14,12)
 scanner.size = Vector2(sz.x-28,sz.y-24)
 sandbox.position = Vector2(20,16)
 sandbox.size = Vector2(sz.x-40,sz.y-32)
 recovery_panel.position = Vector2(sz.x*0.5-210,sz.y*0.5+110)
 recovery_panel.size = Vector2(420,110)
 recovery_panel.visible = (avatar.knocked_down or (is_instance_valid(zombie_arena) and zombie_arena.won)) and not menu_open
 touch_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 touch_ui.visible = mobile and not menu_open and not avatar.knocked_down
 bottom.visible = not menu_open
 header.visible = not menu_open
 if is_instance_valid(touch_loadout):
  touch_loadout.position = Vector2(20,16)
  touch_loadout.size = Vector2(sz.x-40,sz.y-32)
 var joystick_side := 180.0*touch_joystick_scale
 joystick.position = Vector2(35,sz.y-128-joystick_side)
 joystick.size = Vector2.ONE*joystick_side
 joystick_knob.size = Vector2.ONE*58.0*touch_joystick_scale
 _update_joystick_knob()
 fire_button.position = Vector2(sz.x-180,sz.y-274)
 fire_button.size = Vector2(156,108)
 aim_button.position = Vector2(sz.x-180,sz.y-352)
 aim_button.size = Vector2(156,64)
 scope_zoom_button.position = Vector2(sz.x-180,sz.y-428)
 scope_zoom_button.size = Vector2(156,62)
 touch_ui.get_node("Reload").position = Vector2(sz.x-230,sz.y-151)
 touch_ui.get_node("Reload").size = Vector2(210,54)
 physgun_near_button.position = Vector2(sz.x-230,sz.y-151)
 physgun_far_button.position = Vector2(sz.x-122,sz.y-151)
 physgun_near_button.size = Vector2(102,54)
 physgun_far_button.size = Vector2(102,54)
 touch_ui.get_node("XRay").position = Vector2(sz.x-355,sz.y-250)
 touch_ui.get_node("XRay").size = Vector2(152,60)
 touch_ui.get_node("Grab").position = Vector2(sz.x-395,sz.y-330)
 touch_ui.get_node("Grab").size = Vector2(208,64)
 touch_ui.get_node("Jump").position = Vector2(66+joystick_side,sz.y-208)
 touch_ui.get_node("Jump").size = Vector2(156,66)

func _track_zombie_subject(john: JohnSubject) -> void:
 john.blood_event.connect(_blood_effect)
 john.drip_event.connect(_blood_pool)
 audio.track(john)

func spawn_john(at_aim := true) -> JohnSubject:
 if subjects.size() >= MAX_SUBJECTS:
  _toast("В комнате уже 8 John")
  return null
 var point := spawn_sites[subjects.size()]
 if at_aim and not aim_hit.is_empty() and not aim_hit.collider.has_meta("john") and aim_hit.normal.y > 0.8:
  var candidate: Vector3 = aim_hit.position
  candidate.y = 0
  if _within_map(candidate) and candidate.distance_to(player.position)>1.3:
   candidate.y = aim_hit.position.y+0.035
   point = candidate
 for john in subjects:
  if john.position.distance_to(point)<1.1:
   point = spawn_sites[subjects.size()]
 var john := JohnSubject.new()
 john.number = next_number
 next_number += 1
 john.position = point
 add_child(john)
 john.wander_bounds = JohnMapCatalog.ITEMS[map_index].bounds.grow(-1)
 john.observer = player
 john.blood_event.connect(_blood_effect)
 john.drip_event.connect(_blood_pool)
 subjects.append(john)
 for other in subjects:
  other.neighbors = subjects.duplicate()
 _select_subject(john)
 total_label.text = "%02d / 08" % subjects.size()
 if is_instance_valid(audio):
  audio.track(john)
  audio.play_ui("restore")
 _toast("John #%d создан · Tab — состояние и органы" % john.number)
 return john

func _inspectable_subjects() -> Array[JohnSubject]:
 var actors: Array[JohnSubject] = subjects.duplicate()
 if is_instance_valid(zombie_arena):
  for enemy in zombie_arena.enemies:
   if is_instance_valid(enemy) and not enemy.is_queued_for_deletion(): actors.append(enemy.john_body)
 return actors

func _select_subject(john: JohnSubject) -> void:
 if selected == john:
  return
 if is_instance_valid(selected):
  selected.set_scan(false)
 selected = john
 if scanner.visible and not player_scan:
  selected.set_scan(scanner.xray_toggle.button_pressed)
 scanner.set_subjects(_inspectable_subjects(),selected)

func _select_index(index: int) -> void:
 if player_scan: return
 var actors := _inspectable_subjects()
 if index >= 0 and index<actors.size():
  _select_subject(actors[index])

func _toggle_scanner(value: Variant = null) -> void:
 var show := not scanner.visible if value==null else bool(value)
 if not show:
  _set_menu("")
  return
 player_scan = false
 if not is_instance_valid(selected):
  var actors := _inspectable_subjects()
  if actors.is_empty():
   _toast("Нет персонажей для сканирования")
   return
  _select_subject(actors[0])
 _set_menu("scanner" if show else "")

func _toggle_sandbox() -> void:
 _set_menu("" if sandbox.visible else "sandbox")

func _set_menu(kind: String) -> void:
 _reset_touches()
 if is_instance_valid(touch_loadout):
  if touch_loadout.visible and kind!="touch_loadout": touch_loadout.save_settings()
  touch_loadout.visible = kind=="touch_loadout"
 if is_instance_valid(audio): audio.play_ui("scan_open" if not kind.is_empty() else "scan_close")
 menu_open = not kind.is_empty()
 scanner.visible = kind=="scanner"
 sandbox.visible = kind=="sandbox"
 bottom.visible = not menu_open
 header.visible = not menu_open
 action_row.visible = not menu_open
 if is_instance_valid(selected):
  selected.set_scan(scanner.visible and not player_scan and scanner.xray_toggle.button_pressed)
 avatar.body.set_scan(scanner.visible and player_scan and scanner.xray_toggle.button_pressed)
 avatar.body.visible = not (scanner.visible and player_scan)
 if scanner.visible:
  scanner.set_subjects([avatar.body],avatar.body) if player_scan else scanner.set_subjects(_inspectable_subjects(),selected)
 else: player_scan = false
 if menu_open:
  _release_grab()
  Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 elif not mobile and "--capture" not in OS.get_cmdline_user_args() and "--custom-capture" not in OS.get_cmdline_user_args():
  Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
 weapon.visible = _show_view_weapon()
 crosshair.visible = not menu_open and not avatar.knocked_down
 aimed_label.visible = not menu_open and not avatar.knocked_down
 touch_ui.visible = mobile and not menu_open and not avatar.knocked_down

func _open_player_scan() -> void:
 player_scan = true
 _set_menu("scanner")

func _toggle_player_view() -> void:
 camera_third = not camera_third
 avatar.set_view(camera_third)
 _update_player_camera(1.0)
 _toast("Вид от третьего лица" if camera_third else "Вид от первого лица")

func _show_view_weapon() -> bool:
 return not menu_open and (_physgun_equipped() or not is_instance_valid(held_body)) and not avatar.knocked_down

func _restore_player() -> void:
 if is_instance_valid(zombie_arena):
  _switch_map(JohnMapCatalog.ZOMBIE_ARENA)
  stored_ammo = JohnArsenal.full_magazines()
  magazine = stored_ammo[weapon_index]
  _equip_weapon(weapon_index)
  return
 _travel(false)
 _toast("Игрок восстановлен · V — изменить вид · кнопка «Игрок» — собственный сканер")

func _player_downed() -> void:
 if not avatar.knocked_down: return
 player.collision_layer = 0
 player.collision_mask = 0
 player.velocity = Vector3.ZERO
 weapon.visible = false
 touch_ui.visible = false
 crosshair.visible = false
 aimed_label.visible = false
 avatar.set_view(camera_third)
 if not player_down_handled:
  _set_aim(false)
  reload_serial += 1
  reload_time = 0
  player_down_handled = true
  _release_grab()
  _unlock()
  _toast("Игрок получил тяжёлую травму · H — восстановиться",8)

func _player_prop_contacts() -> void:
 for other in player_hit_area.get_overlapping_bodies():
  if not other is JohnSandboxProp: continue
  var incoming: Vector3 = other.previous_velocity if other.previous_velocity.length_squared()>other.linear_velocity.length_squared() else other.linear_velocity
  if incoming.length()<5.5: continue
  var speed := (incoming-player.velocity).length()
  var part := "head" if other.global_position.y-player.global_position.y>1.35 else "torso"
  avatar.impact(part,speed,other.global_position,player.velocity+incoming*0.2,clampf(other.mass/8.0,0.3,2))
  if avatar.knocked_down:
   _player_downed()
   return

func _update_player_camera(dt: float) -> void:
 if camera_third or avatar.knocked_down:
  if not camera.top_level:
   var previous := camera.global_transform
   camera.top_level = true
   camera.global_transform = previous
  var center := avatar.focus_point() if avatar.knocked_down else player.global_position+Vector3.UP*1.15
  var orbit := Basis.from_euler(Vector3(-(look_pitch+recoil_offset.x)*0.75,look_yaw+recoil_offset.y,0))
  var desired := center+orbit*Vector3(0,0.9,3.3)
  var query := PhysicsRayQueryParameters3D.create(center,desired,17)
  var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
  if not obstruction.is_empty(): desired = obstruction.position+obstruction.normal*0.2
  if desired.distance_to(center)<0.3: desired = center+orbit*Vector3(0,0.5,0.4)
  var look_vector := center-desired
  var up := orbit.x if absf(look_vector.normalized().dot(Vector3.UP))>0.98 else Vector3.UP
  var target := Transform3D(Basis.looking_at(look_vector,up),desired)
  camera.global_transform = camera.global_transform.interpolate_with(target,clampf(dt*9,0,1))
 else:
  if camera.top_level:
   camera.top_level = false
   camera.position = Vector3(0,1.66,0)
  # The eye follows the posed head, then leans outside the front of the chest.
  # The neck is capped in the asset; neither eye nor torso can enclose the lens.
  var head_height: float = avatar.body.bodies.head.global_position.y-player.global_position.y+0.045
  var down := smoothstep(-0.15,1.35,-look_pitch)
  var desired := Vector3(0,head_height,-lerpf(0.18,0.30,down)-avatar.body.player_crouch*0.09)
  var start := player.to_global(Vector3(0,head_height,0))
  var query := PhysicsRayQueryParameters3D.create(start,player.to_global(desired),17)
  var hit := get_world_3d().direct_space_state.intersect_ray(query)
  if not hit.is_empty(): desired = player.to_local(hit.position+hit.normal*0.04)
  camera.position = camera.position.lerp(desired,1-exp(-dt*14))
  camera.rotation = Vector3(clampf(look_pitch+recoil_offset.x,-1.48,1.48),recoil_offset.y,0)

func _within_map(point: Vector3) -> bool:
 return JohnMapCatalog.ITEMS[map_index].bounds.has_point(Vector2(point.x,point.z))

func _switch_map(index: int,populate := true) -> void:
 index = JohnMapCatalog.valid(index)
 _set_simulation_speed(0,false)
 if is_instance_valid(audio): audio.set_environment(index)
 _cleanup_sandbox()
 if is_instance_valid(world_root):
  remove_child(world_root)
  world_root.queue_free()
 zombie_arena = null
 map_index = index
 if index==JohnMapCatalog.ZOMBIE_ARENA:
  arena = null
  zombie_arena = ZombieArena.new()
  zombie_arena.target = player
  zombie_arena.avatar = avatar
  zombie_arena.enemy_spawned.connect(_track_zombie_subject)
  world_root = zombie_arena
  add_child(world_root)
  spawn_sites.assign(JohnMapCatalog.sites(index))
 elif index==1:
  arena = JohnPlayground.new()
  world_root = arena
  add_child(arena)
  _holiday_decor()
  spawn_sites.assign([Vector3(0,0,0),Vector3(-3,0,0),Vector3(3,0,0),Vector3(-4,0,4),Vector3(4,0,4),Vector3(0,0,6),Vector3(-6,0,6),Vector3(6,0,6)])
  if populate:
   for i in 6: _make_prop(JohnSandboxProp.ITEMS[i].id,Vector3(7+float(i%3)*1.8,1.8,14+float(i/3)*2))
 elif index>=2:
  arena = null
  var extra := JohnExtraMap.new()
  extra.index = index
  world_root = extra
  add_child(extra)
  spawn_sites.assign(JohnMapCatalog.sites(index))
  if populate:
   for i in 6: _make_prop(JohnSandboxProp.ITEMS[i].id,Vector3(-1.7+float(i%2)*3.4,1.8,9+float(i/2)*2))
 else:
  arena = null
  _make_room()
 sandbox.map_picker.select(index)
 sandbox.feedback.text = JohnMapCatalog.ITEMS[index].name+" · до 8 John и 32 предметов. Сбросы с высоты — на карте 02."
 _travel(false)
 if populate and not is_instance_valid(zombie_arena): spawn_john(false)
 _set_menu("")
 _toast(JohnMapCatalog.ITEMS[index].name+" · B — карты и предметы · F — взять",7)

func _save_arrangement(path: String = JohnArrangement.PATH) -> void:
 if is_instance_valid(zombie_arena):
  sandbox.feedback.text = "Расстановка сохраняется на картах песочницы."
  return
 var actors: Array[Dictionary] = []
 for john in subjects:
  actors.append({"pose":john.spawn_transform})
 var items: Array[Dictionary] = []
 for prop in props:
  if is_instance_valid(prop) and not prop.is_queued_for_deletion():
   items.append({"kind":prop.kind,"pose":prop.global_transform.orthonormalized()})
 var error := JohnArrangement.save(map_index,actors,items,path)
 if error==OK:
  sandbox.feedback.text = "Расстановка сохранена · %d John · %d предметов." % [actors.size(),items.size()]
 elif error==ERR_INVALID_DATA:
  sandbox.feedback.text = "Перемести тела и предметы внутрь площадки и повтори сохранение."
 else:
  sandbox.feedback.text = "Не удалось записать расстановку."

func _load_arrangement(path: String = JohnArrangement.PATH) -> void:
 var saved := JohnArrangement.load_saved(path)
 if saved.is_empty():
  sandbox.feedback.text = "Расстановка отсутствует или файл повреждён."
  return
 if saved.map!=map_index:
  _switch_map(saved.map,false)
 else:
  _cleanup_sandbox()
 next_number = 1
 for data in saved.actors:
  var john := spawn_john(false)
  john.spawn_transform = data.pose
  john.reset_condition()
 for data in saved.props:
  var prop := _make_prop(data.kind,data.pose.origin)
  prop.global_transform = data.pose
  prop.reset_physics_interpolation()
 _set_menu("")
 _toast("Расстановка восстановлена · %d John · %d предметов" % [subjects.size(),props.size()],4)

func _set_simulation_speed(index: int,announce := true) -> void:
 simulation_speed = clampi(index,0,SIMULATION_SPEEDS.size()-1)
 Engine.time_scale = SIMULATION_SPEEDS[simulation_speed]
 if is_instance_valid(sandbox): sandbox.speed_picker.select(simulation_speed)
 if announce:
  var text := "Скорость симуляции · %s" % sandbox.speed_picker.get_item_text(simulation_speed)
  sandbox.feedback.text = text
  _toast(text,2.0)

func _quit_game() -> void:
 if quitting: return
 quitting = true
 _unlock()
 audio.stop_all()
 # Let the audio server process the stopped streams before freeing the scene.
 await get_tree().process_frame
 await get_tree().process_frame
 get_tree().quit()

func _exit_tree() -> void:
 Engine.time_scale = 1.0

func _restore_subjects() -> void:
 if subjects.is_empty():
  sandbox.feedback.text = "Сначала создай John."
  return
 _release_grab()
 for john in subjects: john.reset_condition()
 _clear_effects()
 if is_instance_valid(selected): scanner.set_subjects(_inspectable_subjects(),selected)
 sandbox.feedback.text = "Все John восстановлены. Предметы и карта сохранены."
 _toast("John восстановлены",2.0)

func _cleanup_sandbox() -> void:
 _release_grab()
 aim_hit = {}
 _clear_effects()
 for john in subjects:
  remove_child(john)
  john.queue_free()
 subjects.clear()
 selected = null
 for prop in props:
  if is_instance_valid(prop): prop.queue_free()
 props.clear()
 if is_instance_valid(total_label): total_label.text = "00 / 08"
 if is_instance_valid(sandbox): sandbox.feedback.text = "Тела, предметы и следы убраны."

func _clear_effects() -> void:
 if is_instance_valid(combat_effects): combat_effects.clear()
 shot_impacts.clear()
 _clear_blood()
 for effects in [live_grenades,thrown_weapons,fire_patches]:
  for effect in effects:
   if is_instance_valid(effect):
    effect.process_mode = Node.PROCESS_MODE_DISABLED
    effect.queue_free()
  effects.clear()
 for mark in impact_marks:
  if is_instance_valid(mark): mark.queue_free()
 impact_marks.clear()

func _make_prop(kind: String,point: Vector3) -> JohnSandboxProp:
 if props.size()>=JohnArrangement.MAX_PROPS:
  sandbox.feedback.text = "На карте уже 32 предмета. Очисти сцену или используй существующие."
  return null
 var prop := JohnSandboxProp.new()
 prop.kind = kind
 prop.position = point
 world_root.add_child(prop)
 props.append(prop)
 return prop

func _sandbox_spawn(kind: String,height: float) -> void:
 if height>0 and map_index!=1:
  sandbox.feedback.text = "Для сбросов выбери карту 02 · Полигон падений."
  return
 var hit := _ray()
 var point := camera.global_position-camera.global_basis.z*2.8
 if kind=="john":
  var ground_query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*2,point+Vector3.DOWN*30,17)
  var ground := get_world_3d().direct_space_state.intersect_ray(ground_query)
  if not ground.is_empty() and ground.normal.y>0.65: point = ground.position+Vector3.UP*0.035
 if not hit.is_empty() and hit.normal.y>0.65 and camera.global_position.distance_to(hit.position)<18 and not hit.collider.has_meta("john"):
  point = hit.position+Vector3.UP*(0.08 if kind=="john" else (1.6 if kind=="ladder" else 0.65))
 if height>0: point = JohnPlayground.DROP+Vector3.UP*height
 if not _within_map(point):
  sandbox.feedback.text = "Выбери место внутри карты."
  return
 if kind=="john":
  var john := spawn_john(false)
  if not john:
   sandbox.feedback.text = "На карте уже 8 John."
   return
  _move_subject(john,point)
  john.spawn_transform.origin = point
  if height>0: john.enable_ragdoll()
 else:
  if not _make_prop(kind,point): return
 _set_menu("")
 var title := "John"
 for item in JohnSandboxProp.ITEMS:
  if item.id==kind: title = item.name
 _toast("Создано: %s%s" % [title," · свободное падение с %.0f м" % height if height>0 else " · F — взять"])

func _move_subject(john: JohnSubject,point: Vector3) -> void:
 var delta: Vector3 = point+Vector3.UP*0.88-john.bodies.pelvis.global_position
 john.global_position += delta
 for body: RigidBody3D in john.bodies.values():
  body.global_position += delta
  body.linear_velocity = Vector3.ZERO
  body.angular_velocity = Vector3.ZERO
  body.previous_velocity = Vector3.ZERO
  body.reset_physics_interpolation()
 john.drive_targets.clear()
 john._sync_skin(false)

func _drop_selected(height: float) -> void:
 if map_index!=1:
  sandbox.feedback.text = "Сбросы находятся на карте 02 · Полигон падений."
  return
 if not is_instance_valid(selected):
  sandbox.feedback.text = "Сначала создай или выбери John."
  return
 _move_subject(selected,JohnPlayground.DROP+Vector3.UP*height)
 selected.enable_ragdoll()
 _set_menu("")
 _toast("John #%d · сброс с %.0f м" % [selected.number,height])

func _travel(high: bool) -> void:
 if high and map_index!=1:
  sandbox.feedback.text = "Башня доступна на карте 02."
  return
 _release_grab()
 player.position = Vector3(-4,14.15,-12) if high else JohnMapCatalog.ITEMS[map_index].spawn
 _clear_recoil()
 player.velocity = Vector3.ZERO
 look_pitch = -0.40 if high else -0.045
 look_yaw = -PI/2 if high else 0
 player.rotation.y = look_yaw
 camera.rotation.x = look_pitch
 player.reset_physics_interpolation()
 if is_instance_valid(avatar):
  avatar.reset_at(player.global_transform)
  player_down_handled = false
  avatar.set_view(camera_third)
  player.collision_layer = 4
  player.collision_mask = 27 | Zombie.MOVEMENT_LAYER
  _update_player_camera(1.0)
 if is_instance_valid(sandbox): _set_menu("")

func _physgun_equipped() -> bool:
 return weapon_index==JohnArsenal.PHYSGUN_INDEX

func _physgun_controls() -> String:
 if mobile: return "Поднять / отпустить · закрепить / освободить · бросить"
 return "ЛКМ — поднять / отпустить · ПКМ — закрепить / освободить · G — бросить · колесо — расстояние"

func _physgun_target() -> Dictionary:
 var start := camera.global_position
 var query := PhysicsRayQueryParameters3D.create(start,start-camera.global_basis.z*PHYSGUN_RANGE,19 | Zombie.DAMAGE_LAYERS)
 var hit := get_world_3d().direct_space_state.intersect_ray(query)
 if not hit.is_empty() and hit.collider is RigidBody3D:
  var target: RigidBody3D = hit.collider
  var john := target.get_parent() as JohnSubject
  var animated_zombie := john!=null and john.is_zombie_body and not john.ragdoll
  if not target.is_queued_for_deletion() and (not target.freeze or target.has_meta(PHYSGUN_FROZEN) or animated_zombie): return hit
 return {}

func _change_physgun_distance(delta: float) -> void:
 if not _physgun_equipped() or menu_open or not is_instance_valid(held_body): return
 var min_distance := 4.5 if camera_third else 1.65
 physgun_distance = clampf(physgun_distance+delta,min_distance,PHYSGUN_RANGE)

func _toggle_physgun_freeze() -> void:
 if menu_open or avatar.knocked_down: return
 if is_instance_valid(held_body):
  held_body.linear_velocity = Vector3.ZERO
  held_body.angular_velocity = Vector3.ZERO
  held_body.set_meta(PHYSGUN_FROZEN,true)
  held_body.freeze = true
  _release_grab()
  _toast("Объект закреплён · наведи на него, чтобы освободить")
  return
 var hit := _physgun_target()
 if hit.is_empty() or not hit.collider.freeze: return
 var body: RigidBody3D = hit.collider
 body.remove_meta(PHYSGUN_FROZEN)
 body.freeze = false
 body.sleeping = false
 _toast("Объект освобождён")

func _update_physgun_beam() -> void:
 if not _physgun_equipped() or not is_instance_valid(held_body) or menu_open or avatar.knocked_down:
  physgun_beam.hide()
  return
 var start := avatar.carried_weapon.to_global(JohnArsenal.ITEMS[weapon_index].muzzle)
 var end := held_body.to_global(held_local)
 var beam := end-start
 if beam.length_squared()<0.0001:
  physgun_beam.hide()
  return
 var beam_basis := Basis(Quaternion(Vector3.UP,beam.normalized()))
 physgun_beam.global_transform = Transform3D(beam_basis.scaled_local(Vector3(1,beam.length(),1)),(start+end)*0.5)
 physgun_beam.show()

func _toggle_grab() -> void:
 if menu_open or avatar.knocked_down: return
 if is_instance_valid(held_body):
  _release_grab()
  return
 var physgun := _physgun_equipped()
 var hit := _physgun_target() if physgun else _ray()
 if hit.is_empty() or not hit.collider is RigidBody3D or (not physgun and (hit.collider.freeze or camera.global_position.distance_to(hit.position)>4.5)):
  _toast("Наведи на предмет или John в пределах 12 м" if physgun else "Подойди ближе и наведи на предмет или John")
  return
 _set_aim(false)
 if is_instance_valid(audio): audio.play_at("grab",hit.position,0.85,"grab",0.15)
 held_body = hit.collider
 held_local = held_body.to_local(hit.position)
 if physgun:
  if held_body.has_meta(PHYSGUN_FROZEN):
   held_body.remove_meta(PHYSGUN_FROZEN)
   held_body.freeze = false
  physgun_distance = clampf(camera.global_position.distance_to(hit.position),4.5 if camera_third else 1.65,PHYSGUN_RANGE)
 held_body.sleeping = false
 if held_body.has_meta("john"):
  var john: JohnSubject = held_body.get_meta("john")
  _select_subject(john)
  john.enable_ragdoll()
 _toast(_physgun_controls() if physgun else "Физический захват · F — отпустить · G / огонь — бросить",8)

func _release_grab() -> void:
 if is_instance_valid(held_body) and is_instance_valid(audio): audio.play_at("grab",held_body.global_position,0.45,"release",0.15)
 held_body = null
 if is_instance_valid(physgun_beam): physgun_beam.hide()

func _throw_held() -> void:
 if not is_instance_valid(held_body):
  if JohnArsenal.ITEMS[weapon_index].id=="throwing_knife": _throw_knife()
  return
 if is_instance_valid(audio): audio.play_at("throw",held_body.global_position,1.0,"throw",0.15)
 var launch_velocity := -camera.global_basis.z*5.5+Vector3.UP*1.1
 var john := held_body.get_parent() as JohnSubject if _physgun_equipped() else null
 if john:
  for part: RigidBody3D in john.bodies.values():
   if not part.freeze and part.collision_layer!=0: part.apply_central_impulse(launch_velocity*part.mass)
 else: held_body.apply_central_impulse(launch_velocity*held_body.mass)
 _release_grab()
 _toast("Брошено" if _physgun_equipped() else "Брошено · F — взять снова")

func _drive_grab(_dt: float) -> void:
 if not is_instance_valid(held_body): return
 var distance := maxf(physgun_distance,4.5) if camera_third else physgun_distance
 var target := camera.global_position-camera.global_basis.z*(distance if _physgun_equipped() else 2.4)
 var query := PhysicsRayQueryParameters3D.create(camera.global_position,target,1)
 var obstacle := get_world_3d().direct_space_state.intersect_ray(query)
 if not obstacle.is_empty(): target = obstacle.position+obstacle.normal*0.4
 var anchor := held_body.global_transform*held_local
 if anchor.distance_to(camera.global_position)>(PHYSGUN_RANGE+3.0 if _physgun_equipped() else 7.0):
  _release_grab()
  return
 var offset := anchor-held_body.global_position
 var velocity := held_body.linear_velocity+held_body.angular_velocity.cross(offset)
 var acceleration := ((target-anchor)*38-velocity*10+Vector3.UP*9.8).limit_length(60)
 var john := held_body.get_parent() as JohnSubject if _physgun_equipped() else null
 if john:
  # Carry the ragdoll's weight across its connected bodies while steering by the hit point.
  for part: RigidBody3D in john.bodies.values():
   if part.freeze or part.collision_layer==0: continue
   part.apply_force(acceleration*part.mass,offset.limit_length(0.18) if part==held_body else Vector3.ZERO)
 else: held_body.apply_force(acceleration*held_body.mass,offset)

func _toggle_xray() -> void:
 if is_instance_valid(selected):
  selected.set_scan(not selected.scan_enabled)
  _toast("Рентген John #%d: %s" % [selected.number,"включён" if selected.scan_enabled else "выключен"])

func _restore_selected() -> void:
 if is_instance_valid(audio): audio.play_ui("restore")
 if player_scan:
  _restore_player()
  return
 if is_instance_valid(selected) and not selected.is_zombie_body:
  selected.reset_condition()
  scanner.refresh()
  _toast("John #%d восстановлен" % selected.number)

func _blood_effect(point: Vector3, direction: Vector3, amount: float) -> void:
 if not blood_drop_mesh:
  blood_drop_mesh = QuadMesh.new()
  blood_drop_mesh.size = Vector2(0.013,0.029)
  blood_drop_material = JohnArt.mat(Color("a72d35"),0,false,true)
  blood_drop_material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
  var gradient := Gradient.new()
  gradient.set_color(0,Color.WHITE)
  gradient.set_color(1,Color(1,1,1,0))
  gradient.add_point(0.58,Color(1,1,1,0.87))
  var texture := GradientTexture2D.new()
  texture.gradient = gradient
  texture.fill = GradientTexture2D.FILL_RADIAL
  texture.fill_from = Vector2(0.5,0.5)
  texture.fill_to = Vector2(1,0.5)
  texture.width = 32
  texture.height = 32
  blood_drop_material.albedo_texture = texture
 var drops := CPUParticles3D.new()
 drops.mesh = blood_drop_mesh
 drops.material_override = blood_drop_material
 drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 drops.one_shot = true
 drops.amount = clampi(int(6+amount*12),6,16 if OS.has_feature("mobile") else 24)
 drops.lifetime = 0.54
 drops.explosiveness = 0.93
 drops.direction = direction+Vector3.UP*0.2
 drops.spread = 47
 drops.initial_velocity_min = 0.4
 drops.initial_velocity_max = 1.9+amount
 drops.gravity = Vector3(0,-8,0)
 drops.scale_amount_min = 0.6
 drops.scale_amount_max = 1.4
 drops.local_coords = false
 add_child(drops)
 drops.global_position = point
 drops.emitting = true
 blood_particles.append(drops)
 if blood_particles.size()>24:
  var old: CPUParticles3D = blood_particles.pop_front()
  if is_instance_valid(old): old.queue_free()
 var drop_id := drops.get_instance_id()
 get_tree().create_timer(1.0).timeout.connect(func():
  if is_instance_id_valid(drop_id):
   var existing: Node = instance_from_id(drop_id)
   blood_particles.erase(existing)
   existing.queue_free())
 _blood_pool(point,amount)

func _blood_pool(point: Vector3,amount: float) -> void:
 var ray := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.05,point+Vector3.DOWN*5,1)
 var hit := get_world_3d().direct_space_state.intersect_ray(ray)
 if hit.is_empty():
  return
 var pool: JohnBloodPool
 var largest_gap := 0.11+sqrt(amount)*0.10
 for candidate in blood_pools:
  var distance := candidate.merge_distance(hit.position,hit.normal)
  if distance<largest_gap:
   pool = candidate
   largest_gap = distance
 if not pool:
  if blood_pools.size()>=48:
   var oldest: JohnBloodPool = blood_pools.pop_front()
   oldest.queue_free()
  pool = JohnBloodPool.new()
  add_child(pool)
  pool.setup(hit.position,hit.normal)
  blood_pools.append(pool)
 pool.add_drop(hit.position,amount)

func _clear_blood() -> void:
 for pool in blood_pools: pool.queue_free()
 blood_pools.clear()
 for drops in blood_particles:
  if is_instance_valid(drops): drops.queue_free()
 blood_particles.clear()
 _toast("Пятна крови на полу убраны")

func _unlock() -> void:
 _clear_recoil()
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
 _reset_touches()

func _ray(direction := Vector3.ZERO) -> Dictionary:
 var start := camera.global_position
 var forward: Vector3 = -camera.global_basis.z if direction == Vector3.ZERO else direction.normalized()
 var query := PhysicsRayQueryParameters3D.create(start,start+forward*65,19 | Zombie.DAMAGE_LAYERS)
 return get_world_3d().direct_space_state.intersect_ray(query)

func _clear_recoil() -> void:
 recoil_offset = Vector2.ZERO
 recoil_velocity = Vector2.ZERO

func _kick_weapon(item: Dictionary) -> void:
 var kick: float = {"pistol":0.026,"ak44":0.014,"shotgun":0.052,"sniper":0.044}.get(item.id,0.0)
 kick *= lerpf(1.0,0.60,aim_blend)
 recoil_velocity += Vector2(kick*38,aim_rng.randf_range(-0.24,0.24)*kick*38)
 recoil_velocity = recoil_velocity.limit_length(3.0)

func _step_recoil(dt: float) -> void:
 var omega := 18.0
 var decay := exp(-omega*dt)
 var movement := recoil_velocity+recoil_offset*omega
 recoil_offset = (recoil_offset+movement*dt)*decay
 recoil_velocity = (recoil_velocity-movement*omega*dt)*decay
 recoil_offset.x = clampf(recoil_offset.x,-0.015,0.095)
 recoil_offset.y = clampf(recoil_offset.y,-0.035,0.035)

func _apply_firearm_impacts(item: Dictionary) -> void:
 var force: float = JohnArsenal.IMPACTS[item.id].push
 for hit: Dictionary in shot_impacts.values():
  if not is_instance_valid(hit.john): continue
  var falloff := lerpf(1,0.35,clampf(float(hit.distance)/25,0,1))
  var fraction := clampf(float(hit.count)/maxf(1,float(item.pellets)),0,1)
  var regions: Dictionary = hit.get("regions",{})
  hit.john.receive_projectile_impact(hit.part,hit.point,hit.direction,force*falloff*fraction,regions)
  var best: Dictionary = {}
  var scatter: bool = item.id=="shotgun"
  var shatter := false
  for candidate: Dictionary in regions.values():
   if candidate.part=="head":
    if float(item.damage)*candidate.count<32.0: continue
    if scatter and candidate.count>=3 and candidate.distance<1.6:
     best = candidate
     shatter = true
     break
   elif candidate.part.get_slice("_",0) not in ["arm","forearm","hand","thigh","shin","foot"] or not scatter or candidate.distance>2.2 or candidate.count<2:
    continue
   if best.is_empty() or candidate.count>best.count: best = candidate
  if not best.is_empty():
   var crater: float = JohnArsenal.IMPACTS[item.id].exit_radius
   if scatter: crater *= lerpf(0.65,1.0,clampf(float(best.count)/4.0,0.0,1.0))
   hit.john.receive_clay_break(best.part,best.skin_hit,best.direction,crater,shatter)

func _shoot() -> void:
 if menu_open or avatar.knocked_down or cooldown>0 or reload_time>0:
  return
 if _physgun_equipped():
  _toggle_grab()
  return
 if is_instance_valid(held_body):
  _throw_held()
  return
 var mode := JohnArsenal.mode(weapon_index)
 if mode=="melee":
  _start_melee()
  return
 if magazine<=0:
  if is_instance_valid(audio): audio.play_at("empty",camera.global_position,0.7,"empty",0.4)
  _reload()
  return
 var item: Dictionary = JohnArsenal.ITEMS[weapon_index]
 magazine -= 1
 stored_ammo[weapon_index] = magazine
 shot_count += 1
 cooldown = item.interval
 recoil = 1
 if mode=="throw":
  _throw_weapon(item.id)
  return
 if item.id == "grenade":
  _throw_grenade()
  return
 var at_muzzle: Transform3D = avatar.carried_weapon.global_transform*Transform3D(Basis.IDENTITY,item.muzzle)
 combat_effects.shot(at_muzzle,item.id)
 var profile: Dictionary = JohnArsenal.IMPACTS[item.id]
 shot_impacts.clear()
 for i in int(item.pellets):
  var direction: Vector3 = (-camera.global_basis.z+camera.global_basis.x*aim_rng.randf_range(-item.spread,item.spread)*lerpf(1.0,0.35,aim_blend)+camera.global_basis.y*aim_rng.randf_range(-item.spread,item.spread)*lerpf(1.0,0.35,aim_blend)).normalized()
  _cast_shot(direction,item.damage,float(item.get("range",65.0)),true,profile,i<2)
 _apply_firearm_impacts(item)
 _kick_weapon(item)
 if is_instance_valid(audio):
  audio.play_at(item.id,at_muzzle.origin,1.0,"gun",0.045)
  get_tree().create_timer(0.13).timeout.connect(func():
   if is_instance_valid(audio): audio.play_at("case",player.global_position+player.global_basis.x*0.5,0.6,"case",0.05))

func _cast_shot(direction: Vector3,damage: float,max_range := 65.0,batch := false,profile: Dictionary = {},show_effect := true) -> Vector3:
 pellet_count += 1
 var destination := camera.global_position+direction*max_range
 var exclusions: Array[RID] = []
 for attempt in 16:
  var query := PhysicsRayQueryParameters3D.create(camera.global_position,destination,19 | Zombie.DAMAGE_LAYERS)
  query.exclude = exclusions
  var hit := get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty(): return destination
  var collider: Object = hit.collider
  if collider.has_meta("john"):
   var john: JohnSubject = collider.get_meta("john")
   var part: String = collider.get_meta("part")
   var skin_hit := john.clay_skin.surface_hit(part,hit.position,direction)
   if skin_hit.is_empty():
    exclusions.append(collider.get_rid())
    continue
   _select_subject(john)
   var organs := john.receive_shot(part,skin_hit.point,direction,damage,skin_hit,false,0.0 if batch else 2.5,profile)
   if batch:
    var key := john.get_instance_id()
    if not shot_impacts.has(key): shot_impacts[key] = {"john":john,"part":part,"point":skin_hit.point,"direction":direction,"count":0,"distance":camera.global_position.distance_to(skin_hit.point),"regions":{}}
    var regions: Dictionary = shot_impacts[key].regions
    if not regions.has(part):
     regions[part] = {"part":part,"skin_hit":skin_hit,"point":skin_hit.point,"direction":direction,"distance":camera.global_position.distance_to(skin_hit.point),"count":0}
    var regional: Dictionary = regions[part]
    regional.count += 1
    regional.point = Vector3(regional.point).lerp(skin_hit.point,1.0/float(regional.count))
    shot_impacts[key].count += 1
   _toast("%s · %s" % [john.display_name(),", ".join(organs) if not organs.is_empty() else JohnSubject.region_name(part)])
   return skin_hit.point
  var material := "stone"
  if collider.has_meta("sandbox_prop"):
   var kind: String = collider.get_meta("sandbox_prop")
   material = "wood" if kind in ["crate","chair","plank"] else "metal"
  if is_instance_valid(audio): audio.play_at("hit_"+material,hit.position,0.75,"bullet_impact",0.055)
  if show_effect: combat_effects.surface_hit(hit.position,hit.normal,material)
  if collider is RigidBody3D: collider.apply_impulse(direction*3.0,hit.position-collider.global_position)
  var mark := JohnArt.cylinder(self,0.012,0.002,hit.position+hit.normal*0.001,Color("5e5040"))
  mark.basis = Basis(Quaternion(Vector3.UP,hit.normal))
  if collider is RigidBody3D: mark.reparent(collider,true)
  impact_marks.append(mark)
  if impact_marks.size()>30:
   var old_mark: Node3D = impact_marks.pop_front()
   if is_instance_valid(old_mark): old_mark.queue_free()
  return hit.position
 return destination

func _cycle_scope() -> void:
 if not bool(JohnArsenal.ITEMS[weapon_index].get("scope",false)): return
 scope_power = 8 if scope_power==4 else 4
 scope_zoom_button.text = "ОПТИКА %d×" % scope_power
 if is_instance_valid(audio): audio.play_ui()

func _secondary_action() -> void:
 if _physgun_equipped():
  _toggle_physgun_freeze()
 elif JohnArsenal.mode(weapon_index)=="melee":
  if not menu_open and not avatar.knocked_down and cooldown<=0 and reload_time<=0 and not is_instance_valid(held_body): _start_melee(true)
 else: _set_aim(not aim_requested)

func _throw_knife() -> void:
 if menu_open or avatar.knocked_down or cooldown>0 or reload_time>0: return
 if magazine<=0:
  _reload()
  return
 melee_pending = false
 melee_elapsed = -1
 magazine -= 1
 stored_ammo[weapon_index] = magazine
 cooldown = float(JohnArsenal.ITEMS[weapon_index].interval)
 _throw_weapon("throwing_knife")

func _start_melee(stab := false) -> void:
 cooldown = float(JohnArsenal.ITEMS[weapon_index].interval)
 melee_stab = stab
 melee_duration = 0.40 if stab else 0.48
 melee_elapsed = 0.0
 melee_pending = true
 _set_aim(false)
 if is_instance_valid(audio): audio.play_at("blade_swing",camera.global_position,0.65,"swing",0.1)

func _step_melee(dt: float) -> void:
 if melee_elapsed<0: return
 if menu_open or avatar.knocked_down:
  melee_pending = false
  melee_elapsed = -1
  return
 melee_elapsed += dt
 if melee_pending and melee_elapsed>=melee_duration*0.46:
  melee_pending = false
  _melee_contact()
 if melee_elapsed>=melee_duration: melee_elapsed = -1

func _melee_contact() -> bool:
 var item: Dictionary = JohnArsenal.ITEMS[weapon_index]
 if JohnArsenal.mode(weapon_index)!="melee": return false
 var best: Dictionary = {}
 var closest := INF
 var origin: Vector3 = camera.global_position
 var sweep := [Vector2.ZERO,Vector2(-0.02,0),Vector2(0.02,0)] if melee_stab else [Vector2.ZERO,Vector2(-0.22,-0.07),Vector2(-0.11,-0.035),Vector2(0.11,0.035),Vector2(0.22,0.07)]
 for offset in sweep:
  var direction: Vector3 = (-camera.global_basis.z+camera.global_basis.x*offset.x+camera.global_basis.y*offset.y).normalized()
  var hit := _blade_ray(origin,direction,float(item.range))
  if hit.is_empty(): continue
  var distance: float = origin.distance_to(hit.position)
  if distance<closest:
   best = hit
   best["direction"] = direction
   closest = distance
 if best.is_empty(): return false
 var profile: Dictionary = JohnArsenal.IMPACTS[item.id]
 var stroke := (-camera.global_basis.x-camera.global_basis.y*0.35).normalized()
 var depth: float = profile.reach*(1.22 if melee_stab else 0.62)
 var collider: Object = best.collider
 if collider.has_meta("john"):
  var john: JohnSubject = collider.get_meta("john")
  john.receive_cut(collider.get_meta("part"),best.position,best.direction,float(item.damage),depth,stroke,melee_stab,profile,best.skin_hit)
  _select_subject(john)
  melee_hits += 1
 elif collider is RigidBody3D:
  collider.apply_impulse(best.direction*float(profile.push),best.position-collider.global_position)
 if is_instance_valid(audio): audio.play_at("blade_hit",best.position,0.65,"blade_hit",0.08)
 return true

func _blade_ray(origin: Vector3,direction: Vector3,reach: float) -> Dictionary:
 var end := origin+direction*reach
 var excluded: Array[RID] = []
 for attempt in 8:
  var query := PhysicsRayQueryParameters3D.create(origin,end,19 | Zombie.DAMAGE_LAYERS)
  query.exclude = excluded
  var hit := get_world_3d().direct_space_state.intersect_ray(query)
  if hit.is_empty() or not hit.collider.has_meta("john"): return hit
  var john: JohnSubject = hit.collider.get_meta("john")
  var part: String = hit.collider.get_meta("part")
  var surface := john.clay_skin.surface_hit(part,hit.position,direction)
  if not surface.is_empty() and origin.distance_squared_to(surface.point)<=reach*reach:
   hit.position = surface.point
   hit.skin_hit = surface
   return hit
  excluded.append(hit.collider.get_rid())
 return {}

func _throw_weapon(kind: String) -> JohnThrownWeapon:
 if thrown_weapons.size()>=12:
  var oldest: JohnThrownWeapon = thrown_weapons.pop_front()
  if is_instance_valid(oldest): oldest.queue_free()
 var projectile := JohnThrownWeapon.new()
 projectile.kind = kind
 add_child(projectile)
 var origin := camera.global_position
 var launch := origin-camera.global_basis.z*0.55-Vector3.UP*0.10
 var query := PhysicsRayQueryParameters3D.create(origin,launch,17)
 var obstruction := get_world_3d().direct_space_state.intersect_ray(query)
 if not obstruction.is_empty(): launch = obstruction.position+obstruction.normal*0.10
 var velocity := -camera.global_basis.z*(16.0 if kind=="throwing_knife" else 8.5)+Vector3.UP*(0.5 if kind=="throwing_knife" else 2.0)+player.velocity*0.25
 projectile.arm(launch,velocity,player.get_rid())
 projectile.impact.connect(_thrown_contact)
 projectile.tree_exiting.connect(func(): thrown_weapons.erase(projectile))
 thrown_weapons.append(projectile)
 if is_instance_valid(audio): audio.play_at("throw",launch,0.7,"new_throw",0.1)
 return projectile

func _thrown_contact(projectile: JohnThrownWeapon,hit: Dictionary) -> void:
 var direction := projectile.flight_velocity.normalized()
 var collider: Node = hit.collider
 if projectile.kind=="molotov":
  if collider.has_meta("john"):
   var john: JohnSubject = collider.get_meta("john")
   john.receive_projectile_impact(collider.get_meta("part"),hit.position,direction,JohnArsenal.IMPACTS.molotov.push)
   john.receive_heat(collider.get_meta("part"),hit.position,4.0)
  if is_instance_valid(audio): audio.play_at("bottle_break",hit.position,1.0,"bottle",0.1)
  _ignite(hit.position+hit.normal*0.08,projectile.flight_velocity,hit.normal)
  projectile.queue_free()
  return
 var speed_scale := clampf(projectile.flight_velocity.length()/16.0,0.50,1.25)
 var profile: Dictionary = JohnArsenal.IMPACTS.throwing_knife.duplicate()
 profile.push *= speed_scale
 if collider.has_meta("john"):
  var john: JohnSubject = collider.get_meta("john")
  var part: String = collider.get_meta("part")
  john.receive_cut(part,hit.position,direction,32.0*speed_scale,float(profile.reach),Vector3.ZERO,true,profile,hit.get("skin_hit",{}))
  _select_subject(john)
  throw_hits += 1
 elif collider is RigidBody3D:
  collider.apply_impulse(direction*float(profile.push),hit.position-collider.global_position)
 projectile.global_position = hit.position-direction*0.16
 projectile.set_meta("embedded_throwing_knife",true)
 if collider is Node3D: projectile.reparent(collider,true)
 if is_instance_valid(audio): audio.play_at("blade_hit",hit.position,0.8,"knife_hit",0.1)

func _ignite(point: Vector3,velocity := Vector3.ZERO,impact_normal := Vector3.UP) -> JohnFirePatch:
 if fire_patches.size()>=4:
  var oldest: JohnFirePatch = fire_patches.pop_front()
  if is_instance_valid(oldest): oldest.queue_free()
 var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.2,point-Vector3.UP*4,17)
 var ground := get_world_3d().direct_space_state.intersect_ray(query)
 if not ground.is_empty(): point = ground.position+Vector3.UP*0.035
 var patch := JohnFirePatch.new()
 patch.game = self
 patch.impact_velocity = velocity
 patch.impact_normal = impact_normal
 add_child(patch)
 patch.global_position = point
 patch.build_spill()
 patch.tree_exiting.connect(func(): fire_patches.erase(patch))
 fire_patches.append(patch)
 ignitions += 1
 return patch

func _throw_grenade() -> void:
 var grenade := JohnGrenade.new()
 add_child(grenade)
 grenade.add_collision_exception_with(player)
 grenade.global_position = avatar.body.bodies.hand_l.global_position-camera.global_basis.z*0.28
 grenade.linear_velocity = -camera.global_basis.z*8+Vector3.UP*2.6+player.velocity*0.3
 if is_instance_valid(audio):
  audio.play_at("grenade_pin",camera.global_position,0.9,"pin",0.1)
  audio.play_at("throw",grenade.global_position,0.9,"throw",0.1)
 grenade.angular_velocity = Vector3(2.8,1.3,1.0)
 grenade.detonated.connect(_explode_grenade)
 grenade.tree_exiting.connect(func(): live_grenades.erase(grenade))
 live_grenades.append(grenade)
 _toast("Граната брошена · взрыв через 2,4 с")

func _scatter_fragments(point: Vector3) -> int:
 return JohnFragmentation.scatter(self,point)

func _explode_grenade(point: Vector3) -> void:
 blast_count += 1
 if is_instance_valid(audio): audio.play_at("blast",point,1.0,"blast",0.045)
 var radius := 4.5
 var actors := _inspectable_subjects()
 var affected := 0
 for john in actors:
  if john.clay_skin: john.clay_skin.begin_batch()
 var shard_impacts := _scatter_fragments(point)
 avatar.blast(point,100.0,player.velocity,radius)
 if avatar.knocked_down: _player_downed()
 for john in actors:
  if john.receive_blast(point,100.0,radius)>0.0: affected += 1
 for prop in props:
  if not is_instance_valid(prop): continue
  var offset := prop.global_position-point
  var distance := offset.length()
  if distance>=radius: continue
  var obstruction := PhysicsRayQueryParameters3D.create(point,prop.global_position,1)
  if not get_world_3d().direct_space_state.intersect_ray(obstruction).is_empty(): continue
  prop.apply_central_impulse((offset.normalized()+Vector3.UP*0.35)*prop.mass*(1-distance/radius)*7)
 for john in actors:
  if john.clay_skin: john.clay_skin.end_batch()
 var floor_query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.10,point-Vector3.UP*0.65,1)
 combat_effects.explosion(point,get_world_3d().direct_space_state.intersect_ray(floor_query))
 _toast("Взрывная волна: %d целей · попаданий осколков: %d" % [affected,shard_impacts])

func _reload() -> void:
 if JohnArsenal.mode(weapon_index)=="melee" and JohnArsenal.ITEMS[weapon_index].id!="throwing_knife": return
 var item: Dictionary = JohnArsenal.ITEMS[weapon_index]
 if reload_time <= 0 and magazine < item.capacity:
  _set_aim(false)
  reload_serial += 1
  var token := reload_serial
  reload_time = item.reload
  if is_instance_valid(audio):
   audio.play_at("reload",camera.global_position,0.75,"reload_start",0.1)
   get_tree().create_timer(float(item.reload)*0.62).timeout.connect(func():
    if token==reload_serial and reload_time>0 and not avatar.knocked_down: audio.play_at("reload",camera.global_position,0.9,"reload_latch",0.1))
  _toast("Пополнение гранаты…" if item.id == "grenade" else "Перезарядка…",item.reload)

func _physics_process(dt: float) -> void:
 _step_recoil(dt)
 _step_melee(dt)
 avatar.step(dt)
 if is_instance_valid(zombie_arena):
  zombie_arena.suspended = menu_open
 if not avatar.knocked_down: _player_prop_contacts()
 for john in subjects:
  john.step(dt)
  if john.bodies.pelvis.global_position.y < -20: john.reset_condition()
 for prop_index in range(props.size()-1,-1,-1):
  var prop = props[prop_index]
  if not is_instance_valid(prop):
   props.remove_at(prop_index)
  elif prop.global_position.y < -20:
   if held_body==prop: _release_grab()
   props.remove_at(prop_index)
   prop.queue_free()
 if avatar.knocked_down:
  _player_downed()
  _update_player_camera(dt)
  return
 var input := movement
 if not menu_open:
  input += Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 else:
  input = Vector2.ZERO
 if input.length()>1:
  input = input.normalized()
 var direction := player.basis*Vector3(input.x,0,input.y)
 var speed := 5.3 if Input.is_physical_key_pressed(KEY_SHIFT) else 3.2
 speed *= lerpf(1.0,0.62,aim_blend)
 speed *= clampf(minf(avatar.body.limb_motor("shin_l"),avatar.body.limb_motor("shin_r")),0.25,1)*(0.65+avatar.health*0.0035)
 player.velocity.x = direction.x*speed
 player.velocity.z = direction.z*speed
 player.velocity.y = maxf(player.velocity.y-dt*15,-20)
 if jump_requested and player.is_on_floor() and not menu_open:
  player.velocity.y = 6.0
  audio.play_at("jump",player.global_position+Vector3.UP,0.6,"jump",0.2)
 jump_requested = false
 if map_index==1 and is_instance_valid(arena) and arena.near_ladder(player.position) and absf(input.y)>0.15 and not menu_open:
  player.velocity = Vector3(0,-input.y*3.5,0)
  if player.position.y>14.0 and input.y<0:
   player.position = arena.ladder_top
   player.velocity = Vector3.ZERO
 var old_position := player.position
 var was_grounded := player.is_on_floor()
 var incoming_velocity := player.velocity
 var climbing := map_index==1 and is_instance_valid(arena) and arena.near_ladder(player.position) and absf(input.y)>0.15
 player.move_and_slide()
 if is_instance_valid(audio):
  var distance := (player.position-old_position).length() if climbing else Vector2(player.position.x-old_position.x,player.position.z-old_position.z).length()
  audio.player_motion(distance,player.global_position,player.is_on_floor(),climbing,-incoming_velocity.y if not was_grounded and player.is_on_floor() else 0.0)
 if not climbing:
  for i in player.get_slide_collision_count():
   var collision := player.get_slide_collision(i)
   var relative := incoming_velocity-collision.get_collider_velocity()
   var speed_into := maxf(0,-relative.dot(collision.get_normal()))
   var part := "shin_l" if collision.get_normal().y>0.5 else ("head" if collision.get_position().y-player.position.y>1.35 else "torso")
   var other: Object = collision.get_collider()
   var mass_factor := clampf(other.mass/8.0,0.3,2) if other is RigidBody3D else 1.0
   if collision.get_normal().y>0.5:
    avatar.land(speed_into,collision.get_position(),incoming_velocity,mass_factor)
   else:
    avatar.impact(part,speed_into,collision.get_position(),incoming_velocity,mass_factor)
   if avatar.knocked_down:
    _player_downed()
    break
 if player.position.y < -8: _travel(false)
 _drive_grab(dt)
 avatar.pose(player.global_transform,player.velocity,look_pitch,Input.is_physical_key_pressed(KEY_C),dt)
 _update_player_camera(dt)
 inspect_clock += dt
 if inspect_clock>0.10 and not menu_open:
  inspect_clock = 0
  aim_hit = _ray()
  if not aim_hit.is_empty() and aim_hit.collider.has_meta("john"):
   var john: JohnSubject = aim_hit.collider.get_meta("john")
   _select_subject(john)
   aimed_label.text = "%s  ·  %s\n%s\nTab — сканер" % [john.display_name(),john.condition(),john.behavior]
  else:
   aimed_label.text = "%s\nF — взять" % aim_hit.collider.get_meta("display_name") if not aim_hit.is_empty() and aim_hit.collider.has_meta("sandbox_prop") else ""
 if not fire_touches.is_empty() and not menu_open and not _physgun_equipped():
  _shoot()
 elif not mobile and not menu_open and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and JohnArsenal.ITEMS[weapon_index].automatic:
  _shoot()

func _process(dt: float) -> void:
 _update_aim(dt)
 if menu_open: _layout()
 cooldown = maxf(0,cooldown-dt)
 recoil = move_toward(recoil,0,dt*7)
 var item: Dictionary = JohnArsenal.ITEMS[weapon_index]
 fire_button.text = "УДАР" if JohnArsenal.mode(weapon_index)=="melee" else ("БРОСОК" if JohnArsenal.mode(weapon_index) in ["throw","grenade"] else "ОГОНЬ")
 var physgun := _physgun_equipped()
 var holding := is_instance_valid(held_body)
 touch_ui.get_node("Reload").visible = not physgun
 physgun_near_button.visible = physgun
 physgun_far_button.visible = physgun
 physgun_near_button.disabled = not holding
 physgun_far_button.disabled = not holding
 if physgun:
  fire_button.text = "ОТПУСТИТЬ" if holding else "ПОДНЯТЬ"
  aim_button.text = "ЗАКРЕПИТЬ" if holding else "ОСВОБОДИТЬ"
 _update_physgun_beam()
 fire_button.modulate = Color(1.0,0.78,0.62) if not fire_touches.is_empty() else Color.WHITE
 avatar.weapon_tilt = recoil*float(item.recoil)*lerpf(1.0,0.70,aim_blend)
 avatar.weapon_roll = -0.4*sin((float(item.reload)-reload_time)/float(item.reload)*PI) if reload_time>0 else 0.0
 avatar.swing_blend = sin(clampf(melee_elapsed/melee_duration,0,1)*PI) if melee_elapsed>=0 else 0.0
 avatar.blade_phase = melee_elapsed/melee_duration if melee_elapsed>=0 else -1.0
 avatar.blade_stab = melee_stab
 if physgun:
  touch_ui.get_node("Grab").text = "БРОСИТЬ"
 elif JohnArsenal.mode(weapon_index)=="melee":
  aim_button.text = "УКОЛ"
  touch_ui.get_node("Grab").text = "МЕТНУТЬ НОЖ" if item.id=="throwing_knife" and not is_instance_valid(held_body) else "ВЗЯТЬ / ОТПУСТИТЬ"
 else:
  touch_ui.get_node("Grab").text = "ВЗЯТЬ / ОТПУСТИТЬ"
 if JohnArsenal.mode(weapon_index)=="melee":
  avatar.weapon_tilt = -0.65*avatar.swing_blend
  avatar.weapon_roll = -0.65*avatar.swing_blend
 weapon.visible = _show_view_weapon()
 if is_instance_valid(avatar.carried_weapon):
  avatar.carried_weapon.visible = _show_view_weapon() and not scope_overlay.visible
 if is_instance_valid(zombie_arena): total_label.text = zombie_arena.status()
 player_health_button.text = "Игрок · %.0f%% · %s" % [avatar.health,avatar.body.condition()]
 recovery_panel.visible = (avatar.knocked_down or (is_instance_valid(zombie_arena) and zombie_arena.won)) and not menu_open
 if is_instance_valid(zombie_arena):
  recovery_text.text = "АРЕНА ЗАЧИЩЕНА" if zombie_arena.won else "ПОПЫТКА ОКОНЧЕНА"
  recovery_button.text = "Сыграть снова [H]"
 else:
  recovery_text.text = "ИГРОК ПОГИБ" if avatar.body.dead else ("БЕЗ СОЗНАНИЯ" if avatar.body.unconscious else "ТЫ УПАЛ · НУЖНО ВОССТАНОВЛЕНИЕ")
  recovery_button.text = "Восстановить игрока [H]"
 weapon.position = item.position+Vector3(0,recoil*0.02,recoil*0.065)
 weapon.rotation.x = recoil*float(item.recoil)
 if reload_time>0:
  reload_time -= dt
  weapon.rotation.z = -0.4*sin((float(item.reload)-reload_time)/float(item.reload)*PI)
  if reload_time<=0:
   magazine = item.capacity
   stored_ammo[weapon_index] = magazine
   weapon.rotation.z = 0
 ammo_label.text = "%s\n%s" % [item.name,("БЛИЖНИЙ БОЙ" if JohnArsenal.mode(weapon_index)=="melee" else ("ЗАРЯДКА" if reload_time>0 else "%02d / ∞" % magazine))]
 if physgun: ammo_label.text = "%s\n%s" % [item.name,"ЗАХВАТ" if holding else "ГОТОВ"]
 if toast_time>0:
  toast_time -= dt
  if toast_time<=0:
   status.text = _physgun_controls() if physgun else "B — карта и предметы · F — взять · G — бросить · E — John · Tab — сканер"

func _toast(text: String, duration := 4.0) -> void:
 if is_instance_valid(status):
  status.text = text
  toast_time = duration

func _look(relative: Vector2) -> void:
 var sensitivity := look_sensitivity*(touch_look_scale if mobile else 1.0)*lerpf(1.0,(0.16 if scope_power==4 else 0.085) if scope_overlay.visible else 0.64,aim_blend)
 look_yaw -= relative.x*sensitivity
 look_pitch = clampf(look_pitch-relative.y*sensitivity,-1.45,1.45)
 player.rotation.y = look_yaw
 if not camera_third and not avatar.knocked_down: camera.rotation = Vector3(clampf(look_pitch+recoil_offset.x,-1.48,1.48),recoil_offset.y,0)

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  if event.physical_keycode==KEY_B:
   _toggle_sandbox()
   return
  if event.physical_keycode==KEY_H:
   _restore_player()
   return
  if event.physical_keycode==KEY_ESCAPE and (sandbox.visible or (is_instance_valid(touch_loadout) and touch_loadout.visible)):
   _set_menu("")
   return
  if menu_open and event.physical_keycode not in [KEY_TAB,KEY_ESCAPE,KEY_M]: return
  match event.physical_keycode:
   KEY_M:
    audio.toggle_mute()
    _toast("Звук выключен · M — включить" if audio.muted else "Звук включён",3)
   KEY_TAB: _toggle_scanner()
   KEY_ESCAPE:
    if menu_open: _toggle_scanner(false)
    else: _show_front()
   KEY_E: spawn_john(true)
   KEY_R: _reload()
   KEY_Q: _swap_weapon()
   KEY_T: _set_simulation_speed((simulation_speed+1)%SIMULATION_SPEEDS.size())
   KEY_X: _toggle_xray()
   KEY_1: _equip_weapon(0)
   KEY_2: _equip_weapon(1)
   KEY_3: _equip_weapon(2)
   KEY_4: _equip_weapon(3)
   KEY_5: _equip_weapon(4)
   KEY_6: _equip_weapon(5)
   KEY_7: _equip_weapon(6)
   KEY_8: _equip_weapon(7)
   KEY_9: _equip_weapon(8)
   KEY_0: _equip_weapon(9)
   KEY_P: _equip_weapon(JohnArsenal.PHYSGUN_INDEX)
   KEY_Z: _cycle_scope()
   KEY_F: _toggle_grab()
   KEY_G: _throw_held()
   KEY_SPACE: jump_requested = true
   KEY_V: _toggle_player_view()
 if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT and not mobile:
  if event.pressed and not menu_open: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
  if _physgun_equipped() or JohnArsenal.mode(weapon_index)=="melee":
   if event.pressed: _secondary_action()
  else: _set_aim(event.pressed)
 if menu_open:
  return
 if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not mobile:
  _look(event.relative)
 elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not mobile:
  if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
   Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
  else:
   _shoot()
 elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
  var direction := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
  if _physgun_equipped() and is_instance_valid(held_body): _change_physgun_distance(float(direction)*0.65)
  elif aim_requested and bool(JohnArsenal.ITEMS[weapon_index].get("scope",false)): _cycle_scope()
  else: _equip_weapon(weapon_index+direction)

func _input(event: InputEvent) -> void:
 if not mobile or not is_instance_valid(avatar):
  return
 # Native popups and Android can cancel a finger instead of delivering a normal
 # release. Clear ownership even if gameplay has since been covered by a menu.
 if event is InputEventScreenTouch:
  _release_touch(event.index)
  if event.canceled or not event.pressed:
   return
 if menu_open or avatar.knocked_down or not touch_ui.visible or (is_instance_valid(help) and help.visible):
  return
 if event is InputEventScreenTouch:
  if is_instance_valid(touch_loadout_button) and touch_loadout_button.get_global_rect().has_point(event.position):
   _set_menu("touch_loadout")
   get_viewport().set_input_as_handled()
  elif scope_zoom_button.visible and scope_zoom_button.get_global_rect().has_point(event.position):
   _cycle_scope()
   get_viewport().set_input_as_handled()
  elif aim_button.get_global_rect().has_point(event.position):
   _secondary_action()
   get_viewport().set_input_as_handled()
  elif _physgun_equipped() and physgun_near_button.get_global_rect().has_point(event.position):
   _change_physgun_distance(-0.65)
   get_viewport().set_input_as_handled()
  elif _physgun_equipped() and physgun_far_button.get_global_rect().has_point(event.position):
   _change_physgun_distance(0.65)
   get_viewport().set_input_as_handled()
  elif _physgun_equipped() and touch_ui.get_node("Grab").get_global_rect().has_point(event.position):
   _throw_held()
   get_viewport().set_input_as_handled()
  elif fire_button.get_global_rect().has_point(event.position):
   fire_touches[event.index] = true
   _shoot()
   get_viewport().set_input_as_handled()
  elif joystick.get_global_rect().grow(25).has_point(event.position) and move_touch<0:
   move_touch = event.index
   move_origin = joystick.get_global_rect().get_center()
   _move_finger(event.position)
  elif event.position.x>ui.size.x*0.35 and event.position.y>150 and event.position.y<ui.size.y-100:
   var over_button := false
   for child in touch_ui.get_children():
    if child is Button and child.visible and child.get_global_rect().has_point(event.position): over_button = true
   if not over_button and look_touch<0:
    look_touch = event.index
 elif event is InputEventScreenDrag:
  if event.index == move_touch:
   _move_finger(event.position)
  elif event.index == look_touch or fire_touches.has(event.index):
   _look(event.relative)
   get_viewport().set_input_as_handled()

func _move_finger(pos: Vector2) -> void:
 var radius := joystick.size.x*0.35
 var delta := (pos-move_origin).limit_length(radius)
 movement = delta/radius
 _update_joystick_knob()

func _update_joystick_knob() -> void:
 if is_instance_valid(joystick_knob):
  joystick_knob.position = joystick.position+(joystick.size-joystick_knob.size)*0.5+movement*(joystick.size.x*0.35)

func _release_touch(index: int) -> void:
 fire_touches.erase(index)
 if index == move_touch:
  move_touch = -1
  movement = Vector2.ZERO
  _update_joystick_knob()
 if index == look_touch:
  look_touch = -1

func _reset_touches() -> void:
 _set_aim(false)
 move_touch = -1
 look_touch = -1
 movement = Vector2.ZERO
 jump_requested = false
 fire_touches.clear()
 _update_joystick_knob()

func _set_touch_settings(sensitivity: float, joystick_scale: float) -> void:
 touch_look_scale = sensitivity
 touch_joystick_scale = joystick_scale
 if is_instance_valid(joystick): _layout()

func _swap_weapon() -> void:
 if last_weapon_index==weapon_index or menu_open: return
 if mobile: _reset_touches()
 _equip_weapon(last_weapon_index)

func _notification(what: int) -> void:
 if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]:
  _unlock()
 elif what == NOTIFICATION_WM_CLOSE_REQUEST and is_instance_valid(audio):
  _quit_game()

func _make_sound() -> void:
 audio = JohnAudio.new()
 add_child(audio)
 audio.set_environment(map_index)
 _hook_audio_buttons(ui)

func _hook_audio_buttons(node: Node) -> void:
 if node is BaseButton: node.pressed.connect(func(): audio.play_ui())
 for child in node.get_children(): _hook_audio_buttons(child)

func _can_aim() -> bool:
 return not menu_open and not avatar.knocked_down and not is_instance_valid(held_body) and reload_time<=0 and JohnArsenal.mode(weapon_index)=="firearm"

func _set_aim(enabled: bool) -> void:
 var next := enabled and is_instance_valid(avatar) and _can_aim()
 if not next and is_instance_valid(scope_overlay):
  scope_overlay.hide()
  if is_instance_valid(scope_zoom_button): scope_zoom_button.hide()
 if next and bool(JohnArsenal.ITEMS[weapon_index].get("scope",false)) and camera_third:
  camera_third = false
  avatar.set_view(false)
  _update_player_camera(1)
 if next!=aim_requested and is_instance_valid(audio): audio.play_at("aim_in" if next else "aim_out",camera.global_position,0.5,"aim",0.12)
 aim_requested = next
 if is_instance_valid(aim_button): aim_button.text = "УКОЛ" if JohnArsenal.mode(weapon_index)=="melee" else ("ПРИЦЕЛ · ВКЛ" if next else "ПРИЦЕЛ")

func _update_aim(dt: float) -> void:
 if not _can_aim(): _set_aim(false)
 aim_blend = move_toward(aim_blend,1.0 if aim_requested else 0.0,dt*6.0)
 var scoped := bool(JohnArsenal.ITEMS[weapon_index].get("scope",false)) and not camera_third
 var target_fov := rad_to_deg(2.0*atan(tan(deg_to_rad(68.0)*0.5)/float(scope_power))) if scoped else (56.0 if camera_third else 48.0)
 camera.fov = lerpf(68.0,target_fov,aim_blend)
 scope_overlay.visible = scoped and aim_blend>=0.9 and not menu_open and not avatar.knocked_down
 scope_zoom_button.visible = mobile and scope_overlay.visible
 scope_overlay.zoom_power = scope_power
 scope_overlay.queue_redraw()
 avatar.aim_blend = aim_blend
 avatar.sight_height = JohnArsenal.sight_height(weapon_index)
 avatar.aim_eye = camera.global_transform
 if camera_third:
  avatar.aim_eye = player.global_transform*Transform3D(Basis(Vector3.RIGHT,look_pitch),Vector3(0,1.70-avatar.body.player_crouch*0.20,-0.18))
 if is_instance_valid(aim_button):
  if _physgun_equipped(): aim_button.disabled = menu_open or avatar.knocked_down
  elif JohnArsenal.mode(weapon_index)=="melee": aim_button.disabled = menu_open or avatar.knocked_down or is_instance_valid(held_body) or reload_time>0
  else: aim_button.disabled = not _can_aim()
 crosshair.visible = not menu_open and not avatar.knocked_down and aim_blend<0.8
 aim_dot.visible = not menu_open and not avatar.knocked_down and aim_blend>=0.8 and not scope_overlay.visible
 aimed_label.visible = not menu_open and not avatar.knocked_down and aim_blend<0.5


func _field_smoke() -> void:
 var failures: Array[String] = []
 for index in [2,3,4]:
  _front_launch(index,2,2)
  for i in 6: await get_tree().physics_frame
  if map_index!=index or not world_root is JohnExtraMap or subjects.size()!=2: failures.append("map %d" % index)
  if not ResourceLoader.exists("res://assets/menu/map-%d.png" % index): failures.append("preview %d" % index)
 if front_menu.map_buttons.size()!=6 or sandbox.map_picker.item_count!=6: failures.append("map selectors")
 player.position = Vector3(0,0.05,5)
 player.velocity = Vector3.ZERO
 for i in 3: await get_tree().physics_frame
 var delta: Vector3 = selected.bodies.torso.global_position-camera.global_position
 look_yaw = atan2(-delta.x,-delta.z)
 look_pitch = atan2(delta.y,Vector2(delta.x,delta.z).length())
 player.rotation.y = look_yaw
 _update_player_camera(1)
 _shoot()
 for i in 5: await get_tree().physics_frame
 if recoil_offset.x<=0.001: failures.append("camera recoil")
 if selected.last_projectile_impulse.length()<=0 or selected.last_projectile_impulse.length()>34.01: failures.append("bounded hit impulse")
 if selected.shot_paths.is_empty(): failures.append("shot recording")
 scanner.bind_subject(selected)
 scanner.internal_view.refresh()
 if scanner.internal_view.path_root.get_child_count()==0: failures.append("3D trajectories")
 var health_before := avatar.health
 if avatar.land(20,player.position,Vector3.DOWN*20) or avatar.health!=health_before: failures.append("player fall immunity")
 selected.reset_condition()
 if not selected.shot_paths.is_empty(): failures.append("trajectory reset")
 _show_front()
 front_menu.show_setup()
 if not get_tree().paused or not front_menu.setup_root.visible: failures.append("paused map menu")
 get_viewport().gui_release_focus()
 _unlock()
 if failures.is_empty(): print("FIELD PASS: 0.13, sandbox maps and previews, camera recoil, bounded shotgun push, scanner paths, harmless player falls, reset and map menu")
 else: push_error("FIELD FAILED: "+", ".join(failures))
 var tree := get_tree()
 var code := 0 if failures.is_empty() else 1
 tree.paused = false
 tree.create_timer(0.50).timeout.connect(func():
  # Fixed-FPS headless runs otherwise exit before async teardown completes.
  OS.delay_msec(250)
  tree.quit(code))
 queue_free()

func _new_arsenal_smoke() -> void:
 game_started = true
 await get_tree().physics_frame
 await get_tree().physics_frame
 var failures: Array[String] = []
 for index in JohnArsenal.ITEMS.size():
  _equip_weapon(index)
  if not ResourceLoader.exists("res://models/"+JohnArsenal.ITEMS[index].id+".glb") or magazine!=int(JohnArsenal.ITEMS[index].capacity): failures.append("weapon %d" % index)
 if audio.bank.sniper[0]==null or audio.bank.fire[0]==null: failures.append("new audio")
 _equip_weapon(4)
 _set_aim(true)
 for i in 35: await get_tree().physics_frame
 if not scope_overlay.visible or camera.fov>=20: failures.append("4x optics")
 _cycle_scope()
 for i in 3: await get_tree().physics_frame
 if scope_power!=8 or camera.fov>=11: failures.append("8x optics")
 _equip_weapon(5)
 _shoot()
 for i in 18: await get_tree().physics_frame
 if magazine!=0 or reload_time>0: failures.append("blade inventory")
 if avatar.fist_blend<0.95: failures.append("closed knife grip")
 cooldown = 0
 _secondary_action()
 if not melee_stab or aim_requested: failures.append("secondary thrust")
 _equip_weapon(9)
 _throw_knife()
 if thrown_weapons.size()!=1 or magazine!=3: failures.append("physical knife")
 _ignite(Vector3(3,0,3))
 if fire_patches.size()!=1: failures.append("fire")
 if fire_patches[0].cells.is_empty(): failures.append("surface spill")
 selected.receive_cut("torso",selected.bodies.torso.global_position+Vector3(0.16,0.01,0.16),Vector3.FORWARD,29)
 if selected.clay_skin.cut_count!=1: failures.append("geometric cut")
 selected.receive_heat("torso",selected.bodies.torso.global_position,1)
 selected.burning.step(45)
 if selected.burning.char_amount<0.5 or selected.burning.flames.size()!=6: failures.append("progressive body burning")
 selected.burning.step(45)
 if not selected.burning.consumed or not is_instance_valid(selected.burning.ashes): failures.append("ashes")
 selected.reset_condition()
 if selected.burning.active or selected.burning.consumed: failures.append("burn restoration")
 _switch_map(1)
 for i in 3: await get_tree().physics_frame
 if not fire_patches.is_empty() or not thrown_weapons.is_empty(): failures.append("map cleanup")
 if not failures.is_empty():
  push_error("NEW ARSENAL FAILED: "+", ".join(failures))
  get_tree().quit(1)
  return
 print("NEW ARSENAL PASS: all packed models, five new sounds, 4x/8x scope, closed grip, slash/thrust, throwing knife, surface spill, gradual burning, ashes, restore and cleanup")
 get_tree().quit()

func _arsenal_smoke() -> void:
 await get_tree().physics_frame
 await get_tree().physics_frame
 var john := selected
 john.action_time = 1000
 assert(is_instance_valid(john.skin_skeleton) and john.skin_bones.size()==17)
 assert(john.visuals.is_empty())
 john._sync_skin(false)
 var bone: int = john.skin_bones.head
 var head_local: Transform3D = john.skin_skeleton.global_transform.affine_inverse()*john.bodies.head.global_transform
 assert(john.skin_skeleton.get_bone_pose(bone).origin.distance_to(head_local.origin)<0.001)
 var hand_bone: int = john.skin_bones.hand_r
 var original: Vector3 = john.bodies.hand_r.global_position
 john.bodies.hand_r.apply_central_impulse(Vector3(0.9,0,0))
 await get_tree().create_timer(0.12).timeout
 john._sync_skin(false)
 var hand_local: Transform3D = john.skin_skeleton.global_transform.affine_inverse()*john.bodies.hand_r.global_transform
 assert(john.bodies.hand_r.global_position.distance_to(original)>0.005)
 assert(john.skin_skeleton.get_bone_pose(hand_bone).origin.distance_to(hand_local.origin)<0.0001)
 for index in [0,1,2]:
  _equip_weapon(index)
  var capacity: int = JohnArsenal.ITEMS[index].capacity
  var pellets: int = JohnArsenal.ITEMS[index].pellets
  var before := pellet_count
  _shoot()
  assert(magazine==capacity-1)
  assert(pellet_count-before==pellets)
  _restore_selected()
  john.action_time = 1000
 _equip_weapon(1)
 assert(magazine==29 and JohnArsenal.ITEMS[1].automatic)
 _equip_weapon(3)
 var blasts_before := blast_count
 _shoot()
 assert(magazine==0 and live_grenades.size()==1)
 await get_tree().create_timer(2.7).timeout
 assert(blast_count==blasts_before+1 and live_grenades.is_empty())
 _restore_selected()
 john.action_time = 1000
 var wall := JohnArt.static_box(self,Vector3(4,3,0.12),Vector3(0,1.5,-1.5),Color.GRAY)
 await get_tree().physics_frame
 _explode_grenade(Vector3(0,0.15,0))
 assert(john.organ_health.heart==100)
 wall.queue_free()
 await get_tree().physics_frame
 await get_tree().physics_frame
 _explode_grenade(Vector3(0,0.15,0))
 assert(john.organ_health.heart<100 and john.ragdoll)
 _reload()
 await get_tree().create_timer(1.7).timeout
 assert(magazine==1)
 print("ARSENAL PASS: continuous human skin, 17 physical bone bindings, weapon selection, magazines, automatic flag, shotgun pellets, thrown grenade fuse, blast damage, wall occlusion, grenade refill")
 _unlock()
 get_tree().quit()

func _smoke() -> void:
 await get_tree().physics_frame
 await get_tree().physics_frame
 assert(subjects.size()==1)
 assert(is_instance_valid(selected))
 var john := selected
 assert(john.organ_health.size()==12)
 _toggle_scanner(true)
 assert(scanner.visible and john.scan_enabled)
 scanner.select_organ("brain")
 assert(scanner.detail_title.text == "Головной мозг")
 _toggle_scanner(false)
 _unlock()
 # Aim at the moving heart explicitly; the first-person eye height is pose-based.
 camera.look_at(john.organ_nodes.heart.global_position)
 var before := john.shots_received
 _shoot()
 assert(john.shots_received==before+1)
 assert(magazine==11)
 assert(john.organ_health.heart<100)
 assert(not blood_pools.is_empty())
 var blood_before := john.blood
 john.step(1.0)
 assert(john.blood<blood_before)
 _clear_blood()
 assert(blood_pools.is_empty())
 _restore_selected()
 assert(john.organ_health.brain==100)
 spawn_john(false)
 assert(subjects.size()==2 and selected.number==2)
 _select_index(0)
 assert(selected.number==1)
 _toggle_xray()
 assert(selected.scan_enabled)
 _toggle_scanner(true)
 scanner.refresh()
 assert(scanner.picker.item_count==2)
 for i in 8: await get_tree().process_frame
 _layout()
 await get_tree().process_frame
 assert(scanner.vitals.get_global_rect().end.x<scanner.diagram.get_global_rect().position.x)
 assert(scanner.diagram.get_global_rect().end.x<scanner.detail.get_global_rect().position.x)
 assert(scanner.get_global_rect().end.y<=ui.size.y)
 if mobile:
  _toggle_scanner(false)
  var move_event := InputEventScreenTouch.new()
  move_event.index = 11
  move_event.pressed = true
  move_event.position = joystick.get_global_rect().get_center()+Vector2(0,-35)
  _input(move_event)
  var look_event := InputEventScreenTouch.new()
  look_event.index = 12
  look_event.pressed = true
  look_event.position = Vector2(ui.size.x*0.65,ui.size.y*0.45)
  _input(look_event)
  var fire_event := InputEventScreenTouch.new()
  fire_event.index = 13
  fire_event.pressed = true
  fire_event.position = fire_button.get_global_rect().get_center()
  _input(fire_event)
  assert(movement.y<0 and look_touch==12 and fire_touches.has(13))
  move_event.pressed = false
  look_event.pressed = false
  fire_event.pressed = false
  _input(move_event)
  _input(look_event)
  _input(fire_event)
  assert(movement==Vector2.ZERO and look_touch==-1 and fire_touches.is_empty())
  _toggle_scanner(true)
 assert(ammo_label.get_global_rect().end.x<=ui.size.x)
 print("SMOKE PASS: spawn, aiming, shot, organ damage, blood particles and pools, blood loss, cleanup, scanner, reset, x-ray, subject switching, HUD bounds")
 _unlock()
 get_tree().quit()

func _capture() -> void:
 if "--front-menu" in OS.get_cmdline_user_args():
  _show_front()
  if "--setup-menu" in OS.get_cmdline_user_args(): front_menu.show_setup()
  for i in 18: await get_tree().process_frame
  await RenderingServer.frame_post_draw
  var filename := "HalloweenMenu-Mobile.png" if mobile else "HalloweenMenu.png"
  if "--setup-menu" in OS.get_cmdline_user_args(): filename = "ExperimentSetup-Mobile.png" if mobile else "ExperimentSetup.png"
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
  get_tree().paused = false
  get_tree().quit()
  return
 await get_tree().physics_frame
 await get_tree().physics_frame
 var args := OS.get_cmdline_user_args()
 if "--injury-face" in args or "--injury-flow" in args or "--injury-collapse" in args:
  selected.action_time = 1000
  await get_tree().create_timer(0.65).timeout
  var actor := selected
  var face := "--injury-face" in args
  var collapse := "--injury-collapse" in args
  actor.behavior_enabled = false
  if not collapse:
   for part: RigidBody3D in actor.bodies.values(): part.freeze = true
  if face:
   var head: RigidBody3D = actor.bodies.head
   actor.receive_shot("head",head.global_transform*Vector3(0,-0.09,0.13),-head.global_basis.z,46)
   actor.receive_shot("head",head.global_transform*Vector3(-0.051,0.044,0.14),-head.global_basis.z,12)
  else:
   for side in [-1,1]:
    actor.receive_shot("torso",actor.bodies.torso.global_transform*Vector3(float(side)*0.17,0.04*side,0.15),-actor.bodies.torso.global_basis.z,32 if collapse else 15)
  await get_tree().create_timer(1.7).timeout
  set_physics_process(false)
  for part: RigidBody3D in actor.bodies.values(): part.freeze = true
  actor._sync_skin(false)
  camera.top_level = true
  var center: Vector3 = actor.bodies.head.global_position+Vector3(0,-0.02,0) if face else actor.bodies.torso.global_position
  camera.global_position = center+(Vector3(0.06,0.015,0.55) if face else (Vector3(0.7,1.2,1.3) if collapse else Vector3(0.12,0.04,0.76)))
  camera.look_at(center)
  avatar.visible = false
  aimed_label.text = ""
  var filename := "HeadTrauma.png" if face else ("TorsoCollapse.png" if collapse else "WoundFlow.png")
  if "--scanner" in args:
   _toggle_scanner(true)
   scanner.select_organ("brain" if face else "lung_r")
   filename = "TraumaScanner-Mobile.png" if mobile else "TraumaScanner.png"
  elif not collapse: ui.visible = false
  else: _toast("Два попадания в грудь · запас опоры %.0f%% · Tab — сканер" % actor.trauma.support,20)
  for i in 10: await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
  _unlock()
  get_tree().quit()
  return
 if "--look-down" in args or "--look-forward" in args or "--aim-preview" in args or "--blast-preview" in args or "--weapons-preview" in args:
  var filename := "LookDown.png"
  if "--look-down" in args or "--look-forward" in args or "--aim-preview" in args:
   look_pitch = -1.42 if "--look-down" in args else -0.045
   if "--look-forward" in args: filename = "FirstPerson.png"
   if "--crouched" in args:
    avatar.body.player_crouch = 1
    filename = "LookDown-Crouched.png"
   if "--mobile-preview" in args: filename = "LookDown-Mobile.png"
   _equip_weapon(2 if "--shotgun" in args else (1 if "--rifle" in args else 0))
   if "--aim-preview" in args:
    _set_aim(true)
    filename = "Aim-Shotgun.png" if "--shotgun" in args else ("Aim-Rifle.png" if "--rifle" in args else "Aim-Pistol.png")
    if mobile: filename = "Aim-Mobile.png"
   await get_tree().create_timer(0.35).timeout
   set_physics_process(false)
   avatar.body.player_crouch = 1 if "--crouched" in args else 0
   avatar.pose(player.global_transform,Vector3.ZERO,look_pitch,"--crouched" in args,1)
   _update_player_camera(1)
   print("LOOK DOWN eye=",camera.position," head=",avatar.body.bodies.head.position," pitch=",look_pitch)
  elif "--weapons-preview" in args:
   filename = "Weapons.png"
   set_physics_process(false)
   avatar.visible = false
   weapon.visible = false
   for i in 3:
    var stand := Node3D.new()
    add_child(stand)
    stand.position = Vector3(float(i-1)*0.9,1.2,4)
    stand.rotation.y = -0.65
    JohnArt.model(JohnArsenal.ITEMS[i].id,stand,Color.WHITE)
    JohnArt.text(self,JohnArsenal.ITEMS[i].name,stand.position+Vector3(0,-0.35,0),25)
   camera.top_level = true
   camera.global_position = Vector3(1.6,2.1,6.5)
   camera.look_at(Vector3(0,1.15,3.8))
  else:
   filename = "BlastDamage.png"
   await get_tree().create_timer(0.60).timeout
   _explode_grenade(selected.bodies.torso.global_position+Vector3(0,-0.35,1.1))
   await get_tree().create_timer(1.40).timeout
   set_physics_process(false)
   for body: RigidBody3D in selected.bodies.values(): body.freeze = true
   selected.name_label.visible = false
   aimed_label.visible = false
   selected._sync_skin(false)
   avatar.visible = false
   camera.top_level = true
   var center: Vector3 = selected.bodies.torso.global_position
   camera.global_position = center+Vector3(0.45,0.8,1.35)
   camera.look_at(center-Vector3.UP*0.15)
   _toast("Взрывная волна: %d · осколки: %d · Tab — подробный сканер" % [selected.blast_hits,selected.fragment_hits],20)
   if "--scanner" in args:
    filename = "BlastScanner-Mobile.png" if mobile else "BlastScanner.png"
    _toggle_scanner(true)
    scanner.select_organ("lung_r")
  for i in 10: await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
  _unlock()
  get_tree().quit()
  return
 if "--player" in args or "--player-fall" in args or "--player-scanner" in args:
  weapon.scale = Vector3.ZERO
  var filename := "Player.png"
  if "--player-fall" in args:
   await get_tree().create_timer(0.55).timeout
   avatar.blast(avatar.body.bodies.torso.global_position+Vector3(0,0,0.6),80,Vector3.ZERO)
   _player_downed()
   await get_tree().create_timer(1.5).timeout
   filename = "PlayerFall.png"
  elif "--player-scanner" in args:
   _open_player_scan()
   filename = "PlayerScanner-Mobile.png" if mobile else "PlayerScanner.png"
  else:
   camera_third = true
   avatar.set_view(true)
   await get_tree().create_timer(0.30).timeout
   set_physics_process(false)
   camera.top_level = true
   camera.global_position = player.global_position+Vector3(2.0,1.5,-3.1)
   camera.look_at(player.global_position+Vector3.UP*1.0)
  for i in 10: await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
  _unlock()
  get_tree().quit()
  return
 if "--yard" in args or "--clay" in args:
  set_physics_process(false)
  weapon.scale = Vector3.ZERO
  var filename := "Yard.png"
  if "--workshop" in args:
   _toggle_sandbox()
   filename = "Sandbox-Mobile.png" if mobile else "Sandbox.png"
  elif "--clay" in args:
   selected.behavior_enabled = false
   for body: RigidBody3D in selected.bodies.values(): body.freeze = true
   selected._sync_skin(false)
   for offset in [Vector3(0.12,0.15,0.15),Vector3(-0.11,-0.05,0.15)]:
    selected.receive_shot("torso",selected.bodies.torso.global_transform*offset,Vector3.FORWARD,46)
   camera.global_position = selected.bodies.torso.global_position+Vector3(0.22,0.12,0.72)
   camera.look_at(selected.bodies.torso.global_position+Vector3(0,0.05,0))
   header.visible = false
   action_row.visible = false
   bottom.visible = false
   crosshair.visible = false
   aimed_label.visible = false
   weapon.visible = false
   filename = "ClayEntry.png"
  else:
   camera.global_position = Vector3(24,18,27)
   camera.look_at(Vector3(-2,6,-6))
   weapon.visible = false
   _toast("DROP YARD / 02 · 14 м · лестницы · физические предметы",10)
  await get_tree().create_timer(0.65).timeout
  for i in 10: await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+filename))
  _unlock()
  get_tree().quit()
  return
 spawn_john(false)
 _select_index(0)
 player.position = Vector3(1.75,0.02,2.0)
 look_yaw = 0.26
 player.rotation.y = look_yaw
 look_pitch = -0.075
 camera.rotation.x = look_pitch
 if "--scanner" in OS.get_cmdline_user_args():
  selected.injure_organ("lung_r",48)
  selected.injure_organ("heart",22)
  selected.shots_received = 1
  selected.step(0.2)
  _toggle_scanner(true)
  scanner.select_organ("lung_r")
 else:
  selected.set_scan(true)
 for i in 10:
  await get_tree().process_frame
 _layout()
 await get_tree().process_frame
 print("CAPTURE UI: viewport=",ui.size," scanner=",scanner.get_global_rect()," internal=",scanner.internal_view.get_global_rect())
 await RenderingServer.frame_post_draw
 var name := ("Scanner-Mobile.png" if mobile else "Scanner.png") if menu_open else "Room.png"
 get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://tests/"+name))
 _unlock()
 get_tree().quit()

func _sandbox_smoke() -> void:
 get_tree().create_timer(80).timeout.connect(func(): push_error("Sandbox smoke timed out"); get_tree().quit(1))
 _switch_map(1)
 await get_tree().physics_frame
 await get_tree().physics_frame
 assert(map_index==1 and arena.stairs.size()==62 and props.size()==6)
 var shaft := PhysicsRayQueryParameters3D.create(Vector3(0,16,-12),Vector3(0,-1,-12),1)
 var floor_hit := get_world_3d().direct_space_state.intersect_ray(shaft)
 assert(not floor_hit.is_empty() and absf(floor_hit.position.y)<0.05)
 for i in JohnSandboxProp.ITEMS.size():
  var prop := _make_prop(JohnSandboxProp.ITEMS[i].id,Vector3(-11+float(i)*2,2,14))
  assert(prop and prop.get_child_count()>0 and not prop.freeze)
 player.position = Vector3(-15,0.15,3.6)
 player.rotation.y = 0
 for destination in [Vector2(-15,-5.8),Vector2(-11,-5.8),Vector2(-11,3.8),Vector2(-7,3.8),Vector2(-7,-10),Vector2(-4,-10)]:
  var reached: bool = await _walk_test_route(destination)
  print("STAIR WAYPOINT: ",destination," reached=",reached," player=",player.position)
  assert(reached)
 print("STAIRS: player=",player.position)
 assert(player.position.y>13.7)
 player.position = arena.ladder_center+Vector3(0,0.1,0.55)
 player.velocity = Vector3.ZERO
 movement = Vector2(0,-1)
 for i in 250: await get_tree().physics_frame
 movement = Vector2.ZERO
 assert(player.position.y>13.7 and player.position.x > -7.1)
 _travel(true)
 assert(player.position.y>14 and arena.near_ladder(arena.ladder_center+Vector3(0,2,0)))
 player.position = Vector3(0,0.05,22)
 player.rotation.y = 0
 look_yaw = 0
 look_pitch = 0
 camera.rotation.x = 0
 var target := _make_prop("crate",Vector3(0,1.55,18.5))
 await get_tree().physics_frame
 var initial: Vector3 = target.global_position
 _toggle_grab()
 assert(held_body==target)
 for i in 60: await get_tree().physics_frame
 assert(target.global_position.distance_to(initial)>0.2 and not target.freeze)
 _throw_held()
 await get_tree().physics_frame
 assert(not is_instance_valid(held_body) and target.linear_velocity.z < -2)
 var free_prop := _make_prop("weight",Vector3(13,1,18))
 var blocked_prop := _make_prop("weight",Vector3(17,1,18))
 var blast_wall := JohnArt.static_box(world_root,Vector3(0.2,3,3),Vector3(16,1.5,18),Color.GRAY)
 await get_tree().physics_frame
 _explode_grenade(Vector3(15,1,18))
 await get_tree().physics_frame
 assert(free_prop.linear_velocity.x < -1 and absf(blocked_prop.linear_velocity.x)<0.1)
 blast_wall.queue_free()
 var john := selected
 _drop_selected(14)
 for i in 240: await get_tree().physics_frame
 print("DROP: torso=",john.bodies.torso.global_position," impacts=",john.impacts_received," health=",john.limb_health.head)
 assert(john.ragdoll and john.bodies.torso.global_position.y<1.0 and john.impacts_received>0)
 assert(john.bodies.values().all(func(b: RigidBody3D): return b.global_position.is_finite()))
 _toggle_sandbox()
 for i in 6: await get_tree().process_frame
 _layout()
 await get_tree().process_frame
 print("SANDBOX UI: viewport=",ui.size," panel=",sandbox.get_global_rect()," minimum=",sandbox.get_combined_minimum_size())
 assert(sandbox.visible and sandbox.get_global_rect().end.y<=ui.size.y)
 if mobile:
  _set_menu("")
  for node in touch_ui.get_children():
   if node is Button:
    assert(node.get_global_rect().end.x<=ui.size.x and node.get_global_rect().end.y<=ui.size.y)
 _switch_map(0)
 await get_tree().physics_frame
 assert(map_index==0 and subjects.size()==1 and props.is_empty() and not sandbox.visible)
 print("SANDBOX PASS: two maps, open 14 m drop shaft, 62 stairs, eight physical prop types, full stair ascent, ladder climb, tower travel, force grab, throw, prop blast and wall occlusion, fall damage, cleanup, UI bounds")
 _unlock()
 get_tree().quit()

func _walk_test_route(goal: Vector2) -> bool:
 for i in 350:
  var delta := goal-Vector2(player.position.x,player.position.z)
  if delta.length()<0.16:
   movement = Vector2.ZERO
   return true
  movement = delta.normalized()
  await get_tree().physics_frame
 movement = Vector2.ZERO
 return false
