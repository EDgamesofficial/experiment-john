"""Save a Blender source variant with the game's matte clay skin material.

The per-shot mesh deformation and retained bullets are generated at runtime by
scripts/clay_skin.gd and scripts/subject.gd; the original rig is preserved.
"""
import bpy
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_HumanArsenal.blend'))
material=bpy.data.materials.get('Human skin')
material.diffuse_color=(.773,.588,.467,1)
material.use_nodes=True
bs=material.node_tree.nodes.get('Principled BSDF')
for link in list(material.node_tree.links):
    if link.to_node==bs and link.to_socket==bs.inputs['Base Color']:
        material.node_tree.links.remove(link)
bs.inputs['Base Color'].default_value=(.773,.588,.467,1)
bs.inputs['Roughness'].default_value=.96
bs.inputs['Specular IOR Level'].default_value=0
for ob in bpy.data.objects:
    if ob.type=='MESH' and ob.vertex_groups:
        ob['Runtime deformation']='Independent skinned mesh per John; clay_skin.gd'
        ob['Penetration']='Vertex cavities and retained projectiles; subject.gd'
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_Clay.blend'))
print('Clay source saved; existing GLB and rig retained.')
