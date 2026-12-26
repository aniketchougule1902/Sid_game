"""Meridian surface workshop v2: original, analytic, periodic 1K PBR materials.
Run: python assets/materials/bake.py [stone moss metal wood cloth crystal]
No source scans, downloaded images or stock material libraries.
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

P=Path(__file__).resolve().parent; N=1024; T=np.float32(2*np.pi)
Y,X=(np.indices((N,N),dtype='f')+.5)/N
def S(a,b,x):
    u=np.clip((x-a)/(b-a),0,1);return u*u*(3-2*u)
def M(a,b,t): return np.asarray(a,dtype='f')+(np.asarray(b,dtype='f')-np.asarray(a,dtype='f'))*t[...,None]
def add(c,s): return c+s[...,None]
class Surface:
    def __init__(self,seed):self.r=np.random.default_rng(seed)
    def n(self,k,j=None,x=X,y=Y):
        j=k if j is None else j; a=self.r.uniform(-1,1,(j,k)).astype('f')
        xx=(x%1)*k; yy=(y%1)*j; ix=xx.astype('i'); iy=yy.astype('i')
        u=xx-ix;v=yy-iy;u=u*u*(3-2*u);v=v*v*(3-2*v)
        return (((1-v)*((1-u)*a[iy%j,ix%k]+u*a[iy%j,(ix+1)%k])+v*((1-u)*a[(iy+1)%j,ix%k]+u*a[(iy+1)%j,(ix+1)%k]))).astype('f')
    def oct(self,fs,ws,x=X,y=Y):return sum(w*self.n(f,x=x,y=y) for f,w in zip(fs,ws))
    def flecks(self,num,lo,hi,stretch=1.0):
        # Deposit ellipsoidal grains using wrapping centered periodic distances.
        a=np.zeros((N,N),'f')
        for _ in range(num):
            cx,cy=self.r.uniform(0,N,2);r=self.r.uniform(lo,hi)
            hw=int(np.ceil(r*stretch))+1;hh=int(np.ceil(r))+1
            ix=np.arange(int(cx)-hw,int(cx)+hw+1);iy=np.arange(int(cy)-hh,int(cy)+hh+1)
            d=((ix[None,:]-cx)/(r*stretch))**2+((iy[:,None]-cy)/r)**2
            vals=np.clip(1-d,0,1)**.65*self.r.uniform(.4,1)
            ids=np.ix_(iy%N,ix%N);a[ids]=np.maximum(a[ids],vals)
        return a
    def vor(self,k,warp=.017,aspect=1):
        pts=self.r.uniform(0,1,(k,2))
        xx=(X+warp*self.n(9)+warp*.15*self.n(60))%1
        yy=(Y+warp*self.n(7)+warp*.18*self.n(43))%1
        tr=cKDTree(pts*np.array([aspect,1]),boxsize=[aspect,1])
        dist,idx=tr.query(np.stack((xx*aspect,yy),axis=-1),k=2)
        return (dist[...,1]-dist[...,0]).astype('f'),idx[...,0]
    def scratches(self,howmany=120):
        a=np.zeros_like(X)
        for _ in range(howmany):
            cx,cy=self.r.uniform(0,N,2);length=self.r.uniform(7,110);theta=self.r.uniform(-.45,.45)+self.r.choice([0,.3,1.45])
            dx=np.cos(theta);dy=np.sin(theta);w=self.r.uniform(.35,1.3)
            ix=np.arange(int(cx-abs(dx)*length)-2,int(cx+abs(dx)*length)+4);iy=np.arange(int(cy-abs(dy)*length)-2,int(cy+abs(dy)*length)+4)
            x=ix[None,:]-cx;y=iy[:,None]-cy
            along=(x*dx+y*dy)/length;across=np.abs(x*dy-y*dx)/w
            v=np.clip(1-across,0,1)*np.clip(1-along**4,0,1)*self.r.uniform(.45,1)
            ids=np.ix_(iy%N,ix%N);a[ids]=np.maximum(a[ids],v)
        return a
def save(stem,c,height,rough):
    # +Y OpenGL normal convention: UV goes up whereas PNG rows go down.
    dx=(np.roll(height,-1,1)-np.roll(height,1,1))*.5;dy=(np.roll(height,-1,0)-np.roll(height,1,0))*.5
    norm=np.stack((-dx,dy,np.ones_like(dx)),axis=-1);norm/=np.linalg.norm(norm,axis=-1,keepdims=True)
    for ch,im in [('albedo',c),('normal',(norm*.5+.5)*255),('roughness',rough*255)]:
        target=P/f'{stem}_{ch}.png'
        Image.fromarray(np.uint8(np.rint(np.clip(im,0,255)))).save(target,compress_level=6)
    print(stem,'baked',flush=True)

def stone():
    s=Surface(141);warp=s.oct([5,17,69,199],[.50,.31,.14,.05])
    x=(X+.004*warp+.0015*s.n(40))%1;y=(Y+.0035*s.n(17)+.001*s.n(92))%1
    rows=4; row=np.floor(y*rows).astype(int)%rows; v=(y*rows)%1
    shifts=np.array([.16,.68,.03,.48]); hcuts=np.array([[0,.28,.67,1],[0,.38,.70,1],[0,.31,.62,1],[0,.35,.74,1]])
    xx=(x+shifts[row])%1; col=(xx>hcuts[row,1]).astype(int)+(xx>hcuts[row,2]).astype(int)
    d=np.minimum(np.minimum(xx-hcuts[row,col],hcuts[row,col+1]-xx)*N,np.minimum(v,1-v)*N/rows)
    fracture,_=s.vor(24,.018); crack=(1-S(.0004,.0031,fracture))*S(-.25,.23,s.n(7))
    chisel=(.5+.5*np.cos(T*(11*X+61*Y+.7*s.n(8))))**7*S(-.05,.6,s.n(6))
    slate=s.oct([4,10,23,59,149,380],[.32,.30,.29,.24,.15,.09])
    scales=s.n(74)+.37*s.n(213); pits=s.flecks(9000,.4,2.9,1.22);shell=s.flecks(2800,.7,4,.65)
    dust=s.oct([21,65,163],[.5,.33,.2]);band=.5+.5*np.cos(T*(8*Y+2*X+.5*s.n(4)+.13*s.n(16)))
    salt=S(.36,.80,dust+.17*band); wet=S(.02,.64,s.n(5)+.32*s.n(16)+.28*(1-S(4,23,d)))
    moss=S(.0,.44,s.n(15)+.28*s.n(116))*(1-S(0,8,d))*wet
    ramp=S(.6,6.5,d+2.4*scales-s.flecks(2500,1,5)*3)
    blocks=np.array([[4,-9,1],[-5,8,-3],[7,1,-8],[-3,5,-5]])[row,col]
    rock=add(M([90,91,87],[155,145,124],S(-.56,.61,slate+.26*band)),blocks+slate*24+shell*13-pits*21-chisel*6-crack*22)
    rock=M(rock,[155,151,133],salt*.32);rock=M(rock,rock*np.array([.7,.76,.78]),wet*.7)
    mortar=add(M([43,47,45],[85,83,73],S(-.62,.65,dust)),s.n(388)*9)
    c=M(M(mortar,rock,ramp),[53,61,41],moss*.71)
    h=6*ramp+1.8*slate+shell*.95-pits*2.7-crack*3.8-chisel*.7+scales*.36
    save('stone',c,h,np.clip(.80+.045*slate+.075*(1-ramp)+.04*pits-.28*wet,.28,.98))

def moss():
    s=Surface(322);dist,idx=s.vor(38,.024,1.2); seam=1-S(.001,.010,dist); face=S(.001,.035,dist)
    r=s.oct([5,14,41,117,341],[.56,.32,.26,.18,.1]);stratum=.5+.5*np.sin(T*(17*Y-3*X+.52*s.n(8)))
    pockets=S(-.18,.31,s.n(4)+.55*s.n(13)+.24*s.n(44)+.19*seam)
    # Sparse overlapping cushions with short granular fronds, interleaved slate and lichen.
    pads=np.clip(s.n(53)+.47*s.n(129)+.18*s.n(370),-1,1)
    sprouts=s.flecks(19000,.5,2.3,.66);spores=s.flecks(2300,.9,4.2,1.30)
    leaf=S(-.64,.4,pads); patch=S(.10,.56,s.n(15)+.42*s.n(59))*(.5+.5*s.n(177))
    slate=add(M([49,59,60],[121,125,109],S(-.62,.63,r+.13*stratum)),r*17-seam*14+stratum*5)
    turf=add(M([42,51,29],[94,103,52],leaf),sprouts*35+pads*15+spores*7)
    c=M(slate,turf,pockets);c=M(c,[145,143,112],np.clip(patch*.48+spores*(1-pockets)*.4,0,1))
    h=2.5*face+1.5*r-seam*2.6+stratum*.45+pockets*(2.9+leaf*2.2+pads+sprouts*2.3)+.65*spores
    save('moss',c,h,.65+.24*pockets+.055*r+.07*patch)

def metal():
    s=Surface(484);b=s.oct([3,8,23,55,160],[.6,.3,.22,.12,.06]);pits=s.flecks(5600,.45,2.7);scr=s.scratches(260)
    oxide=S(-.01,.37,b+.18*s.n(92)+.15*pits);oxide_core=S(.2,.55,b+.18*s.n(65))
    draw=s.n(9,340);turn=(.5+.5*np.cos(T*(308*Y+.15*s.n(9,4))))**3
    bronze=M([100,76,49],[178,142,86],S(-.6,.62,-b+.25*draw))
    bronze=add(bronze,draw*8+turn*4-13*pits)
    patina=M([71,72,51],[51,94,76],oxide_core);patina=add(patina,s.n(121)*11+5*s.n(330))
    c=M(bronze,patina,oxide);c=M(c,[175,151,108],scr*.61)
    save('metal',c,oxide*(.72+.35*s.n(230))-2*pits-1.05*scr+.28*draw+.18*turn,.36+.39*oxide+.13*pits-.10*scr+.035*draw)

def wood():
    s=Surface(368);p=(X+.017*s.n(5,3)+.006*s.n(22,8))%1
    ring=np.zeros_like(X);dark=np.zeros_like(X);dev=np.zeros_like(X)
    for tx,ty,siz in [(.3,.37,.92),(.73,.69,.67),(.91,.09,.4)]:
        dx=(X-tx+.5)%1-.5;dy=(Y-ty+.5)%1-.5; rr=np.sqrt((dx*2.4)**2+(dy*.76)**2)
        f=np.exp(-((rr/(.085*siz))**2)); dev+=.10*dx/(abs(dx)+.02)*f
        ring+=f*(.5+.5*np.cos(T*rr*91/siz))**5;dark+=f**2
    x=(p+dev)%1;late=(.5+.5*np.cos(T*(35*x+.43*s.n(16,5))))**6
    fiber=s.n(261,17,x,Y);tube=S(.35,.77,s.n(310,32,x,Y)+.2*s.n(91,9));b=s.n(9,4)
    ray=S(.42,.82,s.n(49,159,x,Y))*(.5+.5*s.n(15,6))
    cracks=S(.60,.82,s.n(175,4,x,Y))*(.5+.5*s.n(7,21));water=S(-.12,.65,b+.4*s.n(21,8))
    c=add(M([68,48,34],[131,102,67],S(-.6,.64,.68*b+.36*s.n(70,8,x,Y))),fiber*11-late*22-ring*21-dark*11-tube*15+ray*17-cracks*26)
    c=M(c,c*np.array([.79,.82,.85]),.6*water)
    save('wood',c,fiber*.90-late*.97-ring*.9-dark*.3-tube*1.36+ray*.51-cracks*2.4,.69+.065*late+.07*tube-.20*water)

def cloth():
    s=Surface(701);u=(X*118+.09*s.n(13)+.035*s.n(71));v=(Y*106+.075*s.n(16)+.022*s.n(92))
    ui=u.astype(int); vi=v.astype(int);a=np.sin(np.pi*(u%1))**.68;b=np.sin(np.pi*(v%1))**.74
    weave=((ui+vi)%2)==0; h=np.where(weave,a*(.52+.48*b),b*(.52+.48*a))
    twist=np.where(weave,np.sin(T*(3*u+v)),np.sin(T*(3*v+u)))*.14
    fade=s.oct([4,15,54],[.67,.26,.13]);lint=s.flecks(7700,.45,1.65,.48); rub=S(.14,.64,fade)
    c=add(M([34,46,45],[71,79,66],S(-.55,.60,fade)),h*19+twist*10+lint*18+rub*8)
    save('cloth',c,h*1.63+twist*.72+lint*.65+.20*s.n(420),.82+.12*h-.07*rub+.02*s.n(180))

def crystal():
    s=Surface(927);d,i=s.vor(30,.023,.9);split=1-S(.0007,.011,d)
    grain=s.oct([3,10,40,132,320],[.7,.33,.16,.09,.05]);cleave=(.5+.5*np.cos(T*(7*X+10*Y+.61*grain)))**8
    inclusions=s.flecks(4000,.45,2.2,.66); c=M([30,59,63],[87,137,135],S(-.61,.65,grain))
    c=M(c,[163,182,160],np.clip(split*.42+cleave*.22+inclusions*.29,0,1))
    save('crystal',add(c,s.n(197)*4),-.95*split+.52*cleave+grain*.82+inclusions*.57,.26+.21*split+.07*cleave+.06*inclusions+.035*grain)
if __name__=='__main__':
    table={f.__name__:f for f in [stone,moss,metal,wood,cloth,crystal]}
    for name in sys.argv[1:] or table:table[name]()
