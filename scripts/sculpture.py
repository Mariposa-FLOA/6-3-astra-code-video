"""Run via Blender background mode only, in a fresh process."""
import bpy as b, math,sys
from mathutils import Vector
from pathlib import Path
if not b.app.background: raise RuntimeError('Use a new Blender background process')
directory,w,h,fps,n=sys.argv[sys.argv.index('--')+1:]
root=Path(directory).resolve()
w,h,fps,n=map(int,(w,h,fps,n))
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=8
s.cycles.use_denoising=True
s.render.resolution_x=w;s.render.resolution_y=h;s.render.resolution_percentage=100
s.render.fps=fps;s.frame_end=n;s.render.image_settings.file_format='PNG'
s.world=b.data.worlds.new('Ink');s.world.color=(.028,.03,.042)
def material(name,c,metal):
 m=b.data.materials.new(name);m.use_nodes=True
 node=m.node_tree.nodes.get('Principled BSDF')
 for k,v in [('Base Color',(*c,1)),('Metallic',metal),('Roughness',.24)]:node.inputs[k].default_value=v
 return m
silver=material('Brushed silver',(.62,.65,.74),.94)
red=material('Enamel',(.83,.032,.004),.3)
b.ops.object.camera_add(location=(0,-8,3))
cam=b.context.object;s.camera=cam
def aim(o):o.rotation_euler=(-o.location).to_track_quat('-Z','Y').to_euler()
aim(cam);cam.data.lens=55*min(1,w/h)
for loc,power,col in [((-4,-4,6),850,(1,.83,.66)),((4,0,3),720,(.48,.69,1)),((1,3,-1),600,(1,.26,.08))]:
 b.ops.object.light_add(type='AREA',location=loc);l=b.context.object;aim(l)
 l.data.shape='RECTANGLE';l.data.size=4;l.data.size_y=.94;l.data.energy=power;l.data.color=col
b.ops.mesh.primitive_uv_sphere_add(segments=64,ring_count=32,radius=.61)
b.context.object.data.materials.append(red);b.ops.object.shade_smooth()
for j in range(15):
 b.ops.mesh.primitive_torus_add(major_segments=96,minor_segments=12,major_radius=.82+j*.091,minor_radius=.034)
 o=b.context.object;o.data.materials.append(silver);b.ops.object.shade_smooth()
 for i in range(n):
  u=i/max(1,n-1)
  o.rotation_euler=(.76+.69*math.sin(j*.29+u*5),.64*math.cos(j*.31-u*4),j*.18+u*2.45)
  o.keyframe_insert('rotation_euler',frame=i+1)
s.render.filepath='//frames/'
b.ops.wm.save_as_mainfile(filepath=str(root/'shot.blend'))
s.render.filepath=str(root/'frames')+'/'
b.ops.render.render(animation=True)
