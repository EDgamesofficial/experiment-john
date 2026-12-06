class_name JohnHalloweenDecor
extends Node3D

func _ready() -> void:
 for i in 9:
  var angle := float(i)*TAU/9
  var mesh := JohnArt.sphere(self,Vector3(0.32,0.40,0.32),Vector3(sin(angle)*0.12,0.23,cos(angle)*0.12),Color("ad5426"))
  mesh.material_override.roughness = 0.85
 var stem := JohnArt.cylinder(self,0.036,0.12,Vector3(0,0.46,0),Color("4c5540"))
 stem.rotation.z = -0.18
 var face := ImmediateMesh.new()
 face.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
 for triangle in [[Vector3(-0.18,0.29,0.29),Vector3(-0.055,0.27,0.29),Vector3(-0.085,0.36,0.29)],[Vector3(0.18,0.29,0.29),Vector3(0.085,0.36,0.29),Vector3(0.055,0.27,0.29)],[Vector3(-0.13,0.18,0.30),Vector3(0.13,0.18,0.30),Vector3(0,0.10,0.30)]]:
  for point in triangle: face.surface_add_vertex(point)
 face.surface_end()
 var eyes := MeshInstance3D.new()
 eyes.mesh = face
 eyes.material_override = JohnArt.mat(Color("ffc576"),0,true)
 eyes.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
 add_child(eyes)
 var light := OmniLight3D.new()
 light.position = Vector3(0,0.30,0.40)
 light.light_color = Color("ff9c48")
 light.light_energy = 0.7
 light.omni_range = 2.5
 add_child(light)
 var body := StaticBody3D.new()
 body.collision_layer = 1
 body.collision_mask = 0
 var collision := CollisionShape3D.new()
 var sphere := SphereShape3D.new()
 sphere.radius = 0.25
 collision.shape = sphere
 collision.position.y = 0.24
 body.add_child(collision)
 add_child(body)
