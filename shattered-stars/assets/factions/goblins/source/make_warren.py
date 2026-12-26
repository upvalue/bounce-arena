"""python3 source/make_warren.py. Reuse the salvage finishes on a separate sheet."""
import numpy as np
import make_materials as mm
from make_materials import m,clip

def build():
    maps={}
    write=m.write
    m.write=lambda name,data: maps.update({name[-1]:data})
    try:
        mm.generate()
    finally:
        m.write=write
    # Two soil fields, lamp and a blackened cut through the hull.
    fog,loam,grit,web=[m.noise(340+i,lo,hi,1.28) for i,(lo,hi) in enumerate(
        [(6,28),(21,85),(80,235),(13,56)])]
    for i in (0,1,13,15):
        q=np.s_[256*(i//4):256*(1+i//4),256*(i%4):256*(1+i%4)]
        u,v,g,w=[f[q] for f in (fog,loam,grit,web)]
        stones=clip((v+.24*g-.88)*6)
        fibres=np.exp(-abs(w+.11*v-.53)*18)
        cracks=np.exp(-abs(u+.2*v-.39)*32)
        col=m.mix(m.rgb('251f1c'),m.rgb('584536'),.64*u+.36*v)
        col=m.mix(col,m.rgb('686452'),stones*.45)
        height=.9*u+.68*v+.42*g+.64*stones-.51*cracks
        if i==0:
            # Compressed paths, off-axis heel marks and paired toe dents.
            y,x=np.mgrid[:256,:256]
            dx=x-126-18*np.sin(.028*y)-14*(u-.5)
            path=np.exp(-(dx/53)**2)
            wet=clip((.39-u+.34*(.5-w))*4)*(.4+.6*path)
            track=np.zeros_like(u)
            for a,b,turn in [(125,54,.27),(158,98,-.15),(103,151,.39),(117,197,-.07)]:
                X=(x-a)*np.cos(turn)-(y-b)*np.sin(turn)+1.8*(v-.5)
                Y=(x-a)*np.sin(turn)+(y-b)*np.cos(turn)+2*(w-.5)
                for cx,cy,rx,ry in [(0,4,5,6),(0,-3,7,4),(-4,-9,2,2.6),(0,-10,2,2.8),(4,-9,2,2.3)]:
                    track=np.maximum(track,clip(1.45-((X-cx)/rx)**2-((Y-cy)/ry)**2))
            col=m.mix(m.rgb('1c1917'),m.rgb('40342b'),.50*u+.19*v+.31*w)
            col*=(.98+.045*path-.23*wet-.25*track)[...,None]
            height=1.37*u+.76*w+.39*v+.18*g-.92*track-.48*wet
            cracks*=.23
            g=.5+.32*(g-.5)
        if i==1:
            threads=clip(fibres+.45*np.exp(-abs(v-.47)*24))
            col=m.mix(col,m.rgb('827558'),threads*.76)
            col=m.mix(col,m.rgb('41432c'),clip((u-.41)*2.6)*.65)
            height+=threads*.71
        elif i==13:
            col=m.mix(m.rgb('272d19'),m.rgb('636435'),.52*u+.48*v)
        elif i==15:
            col*=.24
        col*=(.77+.38*g+.18*v-.27*cracks)[...,None]
        dy,dx=np.gradient(height)
        normal=np.stack((-dx,dy,np.ones_like(dx)),2)
        surface=np.stack((.88+.12*v-.41*cracks,.69+.19*w-.23*(i==13),0*u),2)
        if i==0:
            surface[:,:,1]=.87-.33*wet-.09*path+.062*v
        for ch,data in zip('anm',[col,.5+.5*normal/np.linalg.norm(normal,axis=2,keepdims=True),surface]):
            maps[ch][q]=np.pad(data[24:-24,24:-24],((24,24),(24,24),(0,0)),mode='edge')
    # Split the old rag square into four padded 96 px swatches.
    # Leave the original cloth on the two props that still use it.
    q=np.s_[768:1024,512:768]
    fabric={ch:arr[q][32:224,32:224].reshape(96,2,96,2,3).mean((1,3)) for ch,arr in maps.items()}
    def inset(row,col,images):
        i,j=768+128*row,512+128*col
        for ch,img in images.items():
            maps[ch][i:i+128,j:j+128]=np.pad(img,((16,16),(16,16),(0,0)),mode='edge')
    inset(1,1,fabric)
    for index in range(3):
        row,col=divmod(index,2)
        rect=np.s_[128*row:128*row+96,128*col:128*col+96]
        a,b,c,d=[f[rect] for f in (fog,loam,grit,web)]
        y,x=np.mgrid[:96,:96]
        grain=clip(.28*a+.31*b+.26*c+.15*d)
        if index==0:
            oxide=clip((.32-d+.21*(.5-c))*4)
            colour=m.mix(m.rgb('202825'),m.rgb('49514a'),grain)
            colour=m.mix(colour,m.rgb('45372b'),oxide*.72)
            relief=.31*b+.23*c-.43*oxide
            rough=.63+.18*a
            metal=.48-.25*oxide
        elif index==1:
            soot=clip(.45+.7*np.cos(y*.073)+.84*(b-.5)+.48*(c-.5))
            colour=m.mix(m.rgb('34291e'),m.rgb('89613d'),clip(.25+.94*grain-.69*soot))
            relief=.24*c+.42*soot
            rough=.52+.29*soot
            metal=0*c
        else:
            ash=clip((grain-.49)*5)
            fissure=np.exp(-abs(b+.21*c-.57)*16)
            colour=m.mix(m.rgb('261f1a'),m.rgb('5d554a'),ash)
            colour=m.mix(colour,m.rgb('98542e'),fissure*(1-.65*ash))
            relief=1.12*ash-.69*fissure+.49*c
            rough=.79+.14*a
            metal=0*c
        dy,dx=np.gradient(relief)
        normal=np.stack((-dx,dy,np.ones_like(dx)),2)
        inset(row,col,dict(a=colour,n=.5+.5*normal/np.linalg.norm(normal,axis=2,keepdims=True),
                           m=np.stack((.77+.23*grain,rough,metal),2)))
    for ch,data in maps.items():
        write('warren_'+ch,data)

if __name__=='__main__':
    build()
