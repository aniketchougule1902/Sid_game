"""Bake the original, seamless, 512px materials for Memory Maze. No input images.
Authoring only: python bake.py (numpy, Pillow, scipy). Runtime reads the PNGs.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image
P=Path(__file__).resolve().parent
N=512
y,x=(np.indices((N,N))+.5)/N
TAU=2*np.pi
rng=np.random.default_rng(824115)
def noise(nx,ny=None,x=x,y=y):
    ny=nx if ny is None else ny
    a=rng.uniform(-1,1,(ny,nx)); xx=np.mod(x,1)*nx; yy=np.mod(y,1)*ny
    u=xx%1;v=yy%1;u=u*u*(3-2*u);v=v*v*(3-2*v)
    ix=xx.astype(int)%nx; iy=yy.astype(int)%ny
    return ((1-v)*((1-u)*a[iy,ix]+u*a[iy,(ix+1)%nx])+v*((1-u)*a[(iy+1)%ny,ix]+u*a[(iy+1)%ny,(ix+1)%nx]))
def fb(freqs,weights,xy=None):
    X,Y=(x,y) if xy is None else xy
    return sum(w*noise(f,None,X,Y) for f,w in zip(freqs,weights))
def smooth(a,b,z):
    u=np.clip((z-a)/(b-a),0,1);return u*u*(3-2*u)
def mix(a,b,t): return a+(b-a)*t[...,None]
def rgb(a): return np.array(a,dtype=float)
def add(c,s): return c+s[...,None]
def pores(thresh=.55):return smooth(thresh,1,noise(90)+.32*noise(203))
def cracks(k=24):
    pts=rng.uniform(0,1,(k,2)); xx=(x+.024*noise(9)+.004*noise(37))%1;yy=(y+.023*noise(8)+.003*noise(31))%1
    tree=cKDTree(pts,boxsize=1); out,_=tree.query(np.stack((xx,yy),axis=-1),k=2)
    return np.maximum(0,out[:,:,1]-out[:,:,0])
def bake(name,c,h,r):
    # Normal map uses UV-space +Y (OpenGL). PNG rows progress downward.
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5
    m=np.stack((-dx,dy,np.ones_like(h)),axis=-1);m/=np.linalg.norm(m,axis=-1)[:,:,None]
    for suff,values in [('albedo',c),('normal',(m*.5+.5)*255),('roughness',r*255)]:
        a=np.clip(np.rint(values),0,255).astype(np.uint8);Image.fromarray(a).save(P/f'{name}_{suff}.png',optimize=True)
# Limestone: large cut ashlar in alternating courses, bruised edges, bedding veins and calcite specks.
fine=fb([9,24,58,156,242],[.39,.4,.32,.19,.12]); macro=noise(4); chips=noise(51); pits=pores(.38)
xx=x+.0035*noise(13)+.0014*noise(72); yy=(y+.003*noise(15)+.0013*noise(71))%1
rows=4; cy=(yy*rows).astype(int);u=(xx*3+.5*(cy%2))%1; v=yy*rows%1
bd=np.minimum(np.minimum(u,1-u)*N/3,np.minimum(v,1-v)*N/rows)
edge=smooth(1,5.6,bd+1.5*chips)
cut=(1-smooth(.0014,.006,cracks(18)))*smooth(-.15,.28,noise(6))
strata=.5+.5*np.sin(TAU*(19*y+2*x+noise(4)*.75+.22*noise(21)))
coal=smooth(.56,.86,strata)*(.35+.65*smooth(-.3,.6,macro))
ii=np.floor(xx*3+.5*(cy%2)).astype(int)%3; block=rng.normal(0,8,(4,3))[cy,ii]
mineral=add(mix(rgb([101,99,87]),rgb([167,152,122]),smooth(-.55,.68,macro)),block+fine*32+strata*3-coal*8-pits*22-cut*28)
joint=add(rgb([68,66,57]),fine*25);stone=mix(joint,mineral,edge)
bake('stone',stone,edge*3.8+fine*1.28+strata*.2-pits*1.36-cut*1.9,.73+fine*.09+coal*.06+pits*.1+.08*(1-edge))
# Wild rock: angular intersecting fissures, layered slate, clumped olive moss and pale lichen.
rfd=cracks(52); cr=1-smooth(.001,.011,rfd); rgrain=fb([8,19,52,111,238],[.65,.43,.24,.17,.11]); lichen=smooth(.12,.46,noise(5)+.39*noise(21)+.18*noise(62))
rbase=add(mix(rgb([60,68,63]),rgb([121,122,102]),smooth(-.63,.65,rgrain)),noise(178)*9-cr*29)
fibers=noise(94)+.54*noise(210); moss=add(mix(rgb([43,56,34]),rgb([99,105,61]),smooth(-.6,.67,noise(19)+fibers*.45)),fibers*14)
mcover=smooth(-.23,.4,noise(4)+.44*noise(15)+.2*noise(72)+.19*cr)
rock=mix(rbase,moss,mcover); rock=mix(rock,add(rgb([133,135,106]),fibers*15),lichen*.26)
bake('moss',rock,rgrain*2.13-2.9*cr+mcover*(1.8+fibers*1.32),.76+.12*mcover+fibers*.06)
# Aged brass: tarnish in fingerprints of the casting, chased parallel lines, enamel-deep oxidation.
grain=noise(8,218); broad=fb([5,19,48],[.65,.35,.15]);pat=smooth(.12,.49,broad+.18*noise(90)); speck=pores(.58)
turned=np.sin(TAU*(177*y+.68*noise(6,3)))*.5+.5
brass=mix(rgb([115,86,47]),rgb([180,149,86]),smooth(-.72,.72,broad*-1+grain*.2))
patcol=add(mix(rgb([63,73,53]),rgb([62,101,83]),smooth(-.8,.6,noise(19))),noise(96)*9)
me=mix(add(brass,grain*10+turned*6-speck*17),patcol,pat)
scratch=(1-smooth(.0007,.0022,cracks(15)))*smooth(.0,.42,noise(7))
bake('metal',add(me,scratch*24),grain*.50+turned*.19+speck*.62+pat*.6-scratch*.75,.36+.31*pat+.11*speck+.065*grain)
# Oak quarter-sawn grain: irregular growth lines bend around inset pin knots. Continuous at repeat.
wx=x+.024*noise(4,3)+.010*noise(13,4); wy=y
knot=np.zeros_like(x); bend=np.zeros_like(x)
for kx,ky in [(.24,.26),(.76,.71)]:
    ax=(x-kx+.5)%1-.5;ay=(y-ky+.5)%1-.5
    rad=np.sqrt((ax*2.9)**2+(ay*.85)**2);field=np.exp(-np.minimum(90,rad**2/.005))
    bend+=field*np.sign(ax)*(.04+.05*np.cos(rad*25)); knot+=field*(.5+.5*np.sin(190*rad))
phase=TAU*(31*(wx+bend)+.41*noise(20,5));growth=(.5+.5*np.cos(phase))**4
wf=noise(141,10,wx,wy); ribbon=noise(39,5,wx,wy);pock=smooth(.58,.95,noise(190,39,wx,wy))
wood=add(mix(rgb([68,45,30]),rgb([122,87,52]),smooth(-.7,.75,ribbon+.45*noise(5))),wf*13-growth*22-knot*23-pock*29)
bake('wood',wood,wf*.63-growth*.81-pock*1.25-knot*.79,.66+.08*growth+.075*noise(4)+pock*.11)
# Expedition cloth: alternating warp/weft overpasses, spun fiber striations, wear and faded dye.
warp=100;weft=86;wx=x*warp+.075*noise(17);wy=y*weft+.064*noise(22)
a=np.sin(np.pi*(wx%1))**.8; b=np.sin(np.pi*(wy%1))**.8;over=(np.floor(wx).astype(int)+np.floor(wy).astype(int))%2
thread=np.where(over,a*(.56+.44*b),b*(.56+.44*a)); fibr=noise(207,99)
cloth=add(mix(rgb([39,46,45]),rgb([76,78,63]),smooth(-.7,.7,noise(6)+.26*noise(34))),thread*19+fibr*6)
bake('cloth',cloth,thread*.80+fibr*.3,.82+.08*thread+.035*fibr)
# Smoky mineral with inset parallel cleavage bands and pale mineral inclusions.
w=cracks(23);br=1-smooth(.001,.015,w);qi=fb([5,14,57,155],[.7,.32,.12,.06]); bands=(.5+.5*np.cos(TAU*(5*x+9*y+qi*.7)))**7
cx=mix(rgb([32,65,75]),rgb([89,147,151]),smooth(-.5,.53,qi));cx=mix(cx,rgb([174,199,178]),np.clip(br*.49+bands*.22,0,1))
bake('crystal',add(cx,noise(151)*4),-.65*br+bands*.31+qi*.55,.23+.17*br+.07*bands+.025*qi)
print('Baked',len(list(P.glob('*.png'))),'maps.')
