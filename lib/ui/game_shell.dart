import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import '../audio/archive_audio.dart';
import 'cinema.dart';
import 'archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../game/game_controller.dart';
import 'hud.dart';
import 'native_scene.dart';
import 'ornaments.dart';
import 'overlays.dart';

class GameShell extends StatefulWidget {
  const GameShell({super.key,required this.controller});
  final GameController controller;
  @override State<GameShell> createState()=>_GameShellState();
}

class _GameShellState extends State<GameShell> with WidgetsBindingObserver {
  GameController get c=>widget.controller;
  String? _sheet;
  String? _rendererIssue;
  bool _ready=false;
  bool _foreground=true, _wasTraveling=false, _lastSound=true, _wasRejected=false;
  int _mixRevision=0;
  double _music=.8, _effects=.9;
  String _audioScene='';
  Timer? _footsteps;
  String get _scene => !_foreground?'pause':_active && c.isPaused?'pause':c.phase=='result'?(c.won?(c.current==levels.length-1?'finale':'win'):'loss'):c.phase=='campaign'?'lobby':c.phase;
  void _updateAudio(){final s=_scene;if(s!=_audioScene){_audioScene=s;ArchiveAudio.scene(s);}}
  void _mix(){ArchiveAudio.mix(music:c.sound?_music:0,effects:c.sound?_effects:0);}
  Future<void> _loadMix() async {final rev=_mixRevision;try {final p=await SharedPreferences.getInstance();if(!mounted||rev!=_mixRevision)return;setState((){_music=(p.getDouble('sid.music.v2')??.8).clamp(0.0,1.0).toDouble();_effects=(p.getDouble('sid.effects.v2')??.9).clamp(0.0,1.0).toDouble();});_mix();}catch(_){} }
  void _setMix(double m,double e){_mixRevision++;setState((){_music=m;_effects=e;});_mix();}
  Future<void> _saveMix() async {final m=_music,e=_effects;try{final p=await SharedPreferences.getInstance();await p.setDouble('sid.music.v2',m);await p.setDouble('sid.effects.v2',e);}catch(_){} }
  int _retry=0;
  int? _pendingLevel;
  Timer? _intro;
  String _lastPhase='intro';
  int _lastStep=0;
  bool get _active=>c.phase=='play'||c.phase=='preview';

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.addListener(_feedback);
    _lastSound=c.sound;_mix();_updateAudio();unawaited(_loadMix());
    _intro=Timer(const Duration(seconds:10),_finishIntro);
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    c.setSystemReducedMotion(MediaQuery.disableAnimationsOf(context));
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    _foreground=state==AppLifecycleState.resumed;_updateAudio();
    if(state!=AppLifecycleState.resumed && _active && !c.isPaused) c.pause();
  }
  void _feedback(){
    _updateAudio(); if(_lastSound!=c.sound){_lastSound=c.sound;_mix();}
    if(_wasTraveling!=(c.isTraveling && !c.isPaused) || c.phase!='play'){
      _footsteps?.cancel(); _footsteps=null;
      if(c.isTraveling && !c.isPaused && c.phase=='play'){
        if(c.sound)ArchiveAudio.cue('gate');
        _footsteps=Timer.periodic(const Duration(milliseconds:480),(_){if(mounted&&_foreground&&c.sound&&!c.isPaused)ArchiveAudio.cue('step');});
      }
    }
    _wasTraveling=c.isTraveling && !c.isPaused;
    if(c.sound && c.phase=='play' && _lastPhase=='play') {
      if(c.gateRejected && !_wasRejected) { HapticFeedback.heavyImpact(); ArchiveAudio.cue('fracture'); }
      else if(c.step>_lastStep) {HapticFeedback.selectionClick(); ArchiveAudio.cue(c.step%3==0?'checkpoint':'reveal');}
    }
    if(c.phase=='result' && _lastPhase!='result' && c.sound) HapticFeedback.mediumImpact();
    _wasRejected=c.gateRejected; _lastStep=c.step; _lastPhase=c.phase;
  }
  void _tap() { if(c.sound) { HapticFeedback.selectionClick(); ArchiveAudio.cue('tap'); } }
  void _finishIntro(){ if(mounted && c.phase=='intro') c.showLobby(); }
  void _open(String page){_tap(); setState(()=>_sheet=page);}
  void _close(){setState((){_sheet=null;_pendingLevel=null;});}
  void _begin(int index){ _tap(); if(!_ready){
    setState((){_pendingLevel=index;_sheet='graphics';});return;
  } c.startLevel(index); }
  void _back(){
    if (_sheet!=null) { _close(); return; }
    if(c.phase=='intro') { _finishIntro(); return; }
    if(_active) { if(c.isPaused) { c.resume(); } else { c.pause(); } return; }
    if(c.phase!='lobby') { c.showLobby(); return; }
  }
  void _rendererStatus(String? issue) {
    if(!mounted) return;
    if(issue!=null && _active) { c.pause(); }
    final pending = _pendingLevel;
    setState(() {
      _rendererIssue=issue;
      _ready=issue==null;
      if(issue!=null && _active) _sheet='graphics';
      if(issue==null && _sheet=='graphics') {_sheet=null;_pendingLevel=null;}
    });
    if(issue==null && pending!=null) c.startLevel(pending);
  }
  void _retryScene(){
    setState((){_retry++; _rendererIssue=null; _ready=false; _sheet='graphics';});
  }
  @override void dispose(){
    _intro?.cancel(); _footsteps?.cancel(); ArchiveAudio.scene('pause'); c.removeListener(_feedback);
    WidgetsBinding.instance.removeObserver(this); super.dispose();
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:c,builder:(context,_){
    final phase=c.phase;
    return PopScope(
      canPop:phase=='lobby' && _sheet==null,
      onPopInvokedWithResult:(popped,_) { if(!popped) _back(); },
      child:Scaffold(body:Stack(fit:StackFit.expand,children:[
        NativeScene(controller:c,onError:_rendererStatus,retry:_retry),
        if(phase=='intro' || phase=='campaign' || phase=='lobby')
          CinemaPlate(intro:phase=='intro',reduced:c.reducedMotion),
        if(phase=='intro') CinemaIntro(onEnter:_finishIntro,reduced:c.reducedMotion),
        if(phase=='lobby') CinemaLobby(c:c,onBegin:()=>_begin(c.current),onCampaign:(){_tap();c.showCampaign();},
            onSettings:()=>_open('settings'),onHelp:()=>_open('help'),onArchive:()=>_open('archive'),onBrief:()=>_open('brief')),
        if(phase=='campaign') CampaignScreen(c:c,onBack:c.showLobby,onSelect:_begin),
        if(_active) GameHud(c:c,onPause:(){_tap();c.pause();},onSkip:(){_tap();c.skipPreview();},onGate:(dir){_tap();c.chooseGate(dir);}),
        if(phase=='result') ResultScreen(c:c,onNext:(){
          _tap(); if(c.current<levels.length-1){ c.nextLevel(); } else { c.showCampaign(); }
        },onRetry:(){_tap();c.restart();},onLobby:c.showLobby),
        if(_active && c.isPaused && _sheet==null)
          VeilPanel(eyebrow:'THE EXPEDITION',title:'Paused',emblem:Icons.pause_rounded,actions:[
            SealAction('Resume',c.resume,icon:Icons.play_arrow_rounded),
            GhostAction('Restart chamber',c.restart,icon:Icons.replay_rounded),
            GhostAction('Settings',()=>_open('settings'),icon:Icons.tune),
            GhostAction('How to play',()=>_open('help'),icon:Icons.explore_outlined),
            GhostAction('Return to lobby',c.showLobby,icon:Icons.home_outlined),
          ]),
        if(!c.reducedMotion) IgnorePointer(
          child:TweenAnimationBuilder<double>(key:ValueKey('veil:$phase'),
            tween:Tween(begin:.62,end:0),duration:const Duration(milliseconds:440),curve:Curves.easeOutCubic,
            builder:(ctx,shade,_)=>ColoredBox(color:Color.fromRGBO(6,12,15,shade)))),
        if(_sheet=='settings') SettingsPanel(c:c,onClose:_close,music:_music,effects:_effects,onMix:_setMix,onMixEnd:_saveMix),
        if(_sheet=='brief') MissionBrief(c:c,onClose:_close,onStart:(){_close();_begin(c.current);}),
        if(_sheet=='archive') ChronicleScreen(c:c,onClose:_close),
        if(_sheet=='help') HelpPanel(onClose:_close),
        if(_sheet=='graphics') VeilPanel(eyebrow:'NATIVE 3D',title:_rendererIssue==null?'Waking the ruins':'Graphics unavailable',
          emblem:Icons.view_in_ar,body:_rendererIssue==null?(_active?'Restoring the 3D scene. Your expedition is paused.':'Preparing your chamber. Your run will begin when the 3D scene is ready.'):
              'The game couldn’t start its 3D surface. Retry on this device, or use an Android device with OpenGL ES 3 support.',
          actions:[if(_rendererIssue!=null) SealAction('Retry graphics',_retryScene,icon:Icons.refresh),
            GhostAction(_active?'Return to lobby':'Back',(){_close();if(_active)c.showLobby();})]),
      ])));
  });
}

