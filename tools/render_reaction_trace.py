"""Offline Blender contact sheet from measured Godot physics transforms."""
import bpy
import json
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector

ROOT=Path(__file__).resolve().parents[1]
trace=json.loads((ROOT/'tests/reaction_trace.json').read_text())
frames=trace['frames']
chest=[f for f in frames if f['phase']=='chest']
idle=[f for f in frames if f['phase']=='idle']
samples=[idle[119],chest[8],chest[17],chest[27],chest[44]]
times=['BEFORE','0.15 s','0.30 s','0.47 s','0.75 s']
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)
conversion=Matrix(((1,0,0),(0,0,-1),(0,1,0)))

def material(name,color):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    return m

mint=material('Label',(0.43,.85,.75))
floor=material('Floor',(.08,.14,.17))
for index,frame in enumerate(samples):
    for key,spec in trace['specs'].items():
        before=set(bpy.data.objects)
        bpy.ops.import_scene.gltf(filepath=str(ROOT/'models'/(spec['model']+'.glb')))
        objects=[o for o in bpy.data.objects if o not in before]
        anchor=bpy.data.objects.new('Segment_'+key,None)
        bpy.context.collection.objects.link(anchor)
        for ob in objects:
            if ob.parent not in objects:
                ob.parent=anchor
        info=frame['bodies'][key]
        x,y,z,w=info['q']
        orientation=conversion@Quaternion((w,x,y,z)).to_matrix()@conversion.inverted()
        p=conversion@Vector(info['p'])+Vector((index*1.25,0,0))
        sx,sy,sz=spec['size']
        anchor.matrix_world=Matrix.Translation(p)@orientation.to_4x4()@Matrix.Diagonal((sx,sz,sy,1))
    bpy.ops.object.text_add(location=(index*1.25-.30,-.05,2.04),rotation=(1.5707963,0,0))
    text=bpy.context.object
    text.data.body=times[index]
    text.data.size=.13
    text.data.materials.append(mint)
bpy.ops.mesh.primitive_plane_add(size=200)
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(2.5,-9,2.8))
camera=bpy.context.object
camera.rotation_euler=(Vector((2.5,0,1.05))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'
camera.data.ortho_scale=6.3
scene=bpy.context.scene
scene.camera=camera
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'
scene.display.shading.color_type='MATERIAL'
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True
scene.display.shading.background_type='WORLD'
scene.world.color=(.035,.065,.085)
scene.render.resolution_x=1500
scene.render.resolution_y=700
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(ROOT/'tests/PhysicalReach.png')
bpy.ops.render.render(write_still=True)
print('Measured physics contact sheet saved.')
