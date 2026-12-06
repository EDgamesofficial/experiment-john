class_name JohnJoints
extends RefCounted

static func limits(key: String) -> Array[Vector3]:
 if key.begins_with("shin"): return [Vector3(-0.025,0,0),Vector3(2.40,0,0)]
 if key.begins_with("forearm"): return [Vector3(-2.40,0,0),Vector3(0.025,0,0)]
 if key=="chest": return [Vector3(-0.26,-0.20,-0.18),Vector3(0.30,0.20,0.18)]
 if key=="neck": return [Vector3(-0.25,-0.32,-0.20),Vector3(0.28,0.32,0.20)]
 if key=="pelvis": return [Vector3(-0.95,-0.28,-0.28),Vector3(0.35,0.28,0.28)]
 if key.begins_with("thigh"):
  return [Vector3(-1.72,-0.45,-0.55 if key.ends_with("_l") else -0.22),Vector3(0.60,0.45,0.22 if key.ends_with("_l") else 0.55)]
 if key.begins_with("hand"): return [Vector3(-0.65,-0.25,-0.35),Vector3(0.65,0.25,0.35)]
 if key.begins_with("foot"): return [Vector3(-0.50,-0.12,-0.20),Vector3(0.50,0.12,0.20)]
 return []

static func create(owner: Node3D,key: String,bodies: Dictionary,spawn: Transform3D,spec: Dictionary = {}) -> Joint3D:
 if spec.is_empty(): spec = JohnSubject.SEGMENTS[key]
 var joint: Joint3D
 var bounds := limits(key)
 var hinge := key.begins_with("shin") or key.begins_with("forearm")
 if hinge: joint = HingeJoint3D.new()
 elif not bounds.is_empty(): joint = Generic6DOFJoint3D.new()
 else: joint = ConeTwistJoint3D.new()
 joint.name = "Joint_"+key
 owner.add_child(joint)
 joint.top_level = true
 var basis := Basis(Vector3.UP,PI/2) if hinge else (Basis.IDENTITY if joint is Generic6DOFJoint3D else Basis(Vector3.FORWARD,PI/2))
 joint.global_transform = spawn*Transform3D(basis,spec.joint)
 joint.exclude_nodes_from_collision = true
 joint.solver_priority = 1
 joint.node_a = joint.get_path_to(bodies[spec.parent])
 joint.node_b = joint.get_path_to(bodies[key])
 if joint is HingeJoint3D:
  joint.set_flag(HingeJoint3D.FLAG_USE_LIMIT,true)
  # Godot's hinge angle uses the opposite sign to child-relative rotation.
  joint.set_param(HingeJoint3D.PARAM_LIMIT_LOWER,-bounds[1].x)
  joint.set_param(HingeJoint3D.PARAM_LIMIT_UPPER,-bounds[0].x)
  joint.set_param(HingeJoint3D.PARAM_BIAS,0.25)
  joint.set_param(HingeJoint3D.PARAM_LIMIT_BIAS,0.25)
 elif joint is Generic6DOFJoint3D:
  for axis in ["x","y","z"]:
   var index := ["x","y","z"].find(axis)
   joint.set("linear_limit_"+axis+"/enabled",true)
   joint.set("linear_limit_"+axis+"/lower_distance",0.0)
   joint.set("linear_limit_"+axis+"/upper_distance",0.0)
   joint.set("angular_limit_"+axis+"/enabled",true)
   joint.set("angular_limit_"+axis+"/lower_angle",-bounds[1][index])
   joint.set("angular_limit_"+axis+"/upper_angle",-bounds[0][index])
   joint.set("angular_limit_"+axis+"/erp",0.35)
 else:
  joint.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN,0.48 if key=="head" else 2.10)
  joint.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN,0.60 if key=="head" else 1.5)
  joint.set_param(ConeTwistJoint3D.PARAM_BIAS,0.25)
 return joint
