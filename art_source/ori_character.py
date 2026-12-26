"""Original lamp-keeper character geometry, in metres before runtime scale.
Executed by export_explorer.py inside Blender. All surfaces are authored here:
no third-party scans, downloaded figures, or pre-made animation clips.
Faces +Y in artist coordinates. Geometry names double as rig assignments.
"""
X,Y,Z=0,0,0
def P(x,y,z): return (x,y,z)
def E(n,p,s,m): return ell(n,p,s,m)
def L(n,pts,r,m,closed=False): return line(n,pts,r,m,closed)
def V(n,p,sz,m): return box(n,p,sz,m,min(sz)*.15)
def rawmat(n): return bpy.data.materials.new(n)
skin=rawmat('skin'); hair=rawmat('hair'); earshade=rawmat('ear and lip'); bonewhite=rawmat('eyes')
leatherlight=rawmat('rubbed leather'); darkwool=rawmat('knit breeches'); stubble=rawmat('dark hair ridges'); scarf=rawmat('keeper saffron')
def shaped(n,rows,m,N=32,stretch=1,phase=0,folds=8):
    # profile row = z, rx, ry, center x/y, fold depth. High-frequency pattern
    # stays tied to the garment, not a random displacement of all vertices.
    vs=[]; fs=[]
    for k,(z,rx,ry,cx,cy,f) in enumerate(rows):
        for j in range(N):
            t=2*pi*j/N; u=cos(t);v=sin(t)
            rad=1+f*(.68*cos(folds*t+phase+.7*z)+.32*cos((folds+3)*t+phase-z))
            vs.append((cx+rx*math.copysign(abs(u)**stretch,u)*rad,cy+ry*math.copysign(abs(v)**stretch,v)*rad,z))
    for k in range(len(rows)-1):
        for j in range(N):
            i=k*N+j;h=k*N+(j+1)%N;fs.append((i,h,h+N,i+N))
    fs.extend([tuple(reversed(range(N))),tuple(range((len(rows)-1)*N,len(rows)*N))])
    return mesh(n,vs,fs,m,True)
def ring(n,z,rx,ry,cx,cy,m,h=.012):
    return shaped(n,[(z-h,rx*.98,ry*.98,cx,cy,0),(z,rx,ry,cx,cy,0),(z+h,rx*.98,ry*.98,cx,cy,0)],m,32,.9)
def stitched(n,pts,r,m):
    # Individual stitches, material joined into existing rigid groups on export.
    for a,b in zip(pts,pts[1:]):
        a,b=Vector(a),Vector(b); num=max(1,int((b-a).length/.037))
        for i in range(num):L(n,[a.lerp(b,(i+.15)/num),a.lerp(b,(i+.75)/num)],r,m)
def strap(n,pts,w,m,edge=True):
    vs=[];fs=[];normal=Vector((0,-1,0)) if sum(p[1] for p in pts)<0 else Vector((0,1,0))
    for i,p in enumerate(pts):
        d=Vector(pts[min(i+1,len(pts)-1)])-Vector(pts[max(i-1,0)])
        width=d.cross(normal).normalized()*w/2; q=Vector(p)
        vs.extend([q-width,q+width])
        if i:fs.append((2*i-2,2*i,2*i+1,2*i-1))
    o=mesh(n,vs,fs,m,True);so=o.modifiers.new('Leather thickness','SOLIDIFY');so.thickness=.005
    if edge:
        for j in (0,1):stitched(n+' saddle stitch',vs[j::2],.0018,linen)
def patch(n,corners,m):
    o=mesh(n,corners,[tuple(range(len(corners)))],m,True);so=o.modifiers.new('Layer thickness','SOLIDIFY');so.thickness=.004
def buckle(n,x,y,z,w,h,m=bronze):
    L(n,[(x-w/2,y,z-h/2),(x-w/2,y,z+h/2),(x+w/2,y,z+h/2),(x+w/2,y,z-h/2)],.005,m,True)
    L(n+' pin',[(x,y,z+h/2),(x+.001,y-.004,z-h*.18)],.0035,m)
# Boot soles are long tapered lasts (not ellipsoid feet). Gait is supported by
# separate boot-shaft and thigh groups at the original skeleton's knee hinges.
for s in (-1,1):
    x=s*.122
    shaped('Boot toe welt',[(.012,.088,.174,x,.032,0),(.027,.091,.178,x,.036,0),(.043,.087,.173,x,.034,0)],iron,32,.72)
    shaped('Boot toe waxed vamp',[(.038,.086,.170,x,.034,0),(.066,.086,.17,x,.035,.012),(.092,.080,.155,x,.027,.008),(.116,.077,.118,x,-.004,.028),(.15,.071,.080,x,-.017,.038)],leather,32,.78)
    shaped('Ankle boots shaped shafts',[(.112,.069,.079,x,-.019,.04),(.151,.075,.076,x,-.02,.056),(.178,.072,.071,x,-.021,.029),(.204,.08,.078,x,-.021,.047),(.244,.077,.076,x,-.019,.027),(.31,.084,.085,x,-.016,.025),(.39,.092,.089,x,-.01,.018),(.433,.098,.095,x,-.006,.016)],leather,32,.89,phase=s*1.4)
    ring('Boot bindings folded cuff',.421,.102,.097,x,-.006,leatherlight,.015)
    for j in range(4):
        z=.189+.048*j;yy=.056+.003*j
        L('Boot bindings crossed',[(x-.039,yy,z-.019),(x+.039,yy+.009,z+.019)],.0042,linen)
        L('Boot bindings crossed',[(x+.039,yy,z-.019),(x-.039,yy+.009,z+.019)],.0042,linen)
    for j in range(3):
        z=.205+.087*j
        L('Boot bindings side seam',[(x+s*.077,-.054,z-.033),(x+s*.084,-.047,z+.022)],.0029,leatherlight)
    shaped('Breeches tapered trouser',[(.409,.082,.08,x,-.008,.042),(.461,.087,.087,x,.001,.08),(.48,.094,.09,x,.008,.085),(.513,.091,.102,x,.013,.034),(.553,.096,.098,x,.009,.048),(.623,.105,.108,x,0,.042),(.745,.118,.121,x,-.008,.033),(.842,.126,.132,x,-.005,.018),(.943,.126,.135,x*.9,0,.012)],darkwool,36,.9,phase=s)
    patch('Breeches reinforced knee',[(x-.066,.071,.453),(x-.080,.091,.513),(x-.047,.098,.562),(x+.045,.10,.56),(x+.069,.094,.512),(x+.061,.072,.458)],leather)
# Body: sculpted tailored leather, with supported chest and a cinched waist.
shaped('Body tailored storm jerkin',[(.887,.179,.143,0,-.004,.036),(.945,.190,.145,0,-.01,.038),(1.00,.176,.127,0,0,.037),(1.052,.166,.123,0,0,.038),(1.104,.17,.128,0,.002,.054),(1.174,.185,.142,0,.003,.039),(1.27,.207,.151,0,.012,.025),(1.34,.225,.148,0,.014,.017),(1.407,.231,.135,0,.014,.012),(1.47,.174,.105,0,.015,.012),(1.516,.093,.080,0,.014,.008)],leather,56,.82,folds=11)
# Coat tails: overlapped, distinct panels, with slits at front and back. Cloth
# flares unevenly towards the calves but never forms the earlier bell skirt.
for s in (-1,1):
    vs=[];faces=[];uN,vN=35,19
    for iz in range(vN):
        v=iz/(vN-1)
        for j in range(uN):
            u=j/(uN-1);a=-pi/2+.055+u*(pi-.33)
            swing=.018*sin(5*a+.3)*v+.009*sin(11*a+2*v)*v
            rx=.180+.046*v; ry=.131+.067*v
            seam=(swing*(1-v*.22)); z=1.047-v*(.39+.097*(1-u)+.038*sin(u*pi))+.011*sin(8*u)*v*v
            vs.append((s*(cos(a)*(rx+seam)+.008*v),sin(a)*(ry+seam)-.027*v,z))
            if iz and j:
                q=iz*uN+j;f=(q-uN-1,q-uN,q,q-1);faces.append(f if s<0 else f[::-1])
    o=mesh('Long split storm coat tail',vs,faces,cloak,True);so=o.modifiers.new('Lined fabric','SOLIDIFY');so.thickness=.003
    hem=vs[-uN:];L('Tail piped hem',hem,.004,leatherlight)
    L('Tail side binding',vs[::uN],.003,linen);stitched('Tail hem saddle stitch',[(x,y,z+.009) for x,y,z in hem],.0018,linen)
# Corseted belt and genuine loops; front placket and body buttons.
ring('Body tool belt',1.038,.183,.146,0,0,leatherlight,.030)
buckle('Belt brass buckle',0,.149,1.039,.071,.044)
for i in range(5):
    z=1.083+.071*i; y=.126+.032*sin((z-1.03)*pi/.56)
    E('Jerkin shank button',(.014,y,z),(.009,.005,.009),bronze)
L('Jerkin placket',[(.019,.135,1.06),(.018,.15,1.18),(.02,.161,1.28),(.02,.154,1.405)],.004,leatherlight)
for s in (-1,1):
    strap('Front lapel',[(s*.052,.13,1.499),(s*.100,.138,1.43),(s*.108,.161,1.376),(s*.045,.163,1.293)],.043,leatherlight,False)
# Genuine shoulder mantle: asymmetric cutaway in front leaves the hands, legs
# and leather visible. Back pleats form an identifiable scalloped silhouette.
vs=[];fs=[];N,K=65,18
for k in range(K):
    v=k/(K-1)
    for j in range(N):
        u=j/(N-1);a=.91+u*(2*pi-1.50);cx,sy=cos(a),sin(a)
        long=.24+.31*(1-sy)/2+.047*(-cx)
        folds=cos(8*a+.62*v)+.28*sin(15*a-.6*v)
        rx=.113+.193*math.sin(min(1,v*2.65)*pi*.5)-.013*v
        ry=.096+.086*math.sin(min(1,v*2.15)*pi*.5)+.054*v
        r=.015*v*folds
        z=1.535-long*v+.01*folds*v*v
        vs.append((cx*(rx+r),sy*(ry+r)-.02*v,z))
        if j and k:
            q=k*N+j;fs.append((q-N-1,q-1,q,q-N))
o=mesh('Asymmetric keeper rain cape',vs,fs,cloak,True);so=o.modifiers.new('Woven lining','SOLIDIFY');so.thickness=.004
L('Cape edge binding',vs[-N:],.0057,leatherlight)
for j in (0,N-1):L('Cape front edge',vs[j::N],.0047,linen)
for j in (16,31,48):
    L('Cape double-needle reinforcement',vs[j::N],.0025,linen)
# Collapsed hood around shoulders, not a pointed object over the head.
shaped('Gathered lowered hood',[(1.404,.179,.139,0,-.022,.11),(1.423,.206,.147,0,-.03,.13),(1.444,.211,.15,0,-.03,.105),(1.463,.185,.123,0,-.024,.095),(1.485,.152,.11,0,-.012,.076),(1.502,.12,.089,0,0,.055)],hood,48,.94,folds=8)
shaped('Ochre neckerchief',[(1.49,.094,.086,0,.013,.045),(1.512,.098,.091,0,.009,.04),(1.535,.083,.078,0,.01,.034),(1.554,.074,.067,0,.012,.025)],scarf,32,.94)
# Human head at ~1/8 stature, narrow jaw, pronounced crest, caps/locks as real
# surfaces following the skull. Skin stays untextured, with subtle vertex tone.
shaped('Head neck',[(1.5,.066,.061,0,.009,0),(1.557,.065,.065,0,.014,0),(1.637,.075,.069,0,.017,0)],skin,32)
shaped('Head sculpted face',[(1.568,.028,.044,0,.067,0),(1.583,.052,.06,0,.058,0),(1.616,.082,.085,0,.034,0),(1.655,.094,.100,0,.024,0),(1.701,.110,.113,0,.015,0),(1.747,.113,.117,0,.006,0),(1.791,.112,.119,0,.002,0),(1.839,.101,.108,0,-.005,0),(1.865,.079,.09,0,-.011,0),(1.884,.04,.048,0,-.013,0)],skin,52,.85)
shaped('Head bridge and nose',[(1.655,.019,.012,0,.129,0),(1.665,.028,.017,0,.134,0),(1.682,.020,.023,0,.139,0),(1.72,.014,.016,0,.122,0),(1.747,.012,.008,0,.119,0)],skin,22)
for s in (-1,1):
    E('Head pinna',(s*.11,.006,1.70),(.019,.029,.052),skin)
    E('Head ear fold',(s*.126,.008,1.704),(.004,.016,.03),earshade)
    # set small eyes into the brow, avoid brightly exposed doll-like whites.
    E('Head eye',(s*.046,.116,1.720),(.025,.008,.009),bonewhite)
    E('Head iris',(s*.047,.124,1.72),(.008,.003,.008),hair)
    L('Head brow',[(s*.022,.124,1.742),(s*.046,.122,1.748),(s*.073,.111,1.744)],.005,hair)
    L('Head upper lid',[(s*.022,.121,1.720),(s*.042,.125,1.727),(s*.065,.119,1.724)],.0026,earshade)
L('Head lip', [(-.036,.114,1.634),(-.015,.122,1.636),(0,.124,1.635),(.014,.122,1.636),(.036,.114,1.634)],.003,earshade)
# Hair cap variable hairline, swept-back, tapered curved locks in alternating
# brown tones giving contour and direction rather than an opaque helmet.
vs=[];fs=[];N,K=64,18
for k in range(K):
    v=k/(K-1)
    for j in range(N):
        a=2*pi*j/N;s=sin(a);bottom=.04+.45*max(0,s)-.59*max(0,-s)
        t=bottom+(pi/2-.015-bottom)*v
        drift=.19*v+.05*cos(4*a)*v
        vs.append((.120*cos(t)*cos(a+drift),-.008+.132*cos(t)*sin(a+drift),1.746+.156*sin(t)+.003*cos(10*a+v)*cos(t)))
        if k:
            q=k*N+j;h=k*N+(j+1)%N;fs.append((q-N,h-N,h,q))
mesh('Head swept hair',vs,fs,hair,True)
for j in range(39):
    a=2*pi*j/39;sy=sin(a);bot=.04+.45*max(0,sy)-.59*max(0,-sy);pts=[]
    for k in range(15):
        v=k/14;t=bot+.02+(1.44-bot)*v;ang=a+.29*v+.035*sin(3.2*v+2*a)
        pts.append((.121*cos(t)*cos(ang),-.008+.133*cos(t)*sin(ang),1.749+.156*sin(t)))
    L('Head swept hair strand',pts,.0028,stubble if j%3==0 else hair)
# Lamp-keeper equipment: broad diagonally curved harness over the top of the
# cape, working lamp, embossed repair patches, map roll, buckled satchel.
strap('Crossed harness back',[(-.154,-.107,1.483),(-.125,-.163,1.411),(-.08,-.204,1.335),(.002,-.226,1.239),(.085,-.236,1.142),(.165,-.222,1.046),(.219,-.177,.97)],.048,leatherlight)
strap('Crossed harness front',[(-.157,.091,1.476),(-.12,.156,1.389),(-.062,.166,1.30),(.024,.158,1.20),(.135,.141,1.09),(.225,.08,.979)],.042,leatherlight)
buckle('Harness rectangular slide',.046,-.235,1.187,.061,.037)
for i in range(3):E('Harness punched rivet',(.009+.025*i,-.244,1.23-.03*i),(.006,.004,.006),bronze)
V('Satchel sewn walls',(.238,-.135,.894),(.178,.127,.209),leather)
V('Satchel flap',(.237,-.203,.945),(.192,.027,.094),leatherlight)
for x in (.185,.281):
    strap('Satchel closure strap',[(x,-.219,.972),(x,-.219,.915),(x,-.207,.856)],.017,leather)
    buckle('Satchel closure buckle',x,-.223,.909,.026,.028)
tube('Satchel map roll',(.130,-.191,1.002),(.329,-.16,1.00),.027,.027,linen,26)
E('Keeper brass badge',(-.142,.148,1.424),(.022,.009,.029),bronze)
# Limbs taper and crease, wrists and hands use individual digits. Roll-cuffs
# and shirt undersleeves overlap the rigid pivots so walking never exposes gaps.
for s in (-1,1):
    shoulder=Vector((s*.24,.011,1.378));elbow=Vector((-.354,-.037,1.123) if s<0 else (.303,.01,1.094));wrist=Vector((-.42,.060,1.033) if s<0 else (.329,.075,.916))
    def limb(n,a,b,prof,m):
        axis=(b-a).normalized();e1=axis.cross(Vector((0,1,0))).normalized();e2=axis.cross(e1).normalized()
        vs=[];fs=[];N=24
        for k,(v,rx,ry) in enumerate(prof):
            for j in range(N):
                ang=2*pi*j/N;r=1+.032*sin(5*ang+2*k)
                vs.append(a.lerp(b,v)+e1*rx*cos(ang)*r+e2*ry*sin(ang)*r)
                if k: q=k*N+j;h=k*N+(j+1)%N;fs.append((q-N,h-N,h,q))
        fs.extend([tuple(reversed(range(N))),tuple(range(len(vs)-N,len(vs)))])
        return mesh(n,vs,fs,m,True)
    limb('Waxed sleeve upper',shoulder,elbow,[(0,.077,.081),(.17,.093,.091),(.44,.082,.080),(.67,.067,.072),(.82,.078,.072),(.91,.061,.064),(1,.065,.06)],leather)
    limb('Glove gauntlet sleeve',elbow,wrist,[(0,.068,.064),(.19,.069,.065),(.36,.061,.061),(.63,.052,.051),(.80,.050,.05),(1,.042,.043)],leather)
    limb('Glove gauntlet cuff',elbow,wrist,[(.77,.054,.055),(.80,.056,.056),(.94,.052,.05),(.97,.049,.049)],leatherlight)
    E('Gloved hand palm',wrist,(.049,.044,.064),leatherlight)
    for k in range(4):
        p=wrist+Vector(((k-1.5)*.019,.012,-.066+abs(1.5-k)*.007));E('Gloved hand finger',p,(.013,.019,.033),leather)
    E('Gloved hand thumb',wrist+Vector((-s*.04,.022,-.024)),(.017,.02,.039),leather)
# Portable oil lamp with real eight-sided cage, smoked panels, wick and cap.
lx,ly,lz=-.425,.075,.704
for nm,z,rx,ry,material in [('base',.002,.068,.068,bronze),('foot',.024,.073,.073,bronze),('frame',.036,.061,.061,iron),('cap',.174,.065,.065,bronze),('vent',.19,.070,.070,bronze)]:
    ringmesh('Lamp '+nm,[(z,rx,ry),(z+.008,rx,ry)],material,(lx,ly,lz),30)
ringmesh('Lamp chimney',[(.197,.068,.068),(.210,.060,.06),(.228,.037,.037),(.247,.033,.033)],bronze,(lx,ly,lz),32)
L('Lamp handle',[(lx+.062*cos(t*pi/24),ly,lz+.19+.072*sin(t*pi/24)) for t in range(25)],.006,iron)
for j in range(8):
    t=2*pi*j/8; L('Lamp brass cage',[(lx+.061*cos(t),ly+.061*sin(t),lz+.036),(lx+.058*cos(t),ly+.058*sin(t),lz+.18)],.004,bronze)
    if j%2==0:L('Lamp cage diagonal',[(lx+.061*cos(t),ly+.061*sin(t),lz+.038),(lx+.061*cos(t+pi/4),ly+.061*sin(t+pi/4),lz+.17)],.0027,iron)
E('Lamp amber mantle',(lx,ly,lz+.103),(.044,.044,.064),lightmat)
E('Lamp wick',(lx,ly,lz+.101),(.022,.022,.053),flamemat)
# Raised expedition hood: the rim is a shaped opening rather than an enclosed
# head/helmet. Curved panels continue around the back and taper into the collar.
# All coordinates are before the adult anatomical rescale in export_explorer.
vs=[];fs=[];N=96;K=24
for k in range(K):
    v=k/(K-1)
    for j in range(N):
        a=2*pi*j/N;u=cos(a);w=sin(a)
        r=max(.002,(1-v**2.65))**.53
        rx=(.118+.043*sin(pi*v))*r
        rz=(.174+.033*sin(pi*v))*r
        side=1+.028*cos(7*a+8*v)+.024*sin(11*a-5*v)
        x=rx*u*side+.006*sin(pi*v)
        y=.143-.309*(v**.86)+.017*w*(1-v)-.014*cos(4*a+v)*sin(pi*v)
        z=1.725+rz*w*side-.016*v + .022*max(0,w)*sin(pi*v)
        if k==0:
            # Folded front reaches beyond the brow; lower opening narrows
            # toward the chin, with a shallow front notch in the collar.
            x*=.81 if w<-.25 else .96
            z-=.009*(max(0,-w)**3)
        vs.append((x,y,z))
        if k:
            q=k*N+j;h=k*N+(j+1)%N;fs.append((q-N,h-N,h,q))
o=mesh('Head raised rain hood',vs,fs,cloak,True)
so=o.modifiers.new('Heavy doubled canvas','SOLIDIFY');so.thickness=.006
L('Head hood leather-bound opening',vs[:N],.0047,leather,True)
stitched('Head hood lockstitch',[(x*.98,y+.001,z) for x,y,z in vs[:N]],.00125,linen)
for j in (18,30,46,78):
    L('Head hood reinforced panel seam',vs[j::N],.002,hood)
# Original shoulder bag stays; add a functional climbing pack with a visibly
# slumped canvas shell, rounded gussets, compression straps, rolled wool and
# individually modeled attachment hardware, all facing the player's camera.
shaped('Expedition backpack wax-canvas gusset',[(1.005,.087,.04,0,-.243,.013),(1.026,.146,.074,0,-.258,.035),(1.095,.164,.084,.006,-.264,.065),(1.15,.158,.091,.003,-.267,.029),(1.238,.153,.089,-.002,-.263,.048),(1.324,.147,.079,-.008,-.251,.025),(1.37,.10,.045,-.009,-.231,.018)],darkwool,56,.73,phase=.66,folds=5)
# Domed flap around the top and rolled edge, with seams rather than a cube.
shaped('Expedition backpack flap',[(1.246,.154,.093,0,-.269,.044),(1.271,.164,.098,-.004,-.262,.021),(1.315,.158,.088,-.008,-.249,.032),(1.353,.138,.075,-.008,-.236,.028),(1.38,.091,.051,-.009,-.222,.010)],leather,48,.72,phase=.92)
for s in (-1,1):
    strap('Expedition backpack webbing',[(s*.093,-.246,1.356),(s*.099,-.322,1.314),(s*.103,-.371,1.263),(s*.101,-.363,1.183),(s*.091,-.350,1.074)],.028,leatherlight)
    buckle('Expedition backpack compression buckle',s*.102,-.364,1.189,.042,.038,iron)
    strap('Expedition backpack shoulder harness',[(s*.085,-.297,1.347),(s*.142,-.203,1.437),(s*.162,.016,1.462),(s*.161,.119,1.386),(s*.128,.159,1.24),(s*.097,.15,1.125)],.049,leather)
    L('Expedition backpack piping',[(s*.119,-.293,1.35),(s*.148,-.324,1.24),(s*.129,-.332,1.12),(s*.095,-.303,1.039)],.004,leatherlight)
    for i in range(3):
        E('Expedition backpack copper stud',(s*.102,-.366,1.22+i*.022),(.0048,.003,.0048),bronze)
# Rolled blanket, hanging sides and knots are asymmetric.
tube('Expedition bedroll',(-.172,-.266,1.404),(.155,-.256,1.414),.058,.054,hood,48)
for x in (-.143,.121):
    pts=[(x,-.266+.060*cos(t*pi/20),1.404+.060*sin(t*pi/20)) for t in range(40)]
    L('Expedition bedroll tie',pts,.006,leatherlight,True)
    L('Expedition hanging tie',[(x,-.323,1.409),(x+.011,-.345,1.368),(x+.017,-.331,1.339)],.0032,leatherlight)
for n in range(3):
    r=.011+n*.012
    pts=[(.158,-.256+r*cos(t*pi/14),1.414+r*sin(t*pi/14)) for t in range(28)]
    L('Expedition rolled fabric layers',pts,.0017,linen,True)
# Scraped covering and cobbler's seams on boots.
for s in (-1,1):
    x=s*.122
    for i in range(10):
        y=.052+i*.010
        L('Boot toe tread edge',[(x-.066,y,.033),(x-.075,y+.002,.027),(x-.061,y+.006,.02)],.003,leatherlight)
    for i in range(3):
        z=.14+i*.014
        L('Boot bindings leather compression wrinkles',[(x-.056,.039,z),(x-.018,.057,z+.016),(x+.027,.055,z+.007),(x+.062,.034,z-.007)],.002,leatherlight)
