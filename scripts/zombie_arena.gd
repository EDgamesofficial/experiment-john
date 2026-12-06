extends Node3D

const Zombie = preload("res://scripts/zombie.gd")
const WAVES := 5
const GATES := [Vector3(-13,0,-15),Vector3(0,0,-17),Vector3(13,0,-15),Vector3(-14,0,7),Vector3(14,0,7)]
const OBSTACLES := [
 Rect2(-12,-10,5,3),Rect2(7,-10,5,3),Rect2(-3,-8,6,2),
 Rect2(-10,-3,2,7),Rect2(8,-3,2,7),Rect2(-3,2,6,2),
 Rect2(-8,8,3,2),Rect2(5,8,3,2)
]

var grid := AStarGrid2D.new()
var enemies: Array[Zombie] = []
var target: CharacterBody3D
var avatar: JohnPlayerAvatar
var wave := 0
var countdown := 4.0
var gate_cursor := 0
var won := false
var suspended := false

func _ready() -> void:
 var environment := WorldEnvironment.new()
 var preset := Environment.new()
 preset.background_mode = Environment.BG_COLOR
 preset.background_color = Color("182831")
 preset.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
 preset.ambient_light_color = Color("acc4c9")
 preset.ambient_light_energy = 0.65
 preset.fog_enabled = true
 preset.fog_light_color = Color("405660")
 preset.fog_density = 0.012
 environment.environment = preset
 add_child(environment)
 var sun := DirectionalLight3D.new()
 sun.rotation_degrees = Vector3(-48,-34,0)
 sun.light_color = Color("d5e6ea")
 sun.light_energy = 0.85
 sun.shadow_enabled = true
 add_child(sun)
 JohnArt.static_box(self,Vector3(36,0.5,40),Vector3(0,-0.25,0),Color("404d51"))
 for side in [-1,1]:
  JohnArt.static_box(self,Vector3(0.5,3.6,40),Vector3(side*18,1.8,0),Color("31454e"))
  JohnArt.static_box(self,Vector3(36,3.6,0.5),Vector3(0,1.8,side*20),Color("31454e"))
 for x in range(-16,17,2):
  JohnArt.box(self,Vector3(0.025,0.009,38),Vector3(x,0.006,0),Color("596467"))
 for z in range(-18,19,2):
  JohnArt.box(self,Vector3(34,0.009,0.025),Vector3(0,0.006,z),Color("596467"))
 for i in OBSTACLES.size():
  var rect: Rect2 = OBSTACLES[i]
  var point := rect.get_center()
  var high := 2.1 if i<6 else 1.0
  var tint := Color("425966") if i%2==0 else Color("735348")
  JohnArt.static_box(self,Vector3(rect.size.x,high,rect.size.y),Vector3(point.x,high*0.5,point.y),tint)
  JohnArt.box(self,Vector3(rect.size.x+0.05,0.06,rect.size.y+0.05),Vector3(point.x,high-0.1,point.y),Color("c0985e"))
 for point in GATES:
  for side in [-1,1]:
   var bar := JohnArt.box(self,Vector3(0.20,2.8,0.22),point+Vector3(side*1.35,1.42,-1.25),Color("de815d"))
   bar.material_override = JohnArt.mat(Color("de815d"),0,true)
  var top := JohnArt.box(self,Vector3(2.85,0.15,0.22),point+Vector3(0,2.82,-1.25),Color("d38a63"))
  top.material_override = JohnArt.mat(Color("d38a63"),0,true)
 JohnArt.text(self,"CONTAINMENT / SURVIVAL",Vector3(0,3.1,-19.65),76,Color("e7bc88"))
 grid.region = Rect2i(-17,-19,35,39)
 grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 grid.update()
 for x in range(-17,18):
  for z in range(-19,20):
   for rect: Rect2 in OBSTACLES:
    if rect.grow(0.55).has_point(Vector2(x,z)):
     grid.set_point_solid(Vector2i(x,z))
     break

func nearest_cell(point: Vector3) -> Vector2i:
 var wanted := Vector2(point.x,point.z)
 var base := Vector2i(clampi(roundi(point.x),-17,17),clampi(roundi(point.z),-19,19))
 var best := base
 var distance := INF
 for x in range(-2,3):
  for z in range(-2,3):
   var cell := base+Vector2i(x,z)
   if not grid.is_in_boundsv(cell) or grid.is_point_solid(cell): continue
   var candidate := wanted.distance_squared_to(Vector2(cell))
   if candidate<distance:
    distance = candidate
    best = cell
 return best

func clear_line(from: Vector3,to: Vector3) -> bool:
 return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to,1)).is_empty()

func _walk_line(from: Vector3,to: Vector3) -> bool:
 var offset := (to-from).cross(Vector3.UP).normalized()*0.34
 return clear_line(from,to) and clear_line(from+offset,to+offset) and clear_line(from-offset,to-offset)

func path_between(from: Vector3,to: Vector3) -> PackedVector2Array:
 var start := from+Vector3.UP*0.52
 var end := Vector3(to.x,start.y,to.z)
 if _walk_line(start,end): return PackedVector2Array([Vector2(to.x,to.z)])
 var route := grid.get_point_path(nearest_cell(from),nearest_cell(to))
 # Skip grid points behind the enemy and go as far ahead as the corridor allows.
 for i in range(route.size()-1,0,-1):
  if _walk_line(start,Vector3(route[i].x,start.y,route[i].y)):
   return route.slice(i)
 return route

func active_count() -> int:
 var alive := 0
 for enemy in enemies:
  if is_instance_valid(enemy) and not enemy.dead: alive += 1
 return alive

func _physics_process(delta: float) -> void:
 if not is_instance_valid(target) or avatar.knocked_down or won or suspended: return
 if active_count()>0: return
 if wave==WAVES:
  won = true
  return
 countdown -= delta
 if countdown>0.0: return
 wave += 1
 countdown = 4.0
 for i in range(wave+1):
  var enemy := Zombie.new()
  enemy.arena = self
  enemy.target = target
  enemy.avatar = avatar
  enemy.runner = wave>=2 and (i+wave)%3!=0
  enemy.health += (wave-1)*4.0
  var gate: Vector3 = GATES[gate_cursor%GATES.size()]
  gate_cursor += 1
  enemy.position = gate+Vector3(0.85*float(i/GATES.size()),0.02,0)
  add_child(enemy)
  enemies.append(enemy)
  enemy.tree_exiting.connect(func(): enemies.erase(enemy))

func status() -> String:
 if won: return "АРЕНА ЗАЧИЩЕНА · H — сыграть снова"
 if avatar.knocked_down: return "ПОПЫТКА ОКОНЧЕНА · H — начать заново"
 var alive := active_count()
 if alive==0: return "ВОЛНА %d/%d ЧЕРЕЗ %d" % [mini(wave+1,WAVES),WAVES,ceili(countdown)]
 return "ВОЛНА %d/%d   ·   ЗОМБИ %d" % [wave,WAVES,alive]

func blast(point: Vector3,radius: float) -> void:
 for enemy in enemies:
  if not is_instance_valid(enemy) or enemy.dead: continue
  var hit_point := enemy.center()
  var distance := point.distance_to(hit_point)
  if distance<radius and clear_line(point,hit_point):
   enemy.blast_hit(point,125.0*pow(1.0-distance/radius,1.35))
