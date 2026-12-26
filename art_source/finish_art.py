"""Apply a restrained edge-preserving denoise, split tone, bloom and photographic
vignette to the linear-light temple's rendered display PNG.
Usage: python3 art_source/finish_art.py raw.png assets/art/intro.png
Dependencies: Pillow, NumPy, SciPy. Does not generate or fetch external content.
"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, uniform_filter, map_coordinates, zoom

def finish(src, out):
    rgb=np.asarray(Image.open(src).convert('RGB'),dtype=np.float32)/255.
    lcoef=np.array([.2126,.7152,.0722],np.float32)
    lum=(rgb*lcoef).sum(-1)
    # A patch comparison, rather than a simple blur, retains silhouette, carvings and trim.
    guide=gaussian_filter(rgb,(.80,.80,0))
    lguide=(guide*lcoef).sum(-1)
    noise=np.median(abs(lum-lguide))/.6745
    noise=float(np.clip(noise,.015,.16))
    # Clamp only extreme four-sigma fireflies; real lantern/gate highlights cover several pixels.
    r=3;pad=((r,r),(r,r),(0,0))
    gpad=np.pad(guide,pad,mode='edge')
    ip=np.pad(np.clip(rgb,guide-(noise*3.9+.07),guide+(noise*3.9+.07)),pad,mode='edge')
    ls=np.pad(lguide,((r,r),(r,r)),mode='edge')
    hh,ww=lum.shape;acc=rgb.copy()*.28;den=np.full(lum.shape,.28,dtype=np.float32)
    v=(.021+noise*.96)**2
    for dy in range(-r,r+1):
        for dx in range(-r,r+1):
            y=r+dy;x=r+dx
            ng=gpad[y:y+hh,x:x+ww]
            nlum=ls[y:y+hh,x:x+ww]
            dif=(guide-ng)
            chrom=(dif*dif).mean(-1)
            dist=uniform_filter((lguide-nlum)**2*.74+chrom*.26,3,mode='nearest')
            w=np.exp(-dist/v-(dx*dx+dy*dy)/15)
            acc+=ip[y:y+hh,x:x+ww]*w[:,:,None];den+=w
    dn=acc/den[:,:,None]
    # Recover a modest amount of actual local detail without reintroducing single-pixel noise.
    edge=guide-gaussian_filter(guide,(1.5,1.5,0))
    dn=np.clip(dn+edge*.36,0,1)
    H,W=lum.shape
    y,x=np.mgrid[0:H,0:W].astype(np.float32);x=(x/W-.5)/.68;y=(y/H-.49)/.73
    rr=x*x+y*y
    vign=(1-.40*np.minimum(rr,1.15)**1.20)[:,:,None]
    # Sky seen through the broken roof. Re-light the constant world-background
    # pixels with a deterministic cloud luminance field; stonework is never repainted.
    quant=(rgb[0:max(1,H//3):3,::3,:]*255+.5).astype(np.uint8).reshape(-1,3)
    qq,counts=np.unique(quant,axis=0,return_counts=True);win=int(np.argmax(counts))
    if counts[win]>.035*len(quant):
        sky=qq[win].astype(np.float32)/255.
        matte=np.clip(1-np.max(abs(rgb-sky),axis=2)/.019,0,1)*np.clip((.49-np.arange(H)[:,None]/H)*7,0,1)
        gen=np.random.default_rng(473)
        clouds=np.zeros((H,W),np.float32)
        for row,col,amp in [(6,7,1.0),(13,15,.39),(27,31,.18)]:
            v=gen.normal(size=(row,col)).astype(np.float32);v=zoom(v,(H/row,W/col),order=3)[:H,:W]
            clouds+=amp*v
        clouds=np.clip(clouds/1.7,-1,1)
        ramp=np.arange(H)[:,None]/H
        sky_light=np.clip(.69+.49*ramp+.12*clouds,.46,1.06)
        dn*=1+((sky_light-1)*matte)[:,:,None]
    Y=(dn*lcoef).sum(-1); shadow=(1-np.clip(Y*1.72,0,1))[:,:,None];hi=np.clip((Y-.44)*2.1,0,1)[:,:,None]
    # Cyan shadows in the stone separate from the energy of the warm bronze and lamp.
    dn=dn*(1+shadow*np.array([-.084,.031,.062])+hi*np.array([.045,.012,-.045]))
    # A minute optical halo is measurable only at the gate and lantern.
    bloom=gaussian_filter(np.maximum(dn-.78,0),(max(1,H*.004),max(1,H*.004),0))*.13
    # Screen-space scattering from the observed warm aperture, not a painted light beam.
    # Sample towards the aperture at a handful of distances: occluding arch/astrolabe
    # outlines survive inside the dust shafts. The blend is deliberately subtle.
    yy,xx=np.mgrid[0:H,0:W].astype(np.float32)
    source=np.clip((Y-.57)*2.2,0,1)*np.clip((dn[:,:,0]-dn[:,:,2])*4.0,0,1)
    source*=np.clip((.79-yy/H)*10,0,1)
    strength=source.sum()
    if strength>.1:
        cy=(yy*source).sum()/strength;cx=(xx*source).sum()/strength
        shafts=np.zeros_like(Y)
        for t in (.05,.10,.16,.23,.30,.38,.45):
            shafts+=map_coordinates(source,[yy+(cy-yy)*t,xx+(cx-xx)*t],order=1,mode='nearest')
        shafts=np.maximum(shafts/7-source*.75,0)*(1-Y)**.65
        haze=gaussian_filter(shafts,max(1,H*.0016))
        dn+=haze[:,:,None]*np.array([.075,.044,.017])
    dn=np.clip((dn+bloom)*vign,0,1)
    im=Image.fromarray(np.uint8(dn*255+.5),'RGB')
    Path(out).parent.mkdir(parents=True,exist_ok=True)
    tmp=str(out)+'.tmp'
    im.save(tmp,format='PNG',optimize=True,compress_level=9);Path(tmp).replace(out)
    print(f"{Path(out).name}: {im.width}x{im.height}, {Path(out).stat().st_size:,} bytes, estimated input noise {noise:.3f}")
if __name__=='__main__':finish(sys.argv[1],sys.argv[2])
