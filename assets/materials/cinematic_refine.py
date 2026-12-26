"""Derive original material maps from the committed photographic-style albedo plates.
The normal/roughness fields are artistic height estimates, not measured scans.
Run: python cinematic_refine.py --input stone=... --input cloth=... --input metal=...
Without inputs, recreates normal/roughness from the current committed albedos.
"""
from pathlib import Path
import argparse
import numpy as np
from scipy.ndimage import gaussian_filter
from PIL import Image

ROOT=Path(__file__).resolve().parent
N=1024
PROFILES={'stone':(7.6,.72,.25), 'cloth':(4.4,.84,.16), 'metal':(3.7,.49,.30)}

def seam(a,w=48):
    a=a.copy()
    for axis in [0,1]:
        x=np.swapaxes(a,0,axis)
        for i in range(w):
            t=.25*(1+np.cos(np.pi*i/w))
            a0=x[i].copy();a1=x[-1-i].copy()
            x[i]=a0*(1-t)+a1*t;x[-1-i]=a1*(1-t)+a0*t
    return a

def bake(name, src):
    albedo=ROOT/f'{name}_albedo.png'
    if src:
        with Image.open(src) as im:
            a=np.asarray(im.convert('RGB').resize((N,N),Image.Resampling.LANCZOS),dtype=np.float32)/255
        a=seam(a)
        Image.fromarray(np.uint8(np.rint(a*255)),'RGB').save(albedo,compress_level=6)
    a=np.asarray(Image.open(albedo).convert('RGB'),dtype=np.float32)/255
    l=a@np.array([.2126,.7152,.0722],dtype=np.float32)
    strength, base, spread=PROFILES[name]
    coarse=gaussian_filter(l,7,mode='wrap'); fine=gaussian_filter(l,1.25,mode='wrap')
    relative=(l-coarse)*.72+(fine-coarse)*.28
    # Photo luminance is only an approximate micro relief cue, restrained at material scale.
    h=relative*strength
    dx=(np.roll(h,-1,1)-np.roll(h,1,1))*.5;dy=(np.roll(h,-1,0)-np.roll(h,1,0))*.5
    normal=np.stack((-dx,dy,np.ones_like(dx)),axis=-1)
    normal/=np.linalg.norm(normal,axis=-1,keepdims=True)
    rough=np.clip(base+spread*np.tanh((gaussian_filter(np.abs(relative),2,mode='wrap')-.035)*12)+.12*np.tanh((coarse-.38)*3),.26,.96)
    # Retain painted roughness contrast; broad natural variation rather than random noise.
    rough=np.clip(rough+(.10 if name=='metal' else .055)*np.tanh((coarse-gaussian_filter(coarse,40,mode='wrap'))*13),.25,.96)
    Image.fromarray(np.uint8(np.rint((normal*.5+.5)*255)),'RGB').save(ROOT/f'{name}_normal.png',compress_level=6)
    Image.fromarray(np.uint8(np.rint(rough*255)),'L').save(ROOT/f'{name}_roughness.png',compress_level=6)
    print(name, 'normal min z',float(normal[...,2].min()),'roughness range',float(rough.min()),float(rough.max()),flush=True)

p=argparse.ArgumentParser();p.add_argument('--input',action='append',default=[]);args=p.parse_args(); inputs=dict(x.split('=',1) for x in args.input)
for name in PROFILES:bake(name,inputs.get(name))
