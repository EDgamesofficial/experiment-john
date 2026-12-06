"""Blender: dressed human player, original skin, independent head visibility."""
import bpy
import bmesh
from mathutils import Vector
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
bpy.ops.wm.open_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_HumanArsenal.blend'))
rig=bpy.data.objects['JohnHumanRig']
rig.location=(0,0,0)
bpy.context.view_layer.update()
human=next(o for o in rig.children if o.type=='MESH')
def material(name,color):
 m=bpy.data.materials.new(name)
 m.diffuse_color=(*color,1)
 m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF')
 bs.inputs['Base Color'].default_value=(*color,1)
 bs.inputs['Roughness'].default_value=.88
 return m
shirt=material('Player cotton shirt',(.16,.33,.35))
pants=material('Player trousers',(.055,.075,.10))
shoes=material('Player shoes',(.035,.032,.026))
materials=[]
for m in [shirt,pants,shoes]:
 human.data.materials.append(m)
 materials.append(len(human.data.materials)-1)
for p in human.data.polygons:
 point=sum((human.data.vertices[i].co for i in p.vertices),start=Vector())/len(p.vertices)
 point=human.matrix_world@point
 x,z=abs(point.x),point.z
 if z<.105: p.material_index=materials[2]
 elif z<1.02 and x<.245: p.material_index=materials[1]
 elif 1.02<=z<1.50 and (x<.245 or z>1.20): p.material_index=materials[0]
bpy.ops.object.select_all(action='DESELECT')
human.select_set(True); bpy.context.view_layer.objects.active=human
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='DESELECT')
bpy.ops.mesh.select_mode(type='FACE')
edit=bmesh.from_edit_mesh(human.data)
for face in edit.faces: face.select_set((human.matrix_world@face.calc_center_median()).z>1.515)
edit.select_flush_mode()
bmesh.update_edit_mesh(human.data)
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
body_mesh=next(o for o in rig.children if o.type=='MESH' and sum((o.matrix_world@v.co).z for v in o.data.vertices)/len(o.data.vertices)<1.5)
# Close the cut below the independently hidden head. Existing boundary vertices
# retain their bone weights; the camera must never see an open torso interior.
cap=bmesh.new();cap.from_mesh(body_mesh.data)
neck_edges=[e for e in cap.edges if e.is_boundary and all((body_mesh.matrix_world@v.co).z>1.49 for v in e.verts)]
filled=bmesh.ops.holes_fill(cap,edges=neck_edges,sides=0)['faces']
for f in filled: f.material_index=materials[0]
bmesh.ops.recalc_face_normals(cap,faces=list(cap.faces))
cap.to_mesh(body_mesh.data);cap.free()
assert len(filled)>0, 'Neck cap missing'
print('CLOSED NECK',len(filled),'faces')
bpy.ops.object.select_all(action='DESELECT')
body_mesh.select_set(True); bpy.context.view_layer.objects.active=body_mesh
bpy.ops.object.mode_set(mode='EDIT')
bpy.ops.mesh.select_all(action='DESELECT')
bpy.ops.mesh.select_mode(type='FACE')
edit=bmesh.from_edit_mesh(body_mesh.data)
for face in edit.faces:
 point=body_mesh.matrix_world@face.calc_center_median()
 face.select_set(abs(point.x)>.245 and point.z>.62)
edit.select_flush_mode(); bmesh.update_edit_mesh(body_mesh.data)
bpy.ops.mesh.separate(type='SELECTED')
bpy.ops.object.mode_set(mode='OBJECT')
meshes=[o for o in rig.children if o.type=='MESH']
for ob in meshes:
 assert len(ob.data.polygons)>100, 'Player mesh lost its faces'
 mean_z=sum((ob.matrix_world@v.co).z for v in ob.data.vertices)/len(ob.data.vertices)
 mean_x=sum(abs((ob.matrix_world@v.co).x) for v in ob.data.vertices)/len(ob.data.vertices)
 ob.name='PlayerHead' if mean_z>1.5 else ('PlayerArms' if mean_x>.25 else 'PlayerBody')
 print('PLAYER PART',ob.name,'vertices',len(ob.data.vertices),'faces',len(ob.data.polygons))
bpy.ops.object.select_all(action='DESELECT')
rig.select_set(True)
for ob in meshes: ob.select_set(True)
bpy.context.view_layer.objects.active=rig
bpy.ops.export_scene.gltf(filepath=str(ROOT/'models/player.glb'),use_selection=True,export_format='GLB',export_yup=True,export_apply=True,export_cameras=False,export_lights=False,export_animations=False)
bpy.ops.wm.save_as_mainfile(filepath=str(ROOT/'models/source/ExperimentJohn_Player.blend'))
print('PLAYER: original human skin, shirt/trousers/shoes, independent head, 15 physical bones')
