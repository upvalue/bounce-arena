"""Blender background build. Pass optional asset names after --."""
import os, sys, json, random, traceback
from pathlib import Path
from math import sin, cos, tau
import bpy, bmesh
from mathutils import Vector as V, Matrix
root=Path(__file__).resolve().parents[1]
sys.path[:0]=[str(root/'source'),str(root.parents[2]/'art/hifi')]
import kit
from make_materials import palette
import shapes
preview=root/'source/previews'
preview.mkdir(exist_ok=True)
kit.material=lambda name: atlas
kit.MODELS=str(root)
scene=bpy.context.scene
atlas=bpy.data.materials.new('Salvage')
base='res://assets/factions/goblins/'
names='grunt sporeback puffcap mushroom_cluster wall_growth floor_growth burst_conduit overgrown_terminal scrap_barricade spore_still totem spore_cloud'.split()
k=kit.Kit()

def vertex_tint(name,mat,point):
    """All exposed flesh uses the same texture. Interpolate warmth over it."""
    x,y,z=point
    def ramp(t):
        t=max(0,min(1,t))
        return t*t*(3-2*t)
    warmth=0
    if name=='Head':
        warmth=ramp((y-.243)/.13)
        if abs(x)>.18:
            warmth=max(warmth,.67*ramp((abs(x)-.18)/.22))
        if mat=='ear' and abs(abs(x)-.305)<.001 and abs(z-.083)<.001:
            warmth=1
    elif name.startswith('Forearm'):
        warmth=.87*ramp((-z-.295)/.142)
    elif name.startswith('Grip'):
        warmth=.75*ramp((z+.143)/.12)*ramp((y-.295)/.16)
    if name=="Head" and y>.243:
        return (.96-.25*warmth,.91-.37*warmth,.78-.22*warmth)
    return (.96+.04*warmth,.91-.56*warmth,.78-.06*warmth)

def export(objects,name):
    for obj in scene.objects:
        obj.select_set(obj in objects)
    bpy.ops.export_scene.gltf(filepath=str(root/name/(name+'.glb')),use_selection=True,
        export_format='GLB',export_animations=False,export_tangents=True,
        export_vertex_color='ACTIVE',export_image_format='NONE',export_apply=True)
    print('EXPORTED',name,sum(len(o.data.loop_triangles) for o in objects),'triangles')

def join(name,parent=None,pos=(0,0,0)):
    keys=list(k.parts)
    polar={}
    start=0
    for mat,bm in k.parts.items():
        for j,coord in getattr(k,'polar',{}).get(mat,{}).items():
            polar[start+j]=V(coord)
        start+=len(bm.verts)
    k.polar={}
    obj=k.object(name,parent,pos)
    mesh=obj.data
    bm=bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.triangulate(bm,faces=bm.faces[:])
    bm.to_mesh(mesh)
    bm.free()
    colors=mesh.color_attributes.new(name='Patina',type='FLOAT_COLOR',domain='POINT')
    mesh.color_attributes.active_color=colors
    uv=mesh.uv_layers.active.data
    # Bake short range contact shade into the vertices of each rigid piece.
    from mathutils.bvhtree import BVHTree
    tree=BVHTree.FromPolygons([v.co for v in mesh.vertices],[f.vertices[:] for f in mesh.polygons],all_triangles=True)
    shade=[]
    for vert in mesh.vertices:
        n=vert.normal
        u=n.orthogonal().normalized()
        v=n.cross(u)
        origin=vert.co+n*.004
        occlusion=0
        for axis in (u,-u,v,-v):
            distance=tree.ray_cast(origin,n*.65+axis,.106)[3]
            if distance is not None:
                occlusion+=1-distance/.106
        shade.append(1-.138*occlusion)
    # Fit each projection into its swatch, with a gutter for filtered edges.
    for face in mesh.polygons:
        mat=keys[face.material_index]
        skin=mat in ('skin','ear')
        if skin:
            mat='skin'
        i=list(palette).index(mat)
        points=[uv[j].uv.copy() for j in face.loop_indices]
        mid=sum(points,V((0,0)))/len(points)
        radius=max((p-mid).length for p in points)
        scale=.75/max(.68,2*radius)
        margin=.386-radius*scale
        shift=V([max(-margin,min(margin,(value*scale+.5)%1-.5)) for value in mid])
        offset=V((i%4+.5,3-i//4+.5))
        # Project long thin chamfers into the exposed steel at the tile edge.
        worn=mat in ('steel','rust','iron') and radius>.018 and face.area<min(.25*radius**2,.022*radius)
        for j,p in zip(face.loop_indices,points):
            index=mesh.loops[j].vertex_index
            tint=vertex_tint(name,keys[face.material_index],mesh.vertices[index].co) if skin else (1,1,1)
            colors.data[index].color=(*(t*shade[index] for t in tint),1)
            local=(p-mid)*scale+shift
            if worn:
                local.y=.358+.062*local.y
            if index in polar:
                assert mat in ('cap','lip','gill','stem')
                local=polar[index]*.386
            uv[j].uv=(offset+local)*.25
        face.material_index=0
    mesh.materials.clear()
    mesh.materials.append(atlas)
    return obj

def build(name):
    random.seed(names.index(name)+72)
    getattr(shapes,name)(k,join)
    objects=list(scene.objects)
    folder=root/name
    folder.mkdir(exist_ok=True)
    if name=='spore_cloud':
        kit.export(objects,name+'/'+name)
    else:
        export(objects,name)
    kind=(['enemy']*3+['growth']*4+['prop']*4+['hazard'])[names.index(name)]
    meta=dict(name=name.replace('_',' ').capitalize(),faction='goblins',type=kind,
        source='source/build_goblins.py',made_by='GPT-6.3-Astra in Codex, Blender script',
        licence='original, made for this project',status='draft',notes='')
    (folder/'asset.json').write_text(json.dumps(meta,indent=2)+'\n')
    mat={'spore_cloud':'cloud','floor_growth':'mat'}.get(name,'salvage')
    data=f'''[gd_scene format=3]

[ext_resource type="PackedScene" path="{base}{name}/{name}.glb" id="1"]
[ext_resource type="Material" path="{base}materials/{mat}.tres" id="2"]

[node name="{name}" instance=ExtResource("1")]
'''
    for obj in objects:
        path=obj.parent.name if obj.parent else '.'
        ancestor=obj.parent
        while ancestor and ancestor.parent:
            ancestor=ancestor.parent
            path=ancestor.name+'/'+path
        data+=f'\n[node name="{obj.name}" parent="{path}"]\nmaterial_override = ExtResource("2")\n'
    (folder/(name+'.tscn')).write_text(data)
    return objects

def paint(material,prefix='salvage'):
    material.use_nodes=True
    tree=material.node_tree
    shader=tree.nodes.get('Principled BSDF')
    for suffix in 'anm':
        tex=tree.nodes.new('ShaderNodeTexImage')
        tex.image=bpy.data.images.load(str(root/f'materials/{prefix}_{suffix}.png'),check_existing=True)
        if suffix!='a':
            tex.image.colorspace_settings.name='Non-Color'
        if suffix=='n':
            normal=tree.nodes.new('ShaderNodeNormalMap')
            tree.links.new(tex.outputs[0],normal.inputs['Color'])
            tree.links.new(normal.outputs[0],shader.inputs['Normal'])
        elif suffix=='m':
            sep=tree.nodes.new('ShaderNodeSeparateColor')
            tree.links.new(tex.outputs[0],sep.inputs[0])
            for i,key in enumerate(['Roughness','Metallic']):
                tree.links.new(sep.outputs[i+1],shader.inputs[key])
        else:
            if prefix=='mat':
                shader.inputs["Specular IOR Level"].default_value=.14
                tree.links.new(tex.outputs[0],shader.inputs[0])
                cut=tree.nodes.new('ShaderNodeMath')
                cut.operation='GREATER_THAN'
                cut.inputs[1].default_value=.5
                tree.links.new(tex.outputs[1],cut.inputs[0])
                tree.links.new(cut.outputs[0],shader.inputs['Alpha'])
                continue
            attr=tree.nodes.new('ShaderNodeVertexColor')
            attr.layer_name='Patina'
            blend=tree.nodes.new('ShaderNodeMixRGB')
            blend.blend_type='MULTIPLY'
            blend.inputs[0].default_value=1
            tree.links.new(tex.outputs[0],blend.inputs[1])
            tree.links.new(attr.outputs[0],blend.inputs[2])
            tree.links.new(blend.outputs[0],shader.inputs[0])

def render(name,objects,whole=False):
    for obj in objects:
        if obj.name.startswith(("UpperArm","Forearm")):
            obj.rotation_euler.x=.75
            if "Upper" in obj.name: obj.rotation_euler.y=.22 if "_001" in obj.name else -.22
    scene.render.engine='CYCLES'
    scene.cycles.samples=12 if whole or name in ("spore_cloud","floor_growth") else 5
    scene.cycles.max_bounces=2
    scene.cycles.use_denoising=True
    scene.world.color=(.26,.29,.36)
    scene.world.node_tree.nodes.get("Background").inputs[0].default_value=(.18,.20,.25,1)
    scene.view_settings.view_transform='AgX'
    bpy.ops.mesh.primitive_plane_add(size=80,location=(0,0,-.005))
    floor=bpy.context.object
    deck=bpy.data.materials.new('Deck')
    deck.diffuse_color=(.046,.041,.053,1)
    deck.use_nodes=True
    deck.node_tree.nodes.get("Principled BSDF").inputs[0].default_value=deck.diffuse_color
    deck.node_tree.nodes.get("Principled BSDF").inputs["Roughness"].default_value=1.0
    if whole or name in ("spore_cloud","floor_growth"):
        tree=deck.node_tree
        tex=tree.nodes.new("ShaderNodeTexCoord")
        brick=tree.nodes.new("ShaderNodeTexBrick")
        for key,val in {"Scale":.5,"Mortar Size":.004,"Color1":(.013,.011,.016,1),
                        "Color2":(.022,.021,.028,1),"Mortar":(.005,.004,.007,1),
                        "Brick Width":.86,"Row Height":.56}.items():
            brick.inputs[key].default_value=val
        tree.links.new(tex.outputs["Object"],brick.inputs[0])
        tree.links.new(brick.outputs[0],tree.nodes.get("Principled BSDF").inputs[0])
    deck.node_tree.nodes.get("Principled BSDF").inputs["Specular IOR Level"].default_value=.08
    floor.data.materials.append(deck)
    for p,color,w in [((4,3,6),(1,.79,.6),580),((-3,-4,4),(.58,.75,1),490)]:
        bpy.ops.object.light_add(type='AREA',location=p)
        lamp=bpy.context.object
        lamp.rotation_euler=(-V(p)).to_track_quat('-Z','Y').to_euler()
        lamp.data.energy=w*(2 if whole else 1)
        lamp.data.color=color
        lamp.data.size=5
    bpy.ops.object.camera_add()
    cam=scene.camera=bpy.context.object
    cam.data.angle= tau/8
    bpy.context.view_layer.update()
    corners=[o.matrix_world@V(p) for o in objects for p in o.bound_box]
    low,high=[V([f(p[i] for p in corners) for i in range(3)]) for f in (min,max)]
    center=(low+high)*.5 if not whole else V((0,0,.55))
    for game in (True,False):
        delta=V((0,9,17)) if game else (V((.042,1,1.04)).normalized()*16.9 if whole else V((.42,1,.56)).normalized()*max(high-low)*2.06)
        cam.location=center+delta
        cam.rotation_euler=(-delta).to_track_quat('-Z','Y').to_euler()
        scene.render.resolution_x,scene.render.resolution_y=(1280,800) if whole else ((320,200) if game else (600,520))
        if game and not whole:
            cam.data.angle=2*__import__('math').atan(.4*.414214)
        else:
            cam.data.angle=1.17 if game else tau/8
        scene.render.filepath=str(preview/(name+('_game' if game else '_close')+'.png'))
        bpy.ops.render.render(write_still=True)

def clear():
    for obj in list(scene.objects):
        bpy.data.objects.remove(obj,do_unlink=True)

def preview_mist(obj):
    """Static sample of the shader at time zero for the Cycles previews only."""
    import numpy as np
    y,x=np.mgrid[:384,:384]/384-.5
    def noise(scale):
        X,Y=x*scale,y*scale
        i,j=np.floor(X),np.floor(Y)
        def hashed(u,v):
            a,b,c=(u*.1031)%1,(v*.1030)%1,(u*.0973)%1
            d=a*(b+33.33)+b*(c+33.33)+c*(a+33.33)
            return ((a+b+2*d)*(c+d))%1
        u,v=X-i,Y-j
        u,v=u*u*(3-2*u),v*v*(3-2*v)
        return ((1-u)*hashed(i,j)+u*hashed(i+1,j))*(1-v)+((1-u)*hashed(i,j+1)+u*hashed(i+1,j+1))*v
    def smooth(a,b,t):
        u=np.clip((t-a)/(b-a),0,1)
        return u*u*(3-2*u)
    billow=noise(6)
    f=.52*billow+.34*noise(12)+.14*noise(29)
    length=np.hypot(x,y)
    radius=length+.15*(.5-billow)+.055*(.5-f)
    edge=(1-smooth(.36,.465,radius))*(1-smooth(.455,.5,length))
    rim=smooth(.22,.36,radius)
    spores=0
    for i in range(8):
        phase=2.4*i+.28*sin(i*4)
        a=cos(phase)*(.11+.026*i)+.044*sin(phase*2)
        b=sin(phase)*(.11+.026*i)+.044*cos(phase*3)
        spores=np.maximum(spores,1-smooth(.004,.024+.013*(i%3)/2,np.hypot(x-a,y-b)))
    swell=smooth(.22,.77,f)
    alpha=edge*np.minimum(.72,.39+.19*swell+.12*rim+.25*spores)
    t=np.minimum(1,swell+.27*rim)
    rgb=[((a+(b-a)*t)*(1-spores)+c*spores)**2.2 for a,b,c in
         [(.154,.331,.064),(.133,.333,.054),(.139,.198,.048)]]
    rgba=np.stack(rgb+[alpha],2)
    img=bpy.data.images.new('Mist',384,384,alpha=True,float_buffer=True)
    img.pixels.foreach_set(rgba.astype('f').ravel())
    mat=bpy.data.materials.new('Fog')
    mat.use_nodes=True
    tree=mat.node_tree
    tex=tree.nodes.new('ShaderNodeTexImage')
    tex.image=img
    shader=tree.nodes.get('Principled BSDF')
    shader.inputs[0].default_value=(0,0,0,1)
    shader.inputs["Specular IOR Level"].default_value=0
    shader.inputs["Emission Strength"].default_value=1
    tree.links.new(tex.outputs[0],shader.inputs["Emission Color"])
    tree.links.new(tex.outputs[1],shader.inputs['Alpha'])
    obj.data.materials[0]=mat
    obj.location.z=.31
    obj.visible_shadow=False

def lineup():
    clear()
    mat=bpy.data.materials.new('Mycelium')
    paint(mat,'mat')
    # Order follows the asset manifest. Keep the walls behind the walkers.
    placement=[(1.3,2.53,.36),(-1.23,2.64,-.43),(-4.27,.18,.37),
               (4.36,2.4,-.3),(1.46,-3.15,0),(-4.15,2.82,0),
               (-2.15,-3.14,-.12),(4.36,-2.65,.1),(1.53,-.1,-.15),
               (-4.9,-3.12,-.32),(-1.46,-.08,.17),(4.36,.05,0)]
    for idx,(name,(x,y,angle)) in enumerate(zip(names,placement)):
        random.seed(idx+72)
        before=set(scene.objects)
        getattr(shapes,name)(k,join)
        for obj in set(scene.objects)-before:
            if not obj.parent:
                obj.location+=V((x,y,0))
                obj.rotation_euler.z=angle
            if name=='spore_cloud':
                preview_mist(obj)
            if name=='floor_growth':
                obj.data.materials[0]=mat
    render('set',list(scene.objects),True)

def main():
    global atlas
    args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name in args or names:
        if name=='set':
            atlas=bpy.data.materials.new('Salvage')
            paint(atlas)
            lineup()
            continue
        clear()
        atlas=bpy.data.materials.new('Salvage')
        objects=build(name)
        paint(atlas,'mat' if name=='floor_growth' else 'salvage')
        if name=='spore_cloud':
            preview_mist(objects[0])
        render(name,objects)
    if not args:
        atlas=bpy.data.materials.new('Salvage')
        paint(atlas)
        lineup()

if __name__=="__main__":
    try:
        main()
    except Exception:
        traceback.print_exc()
        sys.stdout.flush()
        os._exit(1)
    sys.stdout.flush(); os._exit(0)
