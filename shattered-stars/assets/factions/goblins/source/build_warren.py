"""timeout 300 blender -b --factory-startup -noaudio -P source/build_warren.py -- [names...]"""
import sys,os,json,random,traceback,math
from pathlib import Path
from math import cos,sin,tau
sys.path.insert(0,str(Path(__file__).resolve().parent))
import build_goblins as g
from build_goblins import bpy,root,scene,base,k,V
from shapes import strand,fungus,tools
box,egg,rod=tools(k)
floors='floor_dirt floor_patched floor_mycelium floor_bones floor_drain'.split()
walls='wall_scrap wall_overgrown wall_burrow wall_hides wall_lantern wall_diagonal corner_in corner_out gate'.split()
props='mushroom_farm brood_pit chief_throne hut cook_fire bone_pile'.split()
names=floors+walls+props
# Blender X,Y centres and horizontal extents, angle in Godot.
boxes={name:[(0,.6,2,.8)] for name in walls[:5]}
boxes.update(wall_diagonal=[(-.283,-.283,2.83,.8,-.7853982)],corner_in=[(.6,.6,.8,.8)],
    corner_out=[(0,.6,2,.8),(.6,0,.8,2)],gate=[(0,0,4,.5)],
    mushroom_farm=[(0,0,3.94,1.86)],brood_pit=[(0,0,2.63,2.63)],
    chief_throne=[(0,0,2.42,1.94)],hut=[(0,0,2.4,2.22)],cook_fire=[(0,0,1.64,1.64)])

def B(p,size,mat='iron',b=0,turn=0,tilt=None):
    k.box(p,size,mat,b,turn,tilt,segments=1)

def spike(a,b,r,mat='bone'):
    a,b=V(a),V(b)
    strand(k,[a,a.lerp(b,.56)+V((0,.042,0)),b],[r,.64*r,.005],mat,6)

def femur(a,b,r):
    rod(a,b,r,'bone',6)
    for p in (a,b):
        egg(p,(1.74*r,1.52*r,1.36*r),'bone')

def floor(name):
    if name=='floor_drain':
        B((0,0,-.28),(2,2,.035),'moss')
        for s in (-1,1):
            B((s*.914,0,-.153),(.172,2,.304),'iron',.014)
            B((0,s*.914,-.153),(1.67,.172,.304),'steel',.014)
            rod((-1,s*.43,-.18),(1,s*.43,-.18),.069,'root')
        for i in range(11):
            B((i*.154-.77,0,-.032),(.055,1.7,.064),'rust',.008)
        for y in (-.57,0,.57):
            B((0,y,-.068),(1.71,.074,.074),'steel')
        for i in range(10):
            egg((random.uniform(-.76,.76),random.uniform(-.78,.78),-.249),(.09,.11,.057),'moss')
        return
    B((0,0,-.047),(2,2,.094),'soil' if name!='floor_mycelium' else 'web')
    if name=='floor_patched':
        # Salvaged triangular hatch corner and two larger, sheared hull panels.
        panels=[
            ('rag',[(-.945,-.76),(-.68,-.94),(.21,-.87),(.09,.24),(-.85,.35)]),
            ('iron',[(.265,-.862),(.908,-.773),(.965,.681),(.713,.834),(.15,.71)]),
            ('rust',[(-.873,.41),(.082,.282),(.098,.77),(-.61,.93),(-.93,.786)])]
        for i,(mat,outline) in enumerate(panels):
            k.prism(outline,-.041,.009,mat,.008,segments=1)
            centre=sum((V(p) for p in outline),V((0,0)))/len(outline)
            for p in outline[::2]:
                x,y=V(p).lerp(centre,.173)
                egg((x,y,.011),(.032,.032,.014),'iron')
            # Uneven low drifts along selected seams, using the ground projection.
            for j in (0,2):
                a,b=V(outline[j]),V(outline[j+1])
                edge=(b-a).normalized()
                normal=V((-edge.y,edge.x))
                bm=g.bmesh.new()
                for t in range(13):
                    u=t/12
                    p=a.lerp(b,u)
                    spread=sin(math.pi*u)**.6
                    span=spread*(.08+.084*sin(6*u+i)**2+.05*cos(29*u))
                    strip=[bm.verts.new((*(p+normal*d),z)) for d,z in
                        [(-.062,.001),(.006,.011+.018*spread),(span+.009,.008)]]
                    if t:
                        for h in range(2):
                            bm.faces.new([last[h],strip[h],strip[h+1],last[h+1]]).smooth=True
                    last=strip
                k.add_flat(bm,'soil')
    elif name=='floor_mycelium':
        for i in range(19):
            x,y=random.uniform(-.88,.88),random.uniform(-.88,.88)
            egg((x,y,0),(.056,.036,.019),'soil' if i%3 else 'iron')
        for x,y in [(-.86,.72),(.82,-.79)]:
            B((x,y,-.011),(.225,.27,.024),'rust',.006,.1)
            egg((x,y,0),(.044,.044,.019),'iron')
    if name=='floor_bones':
        # Keep the original litter positions after removing the nineteen pebbles.
        for _ in range(38): random.random()
        for i in range(5):
            x,y=random.uniform(-.64,.64),random.uniform(-.62,.62)
            femur((x,y,.015),(x+.26*cos(i),y+.26*sin(i),.018),.024)
            rod((x-.13,y,.022),(x-.19,y+.079,.022),.028,'brass',6)
    if name=='floor_mycelium':
        for i in range(4):
            a=i*1.57+.27
            strand(k,[(.13*j*cos(a+.21*sin(j)),.13*j*sin(a+.21*sin(j)),.001) for j in range(8)],
                [.02,.026,.023,.018,.015,.011,.007,.002],'root',5)

def shell(hole=False):
    B((0,.476,1.26),(2,.552,2.52),'glass' if hole else 'iron')
    B((0,.598,2.521),(2,.796,.158),'iron',.017)
    for z in (.14,2.33):
        B((0,.882,z),(2,.232,.26),'rust',.019)
    for s in (-1,1):
        B((s*.928,.83,1.3),(.144,.34,2.6),'steel',.017)
        for z in (.42,1.96):
            B((s*.928,.863,z),(.144,.324,.102),'hide')
    B((0,.59,2.61),(1.44,.438,.055),'rust',.012,.034)

def wall(name):
    shell(name=='wall_burrow')
    if name=='wall_burrow':
        for s in (-1,1):
            B((s*.746,.86,1.21),(.25,.18,1.91),'steel',.019,0,('Y',-s*.072))
            for j in range(4):
                spike((s*.75,.964,.42+j*.42),(s*(.44+.096*sin(j)),1.02,.52+j*.44),.124,'rust')
        for i in range(6):
            spike((-.57+i*.22,.9,2.22),(-.48+i*.21,.966,1.91+.13*cos(i)),.113,'hide')
        for y,z in [(.87,.28),(.946,.17),(1.04,.077)]:
            B((0,y,z),(1.23,.19,.082),'iron',.012)
    elif name=='wall_overgrown':
        for i in range(4):
            x=i*.398-.591
            strand(k,[(x+.15*sin(i+j*1.33),.849+.072*cos(j),.13+.422*j) for j in range(7)],
                   [.113,.146,.128,.109,.086,.064,.021],'root',6)
        for i in range(4):
            fungus(k,((-.43,.24,-.29,.52)[i],.85,.62+.45*i),.368,0,n=8,m='cap' if i%2 else 'moss',stem=False,form='bracket')
    elif name=='wall_hides':
        rod((-.92,.96,2.12),(.92,.96,2.12),.059,'rust')
        for i in range(7):
            h=1.26+.24*sin(3.6*i)+.24*sin(i*.5)
            x=(i-3)*.222
            box((x,.915,2.07-h/2),(.245,.081,h),'hide' if i%3 else 'root',.009,'Y',.046*cos(i),(1.24,1))
            rod((x,.926,2),(x,.926,2.18),.046,'brass',5)
        for s in (-1,1):
            femur((s*.39,1.001,1.16),(-s*.39,1.019,1.88),.047)
            spike((s*.61,.82,2.42),(s*.79,.75,2.85),.086)
    else:
        for s in (-1,1):
            for z in (.731,1.698):
                B((s*.426,.818,z),(.788,.121,.91),'steel' if s<0 else 'rust',.021,0,('Y',.043*s))
            rod((s*.684,.963,.18),(s*.684,.963,2.31),.075,'rust')
            for z in (.56,1.74):
                rod((s*.684,.963,z),(s*.684,.963,z+.096),.089,'hide',6)
        if name=='wall_lantern':
            B((0,.937,1.51),(.66,.112,1.23),'iron',.032)
            k.lathe((0,1.126,1.26),[(.108,0),(.204,.12),(.173,.497),(.098,.62)],'lamp',9)
            for z in (1.319,1.793):
                rod((0,1.126,z),(0,1.126,z+.086),.215,'brass')
            for x in (-.098,.098):
                rod((x,1.299,1.32),(x,1.299,1.853),.019,'iron',5)
        else:
            for z,a in [(1.4,.54),(.88,-.26)]:
                B((0,.964,z),(1.66,.061,.18),'hide',.014,0,('Y',a))
                for s in (-1,1):
                    egg((s*.66,.996,z-s*.66*math.tan(a)),.044,'brass')

def corner(name):
    if name=='wall_diagonal':
        k.prism([(-1,1),(1,-1),(1,1)],-.052,0,'soil',0)
        e=1-.8*math.tan(math.pi/8)
        outline=[(-1,1),(-1.8,1),(-1.8,e),(e,-1.8),(1,-1.8),(1,-1)]
        k.prism(outline,0,2.46,'iron',0)
        k.prism(outline,2.46,2.6,'rust',0)
        for s in (-1,1):
            B((s*.46,-s*.46,1.25),(1.216,.082,2.26),'steel',.026,-tau/8)
            B((s*.46,-s*.46,1.23),(1.27,.14,.183),'hide',.013,-tau/8,('Y',s*.58))
        # Ribs pinned to bent straps across the bevel.
        for i in range(7):
            t=(i-3)*.253
            h=1.52+.31*cos(i*1.86)
            strand(k,[(t+.052,-t+.052,2.22),(t+.175,-t+.175,2.03),
                    (t+.196,-t+.196,h),(t+.114,-t+.114,h-.27)],
                    [.058,.075,.046,.004],'bone',6)
            rod((t+.051,-t+.051,2.19),(t+.084,-t+.084,2.24),.071,'brass',6)
        for z in (.25,2.27):
            B((.068,.068,z),(2.62,.12,.142),'rust',.018,-tau/8)
        for i in (-1,0,1):
            B((i*.914,-i*.914,1.28),(.145,.197,2.56),'rust',.018,-tau/8)
        return
    if name=='corner_in':
        B((.6,.6,1.3),(.8,.8,2.6),'iron')
    else:
        for x,y,w,d in [(0,.6,2,.8),(.6,-.4,.8,1.2)]:
            B((x,y,1.3),(w,d,2.6),'iron')
        for z in (.213,1.77,2.39):
            B((-.11,1,z),(1.74,.1,.174),'rust',.014)
            B((1,-.11,z),(.1,1.74,.174),'rust',.014)
        for i in range(3):
            z=.73+i*.365
            for x,y,a in [(-.027,1.012,0),(1.012,-.027,tau/4)]:
                B((x,y,z),(1.43,.059,.336),'hide' if i==1 else 'rust',.014,a,('Y',.093))
        for x in (-.58,.52):
            rod((x,1.057,.39),(x,1.057,2.241),.05,'brass',6)
            rod((1.057,x,.39),(1.057,x,2.241),.05,'brass',6)
    B((.63,.63,2.622),(.61,.61,.088),'rust',.019,.13)
    rod((.926,.926,0),(.926,.926,2.644),.123,'steel')
    for z in (.29,1.34,2.35):
        rod((.926,.926,z),(.926,.926,z+.109),.148,'hide')

def gate():
    B((0,0,2.456),(4,.69,.287),'iron',.032)
    for s in (-1,1):
        B((s*1.83,0,1.23),(.34,.8,2.46),'rust',.032)
        for z in (.212,1.82):
            B((s*1.83,0,z),(.34,.84,.169),'hide')
    finish('Frame')
    for s,n in [(-1,'LeafL'),(1,'LeafR')]:
        B((0,0,1.161),(1.641,.216,2.322),'rust',.022)
        for j in range(3):
            B((.015,0,.43+j*.718),(1.518,.268,.643),'steel' if j!=1 else 'hide',.02,0,('Y',.03*s))
        B((0,0,1.138),(1.744,.324,.166),'iron',.012,0,('Y',s*.638))
        for y in (-.189,.189):
            spike((s*.32,y,.69),(-s*.344,y,1.535),.135)
        finish(n,(s*.823,0,0))

def farm():
    for y in (-.451,.451):
        B((0,y,.24),(3.922,.898,.48),'iron',.043)
        B((0,y,.504),(3.83,.826,.126),'soil',.036)
        for s in (-1,1):
            B((s*1.899,y,.36),(.132,.89,.576),'rust',.017)
            rod((-1.98,y+s*.417,.575),(1.98,y+s*.417,.575),.066,'steel')
        for i in range(7):
            x=(i-3)*.529
            fungus(k,(x,y,.53),random.uniform(.21,.343),random.uniform(.34,.78),.062*cos(i),.078*sin(i),10,'cap' if i%3 else 'moss')
    for i in range(6):
        x=i*.695-1.73
        B((x,0,.317),(.126,1.94,.607),'rag',.015)
        for s in (-1,1):
            egg((x,s*.97,.412),.054,'brass')

def pit():
    k.lathe((0,0,0),[(1.238,0),(1.436,.164),(1.495,.61),(1.42,.766),(1.21,.782),(1.134,.342)],'iron',20)
    rod((0,0,.409),(0,0,.51),1.226,'moss',24)
    for i in range(18):
        a=tau*i/18
        x,y=cos(a),sin(a)
        B((x*1.37,y*1.37,.485),(.322,.424,.711),'rust' if i%3 else 'rag',.033,a,('Y',.164))
        egg((x*1.376,y*1.376,.853),.06,'brass')
        if i%3==1:
            strand(k,[(1.56*x,1.56*y,.02),(1.49*x,1.49*y,.62),(1.33*x,1.33*y,.926),(.87*x,.85*y,.481)],[.061,.104,.082,.042],'root')
    for i in range(7):
        x,y=.8*cos(2.4*i),.766*sin(2.4*i)
        h=random.uniform(.37,.82)
        k.lathe((x,y,.414),[(.171,0),(.229,h*.33),(.182,.77*h),(.099,h)],'stem' if i%2 else 'lip',10)
        for j in range(3):
            a=j*tau/3+i
            strand(k,[(x,y,.421),(x+.21*cos(a),y+.21*sin(a),.49+h*.28),(x+.074*cos(a),y+.074*sin(a),.42+h)],[.091,.065,.009],'root',5)
    for i in range(13):
        egg((random.uniform(-.55,.55),random.uniform(-.55,.55),.511),random.uniform(.052,.105),'moss')

def throne():
    # Turbine halo, torn pilot seat and paired jawbones above the armrests.
    B((0,0,.19),(2.55,2.016,.38),'iron',.077)
    B((0,.786,.376),(1.71,.46,.156),'steel',.035)
    B((0,-.113,.57),(1.69,1.42,.543),'rust',.083)
    B((0,.063,.885),(1.42,1.23,.293),'hide',.087)
    rod((0,-.938,1.689),(0,-.543,1.689),1.276,'iron',24)
    rod((0,-.55,1.689),(0,-.47,1.689),.883,'rust',18)
    for i in range(20):
        a=i*tau/20
        B((1.038*cos(a),-.494,1.689+1.038*sin(a)),(.503,.211,.19),'steel' if i%4 else 'brass',.02,0,('Y',-a+.23))
    B((0,-.357,1.632),(1.194,.313,1.716),'hide',.093,0,('X',.1))
    for s in (-1,1):
        B((s*.931,.06,.803),(.47,1.473,.965),'iron',.053)
        B((s*.931,.07,1.306),(.511,1.444,.157),'rust',.034)
        for j in range(4):
            B((s*.93,.806,.617+j*.153),(.336,.065,.067),'steel',.011)
        strand(k,[(s*.893,.57,1.296),(s*1.165,.324,1.843),(s*1.281,-.01,2.423),(s*.988,-.108,3.096)],[.184,.148,.086,.004],'bone',9)
        for z in (1.435,1.61):
            x=s*(.893+(z-1.296)*.5)
            rod((x,.56-(z-1.296)*.46,z),(x+s*.022,.53-(z-1.296)*.46,z+.062),.181,'brass')
        femur((s*.47,-.144,1.424),(-s*.473,-.194,2.072),.067)
        for i in range(3):
            fungus(k,(s*.933,-.533,1.49-i*.224),.214,.33,s*.292,.032,9,'moss' if i%2 else 'cap')
    egg((0,-.178,2.283),(.321,.202,.296),'bone',1)
    for s in (-1,1):
        egg((s*.113,-.012,2.318),(.082,.047,.089),'glass')
        spike((s*.231,-.152,2.31),(s*.523,-.131,2.717),.11)
    for x in (-.11,0,.11):
        spike((x,-.054,2.197),(x,-.014,1.98),.055)

def shelter():
    # Ribbed hull sections, short entrance and hide rain fly.
    k.lathe((0,0,0),[(1.314,1.204),(1.27,1.516),(.737,2.065),(.314,2.154)],'hide',12)
    for i in range(12):
        a=i*tau/12
        x,y=cos(a),sin(a)
        if i not in (2,3,4):
            B((x*1.065,y*1.065,.706),(.173,.623,1.412),'rust' if i%2 else 'rag',.024,a,('Y',-.113))
        strand(k,[(1.28*x,1.28*y,1.219),(1.308*x,1.308*y,1.55),(.723*x,.723*y,2.109),(.244*x,.244*y,2.201)],[.076,.083,.058,.031],'root',5)
        if i%3==1:
            B((x*.96,y*.96,1.867),(.736,.507,.077),'steel',.016,a,('Y',.715))
    B((0,.62,.606),(1.617,.13,1.212),'glass')
    for s in (-1,1):
        rod((s*.755,1,0),(s*.576,1,1.891),.093,'rust')
        spike((s*.593,1,1.557),(s*.393,1,2.203),.128)
        B((s*.795,.911,.708),(.579,.134,1.424),'hide',.023,0,('Y',-s*.18))
        for i in range(3):
            fungus(k,(s*.995,-.194,.544+i*.271),.211,.312,s*.244,.028,9)
    rod((-.928,1,1.391),(.928,1,1.391),.072,'brass')
    rod((0,0,2.142),(0,0,2.326),.318,'iron',10)
    rod((0,0,2.319),(0,0,2.334),.239,'glass',10)

def fire():
    rod((0,0,0),(0,0,.108),.813,'glass',14)
    for i in range(12):
        a=i*tau/12
        B((.741*cos(a),.741*sin(a),.124),(.273,.357,.248),'rust' if i%2 else 'iron',.036,a)
        egg((.397*cos(a),.394*sin(a),.14),(.142,.121,.098),'coal')
    for i in range(3):
        a=2.094*i+.53
        rod((.918*cos(a),.918*sin(a),.037),(-.113*cos(a),-.113*sin(a),1.753),.048,'rust')
    rod((0,0,1.147),(0,0,1.654),.035,'brass')
    for s in (-1,1):
        rod((s*.439,0,.866),(0,0,1.24),.029,'steel')
    k.lathe((0,0,.331),[(.296,0),(.51,.18),(.469,.461),(.501,.54),(.405,.54),(.388,.334)],'iron',16)
    rod((0,0,.714),(0,0,.795),.41,'moss',14)
    for i in range(9):
        egg((.31*cos(i*2.38),.262*sin(i*2.38),.799),.061,'lip')
    for i in range(7):
        spike((.586*cos(i),.586*sin(i),.135),(.46*cos(i),.46*sin(i),.389+.164*sin(i)) ,.073,'coal')

def rubble():
    for i in range(18):
        a=i*2.4
        d=.46*(1-i/20)
        x,y=d*cos(a),d*sin(a)
        z=.068+.017*i
        egg((x,y,z),(.189,.152,.118),'iron' if i%2 else 'soil',1)
        femur((x-.174*sin(i),y+.171*cos(i),z+.104),(x+.174*sin(i),y-.181*cos(i),z+.173),.041)
    for i in range(3):
        egg((.19*(i-1),.146*cos(i*3),.532),(.155,.13,.13),'bone',1)
        for s in (-1,1):
            egg((.19*(i-1)+s*.055,.115+.146*cos(i*3),.562),.042,'glass')

def panel_mapping(label):
    """Split broad surfaces along the UV repeats, leaving their profiles unchanged."""
    bm=g.bmesh.new()
    for mat in ('iron','rust','steel','glass'):
        source=k.parts.get(mat)
        if source is None:
            continue
        source.normal_update()
        for f in list(source.faces):
            n=f.normal
            c=f.calc_center_median()
            top=c.z>2.47 and n.z>.6
            back=n.y<-.56 or (label in ('Corner','Diagonal') and n.x<-.56)
            if label=='Wall' and c.y>.32: back=False
            if f.calc_area()<.052 or not (top or back):
                continue
            # The burrow's black backing faces into the room. Only reskin its reverse.
            points=[v.co.copy() for v in f.verts]
            source.faces.remove(f)
            chunks=[points]
            axes=(0,1) if top else (int(abs(n.x)>abs(n.y)),2)
            for axis in axes:
                lo,hi=min(p[axis] for p in points),max(p[axis] for p in points)
                for line in range(math.floor(lo)+1,math.ceil(hi)):
                    result=[]
                    for poly in chunks:
                        if min(p[axis] for p in poly)>=line-1e-5 or max(p[axis] for p in poly)<=line+1e-5:
                            result.append(poly)
                            continue
                        for sign in (-1,1):
                            piece=[]
                            for i,p in enumerate(poly):
                                q=poly[i-1]
                                if (p[axis]-line)*(q[axis]-line)<0:
                                    cut=p.lerp(q,(line-p[axis])/(q[axis]-p[axis]))
                                    cut[axis]=line
                                    piece.append(cut)
                                if sign*(p[axis]-line)>=0:
                                    piece.append(p)
                            result.append(piece)
                    chunks=result
            for poly in chunks:
                bm.faces.new([bm.verts.new(p) for p in poly])
    if bm.faces:
        k.add_flat(bm,'rag')
    else:
        bm.free()

def inset_uv(index,x,y):
    return ((576+128*(index%2)+45*x)/1024,(192-128*(index//2)+45*y)/1024)

def finish(label,pos=(0,0,0)):
    g.palette=['soil','web']+list(g.palette)[2:]
    panel=label in ('Wall','Diagonal','Corner','Frame')
    if panel:
        panel_mapping(label)
    special={}
    start=0
    for key,bm in k.parts.items():
        slot={'lamp':1,'coal':2,'rag':3 if current in ('hut','mushroom_farm') else 0}.get(key)
        if slot is not None:
            special.update(dict.fromkeys(range(start,start+len(bm.verts)),slot))
        start+=len(bm.verts)
    # Keep the loop order when feeding the shared projection helper.
    k.parts={('bone' if key in ('lamp','coal') else key):bm for key,bm in k.parts.items()}
    obj=g.join(label,None,pos)
    mesh=obj.data
    uv=mesh.uv_layers.active.data
    for face in mesh.polygons:
        n=face.normal
        for j in face.loop_indices:
            idx=mesh.loops[j].vertex_index
            p=mesh.vertices[idx].co
            q=uv[j].uv
            if idx in special:
                index=special[idx]
                if index==0 and panel:
                    a,b=(p.x,p.y) if n.z>.6 else (p[int(abs(n.x)>abs(n.y))],p.z)
                    # Mirrored metre repeats match at every cut.
                    x,y=[2*abs(v%2-1)-1 for v in (a,b)]
                    mesh.color_attributes.active_color.data[idx].color=(.52,.48,.51,1)
                elif index==1:
                    x=math.atan2(p.y-1.126,p.x)/math.pi
                    y=(p.z-1.57)/.32
                else:
                    x,y=[(v*4%1-.5)/.386 for v in q]
                q.xy=inset_uv(index,x,y)
            elif q.y>.75 and q.x<.5 and label in ('Tile','Diagonal'):
                q.xy=(.125+.25*int(q.x*4)+.095*p.x,.875+.095*p.y)
    return obj

def save(name):
    folder=root/name
    folder.mkdir(exist_ok=True)
    objects=list(scene.objects)
    g.export(objects,name)
    title=name.replace('_',' ').title()
    meta=dict(name=title,faction='goblins',type='prop' if name in props else 'structure',
        source='source/build_warren.py',made_by='GPT-6.3-Astra in Codex, Blender script',
        licence='original, made for this project',status='draft',
        notes='Slide LeafL and LeafR apart by 1.5 m and disable collision when open.' if name=='gate' else '')
    (folder/'asset.json').write_text(json.dumps(meta,indent=2)+'\n')
    text=f'''[gd_scene format=3]

[ext_resource type="PackedScene" path="{base}{name}/{name}.glb" id="model"]
[ext_resource type="Material" path="{base}materials/warren.tres" id="mat"]
'''
    shapes=''
    for i,(x,y,w,d,*angle) in enumerate(boxes.get(name,[])):
        text+=f'\n[sub_resource type="BoxShape3D" id="box{i}"]\nsize = Vector3({w}, 2, {d})\n'
        shapes+=f'\n[node name="Shape{i}" type="CollisionShape3D" parent="."]\nposition = Vector3({x}, 1, {-y})\nrotation = Vector3(0, {angle[0] if angle else 0}, 0)\nshape = SubResource("box{i}")\n'
    if shapes:
        text+=f'\n[node name="{title.replace(" ","")}" type="StaticBody3D"]\ncollision_mask = 0\n\n[node name="Model" parent="." instance=ExtResource("model")]\n'
    else:
        text+=f'\n[node name="{title.replace(" ","")}" instance=ExtResource("model")]\n'
    for obj in objects:
        text+=f'\n[node name="{obj.name}" parent="{"Model" if shapes else "."}"]\nmaterial_override = ExtResource("mat")\n'
    text+=shapes
    if shapes:
        text+='\n[editable path="Model"]\n'
    (folder/(name+'.tscn')).write_text(text)

def build(name):
    global current
    current=name
    g.clear()
    random.seed(name)
    if name in floors:
        floor(name)
        finish('Tile')
    elif name in walls[:5]:
        wall(name)
        finish('Wall')
    elif name in walls[5:8]:
        corner(name)
        finish('Diagonal' if name=='wall_diagonal' else 'Corner')
    elif name=='gate':
        gate()
    else:
        [farm,pit,throne,shelter,fire,rubble][props.index(name)]()
        finish('Scrap')
    save(name)

if __name__=='__main__':
    try:
        args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
        for name in args or names:
            build(name)
    except Exception:
        traceback.print_exc()
        sys.stdout.flush()
        os._exit(1)
    sys.stdout.flush(); os._exit(0)
