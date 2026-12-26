"""Validate the shipped rigid-node glTF. Optional second argument: contact sheet JPG."""
import json,struct,sys,math
from pathlib import Path
import numpy as np
from scipy.spatial.transform import Rotation
from PIL import Image,ImageDraw
f=Path(sys.argv[1]);raw=f.read_bytes();magic,v,total=struct.unpack_from('<III',raw)
assert magic==0x46546c67 and v==2 and total==len(raw)
jlen=struct.unpack_from('<I',raw,12)[0];j=json.loads(raw[20:20+jlen]);bin=raw[28+jlen:];assert j['buffers']==[{'byteLength':len(bin)}];assert 'skins' not in j and 'images' not in j
def ar(i):
 a=j['accessors'][i];v=j['bufferViews'][a['bufferView']];off=v.get('byteOffset',0)+a.get('byteOffset',0);d={5123:'<u2',5126:'<f4'}[a['componentType']]
 return np.frombuffer(bin[v.get('byteOffset',0):v.get('byteOffset',0)+v['byteLength']],dtype=d).reshape((a['count'],-1))
anim={a['name']:a for a in j['animations']};assert set(anim)=={'Walk','Idle'}
for a in anim.values():
 assert len(a['channels'])>=12
 for s in a['samplers']:
  assert s['interpolation']=='LINEAR'
  x=ar(s['input']).ravel();vals=ar(s['output']);assert np.all(np.diff(x)>0) and np.isfinite(vals).all()
  assert len(x)==len(vals);assert np.max(np.abs(vals[0]-vals[-1]))<1e-5
  if vals.shape[-1]==4:assert np.max(abs(np.linalg.norm(vals,axis=1)-1))<1e-5
parents={}
for i,n in enumerate(j['nodes']):
 for c in n.get('children',[]):assert c not in parents;parents[c]=i
def pose(clip,k):
 nodes=j['nodes'];ts=[np.array(n['translation']) for n in nodes];rs=[np.array([0,0,0,1.]) for n in nodes]
 if clip:
  for ch in anim[clip]['channels']:
   t=ch['target'];vals=ar(anim[clip]['samplers'][ch['sampler']]['output']);(rs if t['path']=='rotation' else ts)[t['node']]=vals[k]
 world=[]
 for i in range(len(nodes)):
  local=np.identity(4);local[:3,:3]=Rotation.from_quat(rs[i]).as_matrix();local[:3,3]=ts[i]
  world.append(world[parents[i]]@local if i in parents else local)
 return world
def parts(clip=None,k=0):
 transforms=pose(clip,k);parts=[]
 for ni,node in enumerate(j['nodes']):
  if 'mesh' not in node:continue
  m=transforms[ni];R=m[:3,:3];T=m[:3,3]
  for pr in j['meshes'][node['mesh']]['primitives']:
   aa=pr['attributes'];v=ar(aa['POSITION'])@R.T+T;n=ar(aa['NORMAL'])@R.T;ix=ar(pr['indices']).reshape(-1,3)
   assert np.isfinite(v).all() and np.isfinite(n).all() and ix.max()<len(v)
   assert ar(aa['TEXCOORD_0']).shape==(len(v),2)
   c=j['materials'][pr['material']]['pbrMetallicRoughness']['baseColorFactor'][:3]
   parts.append((v,n,ix,np.array(c)))
 return parts
a=parts();allpos=np.concatenate([o[0] for o in a]);mn=allpos.min(0);mx=allpos.max(0)
assert abs(mn[1])<.025 and 1.65<mx[1]<1.75
b=parts('Walk',4);maxmotion=max(np.linalg.norm(wa[0]-wb[0],axis=1).max() for wa,wb in zip(a,b));assert maxmotion>.15
print('GLB OK:',f.name,'height',round(mx[1]-mn[1],3),'m; feet',round(mn[1],4),'m; triangles',sum(len(o[2]) for o in a),'batches',len(j['meshes']),'Idle / Walk loop closure and normalized rotations verified; walk vertex delta',round(maxmotion,3))
if len(sys.argv)>2:
 def unit(v):return v/np.linalg.norm(v)
 sheet=Image.new('RGB',(720,440))
 for k,(model,eye) in enumerate([(a,(-1.3,1.65,3.7)),(a,(1.0,1.62,-3.5)),(b,(-.35,1.47,3.3))]):
  eye=np.array(eye);at=np.array((0,.91,0));forward=unit(at-eye);right=unit(np.cross(forward,[0,1,0]));up=unit(np.cross(right,forward));tris=[]
  for vv,nn,idx,c in model:
   rel=vv-eye;dep=rel@forward;co=np.stack([120*2+(rel@right)/dep*810*2,227*2-(rel@up)/dep*810*2],-1)
   lit=np.clip(nn@unit(np.array([-.6,.9,1.4])),0,1);col=np.uint8(np.clip(c*(.48+.52*lit[idx].mean(1,keepdims=True)),0,1)*255)
   tris.extend(zip(dep[idx].mean(1),co[idx],col))
  im=Image.new('RGB',(480,880),(23,34,35));draw=ImageDraw.Draw(im)
  for _,co,col in sorted(tris,key=lambda x:-x[0]):draw.polygon(list(map(tuple,co)),fill=tuple(col))
  sheet.paste(im.resize((240,440),Image.Resampling.LANCZOS),(240*k,0))
 sheet.save(sys.argv[2],quality=92)
