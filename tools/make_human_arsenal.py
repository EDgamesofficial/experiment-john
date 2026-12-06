"""Blender: continuous adult human skin + external game weapon props.

The props use invented proportions and contain no functional internals.
"""
import bpy
import math
import numpy as np
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]/'models'
ROOT.mkdir(exist_ok=True)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def mat(name,color,metal=0,rough=.5):
    m=bpy.data.materials.new(name)
    m.diffuse_color=(*color,1)
    m.use_nodes=True
    bs=m.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value=(*color,1)
    bs.inputs['Metallic'].default_value=metal
    bs.inputs['Roughness'].default_value=rough
    return m

skin=mat('Human skin',(.57,.34,.23),0,.62)
lip=mat('Lips',(.40,.16,.13),0,.62)
white=mat('Eye white',(.78,.76,.69),0,.35)
iris=mat('Iris',(.18,.10,.05),0,.30)
black=mat('Pupil',(.008,.01,.012),0,.25)
hair=mat('Hair',(.055,.032,.021),0,.82)
steel=mat('Gunmetal',(.075,.09,.105),.72,.32)
silver=mat('Machined metal',(.22,.25,.27),.8,.28)
polymer=mat('Grip polymer',(.032,.035,.032),.05,.78)
wood=mat('Warm wood',(.26,.095,.038),0,.48)
green=mat('Grenade olive',(.14,.18,.095),.25,.65)
marking=mat('Marking',(.65,.62,.48),.2,.5)

def ellipsoid(name,position,size,material=skin):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24,ring_count=14,radius=.5,location=position)
    ob=bpy.context.object
    ob.name=name
    ob.scale=size
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(material)
    for p in ob.data.polygons: p.use_smooth=True
    return ob

def box(name,p,s,material=steel,bevel=.01):
    bpy.ops.mesh.primitive_cube_add(size=1,location=p)
    ob=bpy.context.object
    ob.name=name
    ob.scale=s
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    ob.data.materials.append(material)
    if bevel:
        mod=ob.modifiers.new('Rounded edges','BEVEL')
        mod.width=bevel
        mod.segments=3
        ob.modifiers.new('Weighted normals','WEIGHTED_NORMAL')
    return ob

def cylinder(name,p,radius,length,material=steel,axis='Y'):
    bpy.ops.mesh.primitive_cylinder_add(vertices=20,radius=radius,depth=length,location=p)
    ob=bpy.context.object
    ob.name=name
    if axis=='Y': ob.rotation_euler.x=math.pi/2
    elif axis=='X': ob.rotation_euler.y=math.pi/2
    ob.data.materials.append(material)
    for face in ob.data.polygons: face.use_smooth=True
    return ob

def rings(name,sections,material=skin,sides=32):
    vertices=[]
    faces=[]
    for z,rx,ry,cy in sections:
        for i in range(sides):
            a=i*math.tau/sides
            vertices.append((math.cos(a)*rx,cy+math.sin(a)*ry,z))
    for row in range(len(sections)-1):
        for i in range(sides):
            a=row*sides+i
            b=row*sides+(i+1)%sides
            faces.append((a,b,b+sides,a+sides))
    faces.append(tuple(reversed(range(sides))))
    faces.append(tuple((len(sections)-1)*sides+i for i in range(sides)))
    mesh=bpy.data.meshes.new(name)
    mesh.from_pydata(vertices,[],faces)
    mesh.update()
    ob=bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(ob)
    ob.data.materials.append(material)
    for p in mesh.polygons: p.use_smooth=True
    return ob

def tube(name,a,b,ra,rb,material=skin):
    a,b=Vector(a),Vector(b)
    bpy.ops.mesh.primitive_cone_add(vertices=20,radius1=ra,radius2=rb,depth=(b-a).length,location=(a+b)*.5)
    ob=bpy.context.object
    ob.name=name
    ob.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler()
    ob.data.materials.append(material)
    for p in ob.data.polygons: p.use_smooth=True
    return ob

def export(path,objects):
    bpy.ops.object.select_all(action='DESELECT')
    for ob in objects: ob.select_set(True)
    bpy.context.view_layer.objects.active=objects[0]
    bpy.ops.export_scene.gltf(filepath=str(ROOT/path),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False,export_animations=False)

# Build skin volumes in anatomical rest position; Blender Z is Godot Y.
body_parts=[]
body_parts.append(rings('Torso',[(.78,.12,.095,0),(.84,.18,.13,.005),(.93,.195,.13,0),(1.02,.18,.115,0),(1.12,.18,.12,0),(1.27,.225,.135,0),(1.39,.245,.12,0),(1.46,.225,.09,0),(1.50,.10,.075,0),(1.56,.065,.065,0)]))
body_parts.append(rings('Adult head',[(1.53,.045,.055,-.025),(1.56,.075,.075,-.025),(1.62,.107,.095,-.015),(1.70,.126,.12,0),(1.78,.127,.123,.005),(1.83,.09,.095,.007),(1.86,.025,.035,0)]))
body_parts.append(ellipsoid('Nose bridge',(0,-.109,1.702),(.034,.045,.080)))
body_parts.append(ellipsoid('Nose',(0,-.132,1.676),(.043,.047,.032)))
body_parts.append(ellipsoid('Chin',(0,-.084,1.579),(.090,.034,.042)))
for side in [-1,1]:
    body_parts.append(ellipsoid('Ear',(side*.129,.008,1.688),(.029,.050,.074)))
    body_parts.append(ellipsoid('Shoulder',(side*.265,0,1.415),(.145,.16,.125)))
    shoulder=(side*.285,0,1.405)
    elbow=(side*.35,-.005,1.10)
    wrist=(side*.35,-.018,.82)
    body_parts.append(tube('Upper arm',shoulder,elbow,.078,.059))
    body_parts.append(ellipsoid('Elbow',elbow,(.125,.13,.13)))
    body_parts.append(tube('Forearm',elbow,wrist,.062,.043))
    body_parts.append(ellipsoid('Palm',(side*.35,-.02,.755),(.12,.085,.14)))
    for finger in range(4):
        x=side*.35+(finger-1.5)*.023
        body_parts.append(tube('Finger',(x,-.025,.73),(x,-.035,.665+abs(finger-1.5)*.01),.013,.010))
    body_parts.append(tube('Thumb',(side*.30,-.035,.77),(side*.279,-.045,.715),.017,.012))
    body_parts.append(ellipsoid('Hip',(side*.105,.035,.87),(.22,.23,.25)))
    hip=(side*.12,0,.83)
    knee=(side*.12,0,.43)
    ankle=(side*.12,0,.095)
    body_parts.append(tube('Thigh',hip,knee,.098,.070))
    body_parts.append(ellipsoid('Knee',knee,(.142,.15,.13)))
    body_parts.append(tube('Calf',knee,ankle,.072,.043))
    body_parts.append(ellipsoid('Calf muscle',(side*.12,.025,.30),(.15,.16,.24)))
    body_parts.append(ellipsoid('Bare foot',(side*.12,-.065,.071),(.17,.285,.125)))
    for toe in range(5):
        body_parts.append(ellipsoid('Toe',(side*.12+(toe-2)*.028,-.19+abs(toe-1)*.008,.047),(.030,.061,.045)))
bpy.ops.object.select_all(action='DESELECT')
for ob in body_parts: ob.select_set(True)
bpy.context.view_layer.objects.active=body_parts[0]
bpy.ops.object.join()
human=bpy.context.object
human.name='HumanSkin'
remesh=human.modifiers.new('Continuous skin','REMESH')
remesh.mode='VOXEL'
remesh.voxel_size=.008
remesh.use_smooth_shade=True
bpy.ops.object.modifier_apply(modifier=remesh.name)
smooth=human.modifiers.new('Skin smoothing','SMOOTH')
smooth.factor=.7
smooth.iterations=5
bpy.ops.object.modifier_apply(modifier=smooth.name)
human.data.materials.clear()
human.data.materials.append(skin)
for p in human.data.polygons: p.use_smooth=True
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='SELECT')
bpy.ops.uv.smart_project(angle_limit=1.2,island_margin=.015)
bpy.ops.object.mode_set(mode='OBJECT')
# A generated UV texture adds subtle, non-repeating skin variation.
rng=np.random.default_rng(71)
image=bpy.data.images.new('HumanSkinAlbedo',width=1024,height=1024)
noise=rng.normal(0,.008,(1024,1024,1))
pixels=np.empty((1024,1024,4),np.float32)
pixels[:,:,:3]=np.clip(np.array([.62,.405,.29])+noise,0,1)
pixels[:,:,3]=1
image.pixels.foreach_set(pixels.ravel())
image.filepath_raw=str(ROOT/'HumanSkinAlbedo.png')
image.file_format='PNG'
image.save()
image.pack()
tex=skin.node_tree.nodes.new('ShaderNodeTexImage')
tex.image=image
skin.node_tree.links.new(tex.outputs['Color'],skin.node_tree.nodes['Principled BSDF'].inputs['Base Color'])

face=[]
for side in [-1,1]:
    face.append(ellipsoid('Eye white',(side*.051,-.109,1.724),(.034,.026,.020),white))
    face.append(ellipsoid('Iris',(side*.051,-.122,1.724),(.014,.006,.015),iris))
    face.append(ellipsoid('Pupil',(side*.051,-.126,1.724),(.006,.004,.008),black))
    face.append(ellipsoid('Eyebrow',(side*.051,-.111,1.746),(.054,.008,.009),hair))
face.append(ellipsoid('Lips',(0,-.104,1.627),(.065,.013,.012),lip))
face.append(rings('Short hair',[(1.785,.138,.134,.006),(1.822,.115,.118,.007),(1.858,.050,.054,.004),(1.87,.012,.012,.003)],hair))
bpy.ops.object.select_all(action='DESELECT')
human.select_set(True)
for ob in face: ob.select_set(True)
bpy.context.view_layer.objects.active=human
bpy.ops.object.join()

centers={'torso':(0,1.24,0),'pelvis':(0,.88,0),'head':(0,1.68,0),'arm_l':(-.34,1.27,0),'arm_r':(.34,1.27,0),'forearm_l':(-.35,.96,.02),'forearm_r':(.35,.96,.02),'hand_l':(-.35,.75,.02),'hand_r':(.35,.75,.02),'thigh_l':(-.12,.61,0),'thigh_r':(.12,.61,0),'shin_l':(-.12,.25,0),'shin_r':(.12,.25,0),'foot_l':(-.12,.075,.07),'foot_r':(.12,.075,.07)}
bpy.ops.object.armature_add()
rig=bpy.context.object
rig.name='JohnHumanRig'
bpy.ops.object.mode_set(mode='EDIT')
rig.data.edit_bones.remove(rig.data.edit_bones[0])
for name,(x,y,z) in centers.items():
    bone=rig.data.edit_bones.new(name)
    bone.head=(x,-z,y)
    bone.tail=(x,-z,y+.10)
bpy.ops.object.mode_set(mode='OBJECT')
groups={name:human.vertex_groups.new(name=name) for name in centers}

def smoothstep(low,high,value):
    t=max(0,min(1,(value-low)/(high-low)))
    return t*t*(3-2*t)

def blend(a,b,t): return {a:1-t,b:t}

for v in human.data.vertices:
    p=human.matrix_world@v.co
    x,z=p.x,p.z
    side='l' if x<0 else 'r'
    if z>1.49:
        weights=blend('torso','head',smoothstep(1.49,1.565,z))
    elif abs(x)>.245 and z>.64:
        if z>1.055:
            weights=blend('forearm_'+side,'arm_'+side,smoothstep(1.055,1.15,z))
        else:
            weights=blend('hand_'+side,'forearm_'+side,smoothstep(.785,.86,z))
        shoulder=smoothstep(.245,.325,abs(x)) if z>1.18 else 1
        weights={k:w*shoulder for k,w in weights.items()}
        weights['torso']=1-shoulder
    elif z<.87:
        if z>.75:
            weights=blend('thigh_'+side,'pelvis',smoothstep(.75,.89,z))
        elif z>.38:
            weights=blend('shin_'+side,'thigh_'+side,smoothstep(.38,.49,z))
        else:
            weights=blend('foot_'+side,'shin_'+side,smoothstep(.08,.16,z))
    else:
        weights=blend('pelvis','torso',smoothstep(.96,1.09,z))
    for name,w in weights.items():
        if w>.0001: groups[name].add([v.index],w,'REPLACE')
modifier=human.modifiers.new('Physical ragdoll skin','ARMATURE')
modifier.object=rig
human.parent=rig
human.matrix_parent_inverse=rig.matrix_world.inverted()
export('human.glb',[rig,human])
rig.location.x=-2.5

# External weapon silhouettes, with no working mechanisms or engineering detail.
for index,kind in enumerate(['pistol','ak44','shotgun','grenade']):
    before=set(bpy.data.objects)
    if kind=='pistol':
        box('Slide',(0,.04,.07),(.115,.34,.105),steel,.012)
        cylinder('Barrel muzzle',(0,.225,.07),.026,.045,silver)
        cylinder('Muzzle opening',(0,.25,.07),.016,.002,black)
        grip=box('Grip',(0,-.065,-.075),(.09,.12,.22),polymer,.017)
        grip.rotation_euler.x=-.16
        for i in range(7): box('Slide serration',(0,-.075+i*.012,.124),(.118,.004,.006),silver,.001)
        box('Trigger guard bottom',(0,.06,-.06),(.06,.13,.018),steel,.004)
        box('Trigger guard front',(0,.122,-.018),(.06,.015,.09),steel,.004)
        box('Sight front',(0,.16,.135),(.013,.018,.025),polymer,.002)
        box('Sight rear',(0,-.10,.135),(.042,.018,.02),polymer,.002)
    elif kind=='ak44':
        box('Receiver',(0,.02,.07),(.09,.32,.105),steel,.012)
        box('Dust cover',(0,.015,.125),(.086,.29,.028),steel,.012)
        box('Wood handguard',(0,.27,.065),(.10,.22,.09),wood,.02)
        cylinder('Barrel',(0,.52,.075),.016,.32,steel)
        cylinder('Muzzle brake',(0,.70,.075),.026,.07,silver)
        cylinder('Muzzle opening',(0,.737,.075),.013,.003,black)
        cylinder('Upper tube',(0,.34,.135),.016,.26,steel)
        box('Front sight support',(0,.61,.135),(.022,.026,.13),steel,.003)
        box('Front sight hood',(0,.61,.205),(.038,.035,.025),steel,.004)
        stock=box('Wood stock',(0,-.30,.04),(.10,.32,.15),wood,.023)
        stock.rotation_euler.x=.07
        box('Butt plate',(0,-.465,.025),(.11,.015,.17),polymer,.008)
        grip=box('Grip',(0,-.085,-.08),(.075,.11,.20),wood,.012)
        grip.rotation_euler.x=-.22
        # Distinct curved game magazine silhouette.
        vertices=[]
        faces=[]
        for n in range(6):
            z=-.015-n*.045
            y=.09+n*n*.005
            vertices.extend([(-.038,y-.055,z),(.038,y-.055,z),(.038,y+.055,z),(-.038,y+.055,z)])
        for n in range(5):
            for i in range(4):
                a=n*4+i
                b=n*4+(i+1)%4
                faces.append((a,b,b+4,a+4))
        faces.extend([(3,2,1,0),(20,21,22,23)])
        mesh=bpy.data.meshes.new('Curved magazine')
        mesh.from_pydata(vertices,[],[tuple(reversed(face)) for face in faces])
        mesh.update()
        mag=bpy.data.objects.new('Curved magazine',mesh)
        bpy.context.collection.objects.link(mag)
        mag.data.materials.append(steel)
        for x in [-.037,.037]:
            for n in range(3): box('Magazine rib',(x,.10+n*.012,-.10-n*.04),(.006,.065,.01),silver,.002)
        box('Rear sight',(0,.12,.15),(.04,.04,.018),silver,.003)
    elif kind=='shotgun':
        box('Receiver',(0,0,.06),(.085,.28,.11),steel,.018)
        cylinder('Long barrel',(0,.43,.10),.025,.62,steel)
        cylinder('Muzzle opening',(0,.744,.10),.017,.002,black)
        cylinder('Magazine tube',(0,.37,.045),.021,.47,silver)
        box('Pump fore-end',(0,.30,.025),(.115,.20,.10),wood,.022)
        for i in range(7): box('Pump groove',(0,.22+i*.023,.078),(.12,.007,.008),polymer,.003)
        stock=box('Shoulder stock',(0,-.33,.015),(.12,.40,.16),wood,.025)
        stock.rotation_euler.x=.10
        box('Butt pad',(0,-.54,-.005),(.13,.025,.18),polymer,.014)
        box('Trigger guard',(0,-.065,-.04),(.06,.13,.045),steel,.012)
        box('Sight bead',(0,.68,.129),(.012,.012,.012),marking,.002)
    else:
        ellipsoid('Grenade body',(0,0,0),(.105,.105,.14),green)
        cylinder('Top cap',(0,0,.075),.026,.025,steel,'Z')
        lever=box('Safety lever',(.015,0,.09),(.02,.08,.015),silver,.004)
        lever.rotation_euler.y=-.15
        box('Side lever',(.055,0,.04),(.015,.025,.10),silver,.004)
        bpy.ops.mesh.primitive_torus_add(major_segments=20,minor_segments=6,location=(-.035,0,.10),major_radius=.025,minor_radius=.003)
        bpy.context.object.name='Pull ring'
        bpy.context.object.rotation_euler.x=math.pi/2
        bpy.context.object.data.materials.append(silver)
        for z in [-.035,0,.035]: cylinder('Body band',(0,0,z),.052,.006,polymer,'Z')
    objects=[ob for ob in bpy.data.objects if ob not in before]
    export(kind+'.glb',objects)
    for ob in objects: ob.location.x+=index*.75+.2
(ROOT/'source').mkdir(exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'source'/'ExperimentJohn_HumanArsenal.blend'))
print('HUMAN + ARSENAL: exported skinned human, pistol, AK-44, shotgun, grenade')
