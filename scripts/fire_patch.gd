class_name JohnFirePatch
extends Node3D

# Stylised surface spill. All sizes and timing are gameplay values.
var game: Node3D
var remaining := 6.0
var radius := 2.1
var age := 0.0
var impact_velocity := Vector3.ZERO
var impact_normal := Vector3.UP
var cells: Array[Dictionary] = []
var tick_clock := 0.0
var sound_clock := 0.0
var light: OmniLight3D
var smoke: CPUParticles3D
var rng := RandomNumberGenerator.new()
static var flame_shader: Shader

static func prepare_shader() -> void:
 if not flame_shader:
  flame_shader = Shader.new()
  flame_shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_prepass_alpha;
uniform float phase = 0.0;
uniform float strength = 1.0;
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 a=floor(p),b=fract(p);b=b*b*(3.0-2.0*b);return mix(mix(hash(a),hash(a+vec2(1,0)),b.x),mix(hash(a+vec2(0,1)),hash(a+vec2(1,1)),b.x),b.y);}
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){
 float h=1.0-UV.y;
 float n=noise(vec2(UV.x*5.0+phase,h*7.0-TIME*3.3));
 float x=(UV.x-0.5)*2.0+sin(h*8.0-TIME*5.0+phase)*h*0.22;
 float width=pow(max(0.0,1.0-h),0.8)*(0.60+0.38*n);
 float a=(1.0-smoothstep(width-0.12,width,abs(x)))*smoothstep(0.0,0.10,h)*(1.0-smoothstep(0.65,1.0,h));
 vec3 color=mix(vec3(1.0,0.62,0.08),vec3(0.9,0.12,0.015),clamp(h+n*0.2,0.0,1.0));
 a*=clamp(n*1.65-0.12,0.0,1.0);
 ALBEDO=color*0.85;EMISSION=color*0.20;ALPHA=a*strength*0.88;
}
"""
func _ready() -> void:
 rng.randomize()
 prepare_shader()
 light = OmniLight3D.new()
 light.light_color = Color("f39a42")
 light.omni_range = 4
 light.light_energy = 1.2
 add_child(light)

func _floor_at(point: Vector3,up: float,down: float) -> Dictionary:
 var query := PhysicsRayQueryParameters3D.create(point+Vector3.UP*up,point-Vector3.UP*down,17)
 var hit := get_world_3d().direct_space_state.intersect_ray(query)
 if hit.is_empty() or hit.normal.y<0.40: return {}
 return hit

func build_spill() -> void:
 var ground := _floor_at(global_position,0.25,0.65)
 if ground.is_empty(): return
 global_position = ground.position+Vector3.UP*0.018
 _add_cell(Vector3.ZERO,0.40,0.0,ground.normal)
 var drift := Vector3(impact_velocity.x,0,impact_velocity.z).normalized()
 # Connected rays stop at walls, steps, platform edges and other obstructions.
 for spoke in 7:
  var angle := TAU*float(spoke)/7.0+rng.randf_range(-0.25,0.25)
  var direction := (Vector3(cos(angle),0,sin(angle))+drift*0.42).normalized()
  var previous := global_position
  var reach := rng.randf_range(0.95,1.75)
  for step in range(1,5):
   var desired := global_position+direction*reach*float(step)/4.0
   desired.y = previous.y
   var query := PhysicsRayQueryParameters3D.create(previous+Vector3.UP*0.14,desired+Vector3.UP*0.14,17)
   if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): break
   var floor_hit := _floor_at(desired,0.25,0.45)
   if floor_hit.is_empty() or absf(floor_hit.position.y-previous.y)>0.28: break
   var point: Vector3 = floor_hit.position+Vector3.UP*0.018
   var size := rng.randf_range(0.25,0.40)
   var clear := true
   for side in [Vector3.RIGHT,Vector3.LEFT,Vector3.FORWARD,Vector3.BACK]:
    query = PhysicsRayQueryParameters3D.create(point+Vector3.UP*0.08,point+side*size+Vector3.UP*0.08,17)
    if not get_world_3d().direct_space_state.intersect_ray(query).is_empty(): clear = false
    var edge_floor := _floor_at(point+side*size,0.2,0.35)
    if edge_floor.is_empty() or absf(edge_floor.position.y-point.y)>0.28: clear = false
   if not clear: break
   var distinct := true
   for cell in cells:
    if cell.point.distance_to(to_local(point))<0.22: distinct = false
   if distinct: _add_cell(to_local(point),size,global_position.distance_to(point)*0.16,floor_hit.normal)
   previous = point
 _make_smoke()

func _add_cell(point: Vector3,size: float,delay: float,normal: Vector3) -> void:
 if cells.size()>=25: return
 var flame := MeshInstance3D.new()
 var quad := QuadMesh.new()
 quad.size = Vector2(size*2.0,rng.randf_range(0.55,0.95))
 flame.mesh = quad
 var mat := ShaderMaterial.new()
 mat.shader = flame_shader
 mat.set_shader_parameter("phase",rng.randf_range(0,100))
 mat.set_shader_parameter("strength",0.0)
 flame.material_override = mat
 flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(flame)
 flame.position = point+Vector3.UP*quad.size.y*0.40
 var stain := MeshInstance3D.new()
 var mesh := ImmediateMesh.new()
 mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 var ring: Array[Vector3] = []
 var alignment := Basis(Quaternion(Vector3.UP,normal))
 for i in 12:
  var a := TAU*float(i)/12
  ring.append(alignment*Vector3(cos(a),0,sin(a))*size*rng.randf_range(0.84,1.0))
 for i in 12:
  mesh.surface_add_vertex(Vector3.ZERO)
  mesh.surface_add_vertex(ring[(i+1)%12])
  mesh.surface_add_vertex(ring[i])
 mesh.surface_end()
 stain.mesh = mesh
 stain.material_override = JohnArt.mat(Color(0.12,0.075,0.04,0.60),0,false,true)
 stain.material_override.no_depth_test = false
 stain.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
 stain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(stain)
 stain.position = point
 stain.visible = false
 cells.append({"point":point,"radius":size,"delay":delay,"height":quad.size.y*0.40,"flame":flame,"stain":stain,"material":mat,"life":rng.randf_range(4.6,5.7)})

func _make_smoke() -> void:
 if cells.is_empty(): return
 smoke = CPUParticles3D.new()
 var quad := QuadMesh.new()
 quad.size = Vector2(0.60,0.60)
 smoke.mesh = quad
 smoke.amount = 10
 smoke.lifetime = 1.6
 smoke.direction = Vector3.UP
 smoke.spread = 22
 smoke.initial_velocity_min = 0.45
 smoke.initial_velocity_max = 0.8
 smoke.gravity = Vector3(0.08,0.1,0)
 smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
 var points := PackedVector3Array()
 for cell in cells: points.append(cell.point+Vector3.UP*0.35)
 smoke.emission_points = points
 var gradient := Gradient.new()
 gradient.set_color(0,Color(0.10,0.09,0.085,0))
 gradient.set_color(1,Color(0.16,0.15,0.14,0))
 gradient.add_point(0.25,Color(0.10,0.09,0.085,0.055))
 smoke.color_ramp = gradient
 var texture := GradientTexture2D.new()
 texture.fill = GradientTexture2D.FILL_RADIAL
 texture.fill_from = Vector2(0.5,0.5)
 texture.fill_to = Vector2(1,0.5)
 var alpha := Gradient.new()
 alpha.set_color(0,Color.WHITE)
 alpha.set_color(1,Color(1,1,1,0))
 texture.gradient = alpha
 var mat := JohnArt.mat(Color.WHITE,0,true,true)
 mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 mat.vertex_color_use_as_albedo = true
 mat.albedo_texture = texture
 mat.no_depth_test = false
 smoke.material_override = mat
 smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(smoke)

func _physics_process(dt: float) -> void:
 remaining -= dt
 age += dt
 if remaining<=0: queue_free(); return
 light.light_energy = minf(1,remaining)*(1.1+0.15*sin(age*27))*(1.0+maxf(0,1-age/0.22)*0.8) if not cells.is_empty() else 0.0
 for cell in cells:
  var elapsed: float = age-cell.delay
  var strength := smoothstep(0,0.10,elapsed)*(1-smoothstep(cell.life-1.25,cell.life,elapsed))
  var travel := clampf(age/maxf(0.06,cell.delay),0,1)
  cell.flame.position = Vector3.ZERO.lerp(cell.point,travel)+Vector3.UP*(cell.height+sin(travel*PI)*0.18)
  if elapsed<0: strength = 0.6*travel
  cell.flame.visible = strength>0.001
  cell.stain.visible = elapsed>=0
  cell.material.set_shader_parameter("strength",strength)
 if is_instance_valid(smoke): smoke.emitting = remaining>1.5
 tick_clock -= dt
 sound_clock -= dt
 if sound_clock<=0 and not cells.is_empty() and is_instance_valid(game.audio):
  sound_clock = 0.9
  game.audio.play_at("fire",global_position,minf(remaining,1)*0.55,"fire_%d" % get_instance_id(),0.85)
 if tick_clock>0: return
 tick_clock = 0.4
 for john: JohnSubject in game._inspectable_subjects():
  var point: Vector3 = john.bodies.pelvis.global_position
  if exposes(point): john.receive_heat("pelvis",point,3.6)
 if not game.avatar.body.dead and exposes(game.player.global_position+Vector3.UP*0.7):
  game.avatar.health = maxf(0,game.avatar.health-3.6)
  game.avatar.body.receive_heat("pelvis",game.avatar.body.bodies.pelvis.global_position,3.6)
  if game.avatar.health<=0: game.avatar.body.injure_organ("brain",100)
  if game.avatar.health<35 and not game.avatar.knocked_down: game.avatar.fall_over(game.player.velocity)

func exposes(point: Vector3) -> bool:
 for cell in cells:
  var elapsed: float = age-cell.delay
  if elapsed<0.02 or elapsed>float(cell.life)-0.3: continue
  var source := to_global(cell.point)
  if absf(point.y-source.y)>1.15: continue
  if Vector2(point.x-source.x,point.z-source.z).length()>float(cell.radius)+0.20: continue
  var query := PhysicsRayQueryParameters3D.create(source+Vector3.UP*0.14,point,17)
  if get_world_3d().direct_space_state.intersect_ray(query).is_empty(): return true
 return false
