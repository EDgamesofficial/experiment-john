"""Blender background: create stylized human parts, scanner organs and a game pistol."""
import bpy
import math
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]/'models'
ROOT.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def material(name,color,metal=0):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    node=m.node_tree.nodes.get('Principled BSDF')
    node.inputs['Base Color'].default_value=(*color,1)
    node.inputs['Metallic'].default_value=metal
    node.inputs['Roughness'].default_value=.48
    return m

skin=material('Paint',(0.63,.71,.69))
dark=material('Dark',(.045,.075,.085),.35)
edge=material('Metal',(.30,.38,.40),.65)
gold=material('Accent',(.90,.47,.18),.15)

def cube(name,position,size,mat=skin,bevel=.07):
    bpy.ops.mesh.primitive_cube_add(size=1,location=position)
    ob=bpy.context.object
    ob.name=name
    ob.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(mat)
    if bevel:
        mod=ob.modifiers.new('Soft edge','BEVEL')
        mod.width=bevel
        mod.segments=3
        ob.modifiers.new('Normals','WEIGHTED_NORMAL')
    return ob

def sphere(name,position,size,mat=skin):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20,ring_count=12,radius=.5,location=position)
    ob=bpy.context.object
    ob.name=name
    ob.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(mat)
    for p in ob.data.polygons: p.use_smooth=True
    return ob

kinds=['head','torso','pelvis','limb','hand','foot','brain','heart','lung','liver','kidney','stomach','pistol']
for index,kind in enumerate(kinds):
    bpy.ops.object.select_all(action='DESELECT')
    before=set(bpy.data.objects)
    # Blender +Y becomes Godot -Z. The face points towards Godot +Z.
    if kind=='head':
        sphere('Paint_Head',(0,0,0),(.93,.89,1))
        for x in [-.19,.19]:
            sphere('Dark_Eye',(x,-.414,.13),(.115,.07,.08),dark)
        sphere('Paint_Nose',(0,-.45,-.04),(.16,.18,.21))
        cube('Dark_Mouth',(0,-.42,-.24),(.23,.04,.025),dark,.01)
    elif kind=='torso':
        cube('Paint_Chest',(0,0,0),(1,.84,.96),skin,.18)
        for x in [-.22,.22]:
            sphere('Paint_Pectoral',(x,-.36,.15),(.47,.18,.35))
        cube('Accent_ID',(0,-.44,.25),(.22,.025,.075),gold,.01)
    elif kind=='pelvis':
        cube('Paint_Pelvis',(0,0,0),(1,.94,.95),skin,.15)
        cube('Dark_Waist',(0,0,.45),(1,.95,.09),dark,.025)
    elif kind=='limb':
        sphere('Paint_Limb',(0,0,0),(.91,.92,1))
        sphere('Metal_Joint',(0,0,.39),(.72,.73,.18),edge)
    elif kind=='hand':
        cube('Paint_Hand',(0,0,0),(.94,.75,.94),skin,.13)
        for x in [-.3,-.1,.1,.3]:
            cube('Paint_Finger',(x,-.04,-.36),(.15,.7,.25),skin,.05)
    elif kind=='foot':
        cube('Dark_Foot',(0,0,0),(.94,.98,.94),dark,.15)
        cube('Accent_Sole',(0,0,-.36),(1,1,.14),gold,.035)
    elif kind=='brain':
        for x in [-.22,.22]:
            sphere('Paint_Hemisphere',(x,0,0),(.52,.94,.9))
            for n in range(5):
                sphere('Paint_Fold',(x,-.18+n*.09,.25),(.48,.11,.25))
    elif kind=='heart':
        sphere('Paint_Heart',(0,0,-.08),(.7,.7,.85))
        for x in [-.23,.23]: sphere('Paint_Lobe',(x,0,.22),(.55,.68,.55))
        cube('Paint_Vessel',(.07,0,.47),(.17,.22,.27),skin,.06)
    elif kind=='lung':
        sphere('Paint_Lung',(0,0,-.03),(.92,.75,.97))
        cube('Paint_Airway',(.18,0,.30),(.14,.21,.42),skin,.05)
    elif kind=='liver':
        ob=sphere('Paint_Liver',(0,0,0),(1,.80,.70))
        ob.rotation_euler[1]=-.18
    elif kind=='kidney':
        sphere('Paint_Kidney',(-.12,0,0),(.72,.8,.97))
        sphere('Paint_Lobe',(.18,0,.22),(.55,.75,.55))
    elif kind=='stomach':
        sphere('Paint_Stomach',(-.10,0,-.08),(.85,.85,.8))
        cube('Paint_Entry',(.16,0,.30),(.27,.30,.44),skin,.1)
    elif kind=='pistol':
        # Game prop, arbitrary proportions; not a working weapon model.
        cube('Dark_Slide',(0,.05,.07),(.13,.39,.12),dark,.018)
        cube('Metal_Top',(0,.055,.135),(.10,.33,.025),edge,.007)
        cube('Dark_Grip',(0,-.065,-.065),(.105,.13,.24),dark,.018)
        cube('Accent_Grip',(0,-.13,-.065),(.075,.025,.16),gold,.009)
        cube('Metal_Guard',(0,.055,-.055),(.07,.16,.025),edge,.007)
        cube('Metal_GuardFront',(0,.13,-.014),(.07,.025,.105),edge,.007)
        cube('Metal_Sight',(0,-.10,.16),(.022,.025,.03),edge,.003)
        cube('Dark_Muzzle',(0,.25,.06),(.10,.025,.095),dark,.007)
    objects=[o for o in bpy.data.objects if o not in before]
    for ob in objects: ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(ROOT/(kind+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False)
    for ob in objects: ob.location.x+=index*1.5
(ROOT/'source').mkdir(exist_ok=True)
(ROOT/'source'/'.gdignore').write_text('')
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source'/'ExperimentJohn_Models.blend'))
print('EXPERIMENT JOHN: models created')
