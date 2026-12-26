import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';

/// Artwork is a menu background only; gameplay uses the actual native surface.
class CinemaPlate extends StatelessWidget {
  final bool intro,reduced;
  const CinemaPlate({super.key,required this.intro,required this.reduced});
  @override Widget build(BuildContext context)=>ExcludeSemantics(child:RepaintBoundary(child:ClipRect(child:TweenAnimationBuilder<double>(
    key:ValueKey(intro),duration:Duration(milliseconds:reduced?0:9600),
    tween:Tween(begin:reduced?1.0:1.035,end:1.0),curve:Curves.easeOutSine,
    child:Image.asset('assets/art/landscape_${intro?'title':'lobby'}.webp',fit:BoxFit.cover,alignment:Alignment.center,errorBuilder:(context,e,st)=>const ColoredBox(color:ink)),
    builder:(context,z,child)=>Transform.scale(scale:z,alignment:Alignment.center,child:child),
  ))));
}

class CinemaIntro extends StatefulWidget {
  final VoidCallback onEnter;final bool reduced;
  const CinemaIntro({super.key,required this.onEnter,required this.reduced});
  @override State<CinemaIntro> createState()=>_CinemaIntroState();
}
class _CinemaIntroState extends State<CinemaIntro> with SingleTickerProviderStateMixin{
  late final AnimationController clock=AnimationController(vsync:this,duration:const Duration(milliseconds:9800))..forward();
  @override void dispose(){clock.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Colors.transparent,Color(0xc9091413)],stops:[.24,1]))),
    SafeArea(child:LayoutBuilder(builder:(ctx,b){
      final wide=b.maxWidth>b.maxHeight;
      return Padding(padding:const EdgeInsets.all(14),child:Stack(children:[
        Align(alignment:Alignment.topRight,child:GhostAction('Skip intro',widget.onEnter,icon:Icons.skip_next)),
        Align(alignment:wide?Alignment.centerRight:Alignment.bottomCenter,child:SizedBox(width:wide?b.maxWidth*.55:b.maxWidth-28,
          child:SingleChildScrollView(padding:const EdgeInsets.symmetric(vertical:48,horizontal:8),child:AnimatedBuilder(animation:clock,builder:(ctx,_){
            final scene=math.min(2,(clock.value*3).floor());
            return Column(mainAxisSize:MainAxisSize.min,children:[
              FittedBox(fit:BoxFit.scaleDown,child:Text('MEMORY MAZE',style:display(wide?math.min(72.0,math.max(48.0,b.maxWidth/18)):48,color:gold))),
              const FineRule(width:155),
              Text('The Lost Gate',style:display(wide?math.min(34.0,math.max(27.0,b.maxWidth/36)):27).copyWith(fontStyle:FontStyle.italic,letterSpacing:2.5)),
              const SizedBox(height:18),
              Text(campaignPrologue[scene],textAlign:TextAlign.center,style:detail.copyWith(color:bone)),
              const SizedBox(height:14),
              SealAction('Enter the ruins',widget.onEnter,icon:Icons.arrow_forward),
            ]);
          })))),
      ]));
    })),
  ]);
}

class CinemaLobby extends StatelessWidget {
  final GameController c;final VoidCallback onBegin,onCampaign,onSettings,onHelp,onArchive,onBrief;
  const CinemaLobby({super.key,required this.c,required this.onBegin,required this.onCampaign,required this.onSettings,required this.onHelp,required this.onArchive,required this.onBrief});
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(colors:[Color(0xe5091714),Color(0x35091714),Colors.transparent],stops:[0,.48,1]))),
    SafeArea(child:LayoutBuilder(builder:(ctx,b){
      final wide=b.maxWidth>b.maxHeight;
      return Stack(children:[
        Align(alignment:Alignment.topRight,child:Padding(padding:const EdgeInsets.all(8),child:Row(mainAxisSize:MainAxisSize.min,children:[
          SigilButton('How to play',Icons.help_outline,onHelp),SigilButton('Settings',Icons.settings_outlined,onSettings),
        ]))),
        Align(alignment:wide?Alignment.centerLeft:Alignment.bottomCenter,child:SizedBox(width:wide?math.max(280.0,b.maxWidth*.35):b.maxWidth,child:
          SingleChildScrollView(padding:const EdgeInsets.fromLTRB(22,40,16,16),child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
            const Center(child:GateSigil(size:30)),
            Text(c.level.name.toUpperCase(),textAlign:TextAlign.center,style:display(wide?math.min(52.0,math.max(36.0,b.maxWidth/24)):40,color:gold),maxLines:1,overflow:TextOverflow.ellipsis),
            Text('${c.story.chapterLabel}  /  ${c.completed} of 12',textAlign:TextAlign.center,style:lettering(size:9,color:mist,spacing:1)),
            const SizedBox(height:12),
            SealAction(c.stars.any((s)=>s>0)?'Continue journey':'Enter the maze',onBegin,icon:Icons.arrow_forward),
            const SizedBox(height:5),GhostAction('Chambers',onCampaign,icon:Icons.map_outlined),
            const SizedBox(height:3),GhostAction('Archive',onArchive,icon:Icons.bookmark_border),
            GhostAction('Briefing',onBrief,icon:Icons.description_outlined),
          ])))),
      ]);
    })),
  ]);
}
