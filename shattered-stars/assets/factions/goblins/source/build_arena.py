"""timeout 300 blender -b --factory-startup -noaudio -P source/build_arena.py -- [preview]"""
import json, os, random, sys, traceback
from pathlib import Path
from math import cos, sin, tau, radians, atan, tan
sys.path.insert(0, str(Path(__file__).resolve().parent))
import build_warren as w
from build_warren import B, rod, strand, fungus, femur, k, g, root, bpy, scene, V
from mathutils import Matrix

sizes = {'cover_block': (2.5, 2.5), 'cover_long': (4, 1.5)}
plan = json.loads((root/'source/arena_plan.json').read_text())


def cover(name):
    width, depth = sizes[name]
    bed = name == 'cover_block'
    # Continuous backing, then overlapping courses of scavenged hull.
    B((0,0,.95),(width-.14,depth-.14,1.9),'iron',.025)
    for i in range(4):
        a = i*tau/4
        length, span = (width,depth) if i%2==0 else (depth,width)
        def plate(x,z,l,h,mat,offset=.045,thick=.055):
            y = span/2-offset
            B((x*cos(a)-y*sin(a),x*sin(a)+y*cos(a),z),(l,thick,h),mat,0,a)
        for j in range(3):
            split = random.uniform(.34,.66)*length
            for side,(x,l) in enumerate([((split-length)/2,split),(split/2,length-split)]):
                plate(x,.4+.59*j,l-.024,.565,['rust','hide','steel','iron'][(i+j+side)%4])
        for z in (.13,1.84):
            plate(0,z,length-.04,.19,'steel',.06,.08)
        for s in (-1,1):
            plate(s*(length/2-.11),1,.18,2,'rust',.049,.09)
            for z in (.28,1.68):
                plate(s*(length/2-.11),z,.09,.105,'brass',.012,.024)
        if bed:
            for s in (-1,1):
                plate(s*.76,1,.105,1.79,'steel',.033,.056)
                for z in (.58,1.38):
                    plate(s*.76,z,.17,.1,'brass',.02,.04)
            for z in (.72,1.31):
                plate(0,z,2.13,.09,'root',.05,.072)
    if bed:
        B((0,0,1.89),(2.26,2.26,.11),'soil',.03)
        for s in (-1,1):
            B((0,s*1.16,1.96),(2.5,.17,.16),'rust',.026)
            B((s*1.16,0,1.99),(.17,2.18,.22),'steel',.021)
            rod((s*.94,-1.2,2),(s*.94,1.2,2),.067,'root',6)
        for i,(x,y,r,h) in enumerate([(-.51,.43,.45,.2),(.26,.63,.33,.13),
                (.59,.05,.37,.21),(-.23,-.23,.35,.18),(-.62,-.67,.24,.13),
                (.41,-.63,.31,.12),(-.67,-.06,.18,.14)]):
            fungus(k,(x,y,1.93),r,h,.035,-.03,10,'moss' if i in (1,4,5) else 'cap')
    else:
        for i in range(4):
            B((i-1.5,0,1.94),(.99,1.43,.12),['steel','hide','hide','rust'][i],.024)
        for x in (-1.66,-.92,.92,1.66):
            B((x,0,2),(.152,1.5,.115),'brass',.013)
            for s in (-1,1):
                B((x,s*.719,1),(.15,.056,2),'root')
                for z in (.32,1.57,1.77):
                    B((x,s*.73,z),(.23,.04,.092),'brass')
        for s in (-1,1):
            rod((-1.95,s*.61,2.053),(1.95,s*.61,2.053),.081,'iron',8)
            femur((-.68,s*.39,2.1),(.68,-s*.39,2.1),.082)
            for x in (-1.3,1.3):
                for j in range(3):
                    B((x,s*(.09+j*.155),2.01),(.45,.079,.047),'iron')
        for x in (-1.69,1.69):
            for j in range(3):
                rod((x-.108,j*.094-.17,2.059),(x+.105,j*.094-.086,2.059),.041,'stem',6)


def rim():
    # Four rotated strips interlock at the corners, from radius 11.8 to 16.
    B((0,0,.24),(27.8,4.2,.48),'iron')
    for i in range(10):
        x = i*2.78-12.51
        h = random.uniform(.65,1.28)
        B((x,0,h/2),(2.76,4.14,h),'rust' if i%3 else 'iron')
        for j in range(2):
            B((x+1.4*j-.7,0,h),(.14,4.12,.18),'steel')
    for j in range(3):
        y = 1.65-.51*j
        rod((-13.9,y,1.4),(13.9,y,1.4),.24,'root' if j==1 else 'steel',8)
        for x in (-5,4,11):
            rod((x,y,1.4),(x+.22,y,1.4),.31,'rust',6)
    for x,y,r in [(-11.7,-.1,1.79),(-8.75,-.57,1.22),(-1.6,-.2,1.78),(7.61,-.42,1.51)]:
        k.lathe((x,y,0),[(r,.62),(r,1.63),(.57*r,2.28),(.22*r,2.51)],'hide',10)
        for j in range(10):
            a = tau*j/10
            rod((x+r*cos(a),y+r*sin(a),1.63),(x+.28*cos(a),y+.28*sin(a),2.55),.075,'root',4)
            if j%3==0:
                B((x+.78*r*cos(a),y+.78*r*sin(a),2.04),(.87,.57,.088),'rust',0,a,('Y',.64))
        rod((x,y,2.42),(x,y,2.74),.36,'iron',8)
    for x in (-6,2.4,11.5):
        for j in range(3):
            phase = random.uniform(0,tau)
            pts = [(x+t,.55*sin(t*1.6+phase)+.48*j-1, .74 if abs(t)==2 else
                    1.68+.36*cos(t+j+phase)) for t in (-2,-1.3,-.5,.3,1.2,2)]
            strand(k,pts,[.06,.23,.36,.33,.19,.04],'root',5)
        for j in range(2 if x!=2.4 else 0):
            w.spike((x+j-.7,-.93,0.86),(x+j-.33,-.53,2.42-j*.33),.24)

    for x,y,r in [(1.7,-.8,.72),(2.72,-.34,.56),(3.32,-1,.45)]:
        fungus(k,(x,y,.92),r,1.21,.1,.05,8,'cap' if x<3 else 'moss')


def build(name):
    g.clear()
    random.seed(name)
    w.current = name
    if name in sizes:
        width,depth = sizes[name]
        w.boxes[name] = [(0,0,width,depth)]
        w.props.append(name)
        cover(name)
    else:
        rim()
    obj = w.finish('Scrap')
    if name == 'arena_rim':
        for c in obj.data.color_attributes.active_color.data:
            c.color = (*[v*.19 for v in c.color[:3]],1)
    w.save(name)
    meta = root/name/'asset.json'
    data = json.loads(meta.read_text())
    data.update(source='source/build_arena.py',made_by='GPT-6.3-Astra in Codex, Blender script')
    meta.write_text(json.dumps(data,indent=2)+'\n')
    assert len(obj.data.loop_triangles)<=3000


def preview():
    """Use exported GridMap cells if available, or deal the same tiles with fixed rotations."""
    g.clear()
    cache, materials = {}, {}
    hifi = root.parents[2]/'art/hifi'

    def place(name,x,z,angle):
        if name not in cache:
            path = hifi/'models/marine.glb' if name=='marine' else root/name/(name+'.glb')
            before = set(scene.objects)
            bpy.ops.import_scene.gltf(filepath=str(path))
            bpy.context.view_layer.update()
            items = set(scene.objects)-before
            cache[name] = []
            for ob in items:
                if ob.type!='MESH':
                    continue
                mesh = ob.data
                if name=='marine':
                    for mat in mesh.materials:
                        if not mat or mat.get('painted'):
                            continue
                        mat['painted'] = True
                        if mat.name.startswith('visor'):
                            mat.node_tree.nodes.get('Principled BSDF').inputs[0].default_value = (.04,.39,.65,1)
                            continue
                        mat.use_nodes = True
                        tree = mat.node_tree
                        tex = tree.nodes.new('ShaderNodeTexImage')
                        tex.image = bpy.data.images.load(str(hifi/'textures'/(mat.name.split('.')[0]+'_a.png')))
                        tree.links.new(tex.outputs[0],tree.nodes.get('Principled BSDF').inputs[0])
                else:
                    key = 'salvage' if name=='grunt' else 'warren'
                    if key not in materials:
                        materials[key] = bpy.data.materials.new(key)
                        g.paint(materials[key],key)
                    mesh.color_attributes[0].name = 'Patina'
                    mesh.materials.clear()
                    mesh.materials.append(materials[key])
                cache[name].append((mesh,ob.matrix_world.copy()))
            for ob in items:
                bpy.data.objects.remove(ob,do_unlink=True)
        for mesh,local in cache[name]:
            ob = bpy.data.objects.new(name,mesh)
            scene.collection.objects.link(ob)
            ob.matrix_world = Matrix.Translation((x,-z,0)) @ Matrix.Rotation(radians(angle),4,'Z') @ local

    cells = Path('/tmp/gob-arena-cells.json')
    if cells.exists():
        for cell in json.loads(cells.read_text()):
            place(*cell)
    else:
        special = {(x,y):n for x,y,n in plan['wall_at']}
        dealt = 0
        for y,row in enumerate(plan['plan']):
            for x,c in enumerate(row):
                if c!=' ':
                    name,turn = plan['letters'][c][0],random.randrange(4)*90
                elif x in (0,12) and y in (0,12):
                    name,turn = 'corner_in',{(0,0):-90,(12,0):180,(0,12):0,(12,12):90}[x,y]
                else:
                    name = special.get((x,y),plan['walls'][dealt%len(plan['walls'])])
                    turn = 180 if y==0 else 0 if y==12 else -90 if x==0 else 90
                    dealt += 1
                place(name,x*2-12,y*2-12,turn)
    for row in plan['props']+plan['enemies']:
        place(*row)
    place('marine',*plan['player'])
    for x,h,z,c,power,reach in plan['lamps']:
        bpy.ops.object.light_add(type='POINT',location=(x,-z,h))
        light = bpy.context.object.data
        light.energy = power*58
        light.color = [(int(c[i:i+2],16)/255)**2 for i in (1,3,5)]
        light.shadow_soft_size = .55
    bpy.ops.object.light_add(type='SUN',rotation=(.33,-.25,.1))
    sun = bpy.context.object.data
    sun.energy = 1.05
    sun.color = (.87,.87,1)
    sun.angle = .25

    for color,shots in [
        ((.014,.31,1),[(-1.3,2),(-2.3,3.6),(2,1),(3.6,1.8)]),
        ((1,.69,.001),[(-9,5),(-3,-6),(6,7),(8,-5)]),
        ((1,.009,.001),[(6,1.6),(4,.9),(-6,.6),(-4,.4),(1.3,5),(.7,-4),(7,-7)])]:
        mat = bpy.data.materials.new('Tracer')
        mat.use_nodes = True
        shader = mat.node_tree.nodes.get('Principled BSDF')
        shader.inputs['Emission Color'].default_value = (*color,1)
        shader.inputs['Emission Strength'].default_value = 4
        for x,y in shots:
            direction = V((x,y,0)).normalized()*(1 if color[0]<1 else -1)
            tip = V((x,y,1.2))
            bpy.ops.mesh.primitive_cone_add(vertices=10,radius1=.005,radius2=.078,depth=.91,
                    location=tip-direction*.455,rotation=direction.to_track_quat('Z','Y').to_euler())
            bpy.context.object.data.materials.append(mat)
            bpy.ops.mesh.primitive_ico_sphere_add(radius=.089,location=tip)
            bpy.context.object.data.materials.append(mat)
    scene.view_settings.view_transform = 'Standard'
    scene.render.engine = 'CYCLES'
    scene.cycles.samples = 10
    scene.cycles.max_bounces = 2
    scene.cycles.use_denoising = True
    world = scene.world.node_tree
    mix = world.nodes.new('ShaderNodeMixRGB')
    mix.inputs[1].default_value = (.16,.175,.205,1)
    mix.inputs[2].default_value = (.001,.001,.002,1)
    world.links.new(world.nodes.new('ShaderNodeLightPath').outputs[0],mix.inputs[0])
    world.links.new(mix.outputs[0],world.nodes.get('Background').inputs[0])
    bpy.ops.object.camera_add(location=(0,-17,36))
    cam = scene.camera = bpy.context.object
    cam.rotation_euler.x = tau/4-1.1432
    cam.data.angle = 2*atan(tan(radians(17))*16/9)
    scene.render.resolution_x,scene.render.resolution_y = 1600,900
    scene.render.filepath = str(g.preview/'arena_game.png')
    bpy.ops.render.render(write_still=True)
    cam.location = (0,-21,45)
    cam.rotation_euler = (-cam.location).to_track_quat('-Z','Y').to_euler()
    scene.render.filepath = str(g.preview/'arena_whole.png')
    bpy.ops.render.render(write_still=True)


def main():
    for name in [*sizes,'arena_rim']:
        build(name)
    if 'preview' in sys.argv:
        preview()


if __name__=='__main__':
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.stdout.flush()
        os._exit(1)
    sys.stdout.flush(); os._exit(0)
