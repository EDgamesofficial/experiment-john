import bpy
from pathlib import Path
from mathutils import Vector
root=Path(__file__).resolve().parents[1]
for path in sorted((root/'models/source/Quaternius_UltimateGuns').glob('*.blend')):
 bpy.ops.wm.open_mainfile(filepath=str(path),use_scripts=False)
 print('ASSET',path.name)
 for ob in bpy.context.scene.objects:
  if ob.type!='MESH':continue
  points=[ob.matrix_world@Vector(c) for c in ob.bound_box]
  print('MESH',ob.name,'verts',len(ob.data.vertices),'min',tuple(round(min(p[i] for p in points),3) for i in range(3)),'max',tuple(round(max(p[i] for p in points),3) for i in range(3)))
