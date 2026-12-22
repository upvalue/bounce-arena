"""timeout 300 blender -b --factory-startup -noaudio -P source/build_arena_enemies.py"""
import os,sys,json,random,traceback
from pathlib import Path
from math import sin,cos,tau,radians
import bpy,numpy as np
from mathutils import Vector as V,Matrix
sys.path.insert(0,str(Path(__file__).parent))
import build_goblins as g
from shapes import tools,strand,face
k,join,scene=g.k,g.join,g.scene
box,egg,rod=tools(k)
lat=k.lathe
sides=(-1,1)
limits=dict(runt=2500,bilger=5500,chief=12000,spore_pot=400)

def arc(r,n,z=0):
    return [(r*cos(i*tau/n),r*sin(i*tau/n),z) for i in range(n)]

def pot(c,r):
    def pt(x,y,z):return tuple(V(c)+V((x,y,z))*r)
    def vessel(profile,mat):
        lat(c,[(a*r,b*r) for a,b in profile],mat,10)
    vessel([(.55,-1),(.97,-.48),(1,.12),(.69,.56),(.69,.74)],'hide')
    vessel([(.77,.59),(.82,.77),(.64,.78),(.59,.64)],'bone')
    vessel([(.997,-.31),(1.015,-.14)],'brass')
    vessel([(.61,.66),(.59,.8),(.31,.89)],'moss')
    for i,(x,y,z) in enumerate(arc(.37,4)):
        egg(pt(x,y,.81),r*(.19 if i%2 else .15),'skin')
    for s in sides:
        k.tube([pt(s*x,y,z) for x,y,z in [(.815,0,.78),(.71,.17,.55),(.979,.226,.12),(1.004,-.108,-.145)]],r*.049,'glass',4)

def limbs(torso,boss):
    for s,suffix in zip(sides,('','_001')):
        strand(k,[(0,0,.04),(s*.065,0,-.096),(s*.075,0,-.305)],
               [.112,.151,.095] if boss else [.085,.096,.064],'skin',9 if boss else 6)
        if boss:
            lat((s*.051,0,0),[(.18,-.125),(.208,.025),(.173,.12),(.077,.167)],'steel',12)
            rod((s*.051,0,-.098),(s*.051,0,-.051),.202,'brass',12)
            for i in range(3):
                x=s*(.14-.035*abs(i-1))
                strand(k,[(x,.106*(i-1),.07),(x+s*.069,.14*(i-1),.218-.055*abs(i-1))],[.058,.005],'bone',7)
        arm=join('UpperArm'+suffix,torso,(s*(.336 if boss else .222),0,.365))
        egg((0,0,0),.111 if boss else .069,'skin',1 if boss else 0)
        strand(k,[(0,0,0),(0,0,-.14),(0,.02,-.337)],[.11,.162,.114] if boss else [.065,.092,.058],'skin',8 if boss else 6)
        rod((0,.01,-.255),(0,.015,-.195),.151 if boss else .079,'brass' if boss else 'hide')
        if boss:
            lat((0,0,0),[(.152,-.246),(.18,-.145),(.144,-.052)],'rust',10)
            box((0,.016,-.369),(.326,.342,.266),'iron',.052)
            for i in range(4):
                y=(i-1.5)*.08
                box((-.01*s,y,-.468),(.294,.083,.143),'steel',.019)
                egg((s*.134,y,-.464),.027,'brass')
            box((-s*.147,.129,-.338),(.133,.144,.219),'rust',.033)
        else:
            egg((0,.023,-.377),(.078,.098,.107),'skin',1)
            for i in range(3):
                strand(k,[(0,i*.052-.03,-.422),(-s*.051,i*.066-.03,-.54)],[.036,.002],'bone',4)
        join('Forearm'+suffix,arm,(s*.075,0,-.287))

def bilge(torso):
    egg((0,0,0),(.442,.409,.444),'brass',2)
    for z in (-.178,.178):
        rod((0,0,z-.033),(0,0,z+.033),.422,'steel',16)
    lat((0,0,0),[(.21,.368),(.196,.421),(.117,.44)],'iron',14)
    rod((0,0,.43),(0,0,.462),.1,'bone',12)
    for x,y,z in arc(.175,8,.417): egg((x,y,z),.024,'brass')
    for s in sides:
        k.tube([(s*.19,.25,-.327),(s*.24,0,-.374),(s*.257,-.25,-.236),(s*.272,-.334,0),(s*.257,-.25,.236),(s*.24,0,.374),(s*.19,.25,.327)],.03,'iron',6)
    join('Tank',torso,(0,-.35,.469))
    for s in sides:
        grip=(s*.092,.664+s*.125,.361)
        strand(k,[(s*.244,0,.372),(s*.39,.13,.144),(s*.341,.403,.23),grip],[.136,.111,.105,.079],'skin',9)
        egg(grip,.104,'hide',1)
        for i in range(3): egg((grip[0],grip[1]+.051*(i-1),.412),(.085,.036,.06),'skin')
        egg((s*.302,.026,.36),(.153,.164,.134),'steel',1)
    path=[(-.363,-.43,.36),(-.601,-.396,.32),(-.697,-.211,.156),(-.705,.117,.074),(-.601,.49,.05),(-.333,.638,.115),(0,.542,.276),(0,.495,.393)]
    k.tube(path,.073,'iron',9)
    for a,b in zip(path,path[1:]):
        rod(a,V(a).lerp(V(b),.34),.09,'brass')
    def barrel(a,b,r,m):rod((0,a,.41),(0,b,.41),r,m,12)
    barrel(.432,1.019,.108,'steel')
    for y in (.45,.591,.716,.874):barrel(y,y+.042,.123,'brass')
    strand(k,[(0,.938,.41),(0,1.179,.41)],[.102,.187],'rust',12)
    barrel(1.139,1.197,.19,'brass')
    barrel(1.196,1.204,.151,'glass')
    for x,z,_ in arc(.089,6):
        rod((x,1.2,.41+z),(x,1.22,.41+z),.029,'iron',6)
    join('Sprayer',torso)

def kettle(torso):
    lat((0,0,0),[(.21,-.43),(.404,-.319),(.49,-.102),(.473,.171),(.425,.29),(.372,.295),(.338,.164)],'iron',20)
    for z,r in [(-.24,.453),(.08,.494),(.273,.465)]:
        k.tube(arc(r-.028,20,z),.039,'brass' if z>0 else 'rust',6,True)
        for x,y,_ in arc(r,14):egg((x,y,z),.023,'steel')
    rod((0,0,.161),(0,0,.216),.386,'moss',24)
    for i in range(28):
        a=i*2.4;r=.317*(i/28)**.5
        egg((r*cos(a),r*sin(a),.21),random.uniform(.034,.082),'skin' if i%3 else 'lip',1 if i<9 else 0)
    for s in sides:
        k.tube([(s*.408,.16,.164),(s*.561,.13,.152),(s*.561,-.13,.152),(s*.408,-.16,.164)],.038,'steel',8)
        k.tube([(s*.204,-.36,.274),(s*.298,-.394,-.023),(s*.253,-.329,-.302),(s*.136,0,-.438),(s*.182,.298,-.312)],.032,'hide',7)
    cauldron=join('Cauldron',torso,(0,-.442,.386))
    lat((0,0,0),[(.426,0),(.438,.04),(.301,.119),(.12,.145)],'steel',20)
    for i in range(10):
        a=i*tau/10
        rod((.398*cos(a),.398*sin(a),.047),(.12*cos(a),.12*sin(a),.15),.022,'brass',6)
    k.tube([(-.102,0,.13),(-.085,0,.215),(.085,0,.215),(.102,0,.13)],.038,'bone',8)
    join('Lid',cauldron,(0,0,.302))

def walker(name):
    boss=name=='chief';small=name=='runt'
    egg((0,0,0),(.276,.199,.167),'rag',1)
    rod((0,0,.012),(0,0,.103),.226,'hide',10)
    box((0,.211,.06),(.16,.048,.097),'brass',0 if small else .01)
    hips=join('Hips',None,(0,0,.5))
    for s,l in zip(sides,'LR'):
        strand(k,[(0,0,.069),(s*.045,.041,-.084),(s*.06,.075,-.277)],[.114,.146,.094],'rag',7 if small else 11)
        t=join(l+'Thigh',hips,(s*.146,0,0))
        egg((0,0,0),.099,'skin',0 if small else 1)
        rod((0,0,.025),(0,-.046,-.194),.083,'skin',7)
        box((0,.015,-.195),(.19,.305,.11),'hide',.023)
        if not small:
            box((0,.109,-.173),(.196,.156,.095),'steel')
            box((0,.056,-.051),(.174,.094,.17),'rust',.019,'X',-.27)
            rod((0,-.029,-.138),(0,-.026,-.103),.097,'brass')
        if boss:
            for i in range(3):box((.058*(i-1),.164,-.18),(.052,.091,.084),'bone')
        join(l+'Shin',t,(s*.06,.075,-.25))
    egg((0,.05,.243),(.391 if boss else .295,.287,.355),'skin' if boss else 'rag',1 if small else 2)
    for s in sides:
        k.tube([(s*.188,-.246,.08),(s*.247,.144,.102),(s*.156,.25,.352),(s*.206,.101,.513),(s*.208,-.25,.452)],.043,'hide',6)
    if small:
        pot((0,-.346,.478),.452)
        for s in sides:
            strand(k,[(s*.04,-.71,.83),(s*.111,-.659,.731),(s*.064,-.79,.54),(s*.12,-.781,.407),(s*.069,-.78,.254)],[.018,.011,.017,.013,.003],'glass',5)
            k.tube([(s*.203,-.151,.059),(s*.291,-.567,.138),(s*.357,-.661,.402),(s*.287,-.598,.729)],.032,'rag',5)
    if boss:
        for i in range(4):
            w=.48+i*.064
            box((0,.327,.032+.114*i),(w,.198,.174),'rust' if i%2 else 'steel',.022,'Y',.092*(-1)**i,(1.12,1))
            for s in sides:egg((s*(w/2-.062),.428,.035+.114*i-s*.02*(-1)**i),.027,'brass')
        for i in range(5):
            strand(k,[((i-2)*.078,.372,.033),((i-2)*.091,.429,-.103-.098*(i%2))],[.062,.005],'steel',5)
        for s in sides:
            rod((s*.108,.448,.118),(-s*.108,.448,.301),.022,'bone')
            for z in (.118,.301):egg((s*.108,.448,z),.032,'bone')
    torso=join('Torso',hips,(0,0,.069))
    if small:
        egg((0,0,.016),(.279,.248,.243),'skin',1)
        egg((0,.221,-.056),(.177,.105,.115),'skin',1)
        egg((0,.291,.023),(.075,.124,.103),'skin')
        for s in sides:
            strand(k,[(s*.172,0,.082),(s*.343,.022,.084),(s*.621,-.114,.312)],[.143,.102,.003],'ear',5)
            egg((s*.119,.211,.076),(.082,.039,.047),'hide')
            egg((s*.12,.24,.076),(.046,.02,.025),'brass')
            egg((s*.134,.184,.144),(.143,.072,.061),'skin',0,-s*.44)
            strand(k,[(s*.117,.292,-.102),(s*.15,.345,.003)],[.038,.003],'bone',5)
    else:face(k)
    if boss:
        for bm in k.parts.values():
            for v in bm.verts:
                if abs(v.co.x)>.42:v.co.x*=.94
        lat((0,0,0),[(.257,.15),(.277,.196),(.21,.282),(.074,.328)],'rust',16)
        rod((0,0,.152),(0,0,.194),.283,'brass',16)
        for s in sides:
            strand(k,[(s*.179,.025,.213),(s*.346,.016,.273),(s*.462,-.06,.423),(s*.401,-.097,.492)],[.102,.083,.046,.003],'bone',10)
            rod((s*.23,.02,.226),(s*.279,.016,.246),.108,'steel',10)
            for i in range(3):
                egg((s*(.037+.045*i),.292,-.059),(.018,.024,.047),'bone')
        box((0,.22,.219),(.081,.089,.194),'steel',.017,'X',.39)
    join('Head',torso,(0,.417 if small else .289 if boss else .349,.332 if small else .439 if boss else .502))
    if name=='bilger':bilge(torso)
    else:limbs(torso,boss)
    if boss:kettle(torso)
    scale=.6 if small else 2 if boss else 1
    for obj in scene.objects:
        obj.location*=scale
        obj.data.transform(Matrix.Scale(scale,4))

def spore_pot():
    pot((0,0,0),.225)
    join('Jar')

def model(name):
    g.clear()
    random.seed(47)
    if name=='spore_pot':spore_pot()
    else:walker(name)
    objs=list(scene.objects)
    folder=g.root/name
    folder.mkdir(exist_ok=True)
    g.export(objs,name)
    data=f'''[gd_scene format=3]
[ext_resource type="PackedScene" path="{g.base}{name}/{name}.glb" id="1"]
[ext_resource type="Material" path="{g.base}materials/salvage.tres" id="2"]
[node name="{name}" instance=ExtResource("1")]
'''
    for o in objs:
        p=o.parent
        path=[]
        while p:
            path.insert(0,p.name)
            p=p.parent
        data+=f'\n[node name="{o.name}" parent="{"/".join(path) or "."}"]\nmaterial_override = ExtResource("2")\n'
    (folder/(name+'.tscn')).write_text(data)
    meta(name,'prop' if name=='spore_pot' else 'enemy',
         {'bilger':'Spray origin in Torso space (0, 0.41, -1.22).','chief':'Hide Hips/Torso/Cauldron/Lid for stage three.','spore_pot':'Centre pivot for flight.'}.get(name,''))
    return sum(len(o.data.polygons) for o in objs)

def meta(name,kind,notes):
    d=dict(name=name.replace('_',' ').capitalize(),faction='goblins',type=kind,source='source/build_arena_enemies.py',made_by='GPT-6.3-Astra in Codex, Blender script',licence='original, made for this project',status='draft',notes=notes)
    (g.root/name/'asset.json').write_text(json.dumps(d,indent=2)+'\n')

def effects():
    for name,params in [('poison_pool','grow fade seed'),('landing_mark','progress'),('poison_spray','strength')]:
        folder=g.root/name
        folder.mkdir(exist_ok=True)
        spray=name=='poison_spray'
        size='4, 4' if spray else '2.6, 2.6'
        offset='0, 0, -2' if spray else '0, 0.01, 0' if name=='poison_pool' else '0, 0.025, 0'
        (folder/(name+'.tscn')).write_text(f'''[gd_scene format=3]
[ext_resource type="Shader" path="{g.base}materials/{name}.gdshader" id="1"]
[sub_resource type="ShaderMaterial" id="mat"]
render_priority = {2 if spray else 1 if name=='landing_mark' else 0}
shader = ExtResource("1")
[sub_resource type="PlaneMesh" id="plane"]
size = Vector2({size})
center_offset = Vector3({offset})
[node name="{name}" type="MeshInstance3D"]
mesh = SubResource("plane")
material_override = SubResource("mat")
cast_shadow = 0
''')
        meta(name,'effect','Call set_instance_shader_parameter on the root with '+params+' (0 to 1).')

def pose(objects,phase,action,moving):
    for n,o in objects.items():
        if n=='Torso':o.rotation_euler.x=-.06-.05*moving+.08*action
        if n=='Head':o.rotation_euler.x=.07
        for i,s in enumerate(sides):
            swing=sin(phase+i*tau/2)*moving
            lift=max(0,cos(phase+i*tau/2))*moving
            suffix='_001' if i else ''
            if n=='LR'[i]+'Thigh':o.rotation_euler.x=swing*.78+.12*moving-s*.13*(1-moving)
            if n=='LR'[i]+'Shin':o.rotation_euler.x=-lift*1.15-.22*moving-.08
            if n=='UpperArm'+suffix:o.rotation_euler=(.75-swing*.55+action*.9,s*.22,0)
            if n=='Forearm'+suffix:o.rotation_euler.x=.75-swing*.25-action*.5
    bpy.context.view_layer.update()

def joints(objects):
    from mathutils.bvhtree import BVHTree
    for i in range(17):
        pose(objects,i*tau/8,i//9,i!=0)
        trees={o:BVHTree.FromPolygons([o.matrix_world@v.co for v in o.data.vertices],
                [f.vertices[:] for f in o.data.polygons],all_triangles=True) for o in objects.values()}
        for n,o in objects.items():
            if o.parent in trees and not trees[o].overlap(trees[o.parent]):
                raise AssertionError(('Joint gap',n,i))

def place(name,x,y,angle,stage=False,check=False,run=0):
    before=set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=str(g.root/name/(name+'.glb')))
    items=set(scene.objects)-before
    objects={}
    for o in items:
        if o.type!='MESH':continue
        if o.data.color_attributes:o.data.color_attributes[0].name='Patina'
        o.data.materials.clear()
        o.data.materials.append(g.atlas)
        key=o.name.split('.')[0]
        o.rotation_mode='XYZ'
        objects[key]=o
        if stage and key=='Lid':o.hide_render=True
    if check:joints(objects)
    pose(objects,run,0,int(run!=0))
    for o in items:
        if o.parent not in items:
            o.rotation_mode="XYZ"
            o.location+=V((x,y,1.25 if name=='spore_pot' else 0))
            o.rotation_euler.z=radians(180+angle)

def proxy(x,y,grow,fade,seed,scale=1):
    # Blender-only approximation of the shader contour, froth and drying.
    v,u=np.mgrid[-1.3:1.3:384j,-1.3:1.3:384j]
    def field(f):
        a,b=(u+31*seed)*f,(v+13*seed)*f
        i,j=np.floor(a),np.floor(b)
        h,l=a-i,b-j
        h=h*h*(3-2*h);l=l*l*(3-2*l)
        def noise(p,q):return (np.sin(p*133.1+q*327.3)*43758.5)%1
        return (1-l)*((1-h)*noise(i,j)+h*noise(i+1,j))+l*((1-h)*noise(i,j+1)+h*noise(i+1,j+1))
    a,b,d=field(3.7),field(14),field(6)
    edge=grow*(1.2+.048*(a-.5)+.016*(b-.5))-np.hypot(u,v)
    foam=np.clip(1-abs(np.hypot((u*6.5)%1-.5,(v*6.5)%1-.5)-.22)*13,0,1)*(b>.6)
    rim=np.clip(1-edge/(.072+a*.046),0,1)
    color=np.array([.205,.233,.092])+(.55*d+.45*a)[...,None]*[.21,.213,.088]
    color+=(np.array([.576,.576,.322])-color)*np.minimum(1,rim*(.58+.42*b)+foam*.49)[...,None]
    alpha=(edge>0)*(.81+.13*rim)*(1-fade)*np.clip((d*.52+a*.48+.36-fade*.85)/.36,0,1)
    img=bpy.data.images.new('Sludge',384,384,alpha=True,float_buffer=True)
    img.pixels.foreach_set(np.dstack((color**2.2,alpha)).astype('f').ravel())
    m=bpy.data.materials.new('Proxy')
    m.use_nodes=True
    t=m.node_tree
    tex=t.nodes.new('ShaderNodeTexImage');tex.image=img
    bs=t.nodes.get('Principled BSDF')
    bs.inputs[0].default_value=(0,0,0,1)
    bs.inputs['Specular IOR Level'].default_value=0
    bs.inputs['Emission Strength'].default_value=1
    t.links.new(tex.outputs[0],bs.inputs['Emission Color'])
    t.links.new(tex.outputs[1],bs.inputs['Alpha'])
    bpy.ops.mesh.primitive_plane_add(size=2.6*scale,location=(x,y,.01+seed*.01))
    bpy.context.object.data.materials.append(m)
    bpy.context.object.visible_shadow=False

def shot(name,eye,target,fov):
    bpy.ops.object.camera_add(location=eye)
    cam=bpy.context.object
    cam.rotation_euler=(V(target)-V(eye)).to_track_quat('-Z','Y').to_euler()
    scene.camera=cam
    cam.data.sensor_fit='VERTICAL'
    cam.data.angle=radians(fov)
    scene.render.filepath=str(g.preview/(name+'.png'))
    bpy.ops.render.render(write_still=True)

def stage():
    g.clear()
    scene.render.engine='CYCLES'
    scene.cycles.samples=6
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.render.resolution_x=1440
    scene.render.resolution_y=900
    scene.render.resolution_percentage=100
    scene.render.film_transparent=True
    scene.world.node_tree.nodes.get('Background').inputs[0].default_value=(.16,.17,.21,1)
    scene.view_settings.view_transform='AgX'
    bpy.ops.mesh.primitive_plane_add(size=22,location=(0,0,-.005))
    m=bpy.data.materials.new('Compost')
    m.use_nodes=True
    t=m.node_tree
    bs=t.nodes.get('Principled BSDF')
    bs.inputs['Specular IOR Level'].default_value=.045
    noise=t.nodes.new('ShaderNodeTexNoise')
    noise.inputs['Scale'].default_value=36
    mix=t.nodes.new('ShaderNodeMixRGB')
    mix.inputs[1].default_value=(.009,.006,.006,1)
    mix.inputs[2].default_value=(.046,.027,.014,1)
    t.links.new(noise.outputs[0],mix.inputs[0]);t.links.new(mix.outputs[0],bs.inputs[0])
    bpy.context.object.data.materials.append(m)
    for p,c,w in [((6,-5,10),(1,.84,.67),2040),((-6,3,8),(.67,.77,1),1850)]:
        bpy.ops.object.light_add(type='AREA',location=p)
        o=bpy.context.object
        o.rotation_euler=(-V(p)).to_track_quat('-Z','Y').to_euler()
        o.data.energy=w;o.data.size=7;o.data.color=c

def previews():
    g.paint(g.atlas)
    stage()
    for i,n in enumerate(['runt','grunt','bilger','chief','sporeback','puffcap']):
        place(n,3*i-7.5,2.3,15,check=n in limits)
    for i,(a,b) in enumerate([(.4,0),(1,0),(1,.6)]):proxy(-7+i*3,-1.4,a,b,.29*i)
    proxy(6,-2,1,0,.4,2)
    for i in range(3):proxy(-4.8+1.5*i,-6,1,0,.34*i)
    place('chief',1.8,-4.8,153,True,run=1.2)
    place('spore_pot',-1,4.5,0)
    place('bilger',-5,6,158)
    for i in range(4):place('runt',3.6+i*1.27,5.7+.65*sin(4*i),157+18*i,run=i+.5)
    shot('goblin_waves',(0,-17,36),(0,0,0),34)
    stage()
    for i,n in enumerate(['runt','bilger','chief','spore_pot']):
        place(n,[-3.26,-1.41,1.02,3.45][i],0,27,run=.5 if i==0 else 0)
    shot('goblin_front',(0,-9,4),(0,0,1.28),32)
    stage()
    for i,n in enumerate(['runt','bilger','chief','chief']):
        place(n,[-4.5,-2.67,-.22,3.08][i],0,165,i==3,run=1.35)
    shot('goblin_back',(0,-6,9),(0,0,1.1),37)

def main():
    effects()
    counts={n:model(n) for n in limits}
    print(counts)
    assert all(counts[n]<=limits[n] for n in counts)
    previews()

if __name__=='__main__':
    try:main()
    except Exception:
        traceback.print_exc()
        sys.stdout.flush(); os._exit(1)
    sys.stdout.flush(); os._exit(0)
