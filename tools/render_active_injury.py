"""Blender contact sheet of the actual human skin driven by recorded physics."""
import bpy
import json
from pathlib import Path
from mathutils import Matrix, Quaternion, Vector

ROOT=Path(__file__).resolve().parents[1]
frames=json.loads((ROOT/'tests/active_injury_trace.json').read_text())['frames']
centers={'torso':(0,1.24,0),'pelvis':(0,.88,0),'head':(0,1.68,0),'arm_l':(-.34,1.27,0),'arm_r':(.34,1.27,0),'forearm_l':(-.35,.96,.02),'forearm_r':(.35,.96,.02),'hand_l':(-.35,.75,.02),'hand_r':(.35,.75,.02),'thigh_l':(-.12,.61,0),'thigh_r':(.12,.61,0),'shin_l':(-.12,.25,0),'shin_r':(.12,.25,0),'foot_l':(-.12,.075,.07),'foot_r':(.12,.075,.07)}
bpy.ops.object.select_all(action='SELECT'); bpy.ops.object.delete(use_global=False)
C=Matrix(((1,0,0),(0,0,-1),(0,1,0)))
labelmat=bpy.data.materials.new('Label'); labelmat.diffuse_color=(.42,.82,.74,1)
floor=bpy.data.materials.new('Floor'); floor.diffuse_color=(.055,.10,.12,1)
for index,when in enumerate([1,3,5,8,12,18]):
    frame=min(frames,key=lambda f:abs(f['time']-when))
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'models/human.glb'))
    objects=[o for o in bpy.data.objects if o not in before]
    rig=next(o for o in objects if o.type=='ARMATURE')
    for name,info in frame['bodies'].items():
        bone=rig.pose.bones.get(name)
        if bone is None: continue
        x,y,z,w=info['q']
        basis=C@Quaternion((w,x,y,z)).to_matrix()@C.inverted()
        target=Matrix.Translation(C@Vector(info['p']))@basis.to_4x4()
        rest=Matrix.Translation(C@Vector(centers[name]))
        bone.matrix=target@rest.inverted()@bone.bone.matrix_local
    cell=Vector(((index%3)*2.1,(1-index//3)*2.5,0))
    torso=C@Vector(frame['bodies']['torso']['p'])
    rig.location=cell-Vector((torso.x,torso.y,0))
    bpy.ops.object.text_add(location=cell+Vector((-.60,-1.18,.025)))
    text=bpy.context.object; text.data.body=f'{when} s'; text.data.size=.18
    text.data.materials.append(labelmat)
bpy.ops.mesh.primitive_plane_add(size=100,location=(0,0,-.01))
bpy.context.object.data.materials.append(floor)
bpy.ops.object.camera_add(location=(2.1,-6,13))
camera=bpy.context.object
camera.rotation_euler=(Vector((2.1,1.0,.20))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'; camera.data.ortho_scale=7.2
scene=bpy.context.scene; scene.camera=camera
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'; scene.display.shading.color_type='TEXTURE'
scene.display.shading.show_shadows=True; scene.display.shading.show_cavity=True
scene.display.shading.background_type='WORLD'; scene.world.color=(.025,.05,.07)
scene.render.resolution_x=1500; scene.render.resolution_y=1100
scene.render.resolution_percentage=100; scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(ROOT/'tests/ActiveInjury.png')
bpy.ops.render.render(write_still=True)
print('Recorded active physics displayed with the real human skin.')
