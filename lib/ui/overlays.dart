import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';
import '../game/imprint_art.dart';

class VeilPanel extends StatelessWidget{
  final String eyebrow,title; final String? body;final IconData emblem;
  final List<Widget> actions;
  const VeilPanel({super.key,required this.eyebrow,required this.title,
    this.body,required this.emblem,required this.actions});
  @override Widget build(BuildContext context)=>BlockSemantics(child:ColoredBox(
    color:const Color(0xea0c1519),child:SafeArea(child:Center(child:SingleChildScrollView(
      padding:const EdgeInsets.symmetric(horizontal:26,vertical:20),child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:410),child:Column(mainAxisSize:MainAxisSize.min,children:[
          Icon(emblem,size:28,color:gold),const SizedBox(height:14),Text(eyebrow,style:lettering()),
          const SizedBox(height:8),Text(title,textAlign:TextAlign.center,style:display(43)),
          if(body!=null)...[const SizedBox(height:14),Text(body!,textAlign:TextAlign.center,style:detail)],
          const SizedBox(height:22),...actions,
        ])))))));
}

class ResultScreen extends StatelessWidget{
  final GameController c;final VoidCallback onNext,onRetry,onLobby;
  const ResultScreen({super.key,required this.c,required this.onNext,required this.onRetry,required this.onLobby});
  @override Widget build(BuildContext context){
    final win=c.won,last=c.current==levels.length-1;
    final seal=win?ImprintSeal(index:c.current,size:72,color:gold):const GateSigil(size:57,color:Color(0xffbe9588));
    final line=win?(last?campaignEpilogue:c.story.recoveredLine):c.story.failureLine;
    Widget actions()=>Column(mainAxisSize:MainAxisSize.min,children:[
      SealAction(win?(last?'View chambers':'Next chamber'):'Try again',win?onNext:onRetry,icon:win?Icons.arrow_forward:Icons.replay),
      Wrap(alignment:WrapAlignment.center,spacing:6,children:[if(win) GhostAction('Replay',onRetry,icon:Icons.replay),GhostAction('Lobby',onLobby,icon:Icons.home_outlined)]),
    ]);
    Widget report(bool compact)=>Column(mainAxisSize:MainAxisSize.min,children:[
      if(!compact) seal,
      const SizedBox(height:6),Text('CHAMBER ${numerals[c.current]}   /   ${c.level.name.toUpperCase()}',textAlign:TextAlign.center,style:lettering(size:9)),
      const SizedBox(height:5),Text(win?'Gate unsealed':'The path fades',textAlign:TextAlign.center,style:display(compact?36:43)),
      const SizedBox(height:6),if(win) StarMarks(c.lives,size:23),
      const SizedBox(height:10),Text(line,textAlign:TextAlign.center,style:detail.copyWith(color:bone)),
      if(win)...[const SizedBox(height:10),Text('IMPRINT RECOVERED   /   ${c.story.artifact.toUpperCase()}',textAlign:TextAlign.center,style:lettering(size:9,color:realmColors[c.level.realm]))],
      const SizedBox(height:10),Wrap(alignment:WrapAlignment.center,spacing:12,children:[Text('SCORE  ${c.score}',style:lettering(size:9,color:mist)),Text('GATES  ${c.step} / ${c.maze.route.length}',style:lettering(size:9,color:mist))]),
    ]);
    return Material(color:const Color(0xe40a1418),child:SafeArea(child:LayoutBuilder(builder:(ctx,b){
      final wide=b.maxWidth>b.maxHeight*1.42;
      return Center(child:SingleChildScrollView(padding:EdgeInsets.symmetric(horizontal:wide?30:23,vertical:wide?8:20),child:ConstrainedBox(
        constraints:BoxConstraints(maxWidth:wide?740:500),child:wide?Row(children:[
          Expanded(flex:5,child:report(true)),const SizedBox(width:22),Expanded(flex:3,child:Column(mainAxisSize:MainAxisSize.min,children:[seal,const SizedBox(height:12),actions()])),
        ]):Column(mainAxisSize:MainAxisSize.min,children:[report(false),const SizedBox(height:20),actions()]),
      )));
    })));
  }
}

class CampaignScreen extends StatelessWidget{
  final GameController c;final VoidCallback onBack;final ValueChanged<int> onSelect;
  const CampaignScreen({super.key,required this.c,required this.onBack,required this.onSelect});
  @override Widget build(BuildContext context)=>Material(color:ink,child:SafeArea(child:Center(child:ConstrainedBox(
    constraints:const BoxConstraints(maxWidth:740),child:Column(children:[
    Padding(padding:const EdgeInsets.fromLTRB(12,5,18,4),child:Row(children:[
      SigilButton('Back to lobby',Icons.arrow_back_rounded,onBack),const SizedBox(width:12),
      Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text('CHAMBERS',style:lettering(size:10,color:bone)),Text('CAMPAIGN ATLAS',style:lettering(size:8,color:mist,spacing:1.2))])),
      Text('${c.completed} / 12',style:lettering(size:10,color:gold,spacing:.9)),
    ])),
    Expanded(child:ListView.builder(padding:const EdgeInsets.fromLTRB(16,3,16,30),itemCount:3,itemBuilder:(ctx,act){
      final first=act*4;final chapter=campaignStory[first];
      return Padding(padding:const EdgeInsets.only(bottom:19),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        SizedBox(height:MediaQuery.sizeOf(ctx).height<460?84:132,child:ClipRRect(borderRadius:BorderRadius.circular(3),child:Stack(fit:StackFit.expand,children:[
          ExcludeSemantics(child:Image.asset('assets/art/act_${act+1}.webp',fit:BoxFit.cover,alignment:const Alignment(0,-.12),errorBuilder:(ctx,e,st)=>ColoredBox(color:realmColors[act].withAlpha(30)))),
          const DecoratedBox(decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.centerLeft,end:Alignment.centerRight,
            colors:[Color(0xe60b171a),Color(0x200b171a)]))),
          Positioned(left:15,right:12,bottom:13,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${chapter.chapterLabel}  /  ${realmNames[act].toUpperCase()}',style:lettering(size:8,color:realmColors[act],spacing:1.1)),
            Text(chapter.chapterTitle,style:display(26)),
          ])),
        ]))),
        for(int i=first;i<first+4;i++) Builder(builder:(context){
          final level=levels[i],locked=i>c.unlocked;
          return Semantics(button:true,enabled:!locked,label:locked?'${level.name}, locked':null,child:Material(color:i==c.current?const Color(0xff1f3032):Colors.transparent,
            child:InkWell(onTap:locked?null:()=>onSelect(i),child:Container(constraints:const BoxConstraints(minHeight:51),
              padding:const EdgeInsets.fromLTRB(13,9,13,9),decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:Color(0x4d617a78)))),
              child:Row(children:[
                SizedBox(width:34,child:Text((i+1).toString().padLeft(2,'0'),style:lettering(size:11,color:locked?mist:gold,spacing:1.5))),
                Expanded(child:Text(level.name,style:TextStyle(color:locked?mist:bone,fontSize:16,fontWeight:locked?FontWeight.w400:FontWeight.w600))),
                if(locked) const Icon(Icons.lock_outline,size:16,color:mist)
                else ...[if(c.stars[i]>0) ImprintSeal(index:i,size:29,color:realmColors[act]),StarMarks(c.stars[i]),const SizedBox(width:8),const Icon(Icons.chevron_right,size:18,color:gold)],
              ])))));
        }),
      ]));
    })),
  ])))));
}

class SettingsPanel extends StatelessWidget {
  final GameController c; final VoidCallback onClose,onMixEnd;
  final double music,effects; final void Function(double,double) onMix;
  const SettingsPanel({super.key,required this.c,required this.onClose,required this.music,required this.effects,required this.onMix,required this.onMixEnd});
  @override Widget build(BuildContext context)=>_BookPage('OPTIONS','Settings',onClose,[
    _Setting(icon:Icons.visibility_outlined,label:'Study mode',hint:'Keep the preview open until you’re ready.',
        value:c.study?'On':'Off',onPressed:c.toggleStudy),
    _Setting(icon:Icons.volume_up_outlined,label:'Sound & touch',hint:'Master sound, native score, effects and haptic feedback.',
        value:c.sound?'On':'Off',onPressed:c.toggleSound),
    _MixFader(label:'Music',value:music,enabled:c.sound,onChange:(v)=>onMix(v,effects),onEnd:onMixEnd),
    _MixFader(label:'Effects',value:effects,enabled:c.sound,onChange:(v)=>onMix(music,v),onEnd:onMixEnd),
    _Setting(icon:Icons.accessibility_new_rounded,label:'Camera motion',hint:'Reduce movement, or follow your device setting.',
        value:switch(c.motion){'auto'=>'System','less'=>'Reduced',_=>'Full'},onPressed:c.toggleMotion),
    const SizedBox(height:20),Text('Your expedition is saved on this device.',style:detail.copyWith(fontSize:12)),
  ]);
}
class _MixFader extends StatelessWidget{
  final String label;final double value;final bool enabled;
  final ValueChanged<double> onChange;final VoidCallback onEnd;
  const _MixFader({required this.label,required this.value,required this.enabled,required this.onChange,required this.onEnd});
  @override Widget build(BuildContext context)=>Row(children:[
    SizedBox(width:66,child:Text(label,style:detail.copyWith(color:bone))),Expanded(child:Slider(value:value,onChanged:enabled?onChange:null,
      activeColor:gold,inactiveColor:const Color(0xff39494b),onChangeEnd:(_)=>onEnd(),
      semanticFormatterCallback:(v)=>'${(v*100).round()} percent ${label.toLowerCase()}')),
    SizedBox(width:38,child:Text('${(value*100).round()}%',style:lettering(size:10,color:mist,spacing:0))),
  ]);
}
class _Setting extends StatelessWidget {
  final String label,hint,value; final IconData icon;final VoidCallback onPressed;
  const _Setting({required this.icon,required this.label,required this.hint,required this.value,required this.onPressed});
  @override Widget build(BuildContext context)=>Semantics(button:true,label:'$label, $value',hint:hint,excludeSemantics:true,onTap:onPressed,child:
    Material(color:Colors.transparent,child:InkWell(onTap:onPressed,child:Padding(padding:const EdgeInsets.symmetric(vertical:14),child:
      Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Icon(icon,color:gold,size:21),const SizedBox(width:12),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(label,style:const TextStyle(color:bone,fontWeight:FontWeight.w600,fontSize:16)),
          const SizedBox(height:4),Text(hint,style:detail.copyWith(fontSize:12)),
        ])),const SizedBox(width:10),Text(value,style:const TextStyle(color:gold,fontWeight:FontWeight.w600)),
        const Icon(Icons.chevron_right,size:17,color:gold),
      ])))));
}

class HelpPanel extends StatelessWidget{
  final VoidCallback onClose;const HelpPanel({super.key,required this.onClose});
  @override Widget build(BuildContext context)=>_BookPage('FIELD GUIDE','How to play',onClose,[
    _Instruction('01','Read the maze','Trace a route from the start to the exit. Tap the map icon for a north-up chart: the green circle marks the start, the gold diamond marks the exit.'),
    _Instruction('02','Walk the route','Drag the left stick to walk. At a junction, approach the gate you remember or tap its compass direction on the right. The keeper walks through it.'),
    _Instruction('03','Tie your own knots','While the map is visible, tap Thread knots to note up to three compass directions. They are your own guesses, not the solution.'),
    _Instruction('04','Keep your light','Wrong gates cost a life and take you back to a checkpoint. Reach the exit to open the next chamber. For an untimed preview, enable Study mode in Settings.'),
    const SizedBox(height:16),SealAction('Got it',onClose,icon:Icons.check_rounded),
  ]);
}
class _Instruction extends StatelessWidget {
  final String index,title,body;const _Instruction(this.index,this.title,this.body);
  @override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.only(bottom:16),child:Row(
    crossAxisAlignment:CrossAxisAlignment.start,children:[Padding(padding:const EdgeInsets.only(top:4),child:
      Text(index,style:lettering(size:10))),const SizedBox(width:14),Expanded(child:
      Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(title,style:display(23)),const SizedBox(height:5),Text(body,style:detail)]))]));
}
class _BookPage extends StatelessWidget{
  final String eyebrow,title;final VoidCallback onClose;final List<Widget> children;
  const _BookPage(this.eyebrow,this.title,this.onClose,this.children);
  @override Widget build(BuildContext context)=>BlockSemantics(child:ColoredBox(color:const Color(0xf710191c),child:SafeArea(
    child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:570),child:LayoutBuilder(builder:(context,b){
      final h=math.min(26.0,b.maxHeight*.05);
      return Column(children:[Padding(padding:const EdgeInsets.fromLTRB(14,8,16,6),child:Row(children:[
        SigilButton('Back',Icons.arrow_back_rounded,onClose),const Spacer(),const GateSigil(size:25)])),
        Expanded(child:ListView(padding:EdgeInsets.fromLTRB(24,h,24,24),children:[
          Text(eyebrow,style:lettering()),const SizedBox(height:8),Text(title,style:display(40)),
          const SizedBox(height:16),const FineRule(),const SizedBox(height:20),...children,
        ]))]);
    }))))));
}

class MissionBrief extends StatelessWidget{
  final GameController c;final VoidCallback onClose,onStart;
  const MissionBrief({super.key,required this.c,required this.onClose,required this.onStart});
  @override Widget build(BuildContext context)=>_BookPage('MISSION BRIEFING   /   ${c.story.chapterLabel}',c.story.place,onClose,[
    Row(crossAxisAlignment:CrossAxisAlignment.start,children:[ImprintSeal(index:c.current,size:48,color:realmColors[c.level.realm]),const SizedBox(width:14),Expanded(child:Text(c.story.objective,style:display(26)))]),
    const SizedBox(height:15),Text(c.story.brief,style:detail.copyWith(color:bone,fontSize:16)),
    const SizedBox(height:24),Text('FIELD NOTE',style:lettering(size:9)),const SizedBox(height:5),Text(c.story.tutorial,style:detail),
    const SizedBox(height:14),Text('${c.level.seconds} SECOND PREVIEW  /  ${c.maze.route.length} GATES',style:lettering(size:9,color:mist)),
    const SizedBox(height:20),Align(alignment:Alignment.centerLeft,child:SealAction('Start chamber',onStart,icon:Icons.arrow_forward)),
  ]);
}

