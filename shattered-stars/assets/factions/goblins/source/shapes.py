"""Rigid pieces in Blender coordinates. +Y is forward."""
import bmesh,random
from math import cos,sin,tau
from mathutils import Vector as V

def tools(k):
    def box(p,size,m,b=.012,axis='Y',angle=0,top=(1,1)):
        k.box(p,size,m,b,tilt=(axis,angle),top=top,segments=1)
    def egg(p,r,m,d=0,tilt=0):
        k.ball(p,r,m,('Y',tilt),d)
    def rod(a,b,r,m,n=8):
        k.tube([a,b],r,m,n)
    return box,egg,rod

def strand(k,pts,radii,m,n=6):
    bm=bmesh.new()
    path=list(map(V,pts))
    last=None
    for i,p in enumerate(path):
        tangent=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        if not i:
            u=tangent.orthogonal().normalized()
        v=tangent.cross(u).normalized()
        u=v.cross(tangent)
        ring=[bm.verts.new(p+radii[i]*(u*cos(tau*j/n)+v*sin(tau*j/n))) for j in range(n)]
        if last:
            for j in range(n):
                bm.faces.new([last[j-1],last[j],ring[j],ring[j-1]])
        else:
            bm.faces.new(ring[::-1])
        last=ring
    bm.faces.new(last)
    if m=='stem':
        # Keep the grain parallel to the stalk even as the tube bends.
        if not hasattr(k,'polar'):
            k.polar={}
        start=len(k.parts[m].verts) if m in k.parts else 0
        for i in range(len(path)):
            for j in range(n):
                k.polar.setdefault(m,{})[start+i*n+j]=(1.8*j/(n-1)-.9,1.8*i/(len(path)-1)-.9)
    k.add(bm,m,smooth=75)

def face(k):
    box,egg,rod=tools(k)
    egg((0,0,.05),(.254,.216,.224),'skin',2)
    egg((0,.132,-.067),(.176,.161,.098),'skin',1)
    egg((0,.228,.047),(.066,.092,.133),'skin',1)
    egg((0,.304,-.012),(.078,.09,.063),'skin',1)
    for s in (-1,1):
        egg((s*.122,.161,.132),(.14,.079,.057),'skin',1,-s*.4)
        egg((s*.153,.14,-.002),(.082,.083,.064),'skin',1)
    k.melt('skin',.012,930,.006)
    egg((0,.266,-.069),(.151,.044,.022),'hide',1)
    for s in (-1,1):
        egg((s*.112,.211,.069),(.073,.032,.049),'hide',1)
        egg((s*.111,.233,.074),(.052,.024,.024),'brass',1,-s*.25)
        egg((s*.105,.255,.076),(.009,.008,.021),'iron')
        egg((s*.047,.369,-.029),(.019,.01,.013),'hide')
        strand(k,[(s*.114,.27,-.114),(s*.134,.315,-.055),(s*.14,.322,.008)],[.034,.022,.002],'bone')
        # Folded leaf ear with recessed, rust-pink concha.
        outline=[(.17,.006,.132),(.36,-.02,.185),(.634,-.127,.303),(.43,-.012,.038),(.314,.041,-.041),(.188,.066,-.04)]
        for m in ('skin','ear'):
            bm=bmesh.new()
            def vert(x,y,z):
                return bm.verts.new((x*s,y,z))
            outer=[vert(*p) for p in outline]
            inner=[vert(.32+(x-.32)*.77,y+.044,.094+(z-.094)*.69) for x,y,z in outline]
            center=vert(.305,.009 if m=='ear' else -.092,.083)
            for i in range(6):
                if m=='skin':
                    bm.faces.new([outer[i-1],outer[i],inner[i],inner[i-1]])
                    bm.faces.new([outer[i],outer[i-1],center])
                else:
                    bm.faces.new([inner[i-1],inner[i],center])
            if s<0:
                bmesh.ops.reverse_faces(bm,faces=bm.faces[:])
            k.add_flat(bm,m)
    k.tube([(.339+.046*cos(i*tau/9),.044,.046*sin(i*tau/9)-.02) for i in range(9)],.01,'brass',5,True)

def walker(k,join,big):
    box,egg,rod=tools(k)
    egg((0,0,0),(.248,.19,.16),'rag',1)
    k.lathe((0,0,0),[(.247,0),(.244,.099)],'hide',10,squash=.81)
    box((0,.2,.058),(.143,.04,.093),'brass')
    hips=join('Hips',None,(0,0,.5))
    for s,prefix in [(-1,'L'),(1,'R')]:
        strand(k,[(0,0,.04),(s*.04,.056,-.08),(s*.055,.1,-.246)],[.106,.129,.084],'rag',9)
        thigh=join(prefix+'Thigh',hips,(s*.139,0,0))
        strand(k,[(0,0,.035),(0,-.02,-.114),(-s*.018,-.06,-.206)],[.086,.078,.062],'skin',8)
        box((0,-.017,-.203),(.178,.30,.094),'hide',.024,top=(.87,.8))
        box((0,.068,-.173),(.18,.131,.085),'steel')
        box((0,.052,-.044),(.151,.104,.173),'rust',.015,'X',-.22,(1.27,1))
        rod((0,-.046,-.147),(0,-.036,-.113),.091,'hide')
        join(prefix+'Shin',thigh,(s*.055,.1,-.25))
    egg((0,-.043,.231),(.304,.245,.317),'skin' if big else 'rag',2)
    for s in (-1,1):
        box((s*.134,.135,.217),(.083,.076,.435),'hide',.01,'Y',s*.43)
        box((s*.236,-.006,.066),(.126,.162,.159),'hide')
        box((s*.241,.075,.09),(.131,.035,.068),'rust')
    if not big:
        for i in range(3):
            box((0,.17,.142+i*.091),(.369+i*.049,.114,.133),'steel' if i!=1 else 'rust',.018,'Y',.07*(-1)**i)
            for s in (-1,1):
                egg((s*(.143+i*.024),.228,.142+i*.091),.022,'brass')
        box((0,-.231,.25),(.417,.154,.392),'rust',.032)
        for x in (-.132,0,.132):
            rod((x,-.31,.12),(x,-.31,.478),.058,'steel')
            rod((x,-.31,.39),(x,-.31,.445),.064,'brass')
    else:
        hump(k)
    torso=join('Torso',hips,(0,0,.069))
    face(k)
    if not big:
        k.lathe((0,-.012,0),[(.246,.134),(.259,.18),(.18,.28),(.092,.312)],'rust',12,squash=.91)
        k.lathe((0,-.012,0),[(.26,.133),(.27,.167)],'steel',12,squash=.92)
        for i in range(10):
            egg((.259*cos(i*tau/10),.236*sin(i*tau/10)-.012,.154),.021,'brass')
        box((0,-.01,.271),(.081,.366,.069),'steel',.017)
    join('Head',torso,(0,.302,.514))
    for s,suffix in [(-1,''),(1,'_001')]:
        egg((s*.055,0,-.133),(.133,.127,.207),'skin',1,-s*.32)
        k.lathe((s*.056,0,0),[(.183,-.049),(.186,.036),(.126,.116),(.051,.144)],'rust' if s<0 else 'steel',9)
        rod((s*.056,0,-.065),(s*.056,0,-.028),.192,'iron',9)
        if s<0:
            for i in range(3):
                strand(k,[(-.146,.09*(i-1),.064),(-.25,.13*(i-1),.208)],[.05,.004],'bone')
        if big:
            arm=join('UpperArm'+suffix,torso,(s*.283,0,.35))
            strand(k,[(0,0,.05),(0,0,-.1),(0,0,-.326)],[.101,.146,.087],'skin',9)
            rod((0,0,-.282),(0,0,-.217),.113,'hide')
            egg((0,.011,-.367),(.103,.126,.136),'ear',1)
            for i in range(-1,2):
                strand(k,[(0,.071*i,-.414),(-s*.038,.088*i,-.533),(-s*.124,.091*i,-.553)],[.044,.034,.002],'bone')
            join('Forearm'+suffix,arm,(s*.106,0,-.277))
        else:
            end=(.022 if s==1 else .296,.43 if s==1 else .621,-.125)
            strand(k,[(s*.1,0,-.248),(s*.114,.124,-.246),end],[.101,.11,.073],'skin',8)
            egg(end,.093,"hide",1)
            for i in range(3):
                egg((end[0],end[1]+.052*(i-1),end[2]+.048),(.081,.036,.067),"ear")
            join('Grip'+suffix,torso,(s*.283,0,.35))
    if not big:
        gun(k)
        join('Blunderbuss',torso,(.087,.437,.319))

def gun(k):
    box,egg,rod=tools(k)
    box((.178,-.074,0),(.164,.378,.164),'hide',.024)
    box((.109,.113,0),(.323,.341,.198),'steel',.021)
    box((.113,.112,.109),(.185,.278,.059),'rust')
    rod((0,.206,0),(0,.708,0),.091,'iron',10)
    for y in (.31,.404,.498):
        rod((0,y,0),(0,y+.046,0),.106,'brass',10)
    strand(k,[(0,.583,0),(0,.743,0),(0,.807,0)],[.094,.152,.152],'rust',10)
    rod((0,.806,0),(0,.812,0),.11,'iron',10)
    box((0,.769,.162),(.036,.062,.058),'steel',0)
    for i in range(3):
        rod((.268,.031+i*.08,-.082),(.268,.031+i*.08,.12),.038,'brass')

def grunt(k,join):
    walker(k,join,False)

def fungus(k,p,r,h,dx=0,dy=0,n=11,m='cap',stem=True,squash=1,form=None):
    """Continuous rings, with polar texture coordinates on both sides."""
    x,y,z=p
    c=V((x+dx,y+dy,z+h))
    form=form or ('funnel' if m=='moss' else 'dome')
    if stem:
        strand(k,[p,(x+dx*.39,y+dy*.39,z+h*.52),c],
               [r*.33,r*.18,r*.25],'stem',7)
    phase=random.random()*tau
    profiles={
        'dome':[(.94,.035),(1,.102),(.96,.19),(.77,.35),(.44,.49),(.17,.54)],
        'funnel':[(.94,.10),(1,.20),(.95,.31),(.74,.34),(.43,.21),(.16,.035)],
        'bell':[(.94,-.13),(1,.01),(.85,.44),(.64,.83),(.33,1.06),(.14,1.11)],
        'puff':[(.47,-.29),(.88,-.11),(1,.29),(.87,.72),(.54,.95),(.17,1.01)],
        'bracket':[(.94,-.05),(1,.008),(.96,.12),(.73,.25),(.32,.31),(.12,.29)]}
    profile=profiles[form]
    bracket=form=='bracket'
    def point(i,w,b):
        a=(i/n*(tau/2 if bracket else tau))
        t=w*(1+.042*sin(3*a+phase)+.017*cos(5*a+phase))
        return c+r*V((t*cos(a),squash*t*sin(a),b+w*(.054*sin(3*a+phase)+.084*cos(a+phase)+(.32*sin(a) if form=="funnel" else 0))))
    for top in (False,True):
        mat=('lip' if m=='moss' else 'cap') if top else 'gill'
        bm=bmesh.new()
        rings=profile if top else [(.16,-.19),(.57,profile[0][1]-.12),profile[0]]
        coords=[]
        size=n+int(bracket)
        for j,(w,b) in enumerate(rings):
            ring=[bm.verts.new(point(i,w,b)) for i in range(size)]
            rho=[.99,.93,.84,.68,.42,.16][j] if top else w
            for i in range(size):
                a=i*tau/n*(.5 if bracket else 1)+phase
                coords.append((rho*cos(a),rho*sin(a)))
            if j:
                for i in range(n):
                    t=(i+1)%size
                    bm.faces.new([prev[i],prev[t],ring[t],ring[i]])
            elif not top:
                bm.faces.new(ring[::-1])
            prev=ring
        if top:
            bm.faces.new(ring)
        for f in bm.faces:
            f.smooth=True
        if not hasattr(k,'polar'):
            k.polar={}
        start=len(k.parts[mat].verts) if mat in k.parts else 0
        k.polar.setdefault(mat,{}).update(enumerate(coords,start))
        k.add_flat(bm,mat)

def hump(k):
    k.ball((0,-.196,.404),(.409,.342,.372),'root',detail=1)
    for x,y,h,r,d,m in [(0,-.24,.61,.354,-.06,'cap'),(-.211,-.24,.39,.268,-.23,'moss'),
                        (.238,-.281,.334,.267,.225,'cap'),(.013,-.424,.206,.235,.026,'moss'),
                        (.199,-.118,.56,.153,.109,'cap')]:
        fungus(k,(x,y,.354),r,h,d,-.126,18 if r>.3 else 14,m)

def sporeback(k,join):
    walker(k,join,True)

def roots(k,p,r,count,height=1):
    for i in range(count):
        a=tau*i/count
        d=V((cos(a),sin(a),0))
        side=V((-sin(a),cos(a),0))
        reach=r*random.uniform(.62,1)
        w=random.uniform(.046,.094)*height
        path=[V(p)+d*reach*j/6+side*(.083*sin(1.7*j+2*i)*j/6)+V((0,0,w*(1-j/6)*.63)) for j in range(7)]
        strand(k,path,[w*q for q in (1.35,1,.87,.67,.52,.26,.025)],'root' if i%3 else 'stem',5)
        strand(k,[path[3],path[4]+side*.13,path[5]+side*.22],[w*.47,w*.25,.002],'root',5)

def ground(k,join,name,wall=False,flat=False):
    for mesh in k.parts.values():
        for v in mesh.verts:
            v.co.z=max(0,v.co.z)*(.41 if flat else 1)
            if wall:
                v.co.y=max(0,v.co.y)
                v.co.z*=.946
                v.co.x*=.92
    join(name)

def puffcap(k,join):
    box,egg,rod=tools(k)
    k.lathe((0,0,0),[(.591,0),(.594,.146),(.426,.223),(.371,.622)],'iron',10)
    for i in range(10):
        a=i*tau/10
        x,y=cos(a),sin(a)
        k.box((x*.43,y*.43,.294),(.13,.24,.29 if i%3 else .461),'steel' if i%3 else 'rust',.018,a,('Y',-.19),segments=1)
        rod((x*.451,y*.451,.364),(x*.525,y*.525,.364),.04,'brass',6)
        strand(k,[(0,0,.87),(.36*x,.36*y,.578),(.492*x,.514*y,.221),(.71*x,.69*y,.04),(.88*x,.87*y,.005)],[.181,.111,.071,.04,.003],'root',7)
    egg((0,0,.615),(.396,.421,.313),'moss',2)
    for i in range(5):
        a=i*2.4
        fungus(k,(.366*cos(a),.366*sin(a),.335),.162,.213,.14*cos(a),.14*sin(a),12)
    ground(k,join,'Stator')
    egg((0,0,-.102),(.449,.423,.387),'root',2)
    fungus(k,(0,-.175,0),.656,.135,n=32,stem=False)
    # Trumpet jaws with a recessed throat, paired fangs and tendons.
    for y,r,m in [(.31,.264,'stem'),(.445,.203,'root'),(.55,.19,'gill'),(.641,.226,'lip')]:
        strand(k,[(0,y-.126,0),(0,y,0)],[r*.82,r],m,14)
    rod((0,.635,0),(0,.649,0),.176,'gill',16)
    rod((0,.644,0),(0,.65,0),.116,'iron',16)
    for i in range(14):
        a=i*tau/14
        x,z=cos(a),sin(a)
        strand(k,[(x*.193,.63,z*.193),(x*.159,.709,z*.159),(x*.105,.734,z*.105)],[.036,.022,.002],'bone',5)
        strand(k,[(x*.346,.116,z*.29),(x*.225,.356,z*.218),(x*.186,.527,z*.186),(x*.225,.63,z*.225)],[.058,.031,.022,.011],'root',6)
    for s in (-1,1):
        strand(k,[(s*.32,.174,0),(s*.462,.35,-.113),(s*.424,.618,-.277),(s*.276,.68,-.21)],[.093,.058,.04,.002],'stem')
    for mesh in k.parts.values():
        for v in mesh.verts:
            if v.co.y > .26: v.co.y += .49*(v.co.y-.26)
    join('Head',None,(0,0,1.2))

def mushroom_cluster(k,join):
    roots(k,(0,0,0),.65,9)
    fungus(k,(-.05,0,0),.35,.61,-.099,-.05,22)
    fungus(k,(.13,.04,0),.26,.43,.144,.06,18,'moss')
    for i in range(5):
        a=i*2.4
        fungus(k,(-.12,.19,0),.087+.014*(i%3),.34+i*.074,
               .18*cos(a),.13+.13*sin(a),12,'moss' if i%2 else 'cap',form='bell')
    for i in range(3):
        fungus(k,(.29-i*.19,-.265-.092*sin(i),0),.12+i*.022,.145,0,0,13,'moss',form='puff')
    ground(k,join,'Orchard')

def wall_growth(k,join):
    # The two main veins share one foot and fork into opposite upper corners.
    def vein(points,w,m='root',depth=.045):
        path=[(x,depth+.014*sin(3*i),z) for i,(x,z) in enumerate(points)]
        strand(k,path,[w*(1-.94*(i/(len(path)-1))**1.44) for i in range(len(path))],m,6)
    trunk=[(-.37,0),(-.33,.28),(-.51,.56),(-.44,.84),(-.18,1.04),(.25,1.17),
           (.49,1.38),(.55,1.71),(.81,1.92),(1.14,2.03),(1.33,2.28),(1.49,2.42)]
    vein(trunk,.17)
    vein([(-.5,.52),(-.68,.92),(-.59,1.23),(-.76,1.53),(-1.09,1.68),(-1.28,1.99),(-1.51,2.14)],.128)
    vein([(-.2,1.03),(-.11,1.4),(-.34,1.8),(-.72,1.95),(-.89,2.22),(-1.23,2.44)],.105,'stem')
    vein([(.52,1.68),(.29,1.85),(.14,2.16),(-.23,2.36),(-.55,2.45)],.082)
    vein([(-.46,.81),(-.78,.75),(-1.17,.89),(-1.33,1.26),(-1.53,1.42)],.098)
    vein([(.17,1.14),(.49,1.01),(.93,1.16),(1.11,1.52),(1.49,1.72)],.09)
    vein([(.45,1.02),(.68,.82),(1.03,.74),(1.36,.46)],.059,'stem')
    vein([(-.31,.25),(-.03,.51),(.03,.86),(.37,1.23),(.77,1.49),(1.2,1.52)],.075,'stem',.112)
    vein([(-.62,1.19),(-.4,1.47),(-.51,1.88),(-.29,2.16),(-.26,2.43)],.06)
    for i,(x,z) in enumerate(trunk[2:-1]):
        d=(-1)**i
        vein([(x,z),(x+.14*d,z+.18),(x+.32*d,z+.21),(x+.42*d,z+.34)],.045,'root',.093)
    for i in range(6):
        d=(i-2.5)*.39
        path=[(-.39,.075,.31),(-.38+.16*d,.11,.106)]
        path+=[(-.38+d*t+.091*sin(t*6+i),.103+t*(1.07-.59*abs(d))+.07*sin(i+t*5),.018) for t in (.24,.46,.68,.9,1.13)]
        strand(k,path,[.078,.088,.065,.056,.041,.021,.004],'root' if i%3 else 'stem')
    for i,(x,z,r) in enumerate([(-.98,1.72,.49),(-.68,1.48,.36),(-1.08,1.27,.25),
             (.64,1.86,.52),(.94,1.62,.34),(.19,1.19,.44),(-.3,.91,.31),(-.57,.49,.23)]):
        fungus(k,(x,.013,z),r,0,n=13,m='cap' if i%3 else 'moss',stem=False,form='bracket')
    ground(k,join,'Shelves',True)

def floor_growth(k,join):
    import numpy as np
    from make_materials import colony
    # One surface carries both the raised runners and the torn wet margins.
    count=44
    y,x=np.mgrid[:count+1,:count+1]/count*3.1-1.55
    height=colony(x,-y)[2]
    height[np.hypot(x,y)>1.5]=0
    bm=bmesh.new()
    rows=[]
    for i in range(count+1):
        row=[bm.verts.new((x[i,j],y[i,j],height[i,j])) for j in range(count+1)]
        if i:
            for j in range(count):
                if np.hypot(x[i,j]+.035,y[i,j]-.035)<1.6:
                    bm.faces.new([rows[-1][j],rows[-1][j+1],row[j+1],row[j]]).smooth=True
        rows.append(row)
    bmesh.ops.delete(bm,geom=[v for v in bm.verts if not v.link_faces],context='VERTS')
    k.add_flat(bm,'root')
    obj=join('Mycelium')
    mesh=obj.data
    for loop in mesh.loops:
        x,y,z=mesh.vertices[loop.vertex_index].co
        mesh.uv_layers.active.data[loop.index].uv=(x/3.1+.5,y/3.1+.5)

def burst_conduit(k,join):
    box,egg,rod=tools(k)
    for s in (-1,1):
        def pipe(a,b,r,m):
            rod((s*a,0,.366),(s*b,0,.366),r,m,14)
        pipe(.35,1.36,.303,'steel')
        for x in (.4,1.12,1.31):
            pipe(x-.044,x+.044,.347,'rust')
        pipe(1.35,1.366,.247,'iron')
        box((s*1.123,0,.084),(.186,.741,.168),'iron')
        for i in range(9):
            a=i*tau/9
            y,z=cos(a),sin(a)
            rod((s*1.34,.289*y,.366+.289*z),(s*1.38,.289*y,.366+.289*z),.031,'brass',6)
            if z>-.46:
                strand(k,[(s*.446,y*.26,.366+z*.26),(s*.284,y*.324,.366+z*.324),
                         (s*random.uniform(.211,.45),y*.683,.366+z*.68)],[.113,.122,.008],'steel',4)
    egg((0,0,.346),(.506,.408,.349),'root',2)
    roots(k,(0,0,0),.927,8)
    for i in range(7):
        a=i*2.4
        fungus(k,(.146*cos(a),.166*sin(a),.442),.267-.019*i,.688-.068*i,.183*cos(a),.321*sin(a),13,'cap' if i%2 else 'moss')
    ground(k,join,'Rupture')

def overgrown_terminal(k,join):
    box,egg,rod=tools(k)
    box((0,0,.08),(.973,.753,.16),'iron',.039)
    box((0,-.071,.59),(.779,.519,.981),'steel',.036,top=(.84,.87))
    for i in range(6):
        box((0,.191,.241+.069*i),(.581,.043,.044),'iron',.006)
    box((0,.206,.818),(1.046,.627,.194),'rust',.048,'X',-.196)
    for i in range(3):
        for j in range(8):
            box((.318-.092*j,.223+.092*i,.940-.019*i),(.081,.077,.036),'rag' if j<6 else 'brass',.003,'X',-.196)
    box((0,-.113,1.229),(1.079,.556,.839),'steel',.063,'X',.32)
    for y,z,w,h,m in [(.164,1.321,.942,.698,'iron'),(.194,1.334,.801,.574,'glass')]:
        box((0,y,z),(w,.09,h),m,.032,'X',.32)
    for i in range(6):
        x=-.461+.067*i
        strand(k,[(x,-.05,1.572),(x,.064,1.671),(x+.041,.197,1.463),(x-.097+.105*sin(i),.352,1.056),
                  (x-.196,.493,.838),(x-.187+.137*cos(i*2),.348,.431),(x-.25+.112*sin(i),.39,.051),(x-.338+.134*sin(i),.72+.165*cos(i),.002)],
               [.066,.088,.073,.078,.057,.041,.031,.002],'root' if i%2 else 'stem')
    for i in range(5):
        fungus(k,(-.411,.151,1.401-.21*i),.262-.017*i,.204,-.12*cos(i),.144,14)
    ground(k,join,'Console')

def scrap_barricade(k,join):
    box,egg,rod=tools(k)
    for y,z in [(-.126,.234),(-.141,.692)]:
        rod((-1.223,y,z),(1.241,y,z),.111,'iron',10)
        for x in (-1.16,-.753,.226,1.114):
            rod((x,y,z),(x+.076,y,z),.136,'brass')
    for i,m in enumerate(['steel','rust','rag','rust','steel']):
        x=(i-2)*.464
        a=(.17,-.138,.03,.134,-.109)[i]
        y=.134*(i%2)
        h=[.817,.979,.898,.918,.724][i]
        box((x,y,h/2),(.536,.135,h),m,.031,'Y',a,(.897,1))
        for t in (-1,1):
            box((x+t*.179,y+.076,h/2-t*.179*a),(.042,.052,h*.891),'iron',.007,'Y',a)
            for u in (-1,1):
                rod((x+t*.182+u*a*.29,y+.082,h/2+u*.29),(x+t*.182+u*a*.29,y+.124,h/2+u*.29),.036,'brass',6)
    for s in (-1,1):
        box((s*.864,-.02,.074),(.196,.776,.148),'iron')
        strand(k,[(s*.758,.091,.551),(s*.819,.124,.911),(s*1.012,.122,1.152)],[.106,.072,.004],'bone')
        a=(s*.293,.266,.212)
        b=(-s*.293,.266,.797)
        rod(a,b,.046,'bone')
        for p in (a,b):
            for t in (-1,1):
                egg((p[0]+.041*t,p[1],p[2]+t*s*.041),.072,'bone')
    ground(k,join,'Scrap')

def hose(k,path,r,m,n):
    points=list(map(V,path))
    curve=[points[0]]
    for a,b,c in zip(points,points[1:],points[2:]):
        start=b.lerp(a,.35)
        end=b.lerp(c,.35)
        for t in (0,.33,.67,1):
            curve.append(start.lerp(b,t).lerp(b.lerp(end,t),t))
    strand(k,curve+[points[-1]],[r]*(len(curve)+1),m,n)

def spore_still(k,join):
    box,egg,rod=tools(k)
    for x,y,h,r in [(-.572,-.226,1.702,.322),(.085,-.394,1.239,.254)]:
        k.lathe((x,y,0),[(r*.83,0),(r,.13),(r,h-.296),(r*.91,h-.19),(r*.51,h-.097),(r*.43,h)],'rust',14)
        for z in (.111,.43,h-.434,h-.079):
            rod((x,y,z),(x,y,z+.076),r*(1.062 if z<h-.083 else .593),'steel',14)
        hose(k,[(x,y,h),(x,y,h+.156),(x+.222,y,h+.251),(.604,y,h+.103),(.641+.38*y,.186,1.02),(.51+.47*y,.33,.707)],.052,'brass',8)
        rod((x,y+r*.8,h-.527),(x,y+r+.114,h-.527),.14,'iron',12)
        rod((x,y+r+.11,h-.527),(x,y+r+.12,h-.527),.115,'bone',12)
        rod((x,y+r+.123,h-.527),(x+.057,y+r+.123,h-.449),.011,'hide',5)
    k.lathe((.321,.32,0),[(.313,0),(.446,.124),(.506,.501),(.458,.626),(.492,.687),(.412,.687),(.397,.571)],'iron',18)
    rod((.321,.32,.59),(.321,.32,.642),.423,'moss',18)
    for i in range(18):
        t=random.uniform(.055,.351)
        egg((.321+t*cos(i*2.4),.32+t*sin(i*2.4),.63),random.uniform(.037,.094),'moss')
    for i in range(3):
        hose(k,[(-.54,.05,.959+i*.069),(-.67,.39,.827),(-.51,.697,.26),(-.217,.676,.167+i*.055),(.036,.58,.32)],.033,'brass',7)
        fungus(k,(-.593,.419,0),.166,.384-i*.077,.191*cos(i*2.4),.196*sin(i*2.4),12)
    ground(k,join,'Kettle')

def totem(k,join):
    box,egg,rod=tools(k)
    k.lathe((0,0,0),[(.498,0),(.438,.108),(.231,.214),(.223,.369)],'rust',10)
    rod((0,0,.12),(0,0,1.673),.125,'steel')
    for i in range(6):
        rod((0,0,.34+.129*i),(0,0,.424+.129*i),.157,'hide' if i%2 else 'brass')
    rod((-.816,0,1.118),(.816,0,1.322),.088,'rust')
    for s in (-1,1):
        strand(k,[(s*.577,0,1.221+s*.073),(s*.791,0,1.459),(s*.882,0,1.864)],[.126,.101,.004],'bone')
        for i in range(3):
            x=s*(.418+i*.096)
            z=.839-i*.106
            rod((x,0,z),(x,0,1.22+s*.077),.02,'hide',5)
            rod((x,0,z-.164),(x,0,z+.062),.046,'brass')
        rod((s*.301,0,1.61),(s*.454,0,1.61),.145,'rust',12)
    box((0,0,1.604),(.735,.514,.558),'steel',.069,top=(1.14,1))
    box((0,.24,1.662),(.685,.176,.21),'iron',.041)
    for s in (-1,1):
        rod((s*.171,.316,1.66),(s*.171,.363,1.66),.097,'brass',10)
        rod((s*.171,.361,1.66),(s*.171,.38,1.66),.069,'glass',10)
    for i in range(5):
        box((.188-.094*i,.267,1.421),(.058,.079,.17),'iron',.008)
    for i in range(6):
        fungus(k,(.114*cos(i*2.4),0,1.77 if i<3 else .104),.196,.272-.045*(i%3),.15*cos(i*2.4),.232*sin(i*2.4),14,'cap' if i%2 else 'moss')
    ground(k,join,'Effigy')

def spore_cloud(k,join):
    k.flat([(-1.5,-1.5),(1.5,-1.5),(1.5,1.5),(-1.5,1.5)],0,'moss')
    obj=join('Mist')
    mesh=obj.data
    for loop in mesh.loops:
        x,y,z=mesh.vertices[loop.vertex_index].co
        mesh.uv_layers.active.data[loop.index].uv=(x/3+.5,y/3+.5)
