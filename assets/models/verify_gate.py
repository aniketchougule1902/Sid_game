"""Check Meridian GLB's static loader contract and clear player passage. Run with Python + numpy."""
from pathlib import Path
import json, struct
import numpy as np
d=(Path(__file__).parent/'Astral-Gate.glb').read_bytes()
tag,version,total,jlen,jtag=struct.unpack_from('<4sIII4s',d)
assert (tag,version,total,jtag)==(b'glTF',2,len(d),b'JSON')
g=json.loads(d[20:20+jlen]);base=jlen+28
def read(i):
    a=g['accessors'][i]; v=g['bufferViews'][a['bufferView']]
    k={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']]
    dt={5126:'<f4',5123:'<u2'}[a['componentType']]
    assert 'byteStride' not in v
    return np.frombuffer(d,dtype=dt,count=a['count']*k,offset=base+v['byteOffset']).reshape(-1,k)
assert [m['name'].split('-')[0] for m in g['materials']]==['stone']*3+['metal']*2+['crystal']
tri=[]; allcolors=[]
for mesh in g['meshes']:
    for p in mesh['primitives']:
        a=p['attributes'];pos,n,uv,c=[read(a[s]) for s in ('POSITION','NORMAL','TEXCOORD_0','COLOR_0')]
        ix=read(p['indices']).ravel()
        assert p.get('mode',4)==4 and ix.max()<len(pos) and len(pos)==len(n)==len(uv)==len(c)
        assert np.isfinite(pos).all() and np.isfinite(uv).all() and np.allclose(np.linalg.norm(n,axis=1),1,atol=.0001)
        assert c.min()>=0 and c.max()<=1
        tri.append(pos[ix].reshape(-1,3,3));allcolors.append(c)
tri=np.concatenate(tri);points=tri.reshape(-1,3)
# Cut actual triangles (not only vertices) at different heights, including spring line.
# Distances derive from original plinth, 1.005m abacus and 1.225m inside arch radius.
for h in np.linspace(.001,4.95,217):
    xa=[]
    for i in range(3):
        u,v=tri[:,i],tri[:,(i+1)%3]
        k=(np.minimum(u[:,1],v[:,1])<h)&(h<=np.maximum(u[:,1],v[:,1]))
        a,b=u[k],v[k]
        xs=a[:,0]+(b[:,0]-a[:,0])*(h-a[:,1])/(b[:,1]-a[:,1]);xa.extend(xs)
    target=1.167 if h<3.75 else np.sqrt(max(0,1.225**2-(h-3.75)**2))-.012
    assert min(np.abs(xa))>=target-.0001,(h,target,min(np.abs(xa)))
assert points[:,1].min()==0 and abs(points[:,1].max()-5.60391)<.0001
assert 10000<len(tri)<19000 and np.std(np.concatenate(allcolors))>.025
print(f'Gate verified: {len(tri):,} triangles; {len(d):,} bytes; 217 clear passage cross-sections.')
