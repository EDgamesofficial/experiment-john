extends SceneTree

func _initialize() -> void:
 run.call_deferred()

func run() -> void:
 var packed: PackedScene = load("res://models/human.glb")
 var model := packed.instantiate()
 root.add_child(model)
 inspect(model)
 model.free()
 quit()

func inspect(node: Node) -> void:
 if node is Skeleton3D:
  print("SKELETON ",node.get_path()," bones=",node.get_bone_count())
  for i in node.get_bone_count():
   print(i," ",node.get_bone_name(i)," parent=",node.get_bone_parent(i)," rest=",node.get_bone_rest(i)," pose=",node.get_bone_pose(i))
 if node is MeshInstance3D:
  print("MESH ",node.get_path()," skeleton=",node.skeleton," surfaces=",node.mesh.get_surface_count()," skin=",node.skin!=null)
 for child in node.get_children(): inspect(child)
