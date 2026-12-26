#!/usr/bin/env python3
"""Verify every shipped offline soundtrack / effect via an independent full Vorbis decode."""
from pathlib import Path
import json, subprocess
import numpy as np
base=Path(__file__).resolve().parents[2]/'android/app/src/main/res/raw'
durations={'archive_intro':20,'archive_lobby':43.2,'archive_preview':18.48,'archive_play':37.92,'archive_win':8.4,'archive_loss':7.4,'archive_finale':14.2,'fx_tap':.29,'fx_step':.34,'fx_gate':1.95,'fx_fracture':1.42,'fx_checkpoint':1.76,'fx_reveal':1.68}
assert {p.stem for p in base.glob('*.ogg')}==set(durations), 'cue inventory mismatch'
for k,d in durations.items():
 p=base/(k+'.ogg')
 info=json.loads(subprocess.check_output(['ffprobe','-v','error','-of','json','-show_streams',p]))['streams'][0]
 assert info['codec_name']=='vorbis' and int(info['sample_rate'])==32000 and info['channels']==2,k
 x=np.frombuffer(subprocess.check_output(['ffmpeg','-v','error','-i',p,'-f','f32le','-acodec','pcm_f32le','-']),'<f4').reshape(-1,2)
 assert abs(len(x)/32000-d)<.015 and np.isfinite(x).all(),(k,len(x),d)
 peak=np.max(np.abs(x));rms=np.sqrt(np.mean(x*x))
 assert .18<peak<.985 and .006<rms<.44,(k,peak,rms)
 is_loop=k in {'archive_lobby','archive_preview','archive_play'}
 seam=np.max(np.abs(x[0]-x[-1]))
 if is_loop: assert seam<.10,(k,seam)
 print(f'{k:18} {len(x)/32000:7.3f}s  stereo 32kHz | {20*np.log10(peak):6.2f} dBFS peak | {20*np.log10(rms):6.2f} RMS | seam {seam:.4f}')
