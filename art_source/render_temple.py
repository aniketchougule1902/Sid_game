"""The Sunken Observatory. Original, deterministic Blender cinematic source.
Run in Blender 4.3+: blender -b -P art_source/render_temple.py -- intro assets/art/intro.png
Use 'lobby' for the second camera; append 'draft' for a fast framing proof.
No external assets, textures, fonts, or downloads are required.
"""
import bpy, math, os, random, sys
from mathutils import Vector
from math import sin,cos,pi
rng=random.Random(13921)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
mode=args[0] if args else 'intro'
out=args[1] if len(args)>1 else mode+'.png'
draft='draft' in args
bpy.ops.wm.read_factory_settings(use_empty=True)
S=bpy.context.scene
def mesh(name,vs,fs,mat,smooth=False):
    m=bpy.data.meshes.new(name);m.from_pydata(vs,[],fs);m.materials.append(mat);m.update()
    o=bpy.data.objects.new(name,m);S.collection.objects.link(o)
    if smooth:
        for f in m.polygons:f.use_smooth=True
    return o
def bevel(o,width=.035):
    b=o.modifiers.new('Worn edges','BEVEL');b.width=width;b.segments=2
    b=o.modifiers.new('Face normals','WEIGHTED_NORMAL');b.keep_sharp=True
def box(n,p,sz,mat,bev=.04,ang=0):
    hx,hy,hz=[v*.5 for v in sz]
    vs=[(x*hx,y*hy,z*hz) for z in(-1,1) for y in(-1,1) for x in(-1,1)]
    fs=[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]
    o=mesh(n,vs,fs,mat);o.location=p;o.rotation_euler.z=ang
    if bev:bevel(o,bev)
    return o
def ringmesh(n,profile,mat,loc=(0,0,0),N=40):
    vs=[];fs=[]
    for z,rx,ry in profile:
        for j in range(N):
            t=j/N*2*pi
            vs.append((rx*cos(t),ry*sin(t),z))
    for k in range(len(profile)-1):
        for j in range(N):
            a=k*N+j;b=k*N+(j+1)%N;fs.append((a,b,b+N,a+N))
    fs.extend([tuple(reversed(range(N))),tuple(range((len(profile)-1)*N,len(profile)*N))])
    o=mesh(n,vs,fs,mat,True);o.location=loc
    return o
def line(n,pts,r,mat,closed=False):
    c=bpy.data.curves.new(n,'CURVE');c.dimensions='3D';c.resolution_u=1;c.bevel_depth=r;c.bevel_resolution=2
    s=c.splines.new('POLY');s.points.add(len(pts)-1)
    for q,p in zip(s.points,pts):q.co=(*p,1)
    s.use_cyclic_u=closed;o=bpy.data.objects.new(n,c);S.collection.objects.link(o);c.materials.append(mat);return o
def ell(n,p,sz,mat):
    rows=[]
    for k in range(17):
        t=-pi*.5+pi*k/16
        rows.append((sz[2]*sin(t),max(.0001,sz[0]*cos(t)),max(.0001,sz[1]*cos(t))))
    return ringmesh(n,rows,mat,p,28)
def tube(n,a,b,r1,r2,mat,N=16):
    a,b=Vector(a),Vector(b);o=ringmesh(n,[(0,r1,r1),((b-a).length,r2,r2)],mat,a,N)
    o.rotation_euler=(b-a).to_track_quat('Z','Y').to_euler();return o
def mat(n,stops,rough=.74,metal=0,scale=3,grain=46,bump=.14,dist=.06):
    m=bpy.data.materials.new(n);m.use_nodes=True;ns=m.node_tree.nodes;ln=m.node_tree.links;bs=ns.get('Principled BSDF')
    bs.inputs['Roughness'].default_value=rough;bs.inputs['Metallic'].default_value=metal
    pos=ns.new('ShaderNodeNewGeometry').outputs['Position']
    no=ns.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=scale;no.inputs['Detail'].default_value=5;no.inputs['Roughness'].default_value=.69;ln.new(pos,no.inputs['Vector'])
    ra=ns.new('ShaderNodeValToRGB');cr=ra.color_ramp;cr.elements.remove(cr.elements[1])
    for i,(v,c) in enumerate(stops):
        e=cr.elements[0] if i==0 else cr.elements.new(v);e.position=v;e.color=(*c,1)
    ln.new(no.outputs['Fac'],ra.inputs['Fac']);ln.new(ra.outputs[0],bs.inputs['Base Color'])
    fine=ns.new('ShaderNodeTexNoise');fine.inputs['Scale'].default_value=grain;fine.inputs['Detail'].default_value=3;ln.new(pos,fine.inputs['Vector'])
    bn=ns.new('ShaderNodeBump');bn.inputs['Strength'].default_value=bump;bn.inputs['Distance'].default_value=dist;ln.new(fine.outputs['Fac'],bn.inputs['Height']);ln.new(bn.outputs['Normal'],bs.inputs['Normal'])
    return m
def emit(n,c,w):
    m=bpy.data.materials.new(n);m.use_nodes=True;ns=m.node_tree.nodes;bs=ns.get('Principled BSDF');bs.inputs['Base Color'].default_value=(*c,1);bs.inputs['Emission Color'].default_value=(*c,1);bs.inputs['Emission Strength'].default_value=w;return m
stone=mat('Basalt • mica, bruised mineral and lichen',[(.16,(.022,.03,.034)),(.39,(.064,.078,.078)),(.55,(.135,.146,.136)),(.67,(.087,.117,.079)),(.77,(.21,.205,.159))],.77,.09,1.5,37,.27,.068)
trim=mat('Carved river limestone',[(.17,(.059,.062,.049)),(.45,(.161,.161,.131)),(.64,(.25,.223,.166)),(.79,(.126,.147,.10))],.60,.11,2.5,49,.22,.04)
bronze=mat('Weathered brass, turquoise patina',[(.16,(.026,.082,.071)),(.35,(.074,.126,.101)),(.49,(.23,.141,.058)),(.72,(.48,.282,.088))],.36,.78,3,75,.15,.02)
gold=mat('Exposed gold leaf',[(.1,(.24,.104,.025)),(.52,(.64,.332,.089)),(.85,(.425,.275,.10))],.27,.82,12,65,.1,.014)
floor=mat('Rain-dark basalt petrous flagstone',[(.18,(.016,.023,.025)),(.52,(.076,.09,.089)),(.78,(.14,.15,.139))],.28,.22,2.2,43,.2,.035)
dark=mat('Crevice stone',[(.12,(.004,.008,.008)),(.84,(.038,.043,.04))],.91)
cloak=mat('Explorer • waxed forest linen and dust',[(.12,(.018,.034,.028)),(.45,(.056,.093,.076)),(.61,(.093,.131,.104)),(.84,(.14,.15,.099))],.83,.015,5.5,390,.27,.008)
hood=mat('Explorer • worn olive hood wool',[(.12,(.031,.046,.036)),(.47,(.116,.132,.08)),(.85,(.17,.154,.094))],.82,0,6,270,.26,.007)
leather=mat('Explorer • rubbed umber leather',[(.12,(.021,.012,.006)),(.58,(.104,.047,.019)),(.83,(.192,.097,.039))],.51,.02,17,195,.15,.013)
iron=mat('Obsidian iron',[(.18,(.018,.025,.024)),(.77,(.084,.095,.087))],.37,.78,12,136,.09,.02)
linen=mat('Explorer • ochre linen piping',[(.1,(.115,.073,.034)),(.75,(.302,.227,.10))],.8)
lightmat=emit('Honey light', (1,.40,.081),5.4)
flamemat=emit('Flame mantle', (1,.69,.22),9)
teal=emit('Amber dial etching',(1,.486,.108),2.6)
def light(n,kind,p,energy,col,size=1,look=None,spot=.7):
    l=bpy.data.lights.new(n,kind);o=bpy.data.objects.new(n,l);S.collection.objects.link(o);o.location=p;l.energy=energy;l.color=col
    if kind=='AREA':l.shape='DISK';l.size=size
    elif kind in ('POINT','SPOT'):l.shadow_soft_size=size
    if look:o.rotation_euler=(Vector(look)-o.location).to_track_quat('-Z','Y').to_euler()
    if kind=='SPOT':l.spot_size=spot;l.spot_blend=.43
    return o
def archseg(n,cx,cy,cz,r1,r2,d,a,b,mat,N=3):
    vs=[]
    for i in range(N+1):
        ang=a+(b-a)*i/N;ca,sa=cos(ang),sin(ang)
        for y,r in ((-1,r1),(-1,r2),(1,r1),(1,r2)):vs.append((cx+r*ca,cy+y*d*.5,cz+r*sa))
    fs=[(0,1,3,2),(4*N+2,4*N+3,4*N+1,4*N)]
    for i in range(N):
        k=4*i
        for a1,b1 in [(0,1),(1,3),(3,2),(2,0)]:fs.append((k+a1,k+b1,k+4+b1,k+4+a1))
    o=mesh(n,vs,fs,mat);bevel(o,.014);return o
def arch(n,y,z,r,depth,outer,seg=23):
    for j in range(seg):
        a,b=j/seg*pi,(j+1)/seg*pi
        archseg(n+' voussoir',0,y,z,r,outer,depth,a+.004,b-.004,trim if j%4!=1 else stone)
    for side in (-1,1):
        for j in range(6):
            box(n+' jamb',(side*(r+outer)/2,y,1.0+(z-1.0)*(j+.5)/6),(outer-r,depth,(z-1.0)/6-.012),trim if j%2 else stone,.023)
def arcband(n,cx,cy,cz,r,a,b,radius,m):
    return line(n,[(cx+r*cos(t),cy,cz+r*sin(t)) for t in [a+(b-a)*i/90 for i in range(91)]],radius,m)
# Bespoke architecture: a partially-submerged stair court and a leaf-petal clock portal.
box('Foundation',(0,4,-.24),(23,49,.42),dark)
for row in range(-9,15):
    y=row*1.53
    for j in range(-5,6):
        x=(j+(.48 if row%2 else 0))*1.69
        z=rng.uniform(-.01,.01)
        box('Rain-dark paving',(x,y,z),(1.675,1.514,.105),floor,.027,ang=rng.uniform(-.002,.002))
for j in range(7):
    y=3.50+j*.46;z=.075+.124*j
    box('Processional step',(0,y,z),(8.7-j*.14,.51,z*2+.05),trim,.025)
    box('Step-gilded nose',(0,y-.261,2*z-.04),(8.6-j*.14,.027,.021),bronze,.003)
box('Gateway platform',(0,8,.835),(12.5,3.65,1.67),stone)
# Walls blocked in courses, with individually staggered joints and water-worn corners.
for side in (-1,1):
    for layer in range(9):
        for part in range(3):
            x=side*(4.1+1.1+part*1.72)
            box('Megalith backing',(x,7.47,1.+layer*.84),(2.16 if part==0 else 1.70,1.18,.82),stone,.039)
    for row in range(5):
        for col in range(8):
            y=-7+col*2.34+(row%2)*.6
            box('Cloister wall',(side*6.68,y,row*1.19+.59),(1.05,2.32,1.165),stone,.038)
    for i,y in enumerate((-5.3,-.25,5.68,9.6)):
        x=side*(4.58 if i<2 else 4.29)
        box('Pier footing',(x,y,.27),(1.74,1.79,.53),stone,.055)
        for z,w,h in ((.55,1.56,.13),(.7,1.41,.2),(.91,1.3,.17),(1.07,1.37,.106)):
            box('Plinth molding',(x,y,z),(w,w,h),trim,.027)
        for z in (1.93,3.6,5.27,6.93):
            box('Fluted pillar drum',(x,y,z),(1.04,1.045,1.64),stone,.043)
            for dx in (-.315,0,.315):
                box('Pilaster reed',(x+dx,y-.534,z),(.067,.04,1.54),trim,.017)
        for z,w,h in ((7.85,1.15,.19),(8.03,1.35,.14),(8.22,1.55,.22),(8.41,1.75,.14),(8.59,1.92,.19)):
            box('Stacked corbel capital',(x,y,z),(w,w,h),trim,.035)
        for z in (1.14,2.76,4.44,6.11,7.70):
            box('Pier bronze binding',(x,y,z),(1.10,1.10,.046),bronze,.011)
        for z in (1.75,2.21,3.39,3.86,5.07,5.52,6.75,7.17):
            # Riveted lozenge ornaments on pier faces.
            o=box('Chiseled lozenge',(x,y-.568,z),(.238,.075,.238),bronze,.018);o.rotation_euler.y=pi/4
    box('Cornice',(side*5.3,2,8.84),(2.8,24,.47),stone)
    box('Cornice lip',(side*5.25,2,8.61),(3.12,24,.13),trim,.025)
for y in (-2.9,1.6,6.8):
    box('Forecourt crossbeam',(0,y,9.1),(12.4,.72,.44),stone)
    box('Crossbeam incised edge',(0,y-.373,9.07),(12.21,.05,.063),bronze,.01)
for i in range(3):
    y=7.43+i*2.05;r=3.53-i*.17;zc=5.42-i*.1
    arch('Archivolt',y,zc,r,1.18,r+.73,31)
    arcband('Gold strand',0,y-.62,zc,r+.11,0,pi,.034,bronze)
    arcband('Sun dial bezel',0,y-.62,zc,r+.62,0,pi,.027,gold)
    for side in(-1,1):
        for rv in [r+.11,r+.62]:
            line('Inlaid jamb',[(side*rv,y-.62,1.64),(side*rv,y-.62,zc)],.026,bronze)
for j in range(30):
    t=(j+.5)*pi/30
    r=3.91
    # Small copper acanthus-flame marks individually set into the arch.
    pt=(r*cos(t),6.785,5.42+r*sin(t))
    d=(cos(t),0,sin(t));u=(-sin(t),0,cos(t))
    poly=[]
    for xx,yy in [(0,-.09),(.048,0),(0,.115),(-.048,0),(0,-.09)]:
        poly.append((pt[0]+d[0]*yy+u[0]*xx,pt[1],pt[2]+d[2]*yy+u[2]*xx))
    line('Inset leaf cartouche',poly,.013,gold)
# Sacred instrument suspended behind gate, sun-metal spokes with a solid weathered boss.
gate_y=10.7;gate_z=5.8
for r,w,m in [(2.50,.095,bronze),(2.32,.022,gold),(2.17,.034,bronze),(1.72,.037,bronze),(.65,.063,gold)]:
    arcband('Celestial astrolabe',0,gate_y,gate_z,r,0,2*pi,w,m)
for j in range(48):
    t=j*2*pi/48;r=2.4 if j%4 else 2.22
    line('Sun-wheel division',[(r*cos(t),gate_y,gate_z+r*sin(t)),(2.51*cos(t),gate_y,gate_z+2.51*sin(t))],.013,gold)
for j in range(12):
    t=j*2*pi/12
    coords=[]
    for k in range(37):
        u=2*pi*k/36;along=1.08+.7*cos(u);across=.25*sin(u)
        coords.append((along*cos(t)-across*sin(t),gate_y,gate_z+along*sin(t)+across*cos(t)))
    line('Lotus tracery petal',coords,.027,bronze)
ell('Hammered solar boss',(0,gate_y,gate_z),(.51,.13,.51),gold)
for j in range(5):
    box('Sunken sanctuary steps',(0,12.2+j*.84,1.7-j*.167),(8,.88,.25),stone)
# distant atmospheric stone silhouettes; brilliant cleft lets sun enter.
for i in range(12):
    side=(-1,1)[i%2];x=side*rng.uniform(1.65,7);y=rng.uniform(17,26)
    box('Sanctuary ruins',(x,y,2.2),(rng.uniform(.6,1.8),rng.uniform(1.1,2.7),rng.uniform(2.8,8.5)),stone,.17,ang=rng.uniform(-.1,.1))
# debris banks, weeds and a little wind-blown dust; individually seeded.
leaf=mat('Damp valley fern',[(.12,(.008,.031,.023)),(.6,(.057,.116,.055)),(.86,(.121,.142,.044))],.66)
def fern(x,y,z,sc):
    vs=[];fs=[]
    for j in range(7):
        phi=j*.9+rng.uniform(-.38,.38);r=sc*rng.uniform(.65,1.1);h=sc*rng.uniform(.72,1.31); dx,dy=cos(phi),sin(phi)
        pts=[]
        for k in range(8):
            t=k/7;pts.append((x+dx*r*t,y+dy*r*t,z+h*(1.69*t-t*t)))
        line('Fern rachis',pts,.006*sc,leaf)
        for k in range(1,10):
            t=k/12;w=(1-t)*sc*.205
            for sg in (-1,1):
                start=Vector((x+dx*r*t,y+dy*r*t,z+h*(1.69*t-t*t)))
                end=start+Vector((dx*w*1.2-dy*sg*w,dy*w*1.2+dx*sg*w,w*.35))
                mid=(start+end)*.5+Vector((-dy,dx,.43))*.029*sc
                q=len(vs);vs.extend([start,mid,end,mid+Vector((dy,-dx,-.62))*.054*sc]);fs.append((q,q+1,q+2,q+3))
    mesh('Pinnae',vs,fs,leaf)
for j in range(28):
    x=rng.choice([-1,1])*rng.uniform(3.05,5.78);y=rng.uniform(-6.5,6);fern(x,y,.053,rng.uniform(.24,.80))
for j in range(67):
    x=rng.choice([-1,1])*rng.uniform(2.85,6.4);y=rng.uniform(-8,6)
    box('Fallen chips',(x,y,.085),(rng.uniform(.07,.29),rng.uniform(.11,.5),rng.uniform(.04,.22)),stone,.032,ang=rng.random()*pi)
# Explorer design. Cloth is an explicit folded surface, with seams, brass pins,
# rain cape, bindings and custom lamp; not a stock human or an external model.
X,Y,Z=-.68,-.95,.065
def P(x,y,z):return (X+x,Y+y,Z+z)
def E(n,p,sz,m):return ell(n,P(*p),sz,m)
def L(n,pts,r,m):return line(n,[P(*p) for p in pts],r,m)
for s in(-1,1):
    E('Boot toe',(s*.146,.037,.116),(.123,.194,.105),leather)
    tube('Ankle boots',P(s*.146,-.029,.12),P(s*.135,-.025,.47),.116,.109,leather)
    tube('Breeches',P(s*.13,-.015,.42),P(s*.147,.008,.94),.115,.143,cloak)
    for kz in (0,.061,.123):
        rr=.116
        L('Boot bindings',[(s*.14+rr*cos(t*2*pi/32),-.019+rr*sin(t*2*pi/32),.272+kz+.021*sin(t*2*pi/32)) for t in range(33)],.012,linen)
def cloth(n,rows,material,folds=8,asym=.016,dirs=80):
    vs=[];fs=[]
    for i,(z,rx,ry,ox,oy,wrink) in enumerate(rows):
        for j in range(dirs):
            t=2*pi*j/dirs
            rr=1+wrink*(cos(folds*t+.85*z+.29*cos(3*t))+.38*cos((folds+5)*t+1.2*z))
            zz=z+asym*cos(3*t+.4)*(1-i/max(1,len(rows)-1))+.006*cos(6*t)*wrink
            vs.append(P(ox+rx*cos(t)*rr,oy+ry*sin(t)*rr,zz))
    for i in range(len(rows)-1):
        for j in range(dirs):
            a=i*dirs+j;b=i*dirs+(j+1)%dirs;fs.append((a,b,b+dirs,a+dirs))
    fs.extend([tuple(reversed(range(dirs))),tuple(range((len(rows)-1)*dirs,len(rows)*dirs))])
    o=mesh(n,vs,fs,material,True);mod=o.modifiers.new('Woven folds','SUBSURF');mod.levels=1;mod.render_levels=1
    return vs[:dirs]
body=[(.442,.328,.244,-.018,-.016,.115),(.482,.33,.242,-.017,-.017,.112),(.59,.309,.232,-.013,-.012,.105),(.81,.268,.203,-.005,-.004,.083),(1.0,.219,.17,0,0,.056),(1.23,.255,.17,0,0,.036),(1.40,.268,.153,0,0,.022),(1.50,.154,.13,0,0,.014)]
hem=cloth('Frock coat with real gathered folds',body,cloak,11,.049)
line('Waxed hem piping',hem,.009,linen,True)
cape=[(.71,.335,.292,-.03,-.057,.113),(.76,.345,.284,-.026,-.058,.105),(.97,.34,.25,-.019,-.044,.095),(1.18,.338,.197,-.014,-.022,.072),(1.37,.315,.17,-.006,-.005,.053),(1.47,.24,.141,0,0,.039),(1.51,.155,.14,0,0,.032)]
hem=cloth('Rain mantle',cape,cloak,9,.072);line('Mantle double hem',hem,.009,linen,True)
# hood shape slopes forward to face away from camera; irregular vertical seam.
hoodrows=[(1.397,.253,.205,0,-.015,.085),(1.426,.257,.208,0,-.013,.084),(1.48,.225,.195,0,.002,.062),(1.54,.174,.179,0,.024,.032),(1.62,.163,.177,0,.037,.012),(1.746,.172,.183,0,.029,.014),(1.83,.145,.154,0,.011,.012),(1.89,.091,.104,-.006,-.018,.024),(1.925,.019,.023,-.016,-.067,.01)]
hem=cloth('Pointed wool cowl',hoodrows,hood,7,.031)
line('Woven hood hem',hem,.009,linen,True)
L('Hood gusset seam',[(ox,oy-ry*1.014,z+.002) for z,rx,ry,ox,oy,w in hoodrows[1:]],.007,leather)
# Leather bandolier passes over shoulder to hip.
strap=[(-.207,-.094,1.47),(-.175,-.156,1.438),(-.12,-.185,1.36),(-.042,-.215,1.254),(.057,-.247,1.116),(.149,-.244,1.0),(.226,-.219,.903),(.276,-.153,.85)]
v=[];f=[]
for x,y,z in strap:
    for sign in(-1,1):v.append(P(x+.023*sign,y-.01,z+.017*sign))
for i in range(len(strap)-1):f.append((2*i,2*i+2,2*i+3,2*i+1))
o=mesh('Cross-body satchel harness',v,f,leather,True);so=o.modifiers.new('Harness thickness','SOLIDIFY');so.thickness=.008
for i in (0,1):line('Strap stitched edge',v[i::2],.0028,linen)
pouch=box('Explorer map case',P(.266,-.14,.859),(.211,.153,.237),leather,.043,ang=-.27)
box('Map case lid',P(.267,-.212,.943),(.225,.062,.106),leather,.027,ang=-.27)
E('Case clasp',(.266,-.247,.92),(.021,.009,.023),gold)
for s in(-1,1):
    if s<0: elbow=(-.372,-.047,1.109);wrist=(-.478,.06,1.018)
    else: elbow=(.329,.013,1.106);wrist=(.342,.079,.918)
    shoulder=(s*.255,.008,1.371)
    tube('Waxed sleeve',P(*shoulder),P(*elbow),.102,.082,cloak);E('Sleeve elbow',elbow,(.079,.076,.079),cloak)
    tube('Glove gauntlet',P(*elbow),P(*wrist),.075,.052,leather);E('Gloved hand',wrist,(.058,.07,.067),leather)
lx,ly,lz=-.488,.069,.782
for z,rx,ry in [(0,.105,.105),(.03,.101,.101),(.052,.077,.077),(.198,.081,.081),(.21,.091,.091),(.239,.091,.091)]:
    ringmesh('Lamp brass lip',[(z,rx,ry),(z+.012,rx,ry)],bronze,P(lx,ly,lz),32)
ringmesh('Lantern cap',[(0,.095,.095),(.027,.083,.083),(.053,.044,.044),(.068,.044,.044)],bronze,P(lx,ly,lz+.249),32)
L('Folding lamp bail',[(lx+.08*cos(t*pi/20),ly,lz+.235+.102*sin(t*pi/20)) for t in range(21)],.008,iron)
for j in range(6):
    t=j*2*pi/6
    L('Lantern wrought cage',[(lx+.081*cos(t),ly+.081*sin(t),lz+.033),(lx+.088*cos(t+.1),ly+.088*sin(t+.1),lz+.127),(lx+.081*cos(t),ly+.081*sin(t),lz+.211)],.009,bronze)
E('Lamp wick mantle',(lx,ly,lz+.126),(.049,.049,.093),lightmat)
E('Lamp central flame',(lx,ly,lz+.133),(.029,.029,.072),flamemat)
light('Character oil lamp','POINT',P(lx-.052,ly-.082,lz+.135),53,(1,.48,.14),.085)
# Soft skylight in cold mineral shadows paired with one warm directional key.
W=bpy.data.worlds.new('Cloudy early blue hour');S.world=W;W.use_nodes=True
bg=W.node_tree.nodes.get('Background');bg.inputs['Color'].default_value=(.25,.35,.42,1);bg.inputs['Strength'].default_value=.32
light('West skylight','AREA',(-5,-3.5,7.4),1250,(.45,.68,.83),7,(0,3,2.1))
light('Film bounce','AREA',(3.6,-4.3,4.9),700,(.58,.74,.77),5,(0,.4,1.3))
light('Copper sunlight at threshold','AREA',(1.1,12.6,8.7),4200,(1,.59,.22),4.1,(0,4.4,2.7))
light('Ambulatory rim','AREA',(-4,4.7,5.1),990,(.46,.64,.58),3.8,(0,-.9,1.1))
light('Leaking morning light','SPOT',(1.5,9.4,9.5),13500,(1,.59,.22),.32,(-1.3,2.5,.62),.63)
light('Cold upper slit','SPOT',(-4.9,2.9,8.1),4800,(.32,.60,.77),.22,(-1.4,-.7,.1),.46)
light('Sanctuary backing','AREA',(0,15.8,7),2900,(1,.56,.21),5.5,(0,19.2,4))
# A rough luminous sandstone wall further into the sanctuary creates a believable sunlit exit.
back=mat('Distant sunlit schist',[(.21,(.206,.124,.057)),(.7,(.63,.449,.219))],.94,0,.5)
box('Sanctuary rear wall',(0,22.1,5.4),(21,1.4,15),back,.15)
light('Sunlit far wall','AREA',(1.6,17.7,7.8),3900,(1,.72,.4),5.5,(0,22,4))
# Genuine participating medium, restrained so relief and textiles remain legible.
fog=bpy.data.materials.new('Cold suspended mist');fog.use_nodes=True;nn=fog.node_tree.nodes;nn.remove(nn.get('Principled BSDF'));vol=nn.new('ShaderNodeVolumeScatter');vol.inputs['Color'].default_value=(.72,.83,.89,1);vol.inputs['Density'].default_value=.014 if mode!='lobby' else .010;vol.inputs['Anisotropy'].default_value=.34
fog.node_tree.links.new(vol.outputs[0],nn.get('Material Output').inputs['Volume'])
# Stable depth atmosphere is applied in post; skip stochastic volume noise on mobile-sized artwork.
# The atmospheric perspective is derived from Blender's physically projected mist pass.
S.view_layers[0].use_pass_mist=True;W.mist_settings.start=4;W.mist_settings.depth=44;W.mist_settings.falloff='QUADRATIC'
# Camera edges intentionally remain dark enough to receive live typographic UI.
camd=bpy.data.cameras.new('Camera');cam=bpy.data.objects.new('Camera',camd);S.collection.objects.link(cam);S.camera=cam
camd.sensor_fit='VERTICAL';camd.sensor_height=32
if mode=='lobby':
    cp=(-2.65,-4.62,1.91);target=(.03,2.4,2.45);camd.lens=26
    # A subtle ribbon of rim light across the cap of the hood.
    light('Cowl edge','AREA',(-1.80,1.32,3.15),219,(.98,.70,.39),1.52,P(0,0,1.4))
elif mode=='threshold':
    cp=(-.4,.55,.95);target=(.1,9,4.05);camd.lens=23
elif mode=='dial':
    cp=(1.8,6.7,4.6);target=(0,10.7,5.7);camd.lens=35
else:
    cp=(.45,-10.7,2.67);target=(0,6.9,4.55);camd.lens=33
cam.location=cp;cam.rotation_euler=(Vector(target)-cam.location).to_track_quat('-Z','Y').to_euler()
S.render.engine='CYCLES';S.cycles.samples=4 if draft else 18;S.cycles.use_denoising=False;S.cycles.use_adaptive_sampling=True;S.cycles.adaptive_threshold=.085
S.cycles.sample_clamp_direct=4;S.cycles.sample_clamp_indirect=1.8;S.cycles.max_bounces=4;S.cycles.diffuse_bounces=2;S.cycles.glossy_bounces=2;S.cycles.transmission_bounces=2;S.cycles.volume_bounces=1;S.cycles.volume_step_rate=2.8
S.view_settings.view_transform='AgX';S.view_settings.look='AgX - Medium High Contrast';S.view_settings.exposure=-.18
S.render.resolution_x=270 if draft else 720;S.render.resolution_y=480 if draft else 1280;S.render.resolution_percentage=100
S.render.threads_mode='FIXED';S.render.threads=3
S.use_nodes=True;cn=S.node_tree.nodes;cl=S.node_tree.links;cn.clear()
rl=cn.new('CompositorNodeRLayers');gl=cn.new('CompositorNodeGlare');gl.glare_type='FOG_GLOW';gl.quality='MEDIUM';gl.threshold=1.8;gl.size=7;mix=cn.new('CompositorNodeMixRGB');mix.blend_type='MIX';mix.inputs[0].default_value=.33
atmos=cn.new('CompositorNodeMixRGB');atmos.blend_type='SCREEN';atmos.inputs[2].default_value=(.10,.17,.19,1);cl.new(rl.outputs['Mist'],atmos.inputs[0]);cl.new(rl.outputs['Image'],atmos.inputs[1]);cl.new(atmos.outputs[0],gl.inputs['Image']);cl.new(atmos.outputs[0],mix.inputs[1]);cl.new(gl.outputs['Image'],mix.inputs[2]);co=cn.new('CompositorNodeComposite');cl.new(mix.outputs[0],co.inputs[0])
S.render.image_settings.file_format='PNG';S.render.image_settings.color_mode='RGB';S.render.image_settings.compression=85;S.render.filepath=os.path.abspath(out);bpy.ops.render.render(write_still=True)
