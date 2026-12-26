"""Original Meridian observatory portal mesh. Dimensions in metres, Y up, face +Z.
Self-contained glTF 2.0 builder; authoring: python build_gate.py (numpy).
"""
from collections import defaultdict
from pathlib import Path
from math import sin,cos,pi
import numpy as np
import json, struct
T=2*pi
def V(x): return np.array(x,dtype=float)
def unit(v): return v/max(np.linalg.norm(v),1e-15)
mats=[
('stone-CarvedChalk',[.74,.65,.52,1],.02,.77),
('stone-HoneyKeystone',[.73,.59,.42,1],.02,.69),
('stone-ShadowBasalt',[.22,.26,.24,1],.04,.81),
('metal-SatinBronze',[.55,.39,.22,1],.82,.35),
('metal-PatinatedBronze',[.26,.30,.25,1],.65,.58),
('crystal-Skyglass',[.16,.39,.30,1],.18,.43),
]
parts=defaultdict(list)
def poly(mat,points,out,name):
    pts=[V(p) for p in points]
    for i in range(1,len(pts)-1):
        tri=[pts[0],pts[i],pts[i+1]]; normal=np.cross(tri[1]-tri[0],tri[2]-tri[0])
        if np.linalg.norm(normal)<1e-9:continue
        normal=unit(normal)
        if np.dot(normal,out)<0:tri[1],tri[2]=tri[2],tri[1];normal=-normal
        axis=int(np.argmax(np.abs(normal))); ua,va=[(2,1),(0,2),(0,1)][axis]
        for p in tri:
            # Bake large-scale stone deposit, waterline and shared contact shading. The
            # native material atlas supplies the small grain; do not bake a sun direction.
            x,y,z=map(float,p)
            grain=.5+.5*sin(9*x+2.2*y+1.8*sin(4*z+y))
            seep=.5+.5*cos(2.8*x+1.4*z+.33*sin(y*2))
            if mat<=2:
                q=.82+.10*grain+.06*seep-.12*max(0,1-y/.85)
                rgb=(q,min(1,q*(.97+.035*seep)),q*(.92+.05*grain))
            elif mat in (3,4):
                q=.77+.19*grain;rgb=(q*(.91+.08*seep),q,q*(.90+.09*grain))
            else:rgb=(.72+.24*grain,.84+.14*seep,.77+.19*grain)
            parts[name,mat].append(tuple(round(float(t),5) for t in (*p,*normal,p[ua]/1.25,p[va]/1.25,*rgb)))
def loft(name,mat,rings,center):
    for i in range(len(rings)-1):
        l,r=rings[i],rings[i+1]
        for j in range(len(l)):
            q=[l[j],l[(j+1)%len(l)],r[(j+1)%len(l)],r[j]];mid=np.mean(q,axis=0)
            area=np.cross(V(q[1])-q[0],V(q[-1])-q[0])
            # Rings run anticlockwise from X to Z. Default winding is inward.
            out=-area;poly(mat,q,out,name)
    poly(mat,rings[0],[0,-1,0],name);poly(mat,rings[-1],[0,1,0],name)
def block(name,mat,cx,cz,profile):
    # octagonal dressed rectangles with softly chamfered corners
    rings=[]
    for yy,w,d,r in profile:
        w/=2;d/=2
        rings.append([[cx+xx,yy,cz+zz] for xx,zz in [(w,d-r),(w-r,d),(-w+r,d),(-w,d-r),(-w,-d+r),(-w+r,-d),(w-r,-d),(w,-d+r)]])
    loft(name,mat,rings,[cx,0,cz])
def spindle(name,mat,cx,cz,profile,segments=40,flute=0):
    rings=[]
    for yy,rad in profile:
        ring=[]
        for j in range(segments):
            a=T*j/segments;r=rad*(1-flute*(.5+.5*cos(10*a))**1.7)
            ring.append([cx+r*cos(a),yy,cz+r*sin(a)])
        rings.append(ring)
    loft(name,mat,rings,[cx,0,cz])
SPR=3.75
def wedge(name,mat,a,b,inner,outer,dep,back,bevel=.035,sub=3):
    # Stepped/beveled 8-sided profile swept about arch. Compress tiny bevels to remain valid.
    be=min(bevel,(outer-inner)*.29,(dep-back)*.29);sec=[(inner+be,dep),(outer-be,dep),(outer,dep-be),(outer,back+be),(outer-be,back),(inner+be,back),(inner,back+be),(inner,dep-be)]
    rings=[]
    for angle in np.linspace(a,b,sub+1):rings.append([V([r*cos(angle),SPR+r*sin(angle),z]) for r,z in sec])
    for i in range(sub):
        ang=a+(b-a)*(i+.5)/sub
        for j in range(8):
            k=(j+1)%8;q=[rings[i][j],rings[i+1][j],rings[i+1][k],rings[i][k]]
            dr,dz=V(sec[k])-sec[j];out=[-dz*cos(ang),-dz*sin(ang),dr]
            poly(mat,q,out,name)
    for i,angle,sign in [(0,a,-1),(-1,b,1)]:
        poly(mat,rings[i],[-sin(angle)*sign,cos(angle)*sign,0],name)
def torus(name,mat,c,r,t,seg=24,cross=6):
    C=V(c)
    def p(u,v):return C+V([(r+t*cos(v))*cos(u),(r+t*cos(v))*sin(u),t*sin(v)])
    for i in range(seg):
        u=T*i/seg;v0=T*(i+1)/seg
        for j in range(cross):
            v=T*j/cross;v1=T*(j+1)/cross;q=[p(u,v),p(v0,v),p(v0,v1),p(u,v1)];a=(u+v0)/2;b=(v+v1)/2
            poly(mat,q,[cos(a)*cos(b),sin(a)*cos(b),sin(b)],name)
def gem(name,mat,center,r,dep,n=6):
    cx,cy,z=center; rings=[]
    for dz,rr in [(0,.79*r),(.37*dep,r),(dep,.40*r)]:rings.append([V([cx+rr*cos(T*i/n),cy+rr*sin(T*i/n),z+dz]) for i in range(n)])
    for q,p in zip(rings,rings[1:]):
        for i in range(n):
            k=(i+1)%n;mid=(q[i]+p[k])*.5;poly(mat,[q[i],q[k],p[k],p[i]],mid-V([cx,cy,z]),name)
    poly(mat,rings[-1],[0,0,1],name)
for side in (-1,1):
    sg='West' if side<0 else 'East';cx=side*1.67
    block(sg+' foot',2,cx,0,[(0,.92,.97,.075),(.055,.99,1.04,.075),(.18,.99,1.04,.075),(.245,.94,.98,.06)])
    block(sg+' footing',0,cx,0,[(.21,.86,.89,.045),(.255,.97,.99,.055),(.34,.97,.99,.055),(.39,.84,.85,.04),(.50,.81,.81,.035)])
    for i in range(6):
        yy=.49+i*.47;block(sg+' courses',i%3==1 and 1 or 0,cx,0,[(yy,.76,.67,.035),(yy+.025,.79,.70,.04),(yy+.435,.79,.70,.04),(yy+.46,.76,.67,.035)])
    for n,cz in enumerate([-.35,.35]):
        xx=cx-side*.23
        spindle(sg+' reeded jambs',0,xx,cz,[(.46,.153),(.56,.153),(.60,.138),(.68,.12),(2.2,.128),(3.21,.113),(3.29,.143),(3.34,.144)],40,.14)
        for yy in [.55,3.25]:spindle(sg+' bronze collars',3,xx,cz,[(yy,.139),(yy+.018,.155),(yy+.043,.155),(yy+.054,.144)],20)
    block(sg+' capital',0,cx,0,[(3.27,.81,.79,.05),(3.35,.88,.86,.067),(3.48,.91,.92,.065),(3.54,1.00,1.02,.055),(3.60,1.00,1.02,.055),(3.64,.95,.98,.055),(3.74,.94,.95,.05)])
    block(sg+' abacus inlay',3,cx,0,[(3.55,1.005,1.026,.053),(3.582,1.005,1.026,.053)])
    # Suspended brass eclipse and two pin rivets on each pier.
    torus(sg+' survey dial',4,[cx,2.03,.369],.16,.025,24,5)
    torus(sg+' survey bezel',3,[cx,2.03,.386],.103,.012,20,5)
    gem(sg+' survey lens',5,[cx,2.03,.389],.088,.047,7)
    for by in [1.75,2.31]:gem(sg+' dial fasteners',3,[cx,by,.358],.041,.032,6)
# Hand-set bronze cramps: forged dog-bone contour with drawn ends and square
# nail heads, bridging alternate masonry joints. Detailed on BOTH approaches.
def plate(name,mat,outline,z0,z1):
    lo=[V([x,y,z0]) for x,y in outline];hi=[V([x,y,z1]) for x,y in outline]
    center=np.mean(lo,axis=0)
    # outline is star-shaped about its centre, not necessarily convex.
    for i in range(len(lo)):
        j=(i+1)%len(lo); f=(lo[i]+lo[j])*.5-center
        poly(mat,[center+[0,0,z1-z0],hi[i],hi[j]],[0,0,1],name)
        poly(mat,[center,lo[j],lo[i]],[0,0,-1],name)
        poly(mat,[lo[i],hi[i],hi[j],lo[j]],f,name)
for direction in (-1,1):
    for side in (-1,1):
        mid=side*1.77
        for k in (1,3,5):
            h=.48+.47*k
            shape=[(-.07,-.155),(.07,-.15),(.036,-.078),(.032,.09),(.068,.15),(-.069,.155),(-.032,.078),(-.037,-.082)]
            plate('Lead-set masonry cramps',4,[(mid+x,h+y) for x,y in shape],*sorted((direction*.350,direction*.379)))
            for dy in (-.111,.111):
                plate('Peened iron dowels',3,[(mid+.022*cos(T*i/6),h+dy+.022*sin(T*i/6)) for i in range(6)],*sorted((direction*.376,direction*.393)))
n=15
for i in range(n):
    a=pi*i/n+.002;b=pi*(i+1)/n-.002; ch=i==n//2
    wedge('Portico voussoirs',1 if ch or i%5==0 else 0,a,b,1.225,1.77+(.085 if ch else .012*cos(3*i)),.48+(.051 if ch else .0),-.47,bevel=.022+.018*(1+sin(4.71*i+.65)),sub=3)
    # Chased bands on both faces: outer stop and dark inner soffit are unbroken from gameplay view.
    wedge('Patinated outer band',4,a,b,1.696,1.739,.493,-.483,.015,2)
    wedge('Raised bronze lip',3,a,b,1.718,1.742,.510,.478,.006,2)
    wedge('Astragal at soffit',3,a,b,1.226,1.27,.496,.462,.012,2)
    # A weathered egg-and-dart archivolt, carved on the exterior of each block.
    # Stepped front plane on individual stones: rebates cast a real grazing-light shadow.
    for sign in (-1,1):
        face=.518 if ch and sign==1 else (.477 if sign==1 else .47)
        def trim(label,mat,x,y,front,back,be):
            z0,z1=sorted((sign*(face+back),sign*(face+front)))
            wedge(label,mat,a+.004,b-.005,x,y,z1,z0,be,2)
        trim('Hollow-cut sandstone cyma',1,1.591,1.686,.056,.001,.019)
        trim('Worn outer fillet',0,1.653,1.676,.067,.043,.007)
        trim('Recessed soffit bead',0,1.284,1.323,.029,-.001,.009)
    # Small edge losses occur only on the decorative dripstones, never inside the opening.
    if i%4!=0:
        trim_start=.012+(.025 if i%3==1 else 0)
        wedge('Segmented drip edge',0,a+trim_start,b-.006,1.744,1.769,.493,-.474,.008,2)
    am=(a+b)*.5
    if not ch:
        rr=1.49
        gem('Inlaid sky bearings',4,[rr*cos(am),SPR+rr*sin(am),.476],.064,.042,6)
        gem('Bronze pins',3,[rr*cos(am),SPR+rr*sin(am),.512],.027,.023,6)
# Central keystone astrolabe, with captured optical prism and 8 clock indices.
yy=SPR+1.53
torus('Keystone bezel',4,[0,yy,.531],.198,.034,32,6)
torus('Keystone beading',3,[0,yy,.552],.145,.014,24,5)
gem('Meridian crystal',5,[0,yy,.532],.132,.11,8)
for i in range(8):
    a=T*i/8;gem('Keystone calibrations',3,[.202*cos(a),yy+.202*sin(a),.557],.021,.016,5)
# Per-part interleaved vertex data uses separate tightly-packed streams for simple Android loading.
g={'asset':{'version':'2.0','generator':'Memory Maze original Meridian portal workshop'},'scene':0,'scenes':[{'nodes':[]}],'nodes':[],'meshes':[],'materials':[],'bufferViews':[],'accessors':[]}
for name,rgba,metal,rough in mats:g['materials'].append({'name':name,'pbrMetallicRoughness':{'baseColorFactor':rgba,'metallicFactor':metal,'roughnessFactor':rough}})
binary=bytearray();faces=0
def acc(arr,dim,target,ctype,typ):
    while len(binary)%4:binary.append(0)
    off=len(binary);binary.extend(arr.tobytes());g['bufferViews'].append({'buffer':0,'byteOffset':off,'byteLength':len(binary)-off,'target':target})
    d={'bufferView':len(g['bufferViews'])-1,'componentType':ctype,'count':len(arr),'type':typ}
    if typ=='VEC3':d.update(min=arr.min(axis=0).tolist(),max=arr.max(axis=0).tolist())
    g['accessors'].append(d);return len(g['accessors'])-1
for name in dict.fromkeys(k[0] for k in parts):
    g['scenes'][0]['nodes'].append(len(g['nodes']));g['nodes'].append({'name':name,'mesh':len(g['meshes'])});prims=[]
    for (sub,mat),verts in parts.items():
        if sub!=name:continue
        uniq={};idx=[]
        for v in verts:
            if v not in uniq:uniq[v]=len(uniq)
            idx.append(uniq[v])
        a=np.asarray(list(uniq),dtype='<f4');indices=np.array(idx,dtype='<u2');faces+=len(idx)//3
        assert len(uniq)<65536 and np.isfinite(a).all()
        prims.append({'attributes':{'POSITION':acc(a[:,:3].copy(),3,34962,5126,'VEC3'),'NORMAL':acc(a[:,3:6].copy(),3,34962,5126,'VEC3'),'TEXCOORD_0':acc(a[:,6:8].copy(),2,34962,5126,'VEC2'),'COLOR_0':acc(a[:,8:11].copy(),3,34962,5126,'VEC3')},'indices':acc(indices,1,34963,5123,'SCALAR'),'material':mat,'mode':4})
    g['meshes'].append({'name':name,'primitives':prims})
while len(binary)%4:binary.append(0)
g['buffers']=[{'byteLength':len(binary)}];js=json.dumps(g,separators=(',',':')).encode();js+=b' '*(-len(js)%4)
out=struct.pack('<4sII',b'glTF',2,28+len(js)+len(binary))+struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(binary),b'BIN\0')+binary
(Path(__file__).resolve().parent/'Astral-Gate.glb').write_bytes(out)
print(f'{len(out):,} bytes; {faces:,} triangles; {len(g["nodes"])} architectural objects')
