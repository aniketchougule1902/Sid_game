import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';

/// Key art is used for menus only. The play surface remains the native renderer.
class CinemaPlate extends StatelessWidget {
  final bool intro,reduced;
  const CinemaPlate({super.key,required this.intro,required this.reduced});
  @override Widget build(BuildContext context)=>ExcludeSemantics(child:RepaintBoundary(child:ClipRect(child:TweenAnimationBuilder<double>(
    key:ValueKey(intro),duration:Duration(milliseconds:reduced?0:(intro?9600:13000)),
    tween:Tween(begin:reduced?1.0:1.055,end:1.0),curve:Curves.easeOutSine,
    child:LayoutBuilder(builder:(context,b){
      final landscape=b.maxWidth>b.maxHeight;
      return Image.asset('assets/art/bell_${intro?'intro':'lobby'}.webp',fit:BoxFit.cover,
        alignment:landscape?const Alignment(.2,-.34):(intro?const Alignment(-.25,-.35):const Alignment(.66,-.35)),
        errorBuilder:(context,error,trace)=>Image.asset('assets/art/${intro?'intro':'lobby'}.png',fit:BoxFit.cover));
    }),builder:(context,z,child)=>Transform.scale(scale:z,alignment:const Alignment(.5,-.32),child:child),
  ))));
}

Widget _safeStage(BuildContext ctx,BoxConstraints b,Widget child){
  final scale=MediaQuery.textScalerOf(ctx).scale(14)/14;
  if(b.maxHeight>=330 && scale<=1.35)return child;
  final minHeight=math.max(b.maxHeight,340*scale);
  return SingleChildScrollView(child:SizedBox(height:minHeight,child:child));
}

/// Three dramatic beats run on a single clock; reduced motion removes camera
/// motion/fades but leaves captions and an immediate skip intact.
class CinemaIntro extends StatefulWidget {
  final VoidCallback onEnter;final bool reduced;
  const CinemaIntro({super.key,required this.onEnter,required this.reduced});
  @override State<CinemaIntro> createState()=>_CinemaIntroState();
}
class _CinemaIntroState extends State<CinemaIntro> with SingleTickerProviderStateMixin{
  late final AnimationController clock=AnimationController(vsync:this,duration:const Duration(milliseconds:9800))..forward();
  @override void dispose(){clock.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    const SceneScrim(forte:true),
    SafeArea(child:LayoutBuilder(builder:(ctx,b){
      final short=b.maxHeight<440, gutter=short?26.0:24.0;
      return _safeStage(ctx,b,Padding(padding:EdgeInsets.fromLTRB(gutter,short?4:14,gutter,short?6:22),
        child:AnimatedBuilder(animation:clock,builder:(ctx,_){
          final scene=math.min(2,(clock.value*3).floor()), fraction=(clock.value*3-scene).clamp(0.0,1.0);
          return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Row(children:[const GateSigil(size:21),const SizedBox(width:10),Expanded(child:Text('SID GAME   /   ORIGINAL STORY',style:lettering(size:8,color:bone,spacing:1.3))),
              GhostAction('Skip intro',widget.onEnter,icon:Icons.skip_next_rounded)]),
            const Spacer(),
            Row(children:[const FineRule(width:32),const SizedBox(width:8),Text('PROLOGUE   •   THE FLOODLINE',style:lettering(size:9,spacing:1.6))]),
            SizedBox(height:short?7:13),
            Text('MEMORY MAZE',style:lettering(size:short?14:19,color:bone,spacing:3.8)),
            FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text('The Lost Gate',style:display(short?44:59))),
            const SizedBox(height:7),ConstrainedBox(constraints:const BoxConstraints(maxWidth:510),
              child:AnimatedSwitcher(duration:Duration(milliseconds:widget.reduced?0:240),child:Align(key:ValueKey(scene),alignment:Alignment.centerLeft,
              child:Text(campaignPrologue[scene],style:detail.copyWith(color:bone,fontSize:short?14:16))))),
            SizedBox(height:short?6:20),Row(children:[
              for(var i=0;i<3;i++) Expanded(child:Padding(padding:const EdgeInsets.only(right:5),child:
                LinearProgressIndicator(value:i<scene?1:i>scene?0:fraction,minHeight:2,backgroundColor:const Color(0x60768284),color:gold))),
              const SizedBox(width:12),GhostAction('Enter the ruins',widget.onEnter,icon:Icons.arrow_forward),
            ]),
          ]);
        })));
    })),
  ]);
}

class CinemaLobby extends StatelessWidget {
  final GameController c;final VoidCallback onBegin,onCampaign,onSettings,onHelp,onArchive,onBrief;
  const CinemaLobby({super.key,required this.c,required this.onBegin,required this.onCampaign,required this.onSettings,required this.onHelp,required this.onArchive,required this.onBrief});
  @override Widget build(BuildContext context)=>Stack(fit:StackFit.expand,children:[
    const SceneScrim(forte:true),
    SafeArea(child:LayoutBuilder(builder:(ctx,b){
      final wide=b.maxWidth>b.maxHeight*1.18,short=b.maxHeight<445, compact=b.maxWidth<370;
      final pad=wide?28.0:21.0;
      return _safeStage(ctx,b,Padding(padding:EdgeInsets.fromLTRB(pad,short?4:12,pad,short?6:18),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[const GateSigil(size:26),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('MEMORY MAZE',style:lettering(size:10,color:bone,spacing:2.1)),Text('THE LOST GATE',style:lettering(size:8,color:mist,spacing:1.1)),
        ])),SigilButton('How to play',Icons.help_outline,onHelp),const SizedBox(width:5),SigilButton('Settings',Icons.tune,onSettings)]),
        const Spacer(),
        ConstrainedBox(constraints:BoxConstraints(maxWidth:wide?430:550),child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
          Row(children:[FineRule(width:28,color:realmColors[c.level.realm]),const SizedBox(width:9),Expanded(child:Text('${c.story.chapterLabel}   /   ${c.story.chapterTitle.toUpperCase()}',style:lettering(size:9,color:realmColors[c.level.realm],spacing:1.5)))]),
          SizedBox(height:short?4:10),FittedBox(fit:BoxFit.scaleDown,alignment:Alignment.centerLeft,child:Text(c.level.name,style:display(short?47:65))),
          Text(c.story.objective,style:detail.copyWith(color:bone,fontSize:short?13:15)),SizedBox(height:short?10:15),
          Wrap(spacing:10,runSpacing:2,crossAxisAlignment:WrapCrossAlignment.center,children:[
            SealAction(c.stars.any((s)=>s>0)?'Continue journey':'Enter the maze',onBegin,icon:Icons.arrow_forward_rounded),
            GhostAction('Briefing',onBrief,icon:Icons.description_outlined),
          ]),
        ])),
        SizedBox(height:short?4:15),SizedBox(width:double.infinity,child:DecoratedBox(
          decoration:const BoxDecoration(border:Border(top:BorderSide(color:Color(0x5585a29d),width:.7))),
          child:Wrap(spacing:6,runSpacing:0,crossAxisAlignment:WrapCrossAlignment.center,children:[
            GhostAction('Chambers',onCampaign,icon:Icons.map_outlined),
            GhostAction('Archive',onArchive,icon:Icons.bookmark_border),
            if(!compact) Padding(padding:const EdgeInsets.symmetric(horizontal:6,vertical:4),
              child:Text('${c.completed.toString().padLeft(2,'0')} / 12',style:lettering(size:9,color:mist,spacing:.9))),
          ]))),
      ])));
    })),
  ]);
}

