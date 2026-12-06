extends SceneTree

var failures := 0

func _initialize() -> void:
 run.call_deferred()

func check(ok: bool,label: String) -> void:
 if ok: print("PASS: "+label)
 else:
  failures += 1
  push_error("FAIL: "+label)

func run() -> void:
 var game = load("res://Main.tscn").instantiate()
 root.add_child(game)
 game._front_launch(0,1,0)
 game.set_physics_process(false)
 await physics_frame
 await physics_frame
 game._clear_blood()
 game._blood_pool(Vector3(0,0.5,-1),0.50)
 game._blood_pool(Vector3(0.13,0.5,-1),0.42)
 check(game.blood_pools.size()==1 and game.blood_pools[0].footprints.size()==2,"Nearby drops on one surface share a single puddle mesh")
 var pool: JohnBloodPool = game.blood_pools[0]
 var radius := pool.footprints[0].z
 game._blood_pool(Vector3(0.008,0.5,-1),0.26)
 check(pool.footprints.size()==2 and pool.footprints[0].z>radius,"A repeat drop grows the existing patch")
 var platform := JohnArt.static_box(game,Vector3(1,0.14,1),Vector3(0,0.86,-1),Color.GRAY)
 await physics_frame
 await physics_frame
 game._blood_pool(Vector3(0,1.14,-1),0.40)
 check(game.blood_pools.size()==2,"Stacked surfaces keep independent puddles")
 check(game.blood_pools[1].global_position.y>pool.global_position.y+0.5,"The top puddle is on the raised platform")
 platform.queue_free()
 game._clear_blood()
 check(game.blood_pools.is_empty(),"Cleaning removes all puddles")
 var john: JohnSubject = game.selected
 john.behavior_enabled = false
 for segment: RigidBody3D in john.bodies.values(): segment.freeze = true
 var forearm: RigidBody3D = john.bodies.forearm_r
 var direction := Vector3.FORWARD
 var hit := john.clay_skin.surface_hit("forearm_r",forearm.global_position+Vector3.BACK*0.14,direction)
 john.receive_clay_break("forearm_r",hit,direction)
 var skin := john.clay_skin
 var marked: Dictionary = skin.held_seam_vertices
 var previous: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX].duplicate()
 var old_hull: bool = skin.breakage.pieces[0].get_child(0).shape is ConvexPolygonShape3D
 check(old_hull,"Detached arm geometry uses a fitted hull")
 for i in 12:
  skin.penetrate("forearm_r",hit.point,direction,87,hit)
  skin.slash("forearm_r",hit.point,direction,29,Vector3.RIGHT,false,{},hit)
 var last: PackedVector3Array = skin.arrays[0][Mesh.ARRAY_VERTEX]
 var seam_fixed := marked.size()>0
 for index in marked:
  seam_fixed = seam_fixed and last[index].distance_to(previous[index])<0.0001
 check(seam_fixed,"Repeated damage preserves the detached seam coordinates")
 game.free()
 await process_frame
 print("WOUND SURFACES RESULT: %d failures" % failures)
 quit(int(failures>0))
