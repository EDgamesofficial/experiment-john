import bpy
from mathutils import Vector
from pathlib import Path
root=Path(__file__).resolve().parents[1]/'models/source/ArsenalUpdate'
for path in list(root.glob('*.glb')):
 if path.suffix=='.blend':bpy.ops.wm.open_mainfile(filepath=str(path),use_scripts=False)
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(path))
 meshes=[o for o in bpy.context.scene.objects if o.type=='MESH']
 print('ASSET',path.name,'meshes',len(meshes),'verts',sum(len(o.data.vertices) for o in meshes))
 for ob in meshes[:16]:
  points=[ob.matrix_world@Vector(c) for c in ob.bound_box]
  print('MESH',ob.name,'verts',len(ob.data.vertices),'min',tuple(round(min(p[i] for p in points),3) for i in range(3)),'max',tuple(round(max(p[i] for p in points),3) for i in range(3)))
