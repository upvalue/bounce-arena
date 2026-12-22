"""Blender background views. Run check_warren.gd in the scratch project first."""
import os,sys,traceback,json,math,random
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parent))
from build_warren import *
from mathutils import Matrix
out=g.preview
plan=json.loads((root/'source/level_plan.json').read_text())
cache={}
mats={}

def material(key):
    if key in mats:
        return mats[key]
    mat=bpy.data.materials.new(key)
    mats[key]=mat
    if not key.startswith('ship'):
        g.paint(mat,key)
    else:
        mat.use_nodes=True
        t=mat.node_tree
        sh=t.nodes.get('Principled BSDF')
        for suffix in ('colour','normal'):
            tex=t.nodes.new('ShaderNodeTexImage')
            tex.image=bpy.data.images.load(str(root.parent/f'ship/materials/{key}_{suffix}.png'))
            if suffix=='colour':
                t.links.new(tex.outputs[0],sh.inputs[0])
            else:
                tex.image.colorspace_settings.name='Non-Color'
                normal=t.nodes.new('ShaderNodeNormalMap')
                t.links.new(tex.outputs[0],normal.inputs[1])
                t.links.new(normal.outputs[0],sh.inputs['Normal'])
    return mat

def place(name,x,z,angle=0):
    if name not in cache:
        ship=name.startswith('ship/')
        folder=root.parent/name if ship else root/name
        file=folder/(folder.name+'.glb')
        before=set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(file))
        items=set(scene.objects)-before
        bpy.context.view_layer.update()
        cache[name]=[]
        for ob in items:
            if ob.type!='MESH': continue
            mesh=ob.data
            if mesh.color_attributes:
                mesh.color_attributes[0].name='Patina'
            mesh.materials.clear()
            mesh.materials.append(material(('ship_props' if name=='ship/console' else 'ship_structure') if ship else 'warren' if name in names else 'salvage'))
            cache[name].append((mesh,ob.matrix_world.copy()))
        for ob in items:
            bpy.data.objects.remove(ob,do_unlink=True)
    transform=Matrix.Translation((x,-z,0))@Matrix.Rotation(math.radians(angle),4,'Z')
    coords=[]
    for mesh,local in cache[name]:
        ob=bpy.data.objects.new(name,mesh)
        scene.collection.objects.link(ob)
        ob.matrix_world=transform@local
        coords.extend([ob.matrix_world@v.co for v in mesh.vertices])
    return coords

def lamp(p,power,rgb=(1,.85,.67),size=.55):
    bpy.ops.object.light_add(type='POINT',location=p)
    light=bpy.context.object.data
    light.energy=power
    light.color=rgb
    light.shadow_soft_size=size

def shot(name,center,offset,width=1280,height=800,ortho=None):
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.location=V(center)+V(offset)
    cam.rotation_euler=(-V(offset)).to_track_quat('-Z','Y').to_euler()
    cam.data.angle=2*math.atan(math.tan(math.pi/8)*width/height)
    if ortho:
        cam.data.type='ORTHO'
        cam.data.ortho_scale=ortho
    scene.render.engine='CYCLES'
    scene.cycles.samples=8
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.145,.16,.202,1)
    scene.render.film_transparent=False
    world=scene.world.node_tree
    if not world.nodes.get("Light Path"):
        rays=world.nodes.new("ShaderNodeLightPath")
        blend=world.nodes.new("ShaderNodeMixRGB")
        blend.inputs[1].default_value=(.145,.16,.202,1)
        blend.inputs[2].default_value=(.002,.002,.003,1)
        world.links.new(rays.outputs[0],blend.inputs[0])
        world.links.new(blend.outputs[0],world.nodes.get("Background").inputs[0])
    scene.render.resolution_x=width
    scene.render.resolution_y=height
    scene.render.filepath=str(out/(name+'.png'))
    bpy.ops.render.render(write_still=True)

def sheet():
    for n in floors:
        g.clear()
        r=random.Random(n)
        for i in range(16):
            place(n,i%4*2-3,i//4*2-3,r.randrange(4)*90)
        lamp((-3,3,7),1630,size=5)
        shot(n+'_repeat',(0,0,0),(0,0,10),640,640,8)
    for i,group in enumerate((walls,props)):
        g.clear()
        for j,n in enumerate(group):
            x=(j%3-1)*5
            z=(j//3-1)*5
            place(n,x,z,180)
            lamp((x-.8,-z-2.7,4.6),248)
        shot('warren_props' if i else 'warren_walls',(0,2.5 if i else 0,1),(0,-16,14),1350,840 if i else 1110,16)

def intersections():
    from mathutils.bvhtree import BVHTree
    walls_bvh=[]
    objects=[]
    for ob in scene.objects:
        if ob.type!='MESH' or 'floor_' in ob.name: continue
        mesh=ob.data
        tree=BVHTree.FromPolygons([ob.matrix_world@v.co for v in mesh.vertices],
                                  [p.vertices[:] for p in mesh.polygons],all_triangles=True)
        (walls_bvh if 'wall_' in ob.name or 'corner_' in ob.name else objects).append((ob.name,tree))
    for prop,a in objects:
        for wall,b in walls_bvh:
            if a.overlap(b): print('CONTACT',prop,wall)

def populate():
    for row in plan['enemies']:
        place(*row)
    x,z,turn=plan['player']
    before=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(root.parents[1]/'models/characters/marine.glb'))
    mat=bpy.data.materials.new('Marine')
    mat.use_nodes=True
    tree=mat.node_tree
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=bpy.data.images.load(str(root.parents[1]/'textures/characters.png'))
    tree.links.new(tex.outputs[0],tree.nodes.get('Principled BSDF').inputs[0])
    for obj in set(scene.objects)-before:
        if not obj.parent:
            obj.location+=V((x,-z,0))
            obj.rotation_euler.z+=math.radians(turn)
        if obj.type=='MESH':
            obj.data.materials.clear()
            obj.data.materials.append(mat)
    shot('warren_populated',(0,1.75,0),(0,-9,17))

def level():
    g.clear()
    cells=json.loads(Path('/tmp/warren_cells.json').read_text())
    for row in cells: place(*row)
    bounds=[]
    for name,x,z,turn in plan['props']:
        points=place(name,x,z,turn)
        for a,b,c in points:
            col=math.floor((a+15)/2)
            line=math.floor((-b+12)/2)
            if plan['plan'][line][col] in ' d' and name!='gate':
                print('OUTSIDE',name,a,-b,col,line)
                break
        x0,x1,y0,y1=[op(p[i] for p in points) for i in (0,1) for op in (min,max)]
        for other,l,r,b,t in bounds:
            if min(x1,r)>max(x0,l) and min(y1,t)>max(y0,b):
                print('OVERLAP',name,other,min(x1,r)-max(x0,l),min(y1,t)-max(y0,b))
        bounds.append((name,x0,x1,y0,y1))
    intersections()
    for x,h,z,color,energy,reach in plan['lamps']:
        lamp((x,-z,h),energy*55,tuple((int(color[i:i+2],16)/255)**2 for i in (1,3,5)))
    bpy.ops.object.light_add(type='SUN',location=(0,0,11))
    sun=bpy.context.object
    sun.rotation_euler=(.3,-.22,.12)
    sun.data.energy=1.05
    sun.data.color=(.76,.82,1)
    sun.data.angle=.31
    shot('warren_game',(0,1.75,0),(0,-9,17))
    shot('warren_whole',(0,-.45,0),(0,-15.3,29))
    shot('warren_throne',(0,7,1),(0,-8,6.5))
    shot("warren_kitchen",(-5,2,.8),(-2,-6,5.4))
    shot('warren_farm',(10,1,.58),(1,-6,12))
    populate()

try:
    if 'level' not in sys.argv: sheet()
    if 'sheet' not in sys.argv: level()
except Exception:
    traceback.print_exc()
    sys.stdout.flush()
    os._exit(1)
sys.stdout.flush(); os._exit(0)
