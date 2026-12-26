#!/usr/bin/env python3
"""Exercise the unmodified Flutter app on a dedicated Android QA emulator via ADB.
No coordinates are guessed: every activated control must be in the real Android
accessibility hierarchy. Screenshots are captured from SurfaceFlinger, including GLES.
"""
import argparse, pathlib, re, subprocess, time, xml.etree.ElementTree as ET, json
PKG = 'com.sidgame.memory_maze'
def adb(*args, timeout=20, check=True):
    return subprocess.run(['adb', *args], check=check, stdout=subprocess.PIPE, stderr=subprocess.PIPE, timeout=timeout)
def dump():
    # Animating games can remain busy; Android's idle-aware dump may occasionally fail.
    r=adb('shell','uiautomator','dump','--compressed','/sdcard/mm_qa_window.xml',timeout=15,check=False)
    if r.returncode or b'ERROR' in r.stdout:return None
    try: return ET.fromstring(adb('exec-out','cat','/sdcard/mm_qa_window.xml').stdout)
    except (ET.ParseError,subprocess.CalledProcessError): return None
def locate(root,ids,labels):
    if root is None:return None
    ns=list(root.iter('node'))
    for key in ids:
        for n in ns:
            v=n.get('resource-id','').rsplit('/',1)[-1]
            if v==key:return n
    for label in labels:
        for n in ns:
            # Flutter can merge child semantics with the button. Match an entire
            # line, never a brittle partial label or a neighboring control.
            strings=(n.get('text','')+'\n'+n.get('content-desc','')).casefold().splitlines()
            if label.casefold() in (s.strip() for s in strings):return n
    return None
def wait(ids=(),labels=(),limit=30):
    start=time.monotonic()
    while time.monotonic()-start<limit:
        n=locate(dump(),ids,labels)
        if n is not None:return n
        time.sleep(.25)
    raise RuntimeError(f'Accessible control did not appear: {ids} / {labels}')
def tap(node):
    x,y,X,Y=map(int,re.findall(r'\d+',node.get('bounds','')))
    if X<=x or Y<=y:raise RuntimeError('Empty Android tap target')
    adb('shell','input','tap',str((x+X)//2),str((y+Y)//2))
def capture(out,name):
    p=out/(name+'.png')
    data=adb('exec-out','screencap','-p').stdout
    if not data.startswith(b'\x89PNG\r\n\x1a\n') or len(data)<2500:raise RuntimeError(f'Invalid screen: {name}')
    p.write_bytes(data)
def record(out,name,root):
    if root is not None: ET.ElementTree(root).write(out/(name+'.xml'),encoding='utf-8')
def main():
    parser=argparse.ArgumentParser();parser.add_argument('output',type=pathlib.Path);parser.add_argument('--route',required=True,type=pathlib.Path);args=parser.parse_args()
    route=json.loads(args.route.read_text());assert isinstance(route,list) and len(route)==3 and all(x in ('North','East','South','West') for x in route)
    out=args.output;out.mkdir(parents=True,exist_ok=True)
    adb('shell','input','keyevent','KEYCODE_WAKEUP');adb('shell','wm','dismiss-keyguard',check=False)
    adb('shell','settings','put','system','accelerometer_rotation','0');adb('shell','settings','put','system','user_rotation','0')
    adb('logcat','-c');adb('shell','am','force-stop',PKG)
    # Enable accessibility querying only for this emulator. Start uiautomator after launch.
    adb('shell','am','start','-W','-n',PKG+'/.MainActivity',timeout=50)
    try:
        time.sleep(.8);capture(out,'01-launch')
        root=dump();n=locate(root,['mm_skip_intro'],['Skip intro','Enter the ruins'])
        if n is not None: record(out,'01-launch',root);tap(n)
        begin=wait(['mm_begin'],['Enter the maze','Continue journey','Begin expedition'],45)
        capture(out,'02-lobby');record(out,'02-lobby',dump())
        # Exercise real modals and chapter navigation before launching gameplay.
        for control, closing, slug in [('Chambers','Back to lobby','atlas'),('Archive','Back','archive'),('Briefing','Back','briefing'),('Settings','Back','settings')]:
            tap(wait([], [control]));back=wait([], [closing])
            time.sleep(.25);capture(out,'02-'+slug);record(out,'02-'+slug,dump());tap(back)
        tap(wait(['mm_begin'],['Enter the maze','Continue journey','Begin expedition']))
        # On the first entry into the chamber the playable observation timer begins.
        time.sleep(.65);capture(out,'03-observation')
        root=dump();record(out,'03-observation',root)
        skip=locate(root,['mm_skip_preview'],["I’m ready","I'm ready",'Begin run','Enter chamber'])
        if skip is not None:tap(skip)
        wait(['mm_move'],['Movement stick'],50)
        capture(out,'04-native-gameplay');record(out,'04-native-gameplay',dump())
        pause=wait(['mm_pause'],['Pause game']);tap(pause)
        resume=wait(['mm_resume'],['Resume']);capture(out,'05-paused');tap(resume)
        wait(['mm_move'],['Movement stick']);time.sleep(.25)
        adb('shell','input','keyevent','KEYCODE_HOME');time.sleep(.4)
        adb('shell','am','start','-W','-n',PKG+'/.MainActivity')
        resume=wait(['mm_resume'],['Resume'],25);capture(out,'06-background-return');tap(resume)
        wait(['mm_move'],['Movement stick'])
        for index, direction in enumerate(route,1):
            # Exact heading from the real campaign generator, not hidden device state.
            gate=wait([], [direction+' gate'])
            if gate.get('enabled')=='false':raise RuntimeError(f'Expected {direction} gate to be enabled')
            tap(gate)
            if index==1:
                time.sleep(.45);capture(out,'07-physical-crossing')
            if index<len(route):
                wait([], [f'{index} of {len(route)} gates crossed'],30)
        wait([],['Next chamber'],35);capture(out,'08-first-chamber-clear');record(out,'08-first-chamber-clear',dump())
        tap(wait([],['Lobby']));tap(wait([],['Archive']));wait([],['Chalk nub']);capture(out,'09-earned-archive')
        if not adb('shell','pidof',PKG).stdout.strip():raise RuntimeError('App process not running')
        logs=adb('logcat','-d','-s','AndroidRuntime:E','MemoryMaze:E','flutter:E').stdout.decode('utf8','replace')
        (out/'logcat-errors.txt').write_text(logs)
        if re.search(r'FATAL EXCEPTION|E MemoryMaze\s*: Native renderer|Unhandled Exception:|E/flutter.*\[ERROR:',logs):
            raise RuntimeError('App or native renderer emitted a fatal error (see logcat-errors.txt)')
        gfx=adb('shell','dumpsys','gfxinfo',PKG,'framestats').stdout
        (out/'emulator-gfxinfo.txt').write_bytes(gfx)
        (out/'result.json').write_text(json.dumps({'status':'passed','device':adb('shell','getprop','ro.product.model').stdout.decode().strip(),'abi':adb('shell','getprop','ro.product.cpu.abi').stdout.decode().strip(),'scope':'stock app, accessibility-driven, SurfaceFlinger frame capture; emulator, not physical-device performance'},indent=2))
    except Exception:
        capture(out,'failure-last-frame');record(out,'failure-last-window',dump())
        (out/'failure-logcat.txt').write_bytes(adb('logcat','-d','-s','AndroidRuntime:E','MemoryMaze:E','flutter:E').stdout)
        raise
if __name__=='__main__':main()
