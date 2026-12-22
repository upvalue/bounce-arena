"""Generate the 4 by 4 salvage and fungus atlas with python3."""
from pathlib import Path
import sys
import numpy as np

root = Path(__file__).resolve().parents[1]
sys.path.insert(0,str(root.parents[2]/'art/hifi'))
import materials as m
m.OUT=str(root/'materials')
palette = dict(skin='9a934f', ear='a16e59', bone='a99361', hide='593f36',
               steel='505755', iron='393637', rust='454a45', brass='8c7048',
               cap='513437', lip='55502c', gill='563d49', stem='988463',
               root='503628', moss='747044', rag='41565a', glass='243333')

def clip(x):
    return np.clip(x,0,1)

def generate():
    y,x=np.mgrid[:256,:256]
    u,v=(x-128)/99,(y-128)/99
    r=np.hypot(u,v)
    angle=np.arctan2(v,u)
    maps=[np.zeros((1024,1024,3)) for _ in range(3)]
    fields=[m.noise(i,f,high,1.35) for i,(f,high) in enumerate(
        [(6,28),(20,86),(68,180),(180,420)])]
    rng=np.random.default_rng(94)
    for i,(mat,h) in enumerate(palette.items()):
        q=np.s_[256*(i//4):256*(i//4+1),256*(i%4):256*(i%4+1)]
        fog,patch,fine,dust=[f[q] for f in fields]
        metal=4<=i<=7
        dirt=clip((.32-fog)*1.8)
        relief=.26*fog+.105*patch+.034*fine+.011*dust
        base=m.rgb(h)*(.78+.31*fog+.12*patch+.036*fine+.012*dust)[...,None]
        if mat in ('cap','lip'):
            edge=clip((r+.12*(patch-.5)-.57)*2.8)
            base=m.mix(base,m.rgb('a18c79' if mat=='cap' else '948451'),edge*.81)
            stain=clip((.46-fog+.16*(patch-.5))*3)
            base=m.mix(base,m.rgb('2e2026'),stain*.74+.24*clip(1-r*2))
            warts=np.zeros_like(r)
            for a in (1.1,3.5,4.4,5.6):
                for j in range(7):
                    t=a+rng.normal(0,.14)
                    d=rng.uniform(.42,.79)
                    warts=np.maximum(warts,clip((rng.uniform(.02,.075)-np.hypot(
                        u-d*np.cos(t),v-d*np.sin(t)))*34))
            base=m.mix(base,m.rgb('baa582'),warts*.71)
            relief+=1.12*warts+.18*edge+.66*patch+.54*stain
            base*=.89+.19*patch[...,None]
        elif mat=='gill':
            ribs=(.5+.5*np.cos(angle*46+fog*3))**2*clip(r*3)
            base=m.mix(base,m.rgb('a78976'),ribs*.72)
            relief+=ribs*.86
        elif metal:
            streak=.69*patch[(y//5+31)%256,x]+.31*fine[y//7,x]
            rust=clip((.32-fog+.89*(.55-streak)+.26*(fine-.5))*5)
            rust*=1 if mat=='rust' else .63
            pits=clip((.36-patch+.36*(.5-fine))*6)
            dents=clip((.26-fog+.25*(.5-patch))*6)
            base=m.mix(base,m.rgb('482e21'),rust)
            base=m.mix(base,m.rgb('99502d'),rust*clip((fine-.45)*3)*.79)
            wear=clip((np.maximum(abs(u),abs(v))-.88+fine*.12)*10)
            wear*=clip(1.35-.92*patch-.46*pits)
            for _ in range(38):
                a,b=rng.uniform(20,235,2)
                line=y-b+(x-a)*rng.uniform(-1,1)
                wear=np.maximum(wear,clip(1-abs(line)*.68)*clip(1-abs(x-a)/29))
            base=m.mix(base,m.rgb('a49d85'),wear*.68)
            relief-=.48*rust+.29*wear+.52*pits+1.6*dents
            dirt=clip(dirt+.34*rust+.3*pits+.21*dents)
        elif mat=="root":
            vein=np.exp(-abs(fog+.24*patch-.55)*19)
            fibre=(.5+.5*np.sin(x*.31+fog*6+patch*2))**3
            base=m.mix(base,m.rgb("77715d"),.6*vein+.22*fibre)
            relief+=.68*vein+.32*fibre
        elif mat=="stem":
            fibre=(.5+.5*np.sin(x*.43+fog*5+patch*1.8))**3
            relief-=fibre*.55
            base*=(1-.29*fibre-.41*clip((v+.3)*.86))[...,None]
        elif mat=='skin':
            crease=np.exp(-abs(fog+.19*patch-.42)*26)
            scar=clip(1.6-abs(y-82-.37*x+patch*4)*.7)*clip(1-abs(x-106)/53)
            freckles=clip((fine+.46*patch-1.09)*6)
            t=clip(.13+.56*fog+.56*patch+.25*(fine-.5)-.52*crease-.31*freckles)
            base=m.mix(m.rgb('5b5a2e'),m.rgb('9a934f'),t)
            base=m.mix(base,m.rgb('c5a377'),scar*.62)
            relief+=.46*patch-.47*crease-.32*freckles+.56*scar
            dirt*=.4
        elif mat=='bone':
            cracks=np.exp(-abs(fog+.13*patch+.046*fine-.34)*58)
            dirt=clip(.49*cracks+clip((.37-fog)*2.3))
            relief=.43*relief-.51*cracks
            base=m.mix(base,m.rgb('50371c'),dirt)
        elif mat in ('rag','hide'):
            weave=np.sin(.91*x+.3*fog)*np.sin(.86*y+.4*patch)
            relief+=.13*weave+.52*patch
            base*=(1+.09*weave)[...,None]
            base=m.mix(base,m.rgb('291e17'),clip((.38-fog+.17*(.5-fine))*4)*.78)
        if mat not in ('cap','lip','gill'):
            base*=(1-.45*dirt+.28*(patch-.5)+.21*(fine-.5))[...,None]
            relief+=.46*patch+.26*fine+.048*dust
        wet=clip((.64-fog+.24*(patch-.5))*3) if mat in ('root','stem') else 0
        rough=(.35 if metal else .55)+.26*fog+.17*patch+.17*dirt-.41*wet
        dy,dx=np.gradient(relief)
        normal=np.stack((-dx,dy,np.ones_like(dx)),2)
        surface=np.stack((1-.47*dirt,rough,(.64 if metal else .02)*(1-dirt)),2)
        for dst,data in zip(maps,[base,.5+.5*normal/np.linalg.norm(normal,axis=2,keepdims=True),surface]):
            dst[q]=np.pad(data[24:-24,24:-24],((24,24),(24,24),(0,0)),mode='edge')
    for suffix,data in zip('anm',maps):
        m.write('salvage_'+suffix,data)

def colony(x,y):
    """Common height field for the low mesh and the branching wet skin."""
    sin,cos=np.sin,np.cos
    u=x+.11*sin(4*y+2*x)+.038*sin(9*y-3*x)
    v=y+.09*cos(4*x-y)+.055*sin(8*x+3*y)
    radius=np.hypot(u,v)
    # Runners grow in forks along the same ridges as the skin.
    vein=np.zeros_like(x)
    for i in range(5):
        a=1.22*i+.39
        along=u*cos(a)+v*sin(a)
        across=v*cos(a)-u*sin(a)
        d=across-.13*sin(5*along+i)-.07*sin(9*along-i)
        fork=np.minimum(abs(d),abs(d+.52*np.maximum(0,along-.35)))
        width=.012+.055*clip(1-along/1.5)
        vein=np.maximum(vein,np.exp(-(fork/width)**2)*clip(5*along))
    lobes=.52+.17*sin(8*u+3*v)+.17*cos(10*v-3*u)+.14*sin(15*u-7*v)
    mass=clip(1.55-radius*1.43+.74*(lobes-.5))
    height=.003+(.013+.035*lobes)*mass+.021*vein
    return mass,vein,height

def mycelium():
    x,y=(m.X-.5)*3.1,(m.Y-.5)*3.1
    mass,vein,height=colony(x,y)
    fog,patch,grain,web=[m.noise(81+i,lo,hi,1.4) for i,(lo,hi) in enumerate(
                         [(4,17),(14,51),(64,260),(8,32)])]
    fibre=np.exp(-abs(web+.11*patch+.039*grain-.57)*17)
    threads=np.exp(-abs(patch+.12*grain-.53)*18)
    edge=clip((1.51-np.hypot(x,y)+.24*(fog-.5))*6)*clip((1.51-np.maximum(abs(x),abs(y)))*16)
    coverage=mass+.46*(fog-.5)+.2*(patch-.5)+(.45*fibre+.19*threads)*clip(1.95-np.hypot(x,y))+vein
    alpha=clip((coverage*edge-.33)*12+.5)
    swell=clip((patch-.63)*4.6)**2
    hue=clip(1.75*web+.53*patch-.78)
    base=m.mix(m.rgb('473236'),m.rgb('555338'),hue)
    base=m.mix(base,m.rgb('897353'),.36*fibre+.24*threads+.52*vein+.29*swell)
    base*=(.59+.45*fog+.27*grain+.19*patch)[...,None]
    relief=height*130+2.7*swell+1.5*fibre+.7*threads+.51*grain+2.4*vein+1.3*patch
    dy,dx=np.gradient(relief)
    normal=np.stack((-dx,dy,np.ones_like(dx)),2)
    surface=np.stack((.62+.38*clip(coverage),.43+.3*patch-.19*vein-.13*swell,.025+0*x),2)
    m.write('mat_a',np.dstack((base*.75,alpha)))
    m.write('mat_n',.5+.5*normal/np.linalg.norm(normal,axis=2,keepdims=True))
    m.write('mat_m',surface)

if __name__=='__main__':
    generate()
    mycelium()
