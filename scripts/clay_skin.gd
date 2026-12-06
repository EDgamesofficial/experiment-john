class_name JohnClaySkin
extends RefCounted

# Each John has independent mesh arrays. The spatial lookup is shared, immutable.
static var source_mesh: ArrayMesh
static var source_arrays: Array = []
static var segmented_arrays: Array = []
static var triangle_grid: Dictionary = {}
static var welded_vertices := PackedInt32Array()
static var breakage_triangles := {"head":PackedInt32Array(),"l":PackedInt32Array(),"r":PackedInt32Array(),"leg_l":PackedInt32Array(),"leg_r":PackedInt32Array()}
static var vertex_grid: Dictionary = {}
const CELL := 0.055
const CLAY := Color("c59677")
var subject: JohnSubject
var mesh_node: MeshInstance3D
var arrays: Array = []
var missing_triangles: Dictionary = {}
var held_seam_vertices: Dictionary = {}
var breakage: JohnClayBreakage
var dent_count := 0
var cut_count := 0
var burn_tint := 0.0
var deformed_vertices := 0
var last_depth := 0.0
var skin_surface := 0
var blast_patches := 0
var batching := false
var dirty := false
var batch_depth := 0
const JAW_REST := Vector3(0,1.64,-0.015)
static var jaw_weights_ready := false
var jaw_bone := -1
var jaw_bind := -1
var clay_material: StandardMaterial3D
var eye_material: StandardMaterial3D
var eye_signature := Vector3(0,100,100)

func begin_batch() -> void:
 batch_depth += 1
 batching = true
func end_batch() -> void:
 batch_depth = maxi(0,batch_depth-1)
 batching = batch_depth>0
 if dirty and not batching: _upload()

func setup(john: JohnSubject) -> void:
 subject = john
 mesh_node = _find_mesh(john.skin_model)
 if not mesh_node: return
 if source_arrays.is_empty():
  source_mesh = mesh_node.mesh
  for i in source_mesh.get_surface_count(): source_arrays.append(source_mesh.surface_get_arrays(i))
  _build_lookup()
 breakage = JohnClayBreakage.new()
 breakage.skin = self
 subject.add_child(breakage)
 _install_jaw()
 if subject.segments.has("chest"): _install_segments()
 clay_material = StandardMaterial3D.new()
 clay_material.roughness = 0.96
 clay_material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
 clay_material.vertex_color_use_as_albedo = true
 eye_material = source_mesh.surface_get_material(1).duplicate()
 eye_material.vertex_color_use_as_albedo = true

func _find_mesh(node: Node) -> MeshInstance3D:
 if node is MeshInstance3D and node.skin: return node
 for child in node.get_children():
  var found := _find_mesh(child)
  if found: return found
 return null

static func cell(point: Vector3) -> Vector3i:
 return Vector3i(floori(point.x/CELL),floori(point.y/CELL),floori(point.z/CELL))

static func _build_lookup() -> void:
 var vertices: PackedVector3Array = source_arrays[0][Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array = source_arrays[0][Mesh.ARRAY_INDEX]
 var welded := {}
 welded_vertices.resize(vertices.size())
 for i in vertices.size():
  var weld_key := Vector3i((vertices[i]*10000.0).round())
  if not welded.has(weld_key): welded[weld_key] = i
  welded_vertices[i] = welded[weld_key]
  var key := cell(vertices[i])
  if not vertex_grid.has(key): vertex_grid[key] = PackedInt32Array()
  vertex_grid[key].append(i)
 for i in range(0,indices.size(),3):
  var center := (vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3
  var key := cell(center)
  if not triangle_grid.has(key): triangle_grid[key] = PackedInt32Array()
  triangle_grid[key].append(i)
  if center.y>=1.51: breakage_triangles.head.append(i)
  if center.y<0.82 and absf(center.x)>0.006:
   breakage_triangles["leg_l" if center.x<0 else "leg_r"].append(i)
  if center.y>=0.64 and center.y<=1.39 and absf(center.x)>=0.245:
   breakage_triangles["l" if center.x<0 else "r"].append(i)

func reset() -> void:
 if not mesh_node: return
 breakage.reset()
 missing_triangles.clear()
 held_seam_vertices.clear()
 arrays.clear()
 var rest_arrays := segmented_arrays if subject.segments.has("chest") else source_arrays
 for a in rest_arrays: arrays.append(a.duplicate(true))
 var colors := PackedColorArray()
 colors.resize(arrays[0][Mesh.ARRAY_VERTEX].size())
 colors.fill(Color.WHITE)
 arrays[0][Mesh.ARRAY_COLOR] = colors
 eye_signature = Vector3(0,100,100)
 var eye_colors := PackedColorArray()
 eye_colors.resize(arrays[1][Mesh.ARRAY_VERTEX].size())
 eye_colors.fill(Color.WHITE)
 arrays[1][Mesh.ARRAY_COLOR] = eye_colors
 dent_count = 0
 cut_count = 0
 set_burn_tint(0.0)
 blast_patches = 0
 deformed_vertices = 0
 last_depth = 0
 _upload()

func _upload() -> void:
 if batching:
  dirty = true
  return
 dirty = false
 var mesh := ArrayMesh.new()
 for i in arrays.size():
  if i>0 and breakage.head_shattered: break
  var surface: Array = arrays[i]
  if i==0 and not missing_triangles.is_empty():
   surface = surface.duplicate()
   var complete: PackedInt32Array = arrays[0][Mesh.ARRAY_INDEX]
   var kept := PackedInt32Array()
   for at in range(0,complete.size(),3):
    if missing_triangles.has(at): continue
    kept.append(complete[at])
    kept.append(complete[at+1])
    kept.append(complete[at+2])
   surface[Mesh.ARRAY_INDEX] = kept
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
  if i==skin_surface: mesh.surface_set_material(i,clay_material)
  elif i==1: mesh.surface_set_material(i,eye_material)
  else: mesh.surface_set_material(i,source_mesh.surface_get_material(i))
 mesh_node.mesh = mesh

var base_color := CLAY

func set_burn_tint(amount: float) -> void:
 burn_tint = clampf(amount,0,1)
 clay_material.albedo_color = base_color.lerp(Color("211d19"),burn_tint)

func bone_transforms(interpolated := false) -> Array[Transform3D]:
 var transforms: Array[Transform3D] = []
 var poses := subject.skin_body_transforms(interpolated)
 for i in mesh_node.skin.get_bind_count():
  var key := String(mesh_node.skin.get_bind_name(i))
  var world: Transform3D = subject.trauma.jaw_transform(interpolated) if key=="jaw" else poses[key]
  transforms.append(world*mesh_node.skin.get_bind_pose(i))
 return transforms

func posed_vertex(index: int,transforms: Array[Transform3D],cache: Dictionary) -> Vector3:
 if cache.has(index): return cache[index]
 var vertices: PackedVector3Array = arrays[0][Mesh.ARRAY_VERTEX]
 var bones: PackedInt32Array = arrays[0][Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = arrays[0][Mesh.ARRAY_WEIGHTS]
 var result := Vector3.ZERO
 for j in 4:
  var at := index*4+j
  if weights[at]>0.0001: result += (transforms[bones[at]]*vertices[index])*weights[at]
 cache[index] = result
 return result

func surface_hit(part: String,entry: Vector3,direction: Vector3) -> Dictionary:
 if not mesh_node: return {}
 var body: RigidBody3D = subject.bodies[part]
 var rest: Vector3 = subject.segments[part].pos+body.to_local(entry)
 var rest_dir := body.global_basis.inverse()*direction
 var triangles := {}
 # Narrow phase follows the actual weighted skin, including seams and old dents.
 for step in 18:
  var bucket := cell(rest+rest_dir*(-0.16+float(step)*0.045))
  for x in range(-1,2):
   for y in range(-1,2):
    for z in range(-1,2):
     for index in triangle_grid.get(bucket+Vector3i(x,y,z),[]): triangles[index] = true
 var transforms := bone_transforms()
 var cache := {}
 var indices: PackedInt32Array = arrays[0][Mesh.ARRAY_INDEX]
 var vertices: PackedVector3Array = arrays[0][Mesh.ARRAY_VERTEX]
 var start := entry-direction*0.17
 var end := entry+direction*0.65
 var best_distance := INF
 var result := {}
 for at: int in triangles:
  if missing_triangles.has(at): continue
  var i: int = indices[at]
  var j: int = indices[at+1]
  var k: int = indices[at+2]
  var a := posed_vertex(i,transforms,cache)
  var b := posed_vertex(j,transforms,cache)
  var c := posed_vertex(k,transforms,cache)
  var hit: Variant = Geometry3D.segment_intersects_triangle(start,end,a,b,c)
  if hit==null: continue
  var distance: float = start.distance_squared_to(hit)
  if distance>=best_distance: continue
  best_distance = distance
  var bary := Geometry3D.get_triangle_barycentric_coords(hit,a,b,c)
  var normal := (b-a).cross(c-a).normalized()
  if normal.dot(direction)>0: normal = -normal
  result = {"point":hit,"rest":vertices[i]*bary.x+vertices[j]*bary.y+vertices[k]*bary.z,"normal":normal,"rest_dir":rest_dir.normalized(),"indices":PackedInt32Array([i,j,k]),"bary":bary}
 return result

func penetrate(part: String,entry: Vector3,direction: Vector3,damage: float,known_hit: Dictionary = {},fragment := false,profile: Dictionary = {}) -> Dictionary:
 var hit := known_hit if not known_hit.is_empty() else surface_hit(part,entry,direction)
 if hit.is_empty(): return hit
 var radius := clampf(0.019+damage*0.00012,0.021,0.032)*float(profile.get("mark_width",1.0))
 var depth := clampf(0.007+damage*0.00011,0.008,0.019)*float(profile.get("mark_depth",1.0))
 if fragment:
  radius *= 0.79
  depth *= 0.73
 var vertices: PackedVector3Array = arrays[0][Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[0][Mesh.ARRAY_NORMAL]
 var colors: PackedColorArray = arrays[0][Mesh.ARRAY_COLOR]
 var original: PackedVector3Array = source_arrays[0][Mesh.ARRAY_VERTEX]
 var rest_normals: PackedVector3Array = source_arrays[0][Mesh.ARRAY_NORMAL]
 var rest: Vector3 = hit.rest
 var ids: PackedInt32Array = hit.indices
 var bary: Vector3 = hit.bary
 var outward := (rest_normals[ids[0]]*bary.x+rest_normals[ids[1]]*bary.y+rest_normals[ids[2]]*bary.z).normalized()
 var tangent: Vector3 = hit.rest_dir-outward*Vector3(hit.rest_dir).dot(outward)
 var skim := tangent.length()
 tangent = tangent.normalized() if skim>0.15 else outward.cross(Vector3.UP).normalized()
 if tangent.is_zero_approx(): tangent = outward.cross(Vector3.RIGHT).normalized()
 var side := outward.cross(tangent).normalized()
 var center := cell(rest)
 var changed := 0
 var wound_color := Color("663035") if subject.is_zombie_body else Color("682c2a")
 last_depth = 0
 for x in range(-2,3):
  for y in range(-2,3):
   for z in range(-2,3):
    for index: int in vertex_grid.get(center+Vector3i(x,y,z),[]):
     if held_seam_vertices.has(index): continue
     var offset := original[index]-rest
     if absf(offset.dot(outward))>0.023 or rest_normals[index].dot(outward)<0.48: continue
     var u := offset.dot(tangent)/(radius*lerpf(1.0,1.52,skim))
     var v := offset.dot(side)/radius
     var edge := 1.0+0.13*sin(u*8.6+v*12.3)+0.08*cos(u*21.1-v*10.4)
     var t := Vector2(u,v).length()/edge
     if t>=1: continue
     var cavity := 1.0-smoothstep(0.08,0.70,t)
     var bruise := 1.0-smoothstep(0.35,1.0,t)
     var requested := depth*cavity
     var current := vertices[index]-original[index]
     var sunk := maxf(0,-current.dot(outward))
     var displacement := minf(maxf(0,requested-sunk),maxf(0,0.023-current.length()))
     vertices[index] -= outward*displacement
     var rim := (1.0-smoothstep(0.10,0.42,absf(t-0.60)))*0.20
     var local_slope := (tangent*u+side*v).normalized()*rim
     normals[index] = (rest_normals[index]+local_slope).normalized()
     colors[index] = colors[index].lerp(wound_color,clampf(cavity*0.57+bruise*0.24,0.0,0.76))
     last_depth = maxf(last_depth,requested)
     changed += 1
 arrays[0][Mesh.ARRAY_VERTEX] = vertices
 arrays[0][Mesh.ARRAY_NORMAL] = normals
 arrays[0][Mesh.ARRAY_COLOR] = colors
 if changed>0:
  dent_count += 1
  deformed_vertices += changed
  _upload()
 hit["depth"] = last_depth
 hit["changed"] = changed
 return hit

func slash(part: String,entry: Vector3,direction: Vector3,damage: float,stroke_world := Vector3.ZERO,stab := false,profile: Dictionary = {},known_hit: Dictionary = {}) -> Dictionary:
 var hit := known_hit if not known_hit.is_empty() else surface_hit(part,entry,direction)
 if hit.is_empty(): return hit
 var vertices: PackedVector3Array = arrays[0][Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = arrays[0][Mesh.ARRAY_NORMAL]
 var colors: PackedColorArray = arrays[0][Mesh.ARRAY_COLOR]
 var original: PackedVector3Array = source_arrays[0][Mesh.ARRAY_VERTEX]
 var rest_normals: PackedVector3Array = source_arrays[0][Mesh.ARRAY_NORMAL]
 var ids: PackedInt32Array = hit.indices
 var bary: Vector3 = hit.bary
 var outward := (rest_normals[ids[0]]*bary.x+rest_normals[ids[1]]*bary.y+rest_normals[ids[2]]*bary.z).normalized()
 var tangent: Vector3 = subject.bodies[part].global_basis.inverse()*stroke_world if stroke_world.length_squared()>0.001 else Vector3(1,0.35,0)
 tangent = (tangent-outward*tangent.dot(outward)).normalized()
 if tangent.length_squared()<0.01: tangent = outward.cross(Vector3.UP).normalized()
 if tangent.length_squared()<0.01: tangent = outward.cross(Vector3.RIGHT).normalized()
 var side := outward.cross(tangent).normalized()
 var half_length := clampf(0.035+damage*0.002,0.05,0.105)
 var width := 0.015
 var depth := clampf(0.009+damage*0.00034,0.012,0.022)
 if stab:
  half_length = 0.025
  width = 0.010
  depth *= 1.15
 half_length *= float(profile.get("length",1.0))
 width *= float(profile.get("width",1.0))
 depth *= float(profile.get("depth",1.0))
 var center := cell(hit.rest)
 var wound_color := Color("63232a") if subject.is_zombie_body else Color("823932")
 var span := ceili((half_length+width)/CELL)+1
 var changed := 0
 last_depth = 0
 for x in range(-span,span+1):
  for y in range(-span,span+1):
   for z in range(-span,span+1):
    for index: int in vertex_grid.get(center+Vector3i(x,y,z),[]):
     if held_seam_vertices.has(index): continue
     var offset: Vector3 = original[index]-hit.rest
     var along := offset.dot(tangent)
     var across := offset.dot(side)-width*0.19*sin(along/half_length*4.8)
     if absf(along)>half_length or absf(across)>width*1.45 or absf(offset.dot(outward))>0.04 or rest_normals[index].dot(outward)<0.35: continue
     var cap := smoothstep(1.0,0.65,absf(along)/half_length)
     var t := absf(across)/width
     # A recessed V with two slightly raised, separated clay lips. No decal.
     var groove := maxf(0,1-t)
     var rim := maxf(0,1-absf(t-1.0)/0.45)
     var shift := (-outward*depth*groove+outward*0.0016*rim+side*signf(across)*0.0017*rim)*cap
     var proposed := vertices[index]+shift
     vertices[index] = original[index]+(proposed-original[index]).limit_length(0.026)
     if t<1:
      normals[index] = (rest_normals[index]-side*signf(across)*minf(0.37,depth/width*0.31)*cap).normalized()
     colors[index] = colors[index].lerp(wound_color,groove*cap*0.65)
     last_depth = maxf(last_depth,depth*groove*cap)
     changed += 1
 arrays[0][Mesh.ARRAY_VERTEX] = vertices
 arrays[0][Mesh.ARRAY_NORMAL] = normals
 arrays[0][Mesh.ARRAY_COLOR] = colors
 if changed>0:
  cut_count += 1
  deformed_vertices += changed
  _upload()
 hit["changed"] = changed
 hit["depth"] = last_depth
 return hit

func paint_blast(hit: Dictionary,damage: float,radius: float,tint := Color("42372e")) -> void:
 if _paint_surface(hit,damage,radius,tint): blast_patches += 1

func paint_impact(hit: Dictionary,damage: float) -> void:
 _paint_surface(hit,damage,lerpf(0.055,0.12,clampf(damage/82.0,0,1)),Color("654058"))

func _paint_surface(hit: Dictionary,damage: float,radius: float,tint: Color) -> bool:
 var vertices: PackedVector3Array = arrays[0][Mesh.ARRAY_VERTEX]
 var colors: PackedColorArray = arrays[0][Mesh.ARRAY_COLOR]
 var normals: PackedVector3Array = arrays[0][Mesh.ARRAY_NORMAL]
 var center := cell(hit.rest)
 var axis: Vector3 = hit.rest_dir
 var span := ceili(radius/CELL)+1
 var changed := 0
 for x in range(-span,span+1):
  for y in range(-span,span+1):
   for z in range(-span,span+1):
    for index: int in vertex_grid.get(center+Vector3i(x,y,z),[]):
     var offset: Vector3 = vertices[index]-Vector3(hit.rest)
     var along := offset.dot(axis)
     var radial := (offset-axis*along).length()
     if radial>radius or absf(along)>0.085 or normals[index].dot(-axis)<0.15: continue
     var fleck := 0.88+0.12*sin(vertices[index].x*73.0)*sin(vertices[index].y*89.0)
     var strength := pow(1-radial/radius,0.6)*clampf(damage/70,0.25,0.90)*fleck
     colors[index] = colors[index].lerp(tint,strength)
     changed += 1
 if changed>0:
  arrays[0][Mesh.ARRAY_COLOR] = colors
  _upload()
 return changed>0

func face_trauma(_jaw_damage: float,eyes: Dictionary,redness: float) -> void:
 var signature := Vector3(redness,eyes.l,eyes.r)
 if signature==eye_signature: return
 eye_signature = signature
 var eye_vertices: PackedVector3Array = arrays[1][Mesh.ARRAY_VERTEX]
 var eye_colors: PackedColorArray = arrays[1][Mesh.ARRAY_COLOR]
 for index in eye_vertices.size():
  var side := "l" if eye_vertices[index].x<0 else "r"
  var amount := clampf(redness+(100-float(eyes[side]))*0.004,0,0.90)
  eye_colors[index] = Color.WHITE.lerp(Color("c74848"),amount)
 arrays[1][Mesh.ARRAY_COLOR] = eye_colors
 _upload()

func _install_jaw() -> void:
 var skeleton := subject.skin_skeleton
 jaw_bone = skeleton.get_bone_count()
 skeleton.add_bone("jaw")
 skeleton.set_bone_rest(jaw_bone,Transform3D.IDENTITY)
 mesh_node.skin = mesh_node.skin.duplicate()
 jaw_bind = mesh_node.skin.get_bind_count()
 mesh_node.skin.add_named_bind("jaw",Transform3D(Basis.IDENTITY,JAW_REST).affine_inverse())
 if jaw_weights_ready: return
 var head_bind := -1
 for i in mesh_node.skin.get_bind_count():
  if str(mesh_node.skin.get_bind_name(i))=="head": head_bind = i
 assert(head_bind>=0)
 for surface in [0,5]:
  var vertices: PackedVector3Array = source_arrays[surface][Mesh.ARRAY_VERTEX]
  var bones: PackedInt32Array = source_arrays[surface][Mesh.ARRAY_BONES]
  var weights: PackedFloat32Array = source_arrays[surface][Mesh.ARRAY_WEIGHTS]
  for i in vertices.size():
   var point := vertices[i]
   if point.y<1.54 or point.y>1.655 or point.z<0.015 or absf(point.x)>0.125: continue
   var influence := (1-smoothstep(1.605,1.655,point.y))*smoothstep(0.015,0.065,point.z)*(1-smoothstep(0.080,0.125,absf(point.x)))
   if surface==5: influence = 1-smoothstep(1.625,1.631,point.y)
   if influence<0.001: continue
   var head_slot := -1
   var free_slot := -1
   for j in 4:
    var at := i*4+j
    if bones[at]==head_bind and weights[at]>0.001: head_slot = at
    if weights[at]<0.00001: free_slot = at
   if head_slot<0 or free_slot<0: continue
   var amount := weights[head_slot]*influence
   weights[head_slot] -= amount
   bones[free_slot] = jaw_bind
   weights[free_slot] = amount
  source_arrays[surface][Mesh.ARRAY_BONES] = bones
  source_arrays[surface][Mesh.ARRAY_WEIGHTS] = weights
 jaw_weights_ready = true


func _install_segments() -> void:
 var skin := mesh_node.skin
 var skeleton := subject.skin_skeleton
 var bind_indices := {}
 for i in skin.get_bind_count():
  bind_indices[String(skin.get_bind_name(i))] = i
 for key in ["chest","neck"]:
  var id := skeleton.get_bone_count()
  skeleton.add_bone(key)
  skeleton.set_bone_rest(id,Transform3D.IDENTITY)
  subject.skin_bones[key] = id
  bind_indices[key] = skin.get_bind_count()
  skin.add_named_bind(key,Transform3D(Basis.IDENTITY,subject.segments[key].pos).affine_inverse())
 if not segmented_arrays.is_empty(): return
 segmented_arrays = source_arrays.duplicate(true)
 var surface: Array = segmented_arrays[0]
 var vertices: PackedVector3Array = surface[Mesh.ARRAY_VERTEX]
 var bones: PackedInt32Array = surface[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = surface[Mesh.ARRAY_WEIGHTS]
 for i in vertices.size():
  var point := vertices[i]
  var chest_blend := smoothstep(1.20,1.34,point.y)
  # The imported shoulder switched from torso to arm at a single horizontal
  # line. Spread the attachment over the curved shoulder and free the inside
  # of the upper arm from the chest before the elbow bends.
  var x := absf(point.x)
  if x>0.145 and point.y>1.08 and point.y<1.56:
   var shoulder := smoothstep(1.20,1.42,point.y)
   var inner := lerpf(0.223,0.173,shoulder)
   var outer := lerpf(0.262,0.339,shoulder)
   var arm_weight := smoothstep(inner,outer,x)
   var upper := smoothstep(1.055,1.15,point.y)
   var side := "l" if point.x<0 else "r"
   var slot := i*4
   bones[slot] = bind_indices["arm_"+side]
   bones[slot+1] = bind_indices["forearm_"+side]
   bones[slot+2] = bind_indices.chest
   bones[slot+3] = bind_indices.torso
   weights[slot] = arm_weight*upper
   weights[slot+1] = arm_weight*(1.0-upper)
   weights[slot+2] = (1.0-arm_weight)*chest_blend
   weights[slot+3] = (1.0-arm_weight)*(1.0-chest_blend)
   continue
  var neck_blend := smoothstep(1.44,1.53,point.y)*(1-smoothstep(1.545,1.615,point.y))
  neck_blend *= 1-smoothstep(0.06,0.14,Vector2(point.x,point.z).length())
  # Blend chest and neck around the original facial bindings.
  var torso_slot := -1
  var head_slot := -1
  var free: Array[int] = []
  for slot in range(i*4,i*4+4):
   if weights[slot]<=0.00001: free.append(slot)
   elif bones[slot]==bind_indices.torso: torso_slot = slot
   elif bones[slot]==bind_indices.head: head_slot = slot
  var neck_weight := 0.0
  if neck_blend>0.001 and not free.is_empty():
   for source in [torso_slot,head_slot]:
    if source<0: continue
    var amount: float = weights[source]*neck_blend
    neck_weight += amount
    weights[source] -= amount
   if neck_weight>0.00001:
    var slot: int = free.pop_back()
    bones[slot] = bind_indices.neck
    weights[slot] = neck_weight
  if torso_slot<0 or chest_blend<=0.001: continue
  if chest_blend>=0.999:
   bones[torso_slot] = bind_indices.chest
  elif not free.is_empty():
   var slot: int = free.pop_back()
   bones[slot] = bind_indices.chest
   weights[slot] = weights[torso_slot]*chest_blend
   weights[torso_slot] -= weights[slot]
 surface[Mesh.ARRAY_BONES] = bones
 surface[Mesh.ARRAY_WEIGHTS] = weights
