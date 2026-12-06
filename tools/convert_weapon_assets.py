"""Convert CC0 mesh data only; never enable scripts in downloaded blend files."""
import bpy
import math
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
for name,target,length in [('Pistol_1','pistol',.28),('AssaultRifle2_1','ak44',.90),('Shotgun_1','shotgun',.96)]:
 bpy.ops.wm.open_mainfile(filepath=str(ROOT/'models/source/Quaternius_UltimateGuns'/(name+'.blend')),use_scripts=False)
 meshes=[ob for ob in bpy.context.scene.objects if ob.type=='MESH']
 assert len(meshes)==1
 ob=meshes[0]
 # Author's grip is at the origin, barrel along +X. glTF/Godot forward is -Z.
 ob.animation_data_clear()
 ob.data.animation_data_clear()
 for mod in list(ob.modifiers): ob.modifiers.remove(mod)
 factor=length/ob.dimensions.x
 ob.scale*=factor
 ob.rotation_euler=(0,0,math.pi/2)
 ob.location=(0,0,0)
 ob.name='Quaternius_'+name
 bpy.ops.object.select_all(action='DESELECT')
 ob.select_set(True);bpy.context.view_layer.objects.active=ob
 bpy.ops.object.transform_apply(location=False,rotation=True,scale=True)
 for mat in ob.data.materials:
  if mat:
   color=tuple(mat.diffuse_color)
   mat.use_nodes=True
   # Rebuild obsolete Blender Internal shaders as glTF-compatible materials.
   mat.node_tree.nodes.clear()
   shader=mat.node_tree.nodes.new('ShaderNodeBsdfPrincipled')
   output=mat.node_tree.nodes.new('ShaderNodeOutputMaterial')
   shader.inputs['Base Color'].default_value=color
   shader.inputs['Roughness'].default_value=.65
   mat.node_tree.links.new(shader.outputs['BSDF'],output.inputs['Surface'])
   print('MATERIAL',mat.name,color)
 bpy.ops.export_scene.gltf(filepath=str(ROOT/'models'/(target+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False,export_animations=False)
 print('CONVERTED',target,'length',length,'polygons',len(ob.data.polygons))
