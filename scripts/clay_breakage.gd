class_name JohnClayBreakage
extends Node3D

static var surface_grain: Texture2D

var skin: JohnClaySkin
var cut_heights: Dictionary = {}
var head_broken := false
var head_shattered := false
var head_exit_radius := 0.0
var head_cap: MeshInstance3D
var disconnected: Dictionary = {}
var pieces: Array[Node3D] = []
var caps: Array[MeshInstance3D] = []

func reset() -> void:
 for node in pieces:
  if is_instance_valid(node): node.queue_free()
 for node in caps:
  if is_instance_valid(node): node.queue_free()
 pieces.clear()
 caps.clear()
 cut_heights.clear()
 disconnected.clear()
 head_broken = false
 head_shattered = false
 head_exit_radius = 0.0
 head_cap = null

func apply(part: String,hit: Dictionary,direction: Vector3,exit_radius := 0.098,shatter := false) -> Dictionary:
 if hit.is_empty() or direction.is_zero_approx(): return {}
 var head := part=="head"
 var region := part.get_slice("_",0)
 var leg := region in ["thigh","shin","foot"]
 if not head and not leg and region not in ["arm","forearm","hand"]: return {}
 var side := part.get_slice("_",1)
 var group := "head" if head else ("leg_"+side if leg else side)
 if head and (head_shattered or (head_broken and not shatter)): return {}
 if not head and cut_heights.has(group): return {}
 shatter = head and shatter
 var exit := hit
 if head and not shatter:
  exit = skin.surface_hit("head",Vector3(hit.point)+direction*0.48,-direction)
  if exit.is_empty() or Vector3(exit.rest).y<1.55: return {}
  # Keep a grazing mark at the visible contact.
  if (Vector3(exit.point)-Vector3(hit.point)).dot(direction)<0.105: return {}
 var center: Vector3 = exit.rest
 var cut_height := 1.564 if shatter else (clampf(center.y,0.038,0.76) if leg else clampf(center.y,0.70,1.375))
 var vertices: PackedVector3Array = JohnClaySkin.source_arrays[0][Mesh.ARRAY_VERTEX]
 var indices: PackedInt32Array = skin.arrays[0][Mesh.ARRAY_INDEX]
 var removed := PackedInt32Array()
 var rim := {}
 var sign_x := -1.0 if side=="l" else 1.0
 for at: int in JohnClaySkin.breakage_triangles[group]:
  if skin.missing_triangles.has(at): continue
  var a := indices[at]
  var b := indices[at+1]
  var c := indices[at+2]
  var middle := (vertices[a]+vertices[b]+vertices[c])/3.0
  var ragged := sin(middle.x*160+middle.y*95+middle.z*123)
  if shatter:
   if middle.y<cut_height+ragged*0.009: continue
  elif head:
   if middle.y<1.55 or middle.distance_to(center)>exit_radius*(1.0+ragged*0.075): continue
  elif leg:
   if middle.y>cut_height+ragged*0.008: continue
  else:
   var edge := 0.245 if middle.y<1.18 else lerpf(0.245,0.315,clampf((middle.y-1.18)/0.20,0,1))
   var jagged := 0.006*sin(middle.x*120+middle.z*147)+0.004*cos(middle.z*244)
   if middle.y>cut_height+jagged or middle.x*sign_x<edge: continue
  removed.append(at)
  _toggle_edge(rim,a,b)
  _toggle_edge(rim,b,c)
  _toggle_edge(rim,c,a)
 if removed.is_empty() or rim.is_empty(): return {}
 var actor := skin.subject
 var part_body: RigidBody3D = actor.bodies[part]
 var transforms := skin.bone_transforms()
 var cache := {}
 var boundary := PackedVector3Array()
 var seam := {}
 var world_center := Vector3.ZERO
 for edge: Vector2i in rim.values():
  var rest_mid := (vertices[edge.x]+vertices[edge.y])*0.5
  if (not head or shatter) and absf(rest_mid.y-cut_height)>0.022: continue
  var a := skin.posed_vertex(edge.x,transforms,cache)
  var b := skin.posed_vertex(edge.y,transforms,cache)
  boundary.append(a)
  boundary.append(b)
  seam[JohnClaySkin.welded_vertices[edge.x]] = true
  seam[JohnClaySkin.welded_vertices[edge.y]] = true
  world_center += a+b
 if boundary.size()<6: return {}
 world_center /= boundary.size()
 var outward := part_body.global_basis.y if shatter else (Vector3(direction).normalized() if head else -part_body.global_basis.y)
 var axis := outward if head else (outward*0.75+direction*0.5).normalized()
 var cap_node := _make_break_face(part_body,boundary,world_center,outward,part,shatter)
 caps.append(cap_node)
 if actor.scan_enabled: cap_node.hide()

 if head:
  if is_instance_valid(head_cap):
   caps.erase(head_cap)
   head_cap.queue_free()
  head_cap = cap_node
  head_broken = true
  head_exit_radius = exit_radius
 if shatter:
  _shatter_head(removed,vertices,indices,transforms,cache,part_body,direction)
  head_shattered = true
  disconnected.head = true
  part_body.collision_layer = 0
  part_body.collision_mask = 0
  _pin_seam(part,seam,transforms,cache)
  skin._upload()
  return {"point":world_center,"axis":direction}

 var debris := _surface(JohnClaySkin.CLAY)
 var bounds := AABB()
 var initialized := false
 var geometry := {}
 var chain := [part] if head else (["thigh_"+side,"shin_"+side,"foot_"+side] if leg else ["arm_"+side,"forearm_"+side,"hand_"+side])
 for at in removed:
  skin.missing_triangles[at] = true
  var a := skin.posed_vertex(indices[at],transforms,cache)-world_center
  var b := skin.posed_vertex(indices[at+1],transforms,cache)-world_center
  var c := skin.posed_vertex(indices[at+2],transforms,cache)-world_center
  _triangle(debris,a,b,c)
  bounds = bounds.expand(a) if initialized else AABB(a,Vector3.ZERO)
  bounds = bounds.expand(b).expand(c)
  initialized = true
  if at%9==0:
   var triangle_center := (vertices[indices[at]]+vertices[indices[at+1]]+vertices[indices[at+2]])/3.0
   var key := _fragment_segment(triangle_center,chain,leg)
   if not geometry.has(key): geometry[key] = PackedVector3Array()
   geometry[key].append(a)
   geometry[key].append(b)
   geometry[key].append(c)
 var piece := _rigid_piece(world_center,bounds.size*0.75,bounds.get_center(),geometry)
 _commit_mesh(debris,piece)
 _make_break_face(piece,boundary,world_center,-outward,part,true)
 piece.linear_velocity = part_body.linear_velocity+axis*(2.3 if head else 1.75)+Vector3.UP*0.7
 piece.angular_velocity = axis.cross(Vector3.UP)*5.5+Vector3.UP*1.1
 _spawn_chips(world_center,axis,head)
 if head:
  _break_hair(center,piece,transforms,exit_radius)
 else:
  cut_heights[group] = cut_height
  _trim_limb(actor,part,chain,cut_height)
 _pin_seam(part,seam,transforms,cache)
 skin._upload()
 return {"point":world_center,"axis":axis}

func _shatter_head(removed: PackedInt32Array,vertices: PackedVector3Array,indices: PackedInt32Array,transforms: Array[Transform3D],cache: Dictionary,head_body: RigidBody3D,direction: Vector3) -> void:
 var groups: Array[PackedInt32Array] = []
 for i in 6: groups.append(PackedInt32Array())
 for at in removed:
  skin.missing_triangles[at] = true
  var center := (vertices[indices[at]]+vertices[indices[at+1]]+vertices[indices[at+2]])/3.0
  var angle := atan2(center.z,center.x)+sin(center.y*39.0)*0.20
  var sector := floori(fposmod(angle,TAU)*float(groups.size())/TAU)
  groups[sector].append(at)
 for group in groups:
  if group.is_empty(): continue
  var points := PackedVector3Array()
  var rim := {}
  var centroid := Vector3.ZERO
  for at in group:
   var a := indices[at]
   var b := indices[at+1]
   var c := indices[at+2]
   _toggle_edge(rim,a,b)
   _toggle_edge(rim,b,c)
   _toggle_edge(rim,c,a)
   for vertex in [a,b,c]:
    var point := skin.posed_vertex(vertex,transforms,cache)
    points.append(point)
    centroid += point
  centroid /= points.size()
  var extent := AABB(points[0]-centroid,Vector3.ZERO)
  var local_points := PackedVector3Array()
  var outer := _surface(JohnClaySkin.CLAY)
  for point in points:
   var local := point-centroid
   outer.add_vertex(local)
   local_points.append(local)
   extent = extent.expand(local)
  var chunk := _rigid_piece(centroid,extent.size*0.9,extent.get_center(),{"head":local_points})
  chunk.name = "HeadPiece"
  chunk.set_meta("head_fragment",true)
  _commit_mesh(outer,chunk)
  var inner := _surface(Color("a56a62"))
  var inside := (head_body.global_position-centroid).limit_length(0.041)
  for edge: Vector2i in rim.values():
   _triangle(inner,skin.posed_vertex(edge.y,transforms,cache)-centroid,skin.posed_vertex(edge.x,transforms,cache)-centroid,inside)
  if not rim.is_empty(): _commit_mesh(inner,chunk)
  var outward := (centroid-head_body.global_position).normalized()
  chunk.linear_velocity = head_body.linear_velocity+outward*2.7+direction*1.4+Vector3.UP*0.8
  chunk.angular_velocity = Vector3(outward.z,0.72,-outward.x)*6.0
 _spawn_chips(head_body.global_position,direction,true)

func _fragment_segment(point: Vector3,chain: Array,leg: bool) -> String:
 if chain.size()==1: return chain[0]
 if leg: return chain[0] if point.y>0.43 else (chain[1] if point.y>0.10 else chain[2])
 if point.y>1.10: return chain[0]
 return chain[1] if point.y>0.82 else chain[2]

func _toggle_edge(rim: Dictionary,a: int,b: int) -> void:
 var first := JohnClaySkin.welded_vertices[a]
 var second := JohnClaySkin.welded_vertices[b]
 if first==second: return
 var key := Vector2i(mini(first,second),maxi(first,second))
 if rim.has(key): rim.erase(key)
 else: rim[key] = Vector2i(a,b)

func _break_hair(center: Vector3,piece: RigidBody3D,transforms: Array[Transform3D],radius: float) -> void:
 var head := -1
 for binding in skin.mesh_node.skin.get_bind_count():
  if skin.mesh_node.skin.get_bind_name(binding)==&"head": head = binding
 if head<0: return
 for index in range(1,skin.arrays.size()):
  var material := JohnClaySkin.source_mesh.surface_get_material(index)
  if not material or material.resource_name.nocasecmp_to("Hair")!=0: continue
  var data: Array = skin.arrays[index]
  var vertices: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
  var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
  var kept := SurfaceTool.new()
  kept.begin(Mesh.PRIMITIVE_TRIANGLES)
  kept.set_bones(PackedInt32Array([head,0,0,0]))
  kept.set_weights(PackedFloat32Array([1,0,0,0]))
  var fragment := _surface(Color("423328"))
  var to_piece := piece.global_transform.affine_inverse()*transforms[head]
  for at in range(0,indices.size(),3):
   _split_hair(vertices[indices[at]],vertices[indices[at+1]],vertices[indices[at+2]],center,radius,3,kept,fragment,to_piece)
  kept.generate_normals()
  var rebuilt := kept.commit_to_arrays()
  if rebuilt[Mesh.ARRAY_VERTEX].is_empty(): return
  skin.arrays[index] = rebuilt
  if not fragment.commit_to_arrays()[Mesh.ARRAY_VERTEX].is_empty():
   _commit_mesh(fragment,piece).name = "HairFragment"
  return

func _split_hair(a: Vector3,b: Vector3,c: Vector3,center: Vector3,radius: float,depth: int,kept: SurfaceTool,fragment: SurfaceTool,to_piece: Transform3D) -> void:
 var middle := (a+b+c)/3.0
 if middle.y<1.78 or middle.distance_to(center)>0.21:
  _triangle(kept,a,b,c)
  return
 if depth>0:
  var ab := (a+b)*0.5
  var bc := (b+c)*0.5
  var ca := (c+a)*0.5
  _split_hair(a,ab,ca,center,radius,depth-1,kept,fragment,to_piece)
  _split_hair(ab,b,bc,center,radius,depth-1,kept,fragment,to_piece)
  _split_hair(ca,bc,c,center,radius,depth-1,kept,fragment,to_piece)
  _split_hair(ab,bc,ca,center,radius,depth-1,kept,fragment,to_piece)
 elif middle.distance_to(center)<radius*1.04:
  _triangle(fragment,to_piece*a,to_piece*b,to_piece*c)
 else:
  _triangle(kept,a,b,c)

func _pin_seam(part: String,seam: Dictionary,transforms: Array[Transform3D],cache: Dictionary) -> void:
 var target := -1
 var distal := {}
 for binding in skin.mesh_node.skin.get_bind_count():
  var key := String(skin.mesh_node.skin.get_bind_name(binding))
  if key==part: target = binding
  if disconnected.has(key): distal[binding] = true
 if target<0: return
 var mesh: Array = skin.arrays[0]
 var vertices: PackedVector3Array = mesh[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array = mesh[Mesh.ARRAY_NORMAL]
 var bones: PackedInt32Array = mesh[Mesh.ARRAY_BONES]
 var weights: PackedFloat32Array = mesh[Mesh.ARRAY_WEIGHTS]
 var anchor: RigidBody3D = skin.subject.bodies[part]
 var inverse := (anchor.global_transform*skin.mesh_node.skin.get_bind_pose(target)).affine_inverse()
 for i in vertices.size():
  var offset := i*4
  var pin := seam.has(JohnClaySkin.welded_vertices[i])
  for slot in range(offset,offset+4):
   if weights[slot]>0.0001 and distal.has(bones[slot]): pin = true
  if not pin: continue
  skin.held_seam_vertices[i] = true
  vertices[i] = inverse*skin.posed_vertex(i,transforms,cache)
  var normal := Vector3.ZERO
  for slot in range(offset,offset+4):
   normal += (transforms[bones[slot]].basis*normals[i])*weights[slot]
   bones[slot] = target
   weights[slot] = 0.0
  normals[i] = (inverse.basis*normal).normalized()
  weights[offset] = 1.0
 mesh[Mesh.ARRAY_VERTEX] = vertices
 mesh[Mesh.ARRAY_NORMAL] = normals
 mesh[Mesh.ARRAY_BONES] = bones
 mesh[Mesh.ARRAY_WEIGHTS] = weights

func _make_break_face(host: Node3D,rim: PackedVector3Array,center: Vector3,outward: Vector3,part: String,detached := false) -> MeshInstance3D:
 var head := part=="head"
 var face := _surface(Color.WHITE,true)
 var average_radius := 0.0
 var to_local := host.global_transform.affine_inverse()
 var origin := to_local*center
 for i in range(0,rim.size(),2):
  var a := rim[i]
  var b := rim[i+1]
  average_radius += (a.distance_to(center)+b.distance_to(center))/rim.size()
  var lip_a := a.lerp(center,0.12)-outward*0.003
  var lip_b := b.lerp(center,0.12)-outward*0.003
  var inner_a := a.lerp(center,0.24 if head else 0.28)-outward*(0.012 if head else 0.007)
  var inner_b := b.lerp(center,0.24 if head else 0.28)-outward*(0.012 if head else 0.007)
  _strip(face,to_local,a,b,lip_a,lip_b,Color("713036"),Color("aa5e54"))
  if head:
   _strip(face,to_local,lip_a,lip_b,inner_a,inner_b,Color("e5cda9"),Color("a58b73"))
  else:
   _strip(face,to_local,lip_a,lip_b,inner_a,inner_b,Color("ab5f56"),Color("76343a"))
  var floor_depth := 0.039 if head and not detached else 0.010
  var fill := center-outward*floor_depth
  var shadow := Color("512830") if head else Color("68323c")
  _colored_triangle(face,[to_local*inner_a,to_local*inner_b,to_local*fill],[shadow.lightened(0.13),shadow.lightened(0.13),shadow])
 var node := _commit_mesh(face,host)
 node.name = "SkullBreak" if head else ("LayeredLegCut" if part.get_slice("_",0) in ["thigh","shin","foot"] else "LayeredArmCut")
 if head and not detached:
  var folds := JohnArt.model("brain",node,Color("b77981"))
  folds.name = "ExposedBrain"
  var width := clampf(average_radius*1.23,0.047,0.115)
  var orientation := Basis(Quaternion(Vector3.UP,outward))
  folds.transform = Transform3D(to_local.basis*orientation.scaled_local(Vector3(width,width*0.57,width*0.91)),origin-to_local.basis*outward*0.027)
 elif not head:
  var shaft_basis := Basis(Quaternion(Vector3.UP,outward))
  var space := shaft_basis.x
  var bone_radius := clampf(average_radius*0.28,0.012,0.027)
  if part.begins_with("forearm") or part.begins_with("shin"):
   _bone_end(node,to_local,center-space*bone_radius*0.92,shaft_basis,bone_radius*0.72)
   _bone_end(node,to_local,center+space*bone_radius*0.92,shaft_basis,bone_radius*0.60)
  else:
   _bone_end(node,to_local,center,shaft_basis,bone_radius)
 return node

func _strip(surface: SurfaceTool,inverse: Transform3D,a: Vector3,b: Vector3,c: Vector3,d: Vector3,outer: Color,inner: Color) -> void:
 _colored_triangle(surface,[inverse*a,inverse*b,inverse*c],[outer,outer,inner])
 _colored_triangle(surface,[inverse*b,inverse*d,inverse*c],[outer,inner,inner])

func _colored_triangle(surface: SurfaceTool,points: Array[Vector3],colors: Array[Color]) -> void:
 for i in 3:
  var variation := 0.045*sin(points[i].dot(Vector3(373,411,269)))
  var point := points[i]
  surface.set_uv(Vector2(point.dot(Vector3(0.89,0.36,0.55)),point.dot(Vector3(-0.36,0.85,0.44)))*13.0)
  surface.set_color(colors[i].lightened(variation) if variation>=0 else colors[i].darkened(-variation))
  surface.add_vertex(points[i])

func _bone_end(host: Node3D,inverse: Transform3D,center: Vector3,orientation: Basis,radius: float) -> void:
 var surface := _surface(Color.WHITE,true)
 var lip := PackedVector3Array()
 var base := PackedVector3Array()
 var socket := PackedVector3Array()
 for i in 9:
  var angle := TAU*float(i)/9.0
  var ray := Vector3(cos(angle),0,sin(angle))*radius
  base.append(center+orientation*(ray-Vector3.UP*0.011))
  lip.append(center+orientation*(ray*0.80+Vector3.UP*(0.012+0.006*sin(i*2.7))))
  socket.append(center+orientation*(ray*0.39+Vector3.UP*0.010))
 for i in 9:
  var next := (i+1)%9
  _strip(surface,inverse,base[i],base[next],lip[i],lip[next],Color("aa8d71"),Color("eadbc0"))
  _strip(surface,inverse,lip[i],lip[next],socket[i],socket[next],Color("f1e0bb"),Color("d4b895"))
  _colored_triangle(surface,[inverse*socket[i],inverse*socket[next],inverse*center],[Color("9d715a"),Color("9d715a"),Color("664436")])
 _commit_mesh(surface,host).name = "FracturedBone"

func _trim_limb(actor: JohnSubject,part: String,chain: Array,cut_height: float) -> void:
 var box: CollisionShape3D = actor.bodies[part].get_node("Hitbox")
 var original: Vector3 = actor.segments[part].size
 var upper := original.y*0.5
 var lowest := clampf(cut_height-actor.segments[part].pos.y,-upper,upper-0.017)
 box.shape.size = Vector3(original.x,upper-lowest,original.z)
 box.position.y = (upper+lowest)*0.5
 for index in range(chain.find(part)+1,chain.size()):
  var key: String = chain[index]
  var hidden: RigidBody3D = actor.bodies[key]
  disconnected[key] = true
  actor.joints[key].node_b = NodePath()
  hidden.collision_layer = 0
  hidden.collision_mask = 0
  hidden.freeze = true
  actor.limb_health[key] = 0.0
  actor.bone_displays[key].hide()

func _surface(color: Color,vertex_colors := false) -> SurfaceTool:
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var material := JohnArt.mat(color)
 material.roughness = 0.92
 material.vertex_color_use_as_albedo = vertex_colors
 if vertex_colors: material.albedo_texture = _grain()
 material.cull_mode = BaseMaterial3D.CULL_DISABLED
 mesh.set_material(material)
 return mesh

func _grain() -> Texture2D:
 if surface_grain: return surface_grain
 var texture := Image.create_empty(64,64,false,Image.FORMAT_RGBA8)
 var noise := FastNoiseLite.new()
 noise.seed = 6927
 noise.frequency = 0.19
 for y in 64:
  for x in 64:
   var relief := 0.92+noise.get_noise_2d(x,y)*0.15
   texture.set_pixel(x,y,Color(relief,relief,relief))
 texture.generate_mipmaps()
 surface_grain = ImageTexture.create_from_image(texture)
 return surface_grain

func _triangle(surface: SurfaceTool,a: Vector3,b: Vector3,c: Vector3) -> void:
 surface.add_vertex(a)
 surface.add_vertex(b)
 surface.add_vertex(c)

func _commit_mesh(surface: SurfaceTool,host: Node3D) -> MeshInstance3D:
 surface.generate_normals()
 var node := MeshInstance3D.new()
 node.mesh = surface.commit()
 host.add_child(node)
 return node

func _rigid_piece(point: Vector3,size: Vector3,offset: Vector3,geometry: Dictionary = {}) -> RigidBody3D:
 var body := RigidBody3D.new()
 body.mass = clampf(size.length()*2.2,0.035,0.9)
 body.collision_layer = 0
 body.collision_mask = 1
 body.linear_damp = 0.22
 body.angular_damp = 0.8
 body.continuous_cd = true
 for points: PackedVector3Array in geometry.values():
  if points.size()<12: continue
  var local_bounds := AABB(points[0],Vector3.ZERO)
  for vertex in points: local_bounds = local_bounds.expand(vertex)
  if minf(local_bounds.size.x,minf(local_bounds.size.y,local_bounds.size.z))<0.014: continue
  var convex := ConvexPolygonShape3D.new()
  var sample := PackedVector3Array()
  var stride := maxi(1,ceili(float(points.size())/120.0))
  for i in range(0,points.size(),stride):
   sample.append(points[i].lerp(local_bounds.get_center(),0.09))
  convex.points = sample
  var collision := CollisionShape3D.new()
  collision.shape = convex
  body.add_child(collision)
 if body.get_child_count()==0:
  var collision := CollisionShape3D.new()
  var shape := BoxShape3D.new()
  shape.size = size.max(Vector3.ONE*0.014)
  collision.shape = shape
  collision.position = offset
  body.add_child(collision)
 add_child(body)
 body.top_level = true
 body.global_position = point
 body.reset_physics_interpolation()
 pieces.append(body)
 body.get_tree().create_timer(12.0).timeout.connect(body.queue_free)
 return body

func _spawn_chips(point: Vector3,axis: Vector3,head: bool) -> void:
 var count := 5 if OS.has_feature("mobile") else 8
 for i in count:
  var skew := Vector3(sin(i*3.13),cos(i*2.39),cos(i*4.01))
  var size := 0.019+0.016*absf(sin(i*2.4))
  var body := _rigid_piece(point+skew*0.034,Vector3(size,size*0.7,size),Vector3.ZERO)
  var clay := _surface(Color("bc886b") if i%2==0 else Color("965154"))
  var a := Vector3(size,0,0)
  var b := Vector3(-size*0.4,size*0.7,-size*0.23)
  var c := Vector3(-size*0.4,-size*0.36,-size*0.59)
  var d := Vector3(0,-size*0.23,size*0.79)
  _triangle(clay,a,b,c)
  _triangle(clay,a,d,b)
  _triangle(clay,b,d,c)
  _triangle(clay,c,d,a)
  _commit_mesh(clay,body)
  body.linear_velocity = axis*(2.1 if head else 1.4)+skew*1.65+Vector3.UP
  body.angular_velocity = skew*10.0
