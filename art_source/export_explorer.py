"""Export the original Ori character as an Android-compatible articulated GLB.
Run Blender 4.3: blender -b -P art_source/export_explorer.py -- /tmp/Realistic-Explorer.glb
Uses project-owned primitive helpers from render_temple.py and the original ori_character.py geometry.
"""
from pathlib import Path
import json,struct,sys
from array import array
from collections import defaultdict
source=Path(__file__).with_name('render_temple.py').read_text()
dest=Path(sys.argv[sys.argv.index('--')+1])
# Reuse the project-owned primitive and material library; no stage or old masked
# character is constructed. The current anatomy, clothing and gear are separate
# editable asset source, not an external model or a modified stock character.
exec(compile(source[:source.index('# Bespoke architecture:')],str(Path(__file__).with_name('render_temple.py')),'exec'))
bp=Path(__file__).with_name('ori_character.py');exec(compile(bp.read_text(),str(bp),'exec'))
# A mobile mesh needs real material factors: Blender procedural noise itself isn't a glTF material.
M=[
 ('cloth: storm teal waxed linen',(.12,.205,.190),.01,.88),('cloth: sage hood',(.19,.245,.222),0,.88),
 ('Leather: oil-tanned jerkin',(.16,.093,.052),.02,.71),('metal: cast brass',(.38,.272,.126),.73,.54),
 ('metal: worn gilt',(.53,.40,.22),.76,.47),('metal: lamp iron',(.22,.226,.20),.71,.45),
 ('cloth: linen seam',(.26,.248,.20),0,.93),('Lantern: amber glass',(.91,.46,.12),0,.46),
 ('Lantern: oil mantle',(1,.71,.25),0,.53),('Skin: warm umber',(.63,.39,.265),.0,.6),
 ('Hair: espresso',(.086,.055,.039),.0,.71),('Skin: lips ear folds',(.44,.223,.165),0,.68),
 ('Skin: eye',(.55,.46,.37),0,.55),('Leather: worn edges',(.26,.16,.095),.0,.79),
 ('cloth: charcoal breeches',(.113,.132,.12),.0,.92),('Hair: swept strands',(.135,.083,.053),0,.65),
 ('cloth: ochre neckerchief',(.56,.34,.175),0,.78)]
mat_index={m.name:i for i,m in enumerate([cloak,hood,leather,bronze,gold,iron,linen,lightmat,flamemat,skin,hair,earshade,bonewhite,leatherlight,darkwool,stubble,scarf])}
mats=[]
for i,(n,c,mt,ro) in enumerate(M):
    e={'name':n,'pbrMetallicRoughness':{'baseColorFactor':[*c,1],'metallicFactor':mt,'roughnessFactor':ro}}
    if i in (7,8):e['emissiveFactor']=list(c)
    mats.append(e)
# Matrices convert the artist's +Y forward / Z-up chamber to +Z forward / Y-up glTF.
# The X reflection compensates the axis permutation so winding remains right-handed.
def xyz(p):return (-p[0],p[2],p[1])
# Keep the original delivery rig's 1.70 m floor-to-crown scale.
def gp(p):return tuple(q*(1.70/1.855) for q in xyz((p[0]-X,p[1]-Y,p[2]-Z-.011)))
G=[]; lookup={}
def node(n,parent,origin):lookup[n]=len(G);G.append((n,parent,gp(P(*origin))))
node('root',None,(0,0,0));node('pelvis','root',(0,0,.89));node('body','pelvis',(0,0,1.045));node('hood','body',(0,0,1.45))
for side,label in [(-1,'lamp'),(1,'free')]:
    node(label+'_thigh','pelvis',(side*.139,0,.90));node(label+'_shin',label+'_thigh',(side*.137,-.015,.448))
    node(label+'_upper','body',(side*.24,.011,1.378))
    node(label+'_lower',label+'_upper',(-.354,-.037,1.123) if side<0 else (.303,.01,1.094))
node('lantern','lamp_lower',(-.42,.060,1.033))
def owner(n,center):
    side='lamp' if center[0]<X else 'free'
    if n.startswith(('Boot toe','Ankle boots','Boot bindings')):return side+'_shin'
    if n.startswith('Breeches'):return side+'_thigh'
    if n.startswith(('Waxed sleeve','Sleeve elbow')):return side+'_upper'
    if n.startswith(('Gloved hand','Glove gauntlet')):return side+'_lower'
    if n.startswith(('Lamp','Lantern','Folding lamp')):return 'lantern'
    if n.startswith('Head '):return 'hood'
    return 'body'
# Tiny round elements retain smooth silhouettes at cinematic arm's length, while
# the structural fabric/stitch and hardware forms use a controlled triangle budget.
for o in list(S.objects):
    if o.type=='CURVE':o.data.bevel_resolution=1
    if o.type=='MESH' and len(o.data.vertices)>380 and o.name.startswith(('Head eye','Head iris','Jerkin shank','Gloved hand','Harness punched','Keeper brass')):
        m=o.modifiers.new('Small component silhouette budget','DECIMATE');m.ratio=.48
bpy.context.view_layer.update();dg=bpy.context.evaluated_depsgraph_get()
geom=defaultdict(lambda:defaultdict(lambda:[[],[],[],[],[]]))
for o in S.objects:
    if o.type not in ('MESH','CURVE'):continue
    ev=o.evaluated_get(dg);mesh=ev.to_mesh();mesh.calc_loop_triangles()
    if not mesh.vertices or not mesh.materials:ev.to_mesh_clear();continue
    m=ev.matrix_world;nm=m.to_3x3().inverted().transposed()
    pos=[m@v.co for v in mesh.vertices];center=sum(pos,Vector())/len(pos)
    g=owner(o.name,center);idx=mat_index.get(mesh.materials[0].name)
    if idx is None:raise ValueError('Unmapped material '+mesh.materials[0].name)
    ps,ns,uv,ind,tint=geom[g][idx];base=len(ps)//3;org=G[lookup[g]][2]
    for v,p in zip(mesh.vertices,pos):
        # Adult proportions: older oversized head was almost 1/6 stature.
        # A forward-set hood and cranial anatomy are rescaled together.
        if o.name.startswith('Head '):
            p=Vector((p.x*.83,.015+(p.y-.015)*.83,1.54+(p.z-1.54)*.83))
        q=gp(p);ps.extend((q[k]-org[k] for k in range(3)))
        normal=xyz((nm@v.normal).normalized());ns.extend(normal)
        uv.extend(((.5+math.atan2(q[0],q[2])/(2*pi))*3.8,q[1]*4.4))
        # Broad weathering modulation is interleaved vertex color, read natively
        # together with the bundled material atlas. No glTF texture extension.
        # Multiscale weathering plus deliberately worn outer edges, soft brown
        # seam/hem soil, and thread contrast. Avoid a globally glossy coat.
        dirt=(.07*sin(q[0]*35+q[1]*17+q[2]*29)+.035*sin(q[1]*95-q[0]*14)+.035*cos(q[0]*97+q[2]*67-q[1]*42))
        garment=idx in (0,1,2,6,13,14,16)
        lower=max(0,.46-q[1])*.32 if garment else 0
        seam=.05 if any(t in o.name.lower() for t in ('welt','piping','binding','strap','compression')) else 0
        gr=0.83+dirt-lower+seam if garment else .96+dirt*.4
        gr=max(.61,min(1.,gr))
        rust=.027*(1 if garment else .2)+lower*.07
        tint.extend((min(1.,gr+rust),gr,min(1.,gr-rust)))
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
        for mi,(ps,ns,uv,ix,tint) in sorted(geom[n].items()):
            assert max(ix)<65536
            prim.append({'attributes':{'POSITION':store(ps,'f','VEC3',5126,3,34962,True),'NORMAL':store(ns,'f','VEC3',5126,3,34962),'TEXCOORD_0':store(uv,'f','VEC2',5126,2,34962),'COLOR_0':store(tint,'f','VEC3',5126,3,34962)},'indices':store(ix,'H','SCALAR',5123,1,34963),'material':mi})
        no['mesh']=len(meshes);meshes.append({'name':n,'primitives':prim})
    nodes.append(no)
def quat(axis,deg):
    r=math.radians(deg)/2;return [axis[0]*sin(r),axis[1]*sin(r),axis[2]*sin(r),cos(r)]
def clip(walk):
    dur=1.12 if walk else 3.8;ns=33;times=[dur*i/(ns-1) for i in range(ns)];at=store(times,'f','SCALAR',5126,1,None,True)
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
            elif n=='lantern':q=quat((1,0,0),7.1*sin(t-.55) if walk else 2.0*sin(t+.55))
            else:
                phase=t if n.startswith('lamp') else t+pi
                if n.endswith('thigh'):a=-23*sin(phase)+3*cos(phase*2) if walk else .29*sin(phase)
                elif n.endswith('shin'):a=-28*max(0,-sin(phase+.35)) if walk else 0
                elif n.endswith('upper'):a=(7 if n.startswith('lamp') else 12)*sin(phase) if walk else 1.5*sin(phase+.1)
                else:a=7*sin(phase+.42) if walk else 1.7*sin(phase+.61)
                q=quat((1,0,0),a)
            vs.append(q)
        channel(n,'rotation',vs)
    rest=nodes[lookup['pelvis']]['translation']
    channel('pelvis','translation',[[rest[0],rest[1]+(.027*abs(sin(2*pi*k/(ns-1))) if walk else .009*sin(2*pi*k/(ns-1))),rest[2]] for k in range(ns)])
    return an
animations=[clip(False),clip(True)]
while len(buf)%4:buf.append(0)
doc={'asset':{'version':'2.0','generator':'Memory Maze original keeper artisan rig v3'},'scene':0,'scenes':[{'nodes':[0]}],'nodes':nodes,'materials':mats,'meshes':meshes,'buffers':[{'byteLength':len(buf)}],'bufferViews':views,'accessors':acc,'animations':animations}
j=json.dumps(doc,separators=(',',':')).encode();j+=b' '*((-len(j))%4)
glb=struct.pack('<III',0x46546c67,2,28+len(j)+len(buf))+struct.pack('<II',len(j),0x4e4f534a)+j+struct.pack('<II',len(buf),0x004e4942)+buf
dest.write_bytes(glb)
print('OUTPUT:',dest,len(glb),'triangles',sum(len(q[3])//3 for by in geom.values() for q in by.values()),'animated draw groups',len(meshes))
