"""Build a small mobile rigid-node rig from the original hero geometry.
Run Blender 4.3: blender -b -P art_source/export_explorer.py -- /tmp/Realistic-Explorer.glb
No third-party models or textures. Uses only the geometry definitions in render_temple.py.
"""
from pathlib import Path
import json,struct,sys
from array import array
from collections import defaultdict
source=Path(__file__).with_name('render_temple.py').read_text()
dest=Path(sys.argv[sys.argv.index('--')+1])
# Retain the cloth-fold profile while reducing rotational mesh density for a phone.
source=source.replace('dirs=80','dirs=48').replace('range(17):','range(11):').replace('pi*k/16','pi*k/10').replace('ringmesh(n,rows,mat,p,28)','ringmesh(n,rows,mat,p,16)')
# Do not generate the large stage when exporting a playable character.
exec(compile(source[:source.index('# Bespoke architecture:')]+source[source.index('# Explorer design.'):source.index('# Soft skylight')],str(Path(__file__).with_name('render_temple.py')),'exec'))
mask=mat('Carved dark mask',[(.15,(.014,.021,.024)),(.7,(.051,.067,.063))],.45,.12)
E('Handcarved mask',(0,.176,1.708),(.132,.053,.139),mask)
E('Mask nose bridge',(0,.216,1.70),(.026,.027,.058),bronze)
for side in (-1,1):
    E('Mask brass eyepiece',(side*.059,.218,1.733),(.045,.013,.026),bronze)
    E('Amber glass eyepiece',(side*.059,.233,1.733),(.025,.008,.011),lightmat)
    L('Mask temple binding',[(side*.083,.222,1.757),(side*.12,.192,1.766),(side*.14,.128,1.774)],.009,leather)
    for k in range(3):
        L('Incised vent',[(side*(.038+k*.018),.219,1.685),(side*(.043+k*.019),.209,1.65)],.004,bronze)
# Matte copper grommets and a folded brass clasp emphasize physical scale in close cameras.
for side in (-1,1):
    E('Mantle clasp',(side*.139,.137,1.435),(.032,.017,.03),gold)
for i in range(5):
    E('Hem rivet',(-.24+.12*i,-.278,.906+abs(2-i)*.015),(.009,.009,.009),bronze)
# A mobile mesh needs real material factors: Blender procedural noise itself isn't a glTF material.
M=[
 ('cloth: forest waxed linen',(.43,.52,.41),.02,.83),('cloth: faded olive hood',(.56,.56,.38),.01,.81),
 ('Leather: umber harness',(.315,.177,.094),.025,.59),('metal: patinated aged brass',(.57,.40,.17),.73,.42),
 ('metal: gilt edges',(.81,.57,.23),.78,.31),('metal: black iron',(.15,.175,.166),.70,.38),
 ('cloth: woven ochre trim',(.57,.42,.245),0,.84),('Lantern: honey glow',(1,.50,.097),0,.48),
 ('Lantern: mantle',(1,.76,.28),0,.58),('Wood: dark mask',(.112,.136,.127),.08,.64)]
mat_index={m.name:i for i,m in enumerate([cloak,hood,leather,bronze,gold,iron,linen,lightmat,flamemat,mask])}
mats=[]
for i,(n,c,mt,ro) in enumerate(M):
    e={'name':n,'pbrMetallicRoughness':{'baseColorFactor':[*c,1],'metallicFactor':mt,'roughnessFactor':ro}}
    if i in (7,8):e['emissiveFactor']=list(c)
    mats.append(e)
# Matrices convert the artist's +Y forward / Z-up chamber to +Z forward / Y-up glTF.
# The X reflection compensates the axis permutation so winding remains right-handed.
def xyz(p):return (-p[0],p[2],p[1])
# Keep the original delivery rig's 1.70 m floor-to-crown scale.
def gp(p):return tuple(q*(1.70/1.914) for q in xyz((p[0]-X,p[1]-Y,p[2]-Z-.011)))
G=[]; lookup={}
def node(n,parent,origin):lookup[n]=len(G);G.append((n,parent,gp(P(*origin))))
node('root',None,(0,0,0));node('pelvis','root',(0,0,.89));node('body','pelvis',(0,0,1.045));node('hood','body',(0,0,1.45))
for side,label in [(-1,'lamp'),(1,'free')]:
    node(label+'_thigh','pelvis',(side*.139,0,.90));node(label+'_shin',label+'_thigh',(side*.137,-.015,.448))
    node(label+'_upper','body',(side*.255,.008,1.371))
    node(label+'_lower',label+'_upper',(-.372,-.047,1.109) if side<0 else (.329,.013,1.106))
node('lantern','lamp_lower',(-.478,.060,1.018))
def owner(n,center):
    side='lamp' if center[0]<X else 'free'
    if n.startswith(('Boot toe','Ankle boots','Boot bindings')):return side+'_shin'
    if n.startswith('Breeches'):return side+'_thigh'
    if n.startswith(('Waxed sleeve','Sleeve elbow')):return side+'_upper'
    if n.startswith(('Gloved hand','Glove gauntlet')):return side+'_lower'
    if n.startswith(('Lamp','Lantern','Folding lamp')):return 'lantern'
    if any(word in n.lower() for word in ('hood','cowl','mask','eyepiece','incised vent','gusset')):return 'hood'
    return 'body'
# Only the cinematic uses subdivision. The base folded rings already form a round,
# high-detail silhouette at the scale of an Android player character.
for o in list(S.objects):
    if o.type=='CURVE':o.data.bevel_resolution=0
    for m in list(o.modifiers):
        if m.type=='SUBSURF':o.modifiers.remove(m)
    if o.type=='MESH' and len(o.data.vertices)>36:
        lod=o.modifiers.new('Mobile silhouette-preserving reduction','DECIMATE')
        lod.ratio=.40 if any(v in o.name for v in ('coat','mantle','cowl')) else .32
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
geom=defaultdict(lambda:defaultdict(lambda:[[],[],[],[]]))
for o in S.objects:
    if o.type not in ('MESH','CURVE'):continue
    ev=o.evaluated_get(dg);mesh=ev.to_mesh();mesh.calc_loop_triangles()
    if not mesh.vertices or not mesh.materials:ev.to_mesh_clear();continue
    m=ev.matrix_world;nm=m.to_3x3().inverted().transposed()
    pos=[m@v.co for v in mesh.vertices];center=sum(pos,Vector())/len(pos)
    g=owner(o.name,center);idx=mat_index.get(mesh.materials[0].name)
    if idx is None:raise ValueError('Unmapped material '+mesh.materials[0].name)
    ps,ns,uv,ind=geom[g][idx];base=len(ps)//3;org=G[lookup[g]][2]
    for v,p in zip(mesh.vertices,pos):
        q=gp(p);ps.extend((q[k]-org[k] for k in range(3)))
        normal=xyz((nm@v.normal).normalized());ns.extend(normal)
        uv.extend((.5+math.atan2(q[0],q[2])/(2*pi),q[1]*.68))
    for tri in mesh.loop_triangles:ind.extend(base+i for i in tri.vertices)
    ev.to_mesh_clear()
buf=bytearray();views=[];acc=[]
def store(vals,fmt,kind,typ,dim,target=None,bounds=False):
    while len(buf)%4:buf.append(0)
    data=array(fmt,vals);data.byteswap() if sys.byteorder!='little' else None
    raw=data.tobytes();v={'buffer':0,'byteOffset':len(buf),'byteLength':len(raw)}
    if target:v['target']=target
    views.append(v);buf.extend(raw);a={'bufferView':len(views)-1,'componentType':typ,'count':len(vals)//dim,'type':kind}
    if bounds:a['min']=[min(vals[j::dim]) for j in range(dim)];a['max']=[max(vals[j::dim]) for j in range(dim)]
    acc.append(a);return len(acc)-1
nodes=[];meshes=[]
for n,par,org in G:
    porg=G[lookup[par]][2] if par else (0,0,0)
    no={'name':n,'translation':[org[k]-porg[k] for k in range(3)]}
    kids=[lookup[k] for k,parent,p in G if parent==n]
    if kids:no['children']=kids
    if n in geom:
        prim=[]
        for mi,(ps,ns,uv,ix) in sorted(geom[n].items()):
            assert max(ix)<65536
            prim.append({'attributes':{'POSITION':store(ps,'f','VEC3',5126,3,34962,True),'NORMAL':store(ns,'f','VEC3',5126,3,34962),'TEXCOORD_0':store(uv,'f','VEC2',5126,2,34962)},'indices':store(ix,'H','SCALAR',5123,1,34963),'material':mi})
        no['mesh']=len(meshes);meshes.append({'name':n,'primitives':prim})
    nodes.append(no)
def quat(axis,deg):
    r=math.radians(deg)/2;return [axis[0]*sin(r),axis[1]*sin(r),axis[2]*sin(r),cos(r)]
def clip(walk):
    dur=1.02 if walk else 2.8;ns=17;times=[dur*i/(ns-1) for i in range(ns)];at=store(times,'f','SCALAR',5126,1,None,True)
    an={'name':'Walk' if walk else 'Idle','samplers':[],'channels':[]}
    def channel(name,path,vals):
        d=4 if path=='rotation' else 3;ao=store([x for v in vals for x in v],'f','VEC'+str(d),5126,d)
        si=len(an['samplers']);an['samplers'].append({'input':at,'output':ao,'interpolation':'LINEAR'});an['channels'].append({'sampler':si,'target':{'node':lookup[name],'path':path}})
    for n,parent,origin in G[1:]:
        vs=[]
        for k in range(ns):
            t=k*2*pi/(ns-1);s=sin(t)
            if n=='pelvis':q=quat((0,0,1),1.65*s if walk else .48*s)
            elif n=='body':q=quat((0,1,0),5.1*s if walk else 1.9*s)
            elif n=='hood':q=quat((0,1,0),-4.5*s if walk else -3.9*sin(t+.38))
            elif n=='lantern':q=quat((1,0,0),11.5*sin(t-.55) if walk else 3.0*sin(t+.55))
            else:
                phase=t if n.startswith('lamp') else t+pi
                if n.endswith('thigh'):a=-25*sin(phase) if walk else .29*sin(phase)
                elif n.endswith('shin'):a=-19*max(0,-sin(phase+.5)) if walk else 0
                elif n.endswith('upper'):a=15*sin(phase) if walk else 2.4*sin(phase+.1)
                else:a=7*sin(phase+.42) if walk else 1.7*sin(phase+.61)
                q=quat((1,0,0),a)
            vs.append(q)
        channel(n,'rotation',vs)
    rest=nodes[lookup['pelvis']]['translation']
    channel('pelvis','translation',[[rest[0],rest[1]+(.039*abs(sin(2*pi*k/(ns-1))) if walk else .009*sin(2*pi*k/(ns-1))),rest[2]] for k in range(ns)])
    return an
animations=[clip(False),clip(True)]
while len(buf)%4:buf.append(0)
doc={'asset':{'version':'2.0','generator':'Memory Maze original film-geometry mobile rig'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'materials':mats,'meshes':meshes,'buffers':[{'byteLength':len(buf)}],'bufferViews':views,'accessors':acc,'animations':animations}
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
glb=struct.pack('<III',0x46546c67,2,28+len(j)+len(buf))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(buf),0x004e4942)+buf
dest.write_bytes(glb)
print('OUTPUT:',dest,len(glb),'triangles',sum(len(q[3])//3 for by in geom.values() for q in by.values()),'animated draw groups',len(meshes))
