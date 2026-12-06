"""Normalize downloaded mesh data in Blender; disable all embedded scripts."""
from pathlib import Path
import bpy,math,json
from mathutils import Vector,Matrix
ROOT=Path(__file__).resolve().parents[1]
SRC=ROOT/'models/source/ArsenalUpdate'
converted=SRC/'Converted';converted.mkdir(exist_ok=True)
ry=Matrix.Rotation(-math.pi/2,4,'Y')
rz=Matrix.Rotation(math.pi/2,4,'Z')
cycle=Matrix(((0,1,0,0),(0,0,1,0),(1,0,0,0),(0,0,0,1)))
entries=[
 ('sniper',SRC/'sniper.glb',Matrix.Rotation(math.pi/2,4,'Y'),Vector((0,-.32,0)),1.15/2.21),
 ('machete',SRC/'machete.glb',ry,Vector((0,.10,0)),.62/1.373),
 ('scalpel',SRC/'scalpel-set.glb',rz,Vector((-.035,-.012,.0015)),1.20),
 ('kitchen_knife',SRC/'kitchen_knife.glb',cycle,Vector((0,0,.60)),.31/7.573),
 ('molotov',SRC/'molotov.glb',Matrix.Identity(4),Vector((0,0,.08)),.86),
 ('throwing_knife',SRC/'throwing_knife.glb',ry,Vector((0,-.12,0)),.28/.512),
]
stats={}
for name,path,rotation,pivot,factor in entries:
 if path.suffix=='.blend':bpy.ops.wm.open_mainfile(filepath=str(path),use_scripts=False)
 else:
  bpy.ops.wm.read_factory_settings(use_empty=True)
  bpy.ops.import_scene.gltf(filepath=str(path))
 keep=[]
 for ob in list(bpy.context.scene.objects):
  selected=ob.type=='MESH'
  if name=='scalpel':selected=selected and ('No. 11' in ob.name or 'blade 11' in ob.name)
  if selected:keep.append(ob)
 assert keep
 for ob in keep:
  world=ob.matrix_world.copy();ob.parent=None;ob.matrix_world=Matrix.Identity(4)
  ob.animation_data_clear();ob.data.animation_data_clear()
  for mod in list(ob.modifiers):ob.modifiers.remove(mod)
  ob.data.transform(Matrix.Scale(factor,4)@rotation@Matrix.Translation(-pivot)@world)
  ob.data.update()
  ob.name='Imported_'+name+'_'+ob.name
 for image in bpy.data.images:
  if image.size[0]>1024 or image.size[1]>1024:
   ratio=1024/max(image.size);image.scale(max(1,int(image.size[0]*ratio)),max(1,int(image.size[1]*ratio)))
  if image.has_data:image.pack()
 if name=='scalpel':
  for mat in bpy.data.materials:
   if not mat.use_nodes:continue
   for node in mat.node_tree.nodes:
    if node.type=='BSDF_PRINCIPLED':
     node.inputs['Metallic'].default_value=.35
     node.inputs['Roughness'].default_value=.45
 bpy.ops.object.select_all(action='DESELECT')
 for ob in keep:ob.select_set(True)
 bpy.context.view_layer.objects.active=keep[0]
 stats[name]={'meshes':len(keep),'vertices':sum(len(ob.data.vertices) for ob in keep),'source':str(path.relative_to(ROOT)),'normalization':'grip origin, Godot -Z forward; source colors retained, scalpel metalness reduced for mobile readability; textures <=1024'}
 bpy.ops.wm.save_as_mainfile(filepath=str(converted/(name+'.blend')))
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'models'/(name+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False,export_animations=False)
 print('NORMALIZED',name,stats[name])
(SRC/'adaptations.json').write_text(json.dumps(stats,indent=2),encoding='utf-8')
