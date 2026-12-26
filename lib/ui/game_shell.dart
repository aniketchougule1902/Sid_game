import 'dart:async';
import 'dart:math' as math;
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
  int _retry=0;
  int? _pendingLevel;
  Timer? _intro;
  String _lastPhase='intro';
  int _lastLives=3, _lastStep=0;
  bool get _active=>c.phase=='play'||c.phase=='preview';

  @override void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    c.addListener(_feedback);
    _intro=Timer(const Duration(seconds:5),_finishIntro);
  }
  @override void didChangeDependencies(){
    super.didChangeDependencies();
    c.setSystemReducedMotion(MediaQuery.disableAnimationsOf(context));
  }
  @override void didChangeAppLifecycleState(AppLifecycleState state){
    if(state!=AppLifecycleState.resumed && _active && !c.isPaused) c.pause();
  }
  void _feedback(){
    if(c.sound && c.phase=='play' && _lastPhase=='play') {
      if(c.lives<_lastLives) { HapticFeedback.heavyImpact(); SystemSound.play(SystemSoundType.click); }
      else if(c.step>_lastStep) HapticFeedback.selectionClick();
    }
    if(c.phase=='result' && _lastPhase!='result' && c.sound) HapticFeedback.mediumImpact();
    _lastLives=c.lives; _lastStep=c.step; _lastPhase=c.phase;
  }
  void _tap() { if(c.sound) { HapticFeedback.selectionClick(); SystemSound.play(SystemSoundType.click); } }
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
    _intro?.cancel(); c.removeListener(_feedback);
    WidgetsBinding.instance.removeObserver(this); super.dispose();
  }
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:c,builder:(context,_){
    final phase=c.phase;
    return PopScope(
      canPop:phase=='lobby' && _sheet==null,
      onPopInvokedWithResult:(popped,_) { if(!popped) _back(); },
      child:Scaffold(body:Stack(fit:StackFit.expand,children:[
        NativeScene(controller:c,onError:_rendererStatus,retry:_retry),
        if(phase=='intro' || phase=='campaign' || (!_ready && phase=='lobby'))
          ExcludeSemantics(child:Image.asset(phase=='intro'?'assets/art/intro.png':'assets/art/lobby.png',fit:BoxFit.cover,
            alignment:const Alignment(.22,-.16),errorBuilder:(ctx,err,st)=>const SizedBox.shrink())),
        if(phase=='lobby' && _ready && !c.reducedMotion)
          IgnorePointer(child:TweenAnimationBuilder<double>(
            tween:Tween(begin:1,end:0),duration:const Duration(milliseconds:1400),
            curve:const Interval(.2,1,curve:Curves.easeInOut),
            builder:(ctx,a,child)=>Opacity(opacity:a,child:child),
            child:ExcludeSemantics(child:Image.asset('assets/art/lobby.png',fit:BoxFit.cover,
              alignment:const Alignment(.22,-.16),errorBuilder:(ctx,err,st)=>const SizedBox.shrink())))),
        if(phase=='intro') _Intro(onEnter:_finishIntro,reduced:c.reducedMotion),
        if(phase=='lobby') _Lobby(c:c,onBegin:()=>_begin(c.current),onCampaign:(){_tap();c.showCampaign();},
            onSettings:()=>_open('settings'),onHelp:()=>_open('help')),
        if(phase=='campaign') CampaignScreen(c:c,onBack:c.showLobby,onSelect:_begin),
        if(_active) GameHud(c:c,onPause:c.pause,onSkip:c.skipPreview,onGate:(dir){_tap();c.chooseGate(dir);}),
        if(phase=='result') ResultScreen(c:c,onNext:(){
          _tap(); if(c.current<levels.length-1){ c.nextLevel(); } else { c.showCampaign(); }
        },onRetry:(){_tap();c.restart();},onLobby:c.showLobby),
        if(_active && c.isPaused && _sheet==null)
          VeilPanel(eyebrow:'THE EXPEDITION',title:'Paused',emblem:Icons.pause_rounded,actions:[
            SealAction('Resume',c.resume,icon:Icons.play_arrow_rounded),
            GhostAction('Restart chamber',c.restart,icon:Icons.replay_rounded),
            GhostAction('How to play',()=>_open('help'),icon:Icons.explore_outlined),
            GhostAction('Return to lobby',c.showLobby,icon:Icons.home_outlined),
          ]),
        if(!c.reducedMotion) IgnorePointer(
          child:TweenAnimationBuilder<double>(key:ValueKey('veil:$phase'),
            tween:Tween(begin:.62,end:0),duration:const Duration(milliseconds:440),curve:Curves.easeOutCubic,
            builder:(ctx,shade,_)=>ColoredBox(color:Color.fromRGBO(6,12,15,shade)))),
        if(_sheet=='settings') SettingsPanel(c:c,onClose:_close),
        if(_sheet=='help') HelpPanel(onClose:_close),
        if(_sheet=='graphics') VeilPanel(eyebrow:'NATIVE 3D',title:_rendererIssue==null?'Waking the ruins':'Graphics unavailable',
          emblem:Icons.view_in_ar,body:_rendererIssue==null?(_active?'Restoring the 3D scene. Your expedition is paused.':'Preparing your chamber. Your run will begin when the 3D scene is ready.'):
              'The game couldn’t start its 3D surface. Retry on this device, or use an Android device with OpenGL ES 3 support.',
          actions:[if(_rendererIssue!=null) SealAction('Retry graphics',_retryScene,icon:Icons.refresh),
            GhostAction(_active?'Return to lobby':'Back',(){_close();if(_active)c.showLobby();})]),
      ])));
  });
}

class _Intro extends StatelessWidget {
  final VoidCallback onEnter; final bool reduced;
  const _Intro({required this.onEnter,required this.reduced});
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    const SceneScrim(forte:true),
    SafeArea(child:LayoutBuilder(builder:(context,b){
      final short=b.maxHeight<430;
      return Padding(padding:EdgeInsets.fromLTRB(24,12,24,short?8:28),child:Column(children:[
        Align(alignment:Alignment.topRight,child:GhostAction('Skip intro',onEnter,icon:Icons.skip_next_rounded)),
        const Spacer(),
        TweenAnimationBuilder<double>(tween:Tween(begin:reduced?1:0,end:1),duration:Duration(milliseconds:reduced?0:1050),
          builder:(ctx,t,child)=>Opacity(opacity:t,child:Transform.translate(offset:Offset(0,(1-t)*12),child:child)),
          child:Column(mainAxisSize:MainAxisSize.min,children:[
            GateSigil(size:short?30:44),const SizedBox(height:12),
            Text('S I D    G A M E',style:lettering(size:11,spacing:2)),const SizedBox(height:12),
            FittedBox(fit:BoxFit.scaleDown,child:Text('MEMORY MAZE',style:display(short?48:58).copyWith(letterSpacing:1.5))),
            const SizedBox(height:12),Text('Keep the path. Trust your memory.',textAlign:TextAlign.center,style:detail.copyWith(color:bone)),
          ])),
        const Spacer(),GhostAction('Enter the ruins',onEnter,icon:Icons.keyboard_double_arrow_right),
      ]));
    })),
  ]);
}

class _Lobby extends StatelessWidget {
  final GameController c;
  final VoidCallback onBegin,onCampaign,onSettings,onHelp;
  const _Lobby({required this.c,required this.onBegin,required this.onCampaign,required this.onSettings,required this.onHelp});
  @override Widget build(BuildContext context){
    final lvl=c.level, replay=c.stars.any((s)=>s>0);
    return Stack(fit:StackFit.expand,children:[const SceneScrim(forte:true),
      SafeArea(child:LayoutBuilder(builder:(context,b){
        final wide=b.maxWidth>b.maxHeight*1.3, short=b.maxHeight<400;
        final margin=wide?32.0:24.0;
        return Padding(padding:EdgeInsets.fromLTRB(margin,short?8:16,margin,short?12:24),child:Column(children:[
          Row(children:[const GateSigil(size:24),const SizedBox(width:10),Expanded(child:Text('MEMORY MAZE',style:lettering(size:11,color:bone))),
            SigilButton('How to play',Icons.help_outline_rounded,onHelp),const SizedBox(width:8),
            SigilButton('Settings',Icons.tune_rounded,onSettings)]),
          const Spacer(),
          Align(alignment:Alignment.bottomLeft,child:ConstrainedBox(constraints:BoxConstraints(maxWidth:math.min(b.maxWidth,550)),child:
            Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Row(children:[FineRule(width:42,color:realmColors[lvl.realm]),const SizedBox(width:10),
                Flexible(child:Text('REALM ${numerals[lvl.realm]}  /  ${realmNames[lvl.realm].toUpperCase()}',style:lettering(size:10,color:realmColors[lvl.realm],spacing:1.6)))]),
              SizedBox(height:short?6:12),
              FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(lvl.name,style:display(short?46:66))),
              const SizedBox(height:6),
              Text('Chamber ${numerals[c.current]}   ·   ${lvl.seconds}s to remember',style:detail.copyWith(color:bone)),
              SizedBox(height:short?10:22),
              Wrap(spacing:18,runSpacing:2,crossAxisAlignment:WrapCrossAlignment.center,children:[
                SealAction(replay?'Continue journey':'Enter the maze',onBegin,icon:Icons.arrow_forward_rounded),
                GhostAction('Chambers',onCampaign,icon:Icons.grid_view_rounded),
              ]),
            ]))),
        ]));
      })),
    ]);
  }
}
