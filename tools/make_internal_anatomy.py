"""Original Blender anatomy props, normalized to the game's ellipsoid bounds.

Stylized solid organs and open bone forms, not a surgical anatomy atlas.
Blender Z maps to Godot Y; Blender -Y faces the player.
Run with Blender --background --python tools/make_internal_anatomy.py.
"""
import bpy
import math
import json
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / 'models'
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def mat(name, color):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1)
    m.use_nodes = True
    bs = m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = (*color, 1)
    bs.inputs['Roughness'].default_value = .55
    return m

organ_mat = mat('Paint_Organ', (.64, .28, .25))
bone_mat = mat('Paint_Bone', (.77, .78, .62))
artery = mat('Artery', (.50, .10, .08))
vein = mat('Vein', (.20, .27, .40))
groove = mat('Groove', (.39, .20, .24))

def ellipsoid(name, p, s, material=organ_mat):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14, radius=.5, location=p)
    ob = bpy.context.object
    ob.name = name
    ob.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    ob.data.materials.append(material)
    for poly in ob.data.polygons:
        poly.use_smooth = True
    return ob

def tube(name, pts, radius, material=organ_mat):
    c = bpy.data.curves.new(name, 'CURVE')
    c.dimensions = '3D'
    c.resolution_u = 10
    c.bevel_depth = radius
    c.bevel_resolution = 3
    s = c.splines.new('BEZIER')
    s.bezier_points.add(len(pts)-1)
    for b, p in zip(s.bezier_points, pts):
        b.co = p
        b.handle_left_type = 'AUTO'
        b.handle_right_type = 'AUTO'
    ob = bpy.data.objects.new(name, c)
    bpy.context.collection.objects.link(ob)
    c.materials.append(material)
    return ob

def long_bone(x, z0, z1, radius=.065, y=0):
    tube('Paint_Shaft', [(x,y,z0),(x+.025,y+.02,(z0+z1)/2),(x,y,z1)], radius, bone_mat)
    for z in [z0,z1]:
        for side in [-1,1]:
            ellipsoid('Paint_Epiphysis', (x+side*radius*.55,y,z), (radius*2, radius*2, radius*1.9), bone_mat)

manifest = {}
kinds = ['brain','heart','lung','liver','stomach','kidney','bowel','spine','spleen','bladder',
         'bone_head','bone_torso','bone_pelvis','bone_arm','bone_forearm','bone_hand','bone_thigh','bone_shin','bone_foot']
for index, kind in enumerate(kinds):
    before = set(bpy.data.objects)
    if kind == 'brain':
        for side in [-1,1]:
            ellipsoid('Paint_Hemisphere', (side*.215,0,.04), (.43,.84,.79))
            # Continuous winding cortical ridges on the superior/frontal surface.
            for row in range(5):
                pts=[]
                for n in range(15):
                    t=n/14
                    x=side*(.08+row*.063+.022*math.sin(t*math.tau*2+row))
                    y=-.35+t*.70
                    z=.04+.38*math.sqrt(max(.02,1-(x/.46)**2-(y/.46)**2))
                    pts.append((x,y,z))
                tube('Paint_Cortical fold',pts,.022)
            for row in range(6):
                pts=[]
                for n in range(11):
                    t=n/10
                    x=side*(.065+.30*t)
                    z=-.23+row*.085+.025*math.sin(t*math.tau*1.8+row)
                    radial=max(.08,1-((abs(x)-.215)/.225)**2-((z-.04)/.40)**2)
                    y=-.42*math.sqrt(radial)-.008
                    pts.append((x,y,z))
                tube('Paint_Frontal convolution',pts,.024)
        ellipsoid('Paint_Cerebellum',(0,.20,-.27),(.56,.38,.27))
        tube('Paint_Brainstem',[(0,.13,-.22),(0,.15,-.40),(0,.12,-.49)],.065)
    elif kind == 'heart':
        h=ellipsoid('Paint_Ventricles',(0,0,-.08),(.67,.55,.82))
        for v in h.data.vertices:
            if v.co.z<0: v.co.x*=max(.25,1+v.co.z*1.35)
            v.co.x-=v.co.z*.22
        ellipsoid('Paint_Right atrium',(-.23,.01,.20),(.32,.42,.36))
        ellipsoid('Paint_Left atrium',(.20,.08,.22),(.31,.40,.32))
        tube('Aortic arch',[(.04,0,.20),(.04,0,.50),(-.10,.02,.55),(-.24,.10,.34)],.075,artery)
        tube('Pulmonary trunk',[(-.06,-.12,.12),(-.08,-.19,.36),(.26,-.10,.43)],.060,vein)
        tube('Coronary vessel',[(.02,-.28,.25),(.07,-.29,.08),(-.06,-.23,-.29)],.016,artery)
    elif kind == 'lung':
        ob=ellipsoid('Paint_Lung',(0,0,-.04),(.90,.70,.96))
        for v in ob.data.vertices:
            t=(v.co.z+.48)/.96
            v.co.x*=1-.38*max(0,t)
            v.co.x+=.10*t
        for z in [-.13,.10]:
            tube('Lobar fissure',[(-.38,-.09,z-.10),(-.18,-.32,z),(.12,-.35,z+.07),(.36,-.10,z+.08)],.012,groove)
        tube('Paint_Bronchus',[(.20,.16,.28),(.12,.12,.06),(-.06,.10,-.16)],.045)
    elif kind == 'liver':
        ob=ellipsoid('Paint_Right lobe',(-.12,.01,0),(.82,.75,.74))
        ob.rotation_euler.y=-.15
        ob=ellipsoid('Paint_Left lobe',(.27,-.02,.06),(.62,.58,.45))
        ob.rotation_euler.y=.25
        tube('Lobar boundary',[(.02,-.36,.26),(.03,-.39,.08),(.07,-.32,-.18)],.012,groove)
    elif kind == 'stomach':
        tube('Paint_Esophagus',[(.18,.05,.49),(.16,.03,.31),(.12,0,.19)],.095)
        ellipsoid('Paint_Fundus',(-.13,0,.16),(.65,.72,.60))
        ellipsoid('Paint_Body',(-.17,0,-.10),(.59,.65,.66))
        tube('Paint_Pylorus',[(-.17,0,-.25),(.06,-.02,-.30),(.33,0,-.17),(.44,.02,-.11)],.115)
    elif kind == 'kidney':
        # Ring surfaces with an indented medial border (hilum).
        verts=[]; faces=[]
        for row in range(21):
            t=-math.pi/2+math.pi*row/20
            z=.49*math.sin(t)
            width=.43*math.cos(t)
            cx=-.11*math.cos(t*2)
            for n in range(32):
                a=math.tau*n/32
                x=cx+width*math.cos(a)
                if x>0: x-=.17*math.exp(-(z/.20)**2)*max(0,math.cos(a))
                verts.append((x,.31*math.cos(t)*math.sin(a),z))
        for row in range(20):
            for n in range(32):
                a=row*32+n; b=row*32+(n+1)%32
                faces.append((a,b,b+32,a+32))
        mesh=bpy.data.meshes.new('Kidney surface'); mesh.from_pydata(verts,[],faces); mesh.update()
        ob=bpy.data.objects.new('Paint_Kidney',mesh); bpy.context.collection.objects.link(ob)
        mesh.materials.append(organ_mat)
        for p in mesh.polygons: p.use_smooth=True
        tube('Renal vessel',[(.12,-.02,.02),(.37,-.02,.03),(.49,0,.05)],.045,artery)
        tube('Paint_Ureter',[(.17,.03,-.02),(.21,.04,-.25),(.22,.02,-.48)],.028)
    elif kind == 'bowel':
        pts=[]
        for row in range(7):
            for col in range(9):
                t=col/8
                x=(-.31+.62*t)*(1 if row%2==0 else -1)
                pts.append((x,-.10+.035*math.sin(t*math.tau+row),.27-row*.085))
        tube('Paint_Small intestine',pts,.034)
        tube('Paint_Colon',[(-.36,.04,-.30),(-.42,.01,-.05),(-.40,.01,.33),(-.23,0,.40),(.12,0,.39),(.40,.02,.31),(.41,.03,-.12),(.28,.01,-.32),(0,0,-.37),(0,.06,-.49)],.063)
        for n in range(13):
            x=-.32+n*.054
            ellipsoid('Paint_Haustrum',(x,-.005,.39),(.09,.145,.135))
    elif kind == 'spine':
        for i in range(18):
            z=-.46+i*.054
            ellipsoid('Paint_Vertebra',(0,-.01,z),(.62,.65,.042),bone_mat)
            tube('Paint_Spinous process',[(0,.12,z),(0,.39,z-.012)],.025,bone_mat)
    elif kind == 'spleen':
        ob=ellipsoid('Paint_Spleen',(0,0,0),(.70,.75,1))
        ob.rotation_euler.y=.18
        tube('Splenic hilum',[(.1,-.35,-.25),(.02,-.38,0),(.08,-.33,.25)],.016,groove)
    elif kind == 'bladder':
        ellipsoid('Paint_Bladder',(0,0,.05),(.95,.78,.84))
        tube('Paint_Neck',[(0,0,-.23),(0,0,-.45)],.075)
        for s in [-1,1]: tube('Paint_Ureter',[(s*.26,.1,.31),(s*.37,.18,.49)],.035)
    elif kind == 'bone_head':
        # Open anterior skull avoids hiding the brain in the scanner.
        for y in [-.12,.14,.30]:
            pts=[(.43*math.cos(t),y,.44*math.sin(t)) for t in [n*math.pi/16 for n in range(17)]]
            tube('Paint_Cranial arch',pts,.025,bone_mat)
        tube('Paint_Jaw',[(-.34,-.28,-.12),(-.29,-.39,-.36),(0,-.43,-.45),(.29,-.39,-.36),(.34,-.28,-.12)],.045,bone_mat)
        for s in [-1,1]:
            tube('Paint_Orbit',[(s*.08,-.38,-.04),(s*.15,-.43,.08),(s*.31,-.35,.04),(s*.31,-.30,-.10)],.025,bone_mat)
    elif kind == 'bone_torso':
        for n in range(8):
            z=.40-n*.10; width=.44*(1-abs(n-3.0)*.055)
            for s in [-1,1]:
                pts=[(s*.05,.29,z+.02),(s*width,.10,z),(s*width*.90,-.24,z-.04),(s*.07,-.36,z-.055)]
                tube('Paint_Rib',pts,.012,bone_mat)
        tube('Paint_Sternum',[(0,-.36,.37),(0,-.38,.06),(0,-.32,-.22)],.025,bone_mat)
        for s in [-1,1]:
            tube('Paint_Clavicle',[(0,-.18,.47),(s*.24,-.13,.46),(s*.49,.02,.42)],.025,bone_mat)
    elif kind == 'bone_pelvis':
        for s in [-1,1]:
            tube('Paint_Iliac wing',[(s*.06,.20,.1),(s*.30,.31,.44),(s*.46,.09,.31),(s*.40,-.26,-.1),(s*.25,-.34,-.40),(s*.07,-.27,-.23),(s*.17,.10,.04)],.07,bone_mat)
        tube('Paint_Pubic arch',[(-.25,-.34,-.38),(0,-.38,-.24),(.25,-.34,-.38)],.045,bone_mat)
    elif kind in ['bone_arm','bone_thigh']:
        long_bone(0,-.40,.39,.10 if kind=='bone_thigh' else .085)
    elif kind in ['bone_shin','bone_forearm']:
        long_bone(-.12,-.40,.40,.065)
        long_bone(.13,-.39,.39,.045,.04)
    elif kind == 'bone_hand':
        for s in range(4):
            x=(s-1.5)*.20
            long_bone(x,-.37,.05,.04)
            ellipsoid('Paint_Carpal',(x,0,.23),(.16,.25,.18),bone_mat)
        tube('Paint_Thumb',[(-.30,0,.20),(-.47,-.08,-.03),(-.50,-.08,-.20)],.05,bone_mat)
    elif kind == 'bone_foot':
        ellipsoid('Paint_Heel',(0,.25,0),(.6,.4,.6),bone_mat)
        for s in range(5):
            x=(s-2)*.16
            tube('Paint_Metatarsal',[(x,.1,0),(x,-.15,-.02),(x,-.42,-.08)],.045,bone_mat)

    objects=[o for o in bpy.data.objects if o not in before]
    # Convert curves and bake objects into mesh-space to normalize all axes.
    meshes=[]
    for ob in objects:
        bpy.ops.object.select_all(action='DESELECT'); ob.select_set(True)
        bpy.context.view_layer.objects.active=ob
        if ob.type=='CURVE': bpy.ops.object.convert(target='MESH')
        bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
        meshes.append(ob)
    vertices=[v.co for ob in meshes for v in ob.data.vertices]
    low=Vector([min(v[i] for v in vertices) for i in range(3)])
    high=Vector([max(v[i] for v in vertices) for i in range(3)])
    center=(low+high)/2; span=high-low
    for ob in meshes:
        for v in ob.data.vertices:
            v.co=Vector([(v.co[i]-center[i])/max(span[i],.001) for i in range(3)])
    # One surface per material keeps repeated subjects affordable on mobile.
    groups={}
    for ob in meshes:
        groups.setdefault(ob.data.materials[0],[]).append(ob)
    meshes=[]
    for material, batch in groups.items():
        bpy.ops.object.select_all(action='DESELECT')
        for ob in batch: ob.select_set(True)
        bpy.context.view_layer.objects.active=batch[0]
        bpy.ops.object.join()
        ob=bpy.context.object
        ob.name=('Paint_' if material.name.startswith('Paint') else '')+kind+'_'+material.name
        meshes.append(ob)
    bpy.ops.object.select_all(action='DESELECT')
    for ob in meshes: ob.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(OUT/(kind+'.glb')),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False)
    manifest[kind]={'meshes':len(meshes),'vertices':sum(len(ob.data.vertices) for ob in meshes)}
    # Keep an organized source gallery after exporting origin-normalized assets.
    for ob in meshes: ob.location=(index%5*1.6,index//5*1.6,0)

(OUT/'source').mkdir(exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(OUT/'source/ExperimentJohn_InternalAnatomy.blend'))
(OUT/'source/anatomy_manifest.json').write_text(json.dumps(manifest,indent=2))
print('INTERNAL ANATOMY: exported',len(manifest),'original models')
