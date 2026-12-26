"""Native art QA: PNG integrity, homogeneous dimensions, repeat seam, material semantics.
Also checks the gateway GLB index bounds, face winding/normals, clear opening and size.
Usage: python validate.py (numpy and Pillow).
"""
from pathlib import Path
import struct,json
import numpy as np
from PIL import Image
root=Path(__file__).resolve().parent
for name in ['stone','moss','metal','wood','cloth','crystal']:
    for channel,mode in [('albedo','RGB'),('normal','RGB'),('roughness','L')]:
        f=root/f'{name}_{channel}.png'
        with Image.open(f) as im: assert im.format=='PNG' and im.size==(1024,1024) and im.mode==mode; im.verify()
        a=np.asarray(Image.open(f)).astype(np.float32);assert np.ptp(a)>12
        # A wrapped one-pixel step must look like an ordinary step. Do not force the ends
        # to identical pixels; that would double the endpoint and alter the weave spacing.
        ratios=[]
        for axis in [0,1]:
            q=np.swapaxes(a,0,axis);rows=abs(np.diff(q,axis=0));edge=np.mean(abs(q[-1]-q[0]));ref=np.quantile(rows.mean(axis=tuple(range(1,rows.ndim))),.99)
            ratios.append(edge/max(1,ref));assert edge<=1.8*max(1,ref),(f,edge,ref)
        if channel=='normal':
            l=np.linalg.norm(a/127.5-1,axis=-1);assert max(1-l.min(),l.max()-1)<.008 and a[...,2].min()>127
        print(f'{f.name} OK; wrap/99% step x,y: {ratios[1]:.2f}, {ratios[0]:.2f}')
d=(root.parent/'models/Astral-Gate.glb').read_bytes();magic,v,sz=struct.unpack_from('<4sII',d);assert (magic,v,sz)==(b'glTF',2,len(d))
sl,tag=struct.unpack_from('<I4s',d,12);assert tag==b'JSON';j=json.loads(d[20:20+sl]);bl,tag=struct.unpack_from('<I4s',d,20+sl);assert tag==b'BIN\0';binary=d[28+sl:];assert len(binary)==bl==j['buffers'][0]['byteLength']
def read(idx):
    a=j['accessors'][idx];v=j['bufferViews'][a['bufferView']];start=v.get('byteOffset',0)+a.get('byteOffset',0);ct=a['componentType']
    shape=[a['count'],{'VEC2':2,'VEC3':3,'SCALAR':1}[a['type']]];assert v['byteOffset']+v['byteLength']<=len(binary)
    return np.frombuffer(binary[start:start+v['byteLength']],dtype={5126:'<f4',5123:'<u2'}[ct]).reshape(shape)
meshes=[];triangles=0
for m in j['meshes']:
    for prim in m['primitives']:
        vs=read(prim['attributes']['POSITION']);ns=read(prim['attributes']['NORMAL']);uv=read(prim['attributes']['TEXCOORD_0']);ids=read(prim['indices']).reshape(-1,3)
        assert ids.max()<len(vs)==len(ns)==len(uv);assert np.isfinite(vs).all() and np.isfinite(uv).all()
        assert np.max(abs(np.linalg.norm(ns,axis=1)-1))<.001
        # Verify each stored normal agrees with its wound triangle.
        v=vs[ids];normals=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0]);norm=np.linalg.norm(normals,axis=1)
        assert norm.min()>1.e-9 and np.min(np.sum(normals/norm[:,None]*ns[ids[:,0]],axis=1))>.995
        assert not np.any((abs(vs[:,0])<1.15)&(vs[:,1]<3.7))
        meshes.append(vs);triangles+=len(ids)
a=np.concatenate(meshes);assert abs(a[:,0]).max()<=2.5 and 0<=a[:,1].min() and a[:,1].max()<=5.8
print(f'Astral-Gate.glb: {triangles} triangles, bounds {a.min(axis=0)} to {a.max(axis=0)}, aperture clear to at least 2.30 x 3.70 m.')
