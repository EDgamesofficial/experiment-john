"""Add a reversible closed-hand morph to the player's existing Blender mesh."""
from pathlib import Path
import math,bpy
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_Player.blend'),use_scripts=False)
rig=bpy.data.objects['JohnHumanRig']
arms=next(o for o in rig.children if o.type=='MESH' and o.name.startswith('PlayerArms'))
if not arms.data.shape_keys: arms.shape_key_add(name='Basis')
old=arms.data.shape_keys.key_blocks.get('KnifeFist')
if old: arms.shape_key_remove(old)
shape=arms.shape_key_add(name='KnifeFist')
changed=0
for src,dst in zip(arms.data.vertices,shape.data):
 x,y,z=src.co
 if x>-.245 or z>.79: continue
 if x>-.315 and z<.765:
  # The thumb wraps across the curled fingers rather than extending down.
  t=max(0,min(1,(.765-z)/.06))
  dst.co.x=x-(x+.34)*t
  dst.co.y=y-.033*t
  dst.co.z=z+.025*t
 elif z<.738:
  t=max(0,min(1,(.738-z)/.075))
  angle=t*math.pi*1.32
  dst.co.z=.738-.027*math.sin(angle)
  dst.co.y=y-.029*(1-math.cos(angle))
 else: continue
 changed+=1
shape.value=0
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
for ob in rig.children:
 if ob.type=='MESH': ob.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_Player.blend'))
bpy.ops.export_scene.gltf(filepath=str(ROOT/'models/player.glb'),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_morph=True,export_cameras=False,export_lights=False,export_animations=False)
print('KNIFE FIST: reversible morph, vertices',changed)
