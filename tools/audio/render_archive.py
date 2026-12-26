#!/usr/bin/env python3
"""Rebuild the original Memory Maze score/SFX. No fetched, sampled or licensed recordings.
Requires Python 3, numpy, scipy and ffmpeg with libvorbis. Runtime requires none of these.
The opening's irregular five attacks are refracted in the vault and come into focus on exit.
"""
from pathlib import Path
import argparse, math, subprocess, tempfile, json
import numpy as np
from scipy import signal
from scipy.io.wavfile import write
S=32000; TAU=2*np.pi
OUT=Path(__file__).resolve().parents[2]/'android/app/src/main/res/raw'
def hz(n): return 440.*2**((n-69)/12)
def tt(d): return np.arange(max(1,round(d*S)))/S
def edge(t,end,r=.06): return np.sin(.5*np.pi*np.clip((end-t)/r,0,1))**2
def filt(y,typ,hz): return signal.sosfilt(signal.butter(2,hz,typ,fs=S,output='sos'),y)
def strike(n,d,v,b):
    t=tt(d); f=hz(n); y=np.zeros_like(t)
    # Hollow tuned brass bowl vs. short, muted stone: changing beating partials.
    if b=='brass': modes=[(1,.83,1.9),(2.69,.36,.98),(3.93,.19,.49),(5.43,.075,.29),(7.64,.035,.18)]
    elif b=='glass': modes=[(1,.74,1.75),(2.01,.10,1.26),(2.99,.06,.62),(4.36,.29,1.11),(7.47,.10,.35)]
    else: modes=[(1,.88,.28),(1.48,.31,.13),(2.83,.18,.05),(6.2,.13,.034)]
    for ratio,vol,dec in modes:
        if f*ratio>13000: continue
        y+=vol*np.sin(TAU*f*ratio*t+.26*np.sin(5.3*t))*np.exp(-t/dec)*(.91+.09*np.cos(t*(ratio+1)*2))
    return y*(1-np.exp(-t/.006))*edge(t,d,.18)*v
def bowed(n,d,v,seed,kind='silk'):
    r=np.random.default_rng(seed);t=tt(d);f=hz(n)
    vib=(.0018 if kind=='silk' else .0008)*np.sin(TAU*(3.6+.53*r.random())*t+r.random()*6)
    drift=.0018*np.sin(TAU*.19*t+r.random()*6)+.0012*np.sin(TAU*.33*t+r.random()*6)
    ph=np.cumsum(TAU*f*(1+vib+drift)/S); y=np.zeros_like(t)
    harmonics=[1,.38,.26,.146,.087,.069,.041,.029,.019,.012] if kind=='silk' else [1,.12,.25,.06,.07,.02]
    for i,amp in enumerate(harmonics,1):
        y+=amp*np.sin(i*ph+.08*i*np.sin(1.7*t+r.random()*5))*(.9+.1*np.sin(t*(.9+.17*i)+i))
    bow_noise=filt(r.normal(0,1,len(t)),'bandpass',[450,2900]); y+=bow_noise*.045
    a=min(d*.22,.89); release=min(d*.33,1.08)
    env=np.sin(np.pi*.5*np.clip(t/a,0,1))**1.6*edge(t,d,release)*(.90+.10*np.sin(.85*t+r.random()*TAU))
    return v*y*env
def thump(d,v,typ,r):
    t=tt(d); base={'low':50,'step':95,'skin':85,'tick':260}[typ]
    sub=np.sin(TAU*(base*t+base*.080*(1-np.exp(-t/.045))))*np.exp(-t/(.18 if typ=='low' else .065))
    g=filt(r.normal(0,1,len(t)),'bandpass',([500,5200] if typ!='low' else [110,1450]))
    return v*((.65 if typ=='step' else .90)*sub + .47*g*np.exp(-t/.045))*(1-np.exp(-t/.002))*edge(t,d)
class Mix:
    def __init__(self,seconds,seed,loop):
        self.d=seconds; self.n=round(seconds*S);self.x=np.zeros((self.n,2),dtype=np.float64)
        self.r=np.random.default_rng(seed);self.loop=loop
    def at(self,sec,clip,pan=0):
        off=round(sec*S); n=self.n; w=[math.cos((pan+1)*np.pi/4),math.sin((pan+1)*np.pi/4)]
        for i,g in enumerate(w):
            if self.loop:
                j=off%n; take=min(n-j,len(clip)); self.x[j:j+take,i]+=g*clip[:take]
                if take<len(clip): self.x[:len(clip)-take,i]+=g*clip[take:]
            else:
                a=max(0,off); b=min(n,off+len(clip))
                if b>a: self.x[a:b,i]+=g*clip[a-off:b-off]
    def pad(self,sec,n,d,v,pan,kind='silk'): self.at(sec,bowed(n,d,v,int(self.r.integers(1,1000000)),kind),pan)
    def bell(self,sec,n,v,pan,kind='brass',d=3): self.at(sec,strike(n,d,v,kind),pan)
    def hit(self,sec,v,typ,pan=0): self.at(sec,thump(.69,v,typ,self.r),pan)
    def air(self,amp=.015):
        t=np.arange(self.n)/S
        for c in (0,1):
            y=filt(self.r.normal(size=self.n),'bandpass',[210,1450]); self.x[:,c]+=y*amp*(.72+.28*np.sin(TAU*t/self.d+c))
    def finish(self,name,peak=.76):
        out=self.x.copy()
        # Scattered early reflections, then irregular diffuse stereo late field.
        for side in (0,1):
            ir=np.zeros(int(S*1.68)); r=np.random.default_rng(910+37*side)
            for delay,amp in [(0.023,.16),(.047,.13),(.081,.104),(.143,.087),(.191,.054)]:
                ir[min(len(ir)-1,round(S*(delay+side*.006)))]+=amp
            tr=tt(1.68); ir+=filt(r.normal(size=len(ir)),'lowpass',3900)*np.exp(-tr/.38)*np.clip((tr-.034)*11,0,1)*.0047
            wet=signal.fftconvolve(.69*self.x[:,side]+.31*self.x[:,1-side],ir)
            out[:,side]+=wet[:self.n]
            if self.loop: out[:min(len(wet)-self.n,self.n),side]+=wet[self.n:self.n+self.n]
        # No DC or inaudible rumble. Encode the loop as a circle, including reverb tails.
        for side in (0,1):
            y=out[:,side]
            y=filt(np.r_[y[-S:],y],'highpass',35)[S:] if self.loop and len(y)>S else filt(y,'highpass',35)
            out[:,side]=y
        if not self.loop:
            t=np.arange(self.n)/S; out*=((1-np.exp(-t/.008))*edge(t,self.d,min(.70,self.d*.16)))[:,None]
        out=np.tanh(out*.93)
        out*=peak/max(.001,np.max(np.abs(out)))
        with tempfile.TemporaryDirectory() as tmp:
            w=Path(tmp)/'take.wav'; write(w,S,np.rint(np.clip(out,-1,1)*32767).astype('<i2'))
            dest=OUT/(name+'.ogg')
            subprocess.run(['ffmpeg','-v','error','-y','-i',str(w),'-map_metadata','-1','-c:a','libvorbis','-q:a','3',str(dest)],check=True)
        if self.loop: loopmaster(dest)
        return {'name':name,'seconds':round(self.d,3),'stereo_hz':S,'bytes':dest.stat().st_size}
def loopmaster(path):
    # Decoder end padding varies by device. Ease only the outer 5ms (sub-perceptual
    # on a 18–43s atmosphere loop) rather than accepting a boundary click.
    x=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',str(path),'-f','f32le','-']),'<f4').reshape(-1,2).copy()
    n=round(.005*S)
    e=np.sin(np.linspace(0,np.pi/2,n))**2
    x[:n]*=e[:,None];x[-n:]*=e[::-1,None]
    with tempfile.TemporaryDirectory() as tmp:
        w=Path(tmp)/'master.wav';write(w,S,np.rint(np.clip(x,-1,1)*32767).astype('<i2'))
        subprocess.run(['ffmpeg','-v','error','-y','-i',str(w),'-map_metadata','-1','-c:a','libvorbis','-q:a','4',str(path)],check=True)

def opening():
    m=Mix(20,191,False);m.air(.045)
    for k,(s,n,d,vol,pan) in enumerate([(0,38,9,.24,-.21),(.52,57,6,.10,.28),(3.3,62,6.8,.12,-.37),(5.1,64,8,.11,.41),(7.8,33,8.6,.21,-.16),(9.1,55,6,.16,.35),(12.7,38,6,.22,-.1),(13.0,60,5,.11,-.5),(13.6,65,5,.1,.48)]): m.pad(s,n,d,vol,pan)
    for s,n,v,p in [(1.32,74,.25,-.32),(3.74,69,.17,.28),(4.77,72,.19,.12),(7.87,63,.22,-.15),(9.13,67,.17,.43),(13.82,74,.20,-.24),(15.91,81,.12,.22)]:m.bell(s,n,v,p)
    for s,v in [(0.07,.43),(6.95,.30),(7.54,.18),(12.66,.51)]:m.hit(s,v,'low')
    return m.finish('archive_intro')
def longcue(name,beat,bars,voicings,mode):
    D=beat*6*bars;m=Mix(D,{'lobby':738,'play':230,'preview':98}[mode],True);m.air(.035)
    for bar in range(bars):
        s=bar*6*beat; ld=6*beat; ch=voicings[bar%len(voicings)]
        for j,n in enumerate(ch):
            m.pad(s-.33+(.18*j),n,ld+1.10-j*.18,[.18,.115,.085,.08][j],[-.11,-.51,.47,.22][j],'reed' if j==0 else 'silk')
        if mode=='play':
            for bp,v in [(0,.235),(1.75,.084),(3,.145),(4.48,.075)]:
                m.hit(s+beat*bp,v,'low' if bp in (0,3) else 'skin',-.1 if bp<2 else .31)
            for bp,i in [(0.53,0),(2.17,1),(3.57,2),(5.05,1)]:
                m.bell(s+bp*beat,ch[i]+12,.102 if i!=1 else .072,(i-1)*.4,'stone',1.1)
        elif mode=='preview':
            for bp in [0,1.5,3.25,4.75]:
                m.bell(s+bp*beat,ch[bar%3]+12,.125,-.26 if bp<3 else .45,'stone',1)
        else:
            m.bell(s+.12,ch[1]+12,.15,-.43,'brass',4.1)
            if bar%3!=1:m.bell(s+beat*4.13,ch[2]+12,.075,.48,'glass',3)
    # A deliberately asymmetrical archival gesture: long space before its last answer.
    for b,events in enumerate(([[(.73,76),(3.33,71)],[(1.80,74)],[(1.31,65),(4.37,69)],[(4.76,78)],[(.66,72),(3.79,67)],[(2.9,70)],[(.52,62),(4.18,66)],[(3.27,74)]])):
        if b>=bars: break
        for j,(pos,n) in enumerate(events):
            if mode=='play' and b%2==1: continue
            if mode=='preview':n+=7
            m.bell((b*6+pos)*beat,n,.12 if mode=='play' else .19,[-.21,.34][j%2],'glass' if mode=='preview' or b%3==2 else 'brass',3.5)
    return m.finish(name,.71 if mode=='play' else .77)
def stinger(win):
    m=Mix(8.4 if win else 7.4,441+int(win),False);m.air(.021)
    roots=[(0,38,4.9,.25),(.5,57,5.2,.15),(1.43,62,4.9,.16),(2.77,67,4.2,.12)] if win else [(0,38,3.9,.22),(1,51,4.3,.14),(1.68,50,4.4,.14),(2.7,33,3.8,.15)]
    for i,(s,n,d,v) in enumerate(roots):m.pad(s,n,d,v,[-.16,.30,-.41,.24][i])
    for j,(s,n) in enumerate([(0.11,62),(.87,69),(1.26,72),(2.22,79),(3.72,76),(4.57,81)] if win else [(.14,69),(.61,63),(1.79,62),(3.4,50)]):m.bell(s,n,.28/(1+.13*j),-.4+.16*j,'brass',3.6)
    m.hit(.03,.34,'low')
    return m.finish('archive_win' if win else 'archive_loss')
def finale():
    # The only full flood-alarm strike in the campaign. The bell hum, prime, tierce,
    # quint and nominal decay at different speeds; fine detuning beats in the tail.
    m=Mix(14.2,711,False);m.air(.019)
    for side,pan in enumerate((-.27,.27)):
        t=tt(11.8); y=np.zeros_like(t);f=hz(41)*(1+(.00055 if side else -.00035))
        for ratio,amp,dec in [(.50,.29,4.7),(1.0,.84,4.2),(1.198,.34,3.8),(1.499,.25,3.0),(2.012,.39,2.1),(2.615,.15,1.65),(3.12,.09,1.13),(4.21,.08,.85),(5.44,.065,.48),(7.18,.03,.29)]:
            y+=amp*np.sin(TAU*f*ratio*t+.11)*np.exp(-t/dec)*(.86+.14*np.cos(t*(ratio+1)*1.33))
        y*=np.minimum(1,t/.014)*edge(t,11.8,.82)
        m.at(1.15+side*.007,.4*y,pan)
    m.hit(1.15,.53,'low')
    for s,n,d,v,p in [(0,38,6.8,.15,-.22),(.4,57,8,.09,.44),(3.0,60,7.5,.1,-.4),(4.4,65,6.6,.10,.28)]:
        m.pad(s,n,d,v,p)
    for s,n,p in [(5.17,83,-.32),(7.2,87,.46),(8.14,81,.14),(10.55,85,-.39)]:
        t=tt(.35); f=hz(n);drop=np.sin(TAU*f*(t-.025*np.exp(-t/.05)))*np.exp(-t/.058)*(1-np.exp(-t/.004))
        m.at(s,.18*drop,p)
    return m.finish('archive_finale',.78)

def effect(name,d):
    m=Mix(d,17+len(name),False);r=m.r;t=tt(d);noise=lambda low,high:filt(r.normal(size=len(t)),'bandpass',[low,high])
    if name=='tap':
        m.bell(.00,85,.27,-.05,'stone',.15);m.bell(.032,92,.105,.12,'glass',.18)
    elif name=='step':
        m.hit(0,.69,'step',-.16);m.at(.027,noise(520,4200)*np.exp(-t/.055)*.48,.2)
    elif name=='gate':
        m.at(0,noise(80,860)*np.exp(-((t-.38)/.26)**2)*.51,-.14);m.hit(.51,.72,'low')
        m.bell(.49,57,.29,.17,'brass',1.24);m.bell(.69,76,.16,.35,'glass',.99)
    elif name=='fracture':
        for j in range(10): m.bell(float(r.uniform(0,.27)),int(r.integers(74,100)),r.uniform(.05,.16),r.uniform(-.8,.8),'glass',r.uniform(.20,.69))
        m.hit(.17,.68,'low'); m.at(0,noise(600,6500)*np.exp(-((t-.14)/.045)**2)*.40)
    elif name=='checkpoint':
        for i,(s,n) in enumerate([(0,62),(.13,69),(.44,72)]):m.bell(s,n,.30-i*.05,-.28+i*.22,'brass',1.08)
    else:
        m.at(0,noise(450,4500)*np.exp(-((t-.36)/.17)**2)*.34,.26);m.bell(.41,86,.24,-.18,'glass',1.1)
    return m.finish('fx_'+name,{'tap':.47,'step':.53,'gate':.80,'fracture':.72,'checkpoint':.65,'reveal':.64}[name])
if __name__=='__main__':
    OUT.mkdir(parents=True,exist_ok=True)
    ch=[(38,57,62,64),(34,53,60,65),(41,55,62,69),(33,52,59,62),(36,55,62,64),(32,55,60,67),(39,53,60,65),(33,55,59,64)]
    takes=[opening(),longcue('archive_lobby',.90,8,ch,'lobby'),longcue('archive_preview',.77,4,[ch[i] for i in (0,2,4,7)],'preview'),longcue('archive_play',.79,8,[ch[i] for i in (0,3,5,2,1,6,4,7)],'play'),stinger(True),stinger(False),finale()]
    takes += [effect(n,d) for n,d in [('tap',.29),('step',.34),('gate',1.95),('fracture',1.42),('checkpoint',1.76),('reveal',1.68)]]
    print(json.dumps(takes,indent=2))
