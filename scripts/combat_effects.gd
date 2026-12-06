class_name JohnCombatEffects
extends Node3D

const RING_SHADER := preload("res://scripts/combat_ring.gdshader")
var glow: Texture2D
var smoke: Texture2D
var star: Texture2D
var spark_mesh: BoxMesh
var spark_materials := {}
var mobile := false

func _ready() -> void:
 glow = _soft_texture(false)
 smoke = _soft_texture(true)
 star = _flash_texture()
 spark_mesh = BoxMesh.new()
 spark_mesh.size = Vector3(0.013,0.082,0.013)

func clear() -> void:
 for child: Node in get_children():
  remove_child(child)
  child.queue_free()

func shot(at: Transform3D,kind: String) -> void:
 var energy: float = {"pistol":0.76,"ak44":0.94,"shotgun":1.25,"sniper":1.50}.get(kind,1.0)
 var burst := _burst(at.origin,at.basis,0.56)
 burst.name = "MuzzleBurst"
 var front := _card(burst,star,Vector2.ONE*0.265*energy,Color("ffd083"),true,false)
 front.position.z = -0.07*energy
 front.rotation.z = randf_range(-PI,PI)
 for index in 2:
  var side := _card(burst,star,Vector2(0.26,0.43)*energy,Color("ffb966"),true,false)
  side.rotation = Vector3(PI*0.5,float(index)*PI*0.5,0)
  side.position.z = -0.10*energy
  _fade_card(side,0.065,Vector3.ONE*0.8)
 _fade_card(front,0.075,Vector3.ONE*0.76)
 _light(burst,Color("ffc38d"),1.9*energy,3.8,0.09)
 var drift := Vector3.FORWARD*0.86+at.basis.orthonormalized().inverse()*Vector3.UP*0.35
 _smoke_burst(burst,drift,3 if mobile else 5,0.42,0.10*energy,0.44,Color(0.71,0.67,0.62,0.34))

func surface_hit(point: Vector3,normal: Vector3,material: String) -> void:
 var burst := _burst(point+normal*0.012,Basis.IDENTITY,0.58)
 burst.name = "SurfaceImpact"
 var metal := material=="metal"
 var dust_color := Color(0.74,0.54,0.35,0.61) if material=="wood" else Color(0.64,0.66,0.65,0.53)
 _smoke_burst(burst,normal,3 if mobile else 5,0.39,0.13,0.8,dust_color)
 if metal:
  _sparks(burst,normal,5 if mobile else 9,0.28,3.6,Color("ffb15e"),true)
  var glint := _card(burst,glow,Vector2.ONE*0.16,Color("ffc889"),true,true)
  _fade_card(glint,0.08,Vector3.ONE*0.72)
 else:
  var chips := Color("bd9168") if material=="wood" else Color("8d9b98")
  _sparks(burst,normal,4 if mobile else 7,0.31,1.7,chips,false)

func explosion(point: Vector3,ground: Dictionary) -> void:
 var burst := _burst(point,Basis.IDENTITY,2.1)
 burst.name = "GrenadeBurst"
 var flash := _card(burst,glow,Vector2.ONE*1.35,Color("ffd586"),true,true)
 flash.position.y = 0.19
 _fade_card(flash,0.24,Vector3.ONE*1.72)
 _light(burst,Color("ffb06a"),6.0,7.0,0.33)
 var total := 4 if mobile else 6
 for i in total:
  var angle := TAU*float(i)/total
  var offset := Vector3(cos(angle),0.23+float(i%2)*0.45,sin(angle))
  var amber := _card(burst,smoke,Vector2(0.88,0.73),Color(1.0,0.36+float(i%3)*0.085,0.08,0.92),true,true)
  amber.position = offset*0.25
  var tween := _fade_card(amber,0.35+0.037*i,Vector3.ONE*1.4)
  tween.parallel().tween_property(amber,"position",offset*0.67,0.32)
 _smoke_burst(burst,Vector3.UP,13 if mobile else 23,1.70,0.77,1.9,Color(0.43,0.41,0.39,0.85))
 _smoke_burst(burst,Vector3.UP*0.30,9 if mobile else 16,0.85,0.40,2.5,Color(0.67,0.59,0.48,0.66),126.0)
 _sparks(burst,Vector3.UP,15 if mobile else 26,0.72,6.1,Color("ffad54"),true,141.0)
 if not ground.is_empty():
  var ring := MeshInstance3D.new()
  ring.name = "GroundWave"
  var plane := PlaneMesh.new()
  plane.size = Vector2.ONE*4.5
  ring.mesh = plane
  ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  var material := ShaderMaterial.new()
  material.shader = RING_SHADER
  ring.material_override = material
  burst.add_child(ring)
  ring.global_position = ground.position+ground.normal*0.024
  ring.global_basis = Basis(Quaternion(Vector3.UP,ground.normal))
  var tween := ring.create_tween()
  material.set_shader_parameter("progress",0.0)
  tween.tween_method(func(value: float): material.set_shader_parameter("progress",value),0.0,1.0,0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
  tween.tween_callback(ring.queue_free)

func _burst(point: Vector3,basis: Basis,lifetime: float) -> Node3D:
 if get_child_count()>=28:
  var oldest := get_child(0)
  remove_child(oldest)
  oldest.queue_free()
 var node := Node3D.new()
 add_child(node)
 node.global_transform = Transform3D(basis.orthonormalized(),point)
 get_tree().create_timer(lifetime,false).timeout.connect(node.queue_free)
 return node

func _card(parent: Node3D,texture: Texture2D,size: Vector2,color: Color,additive: bool,billboard: bool) -> MeshInstance3D:
 var quad := QuadMesh.new()
 quad.size = size
 var node := MeshInstance3D.new()
 node.mesh = quad
 node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var material := _card_material(texture,color,additive)
 if billboard: material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 node.material_override = material
 parent.add_child(node)
 return node

func _card_material(texture: Texture2D,color: Color,additive: bool) -> StandardMaterial3D:
 var material := JohnArt.mat(color,0,true,true)
 material.no_depth_test = false
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 material.albedo_texture = texture
 material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
 return material

func _fade_card(card: MeshInstance3D,duration: float,scale_to: Vector3) -> Tween:
 var tween := card.create_tween()
 var transparent: Color = card.material_override.albedo_color
 transparent.a = 0.0
 tween.tween_property(card.material_override,"albedo_color",transparent,duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
 tween.parallel().tween_property(card,"scale",scale_to,duration)
 tween.chain().tween_callback(card.queue_free)
 return tween

func _light(parent: Node3D,color: Color,power: float,reach: float,duration: float) -> void:
 var light := OmniLight3D.new()
 light.light_color = color
 light.light_energy = power
 light.omni_range = reach
 parent.add_child(light)
 var tween := light.create_tween()
 tween.tween_property(light,"light_energy",0.0,duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
 tween.tween_callback(light.queue_free)

func _smoke_burst(parent: Node3D,direction: Vector3,count: int,lifetime: float,size: float,speed: float,color: Color,spread := 55.0) -> void:
 var quad := QuadMesh.new()
 quad.size = Vector2.ONE*size
 var material := _card_material(smoke,Color.WHITE,false)
 material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
 material.vertex_color_use_as_albedo = true
 var particles := _particles(parent,direction,count,lifetime,speed,spread)
 particles.mesh = quad
 particles.material_override = material
 particles.gravity = Vector3.UP*0.34
 particles.scale_amount_min = 0.64
 particles.scale_amount_max = 1.7
 var scale_curve := Curve.new()
 scale_curve.add_point(Vector2(0,0.28))
 scale_curve.add_point(Vector2(0.28,0.81))
 scale_curve.add_point(Vector2(1,1.34))
 particles.scale_amount_curve = scale_curve
 var fade := Gradient.new()
 fade.set_color(0,Color(color,0.0))
 fade.add_point(0.15,color)
 fade.add_point(0.58,Color(color,color.a*0.59))
 fade.set_color(1,Color(color,0.0))
 particles.color_ramp = fade
 particles.emitting = true

func _sparks(parent: Node3D,direction: Vector3,count: int,lifetime: float,speed: float,color: Color,glowing: bool,spread := 44.0) -> void:
 var particles := _particles(parent,direction,count,lifetime,speed,spread)
 particles.mesh = spark_mesh
 if not spark_materials.has(color): spark_materials[color] = JohnArt.mat(color,0,glowing)
 particles.material_override = spark_materials[color]
 particles.gravity = Vector3.DOWN*10.0
 particles.scale_amount_min = 0.23
 particles.scale_amount_max = 0.85
 particles.particle_flag_align_y = true
 particles.emitting = true

func _particles(parent: Node3D,direction: Vector3,count: int,lifetime: float,speed: float,spread: float) -> CPUParticles3D:
 var particles := CPUParticles3D.new()
 particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 particles.emitting = false
 particles.one_shot = true
 particles.amount = count
 particles.lifetime = lifetime
 particles.explosiveness = 0.92
 particles.direction = direction
 particles.spread = spread
 particles.initial_velocity_min = speed*0.35
 particles.initial_velocity_max = speed
 parent.add_child(particles)
 return particles

func _soft_texture(irregular: bool) -> Texture2D:
 var image := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
 var noise := FastNoiseLite.new()
 noise.seed = 1924
 noise.frequency = 0.10
 for y in 64:
  for x in 64:
   var p := Vector2(float(x),float(y))/31.5-Vector2.ONE
   var alpha := pow(clampf(1.0-p.length(),0.0,1.0),2.1)
   if irregular:
    var density := noise.get_noise_2d(x,y)
    alpha = (1.0-smoothstep(0.10,0.86,p.length()+density*0.17))*(0.84+density*0.16)
   image.set_pixel(x,y,Color(1.0,1.0,1.0,alpha))
 return ImageTexture.create_from_image(image)

func _flash_texture() -> Texture2D:
 var image := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
 for y in 64:
  for x in 64:
   var p := Vector2(float(x),float(y))/31.5-Vector2.ONE
   var edge := 0.32+0.65*pow(absf(cos(p.angle()*3.0)),7.0)
   var alpha := (1.0-smoothstep(edge*0.45,edge,p.length()))*0.94
   var heat := smoothstep(0.56,0.08,p.length())
   image.set_pixel(x,y,Color(1.0,lerpf(0.46,1.0,heat),lerpf(0.08,0.96,heat),alpha))
 return ImageTexture.create_from_image(image)
