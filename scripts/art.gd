class_name JohnArt
extends RefCounted

static var model_cache: Dictionary = {}

static func mat(color: Color, metal := 0.0, emission := false, alpha := false) -> StandardMaterial3D:
 var m := StandardMaterial3D.new()
 m.albedo_color = color
 m.metallic = metal
 m.roughness = 0.6
 if emission:
  m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
 if alpha:
  m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
  m.no_depth_test = true
 return m

static func mesh(parent: Node3D, shape: Mesh, color: Color, pos := Vector3.ZERO) -> MeshInstance3D:
 var node := MeshInstance3D.new()
 node.mesh = shape
 node.material_override = mat(color)
 parent.add_child(node)
 node.position = pos
 return node

static func box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
 var b := BoxMesh.new()
 b.size = size
 return mesh(parent,b,color,pos)

static func sphere(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
 var s := SphereMesh.new()
 s.radius = 0.5
 s.height = 1
 s.radial_segments = 16
 s.rings = 8
 var n := mesh(parent,s,color,pos)
 n.scale = size
 return n

static func cylinder(parent: Node3D, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
 var c := CylinderMesh.new()
 c.top_radius = radius
 c.bottom_radius = radius
 c.height = height
 c.radial_segments = 16
 return mesh(parent,c,color,pos)

static func model(kind: String, parent: Node3D, color: Color) -> Node3D:
 var path := "res://models/%s.glb" % kind
 if ResourceLoader.exists(path):
  if not model_cache.has(kind):
   model_cache[kind] = load(path)
  var n: Node3D = model_cache[kind].instantiate()
  parent.add_child(n)
  paint(n,color)
  return n
 return sphere(parent,Vector3.ONE,Vector3.ZERO,color)

static func paint(node: Node, color: Color) -> void:
 if node is MeshInstance3D and str(node.name).begins_with("Paint"):
  node.material_override = mat(color,0.07)
 for child in node.get_children():
  paint(child,color)

static func set_scan(node: Node, enabled: bool) -> void:
 if node is MeshInstance3D:
  if enabled:
   var material := mat(Color(0.24,0.74,0.81,0.08),0,false,true)
   node.set_meta("normal_material",node.material_override)
   node.material_override = material
  elif node.has_meta("normal_material"):
   node.material_override = node.get_meta("normal_material")
 for child in node.get_children():
  set_scan(child,enabled)

static func static_box(parent: Node3D, size: Vector3, pos: Vector3, color: Color) -> StaticBody3D:
 var body := StaticBody3D.new()
 parent.add_child(body)
 body.position = pos
 box(body,size,Vector3.ZERO,color)
 var collision := CollisionShape3D.new()
 var shape := BoxShape3D.new()
 shape.size = size
 collision.shape = shape
 body.add_child(collision)
 return body

# The specified endpoints lie on the walkable top face, not at the center of the slab.
static func walkway(parent: Node3D, lower: Vector3, upper: Vector3, width: float, color: Color) -> StaticBody3D:
 var run := lower.z-upper.z
 var angle := atan2(upper.y-lower.y,run)
 var normal := Vector3.UP.rotated(Vector3.RIGHT,angle)
 var body := static_box(parent,Vector3(width,0.20,lower.distance_to(upper)),(lower+upper)*0.5-normal*0.10,color)
 body.rotation.x = angle
 for side in [-1,1]:
  box(body,Vector3(0.055,0.008,lower.distance_to(upper)-0.10),Vector3(side*(width*0.5-0.13),0.104,0),Color("d6b774"))
 return body

static func text(parent: Node3D, text_value: String, pos: Vector3, size := 40, color := Color("b9cfcf")) -> Label3D:
 var label := Label3D.new()
 label.text = text_value
 label.font_size = size
 label.pixel_size = 0.006
 label.position = pos
 label.modulate = color
 parent.add_child(label)
 return label
