"""Offline Blender preview of the actual exported game assets."""
import bpy
import math
from pathlib import Path
from mathutils import Vector

ROOT=Path(__file__).resolve().parents[1]
bpy.ops.object.select_all(action='SELECT')
bpy.ops.object.delete(use_global=False)

def load_model(kind,location,rotation=0,scale=1):
    before=set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(ROOT/'models'/(kind+'.glb')))
    objects=[o for o in bpy.data.objects if o not in before]
    anchor=bpy.data.objects.new('Preview_'+kind,None)
    bpy.context.collection.objects.link(anchor)
    for ob in objects:
        if ob.parent not in objects: ob.parent=anchor
    anchor.location=location
    anchor.rotation_euler.z=rotation
    anchor.scale=(scale,scale,scale)
    return anchor

load_model('human',(-.75,0,0))
load_model('human',(.13,0,0),-.52)
for kind,pos,scale in [('ak44',(1.45,0,1.55),1),('shotgun',(1.45,0,1.05),1),('pistol',(1.35,0,.55),1.4),('grenade',(1.95,0,.55),2)]:
    load_model(kind,pos,math.pi/2,scale)
bpy.ops.mesh.primitive_plane_add(size=100)
floor=bpy.context.object
material=bpy.data.materials.new('Studio floor')
material.diffuse_color=(.09,.13,.15,1)
floor.data.materials.append(material)
bpy.ops.object.camera_add(location=(.70,-8,2.5))
camera=bpy.context.object
camera.rotation_euler=(Vector((.70,0,.96))-camera.location).to_track_quat('-Z','Y').to_euler()
camera.data.type='ORTHO'
camera.data.ortho_scale=3.85
scene=bpy.context.scene
scene.camera=camera
scene.render.engine='BLENDER_WORKBENCH'
scene.display.shading.light='STUDIO'
scene.display.shading.color_type='TEXTURE'
scene.display.shading.show_shadows=True
scene.display.shading.show_cavity=True
scene.display.shading.background_type='WORLD'
scene.world.color=(.035,.065,.085)
scene.render.resolution_x=1600
scene.render.resolution_y=1000
scene.render.resolution_percentage=100
scene.render.image_settings.file_format='PNG'
scene.render.filepath=str(ROOT/'tests/HumanArsenal.png')
bpy.ops.render.render(write_still=True)
