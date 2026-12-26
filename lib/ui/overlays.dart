import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';

class VeilPanel extends StatelessWidget{
  final String eyebrow,title; final String? body;final IconData emblem;
  final List<Widget> actions;
  const VeilPanel({super.key,required this.eyebrow,required this.title,
    this.body,required this.emblem,required this.actions});
  @override Widget build(BuildContext context)=>BlockSemantics(child:ColoredBox(
    color:const Color(0xed0c1519),child:SafeArea(child:Center(child:SingleChildScrollView(
      padding:const EdgeInsets.symmetric(horizontal:26,vertical:20),child:ConstrainedBox(
        constraints:const BoxConstraints(maxWidth:410),child:Column(mainAxisSize:MainAxisSize.min,children:[
          Icon(emblem,size:28,color:gold),const SizedBox(height:14),Text(eyebrow,style:lettering()),
          const SizedBox(height:8),Text(title,textAlign:TextAlign.center,style:display(43)),
          if(body!=null)...[const SizedBox(height:14),Text(body!,textAlign:TextAlign.center,style:detail)],
          const SizedBox(height:22),...actions,
        ])))))));
}

class ResultScreen extends StatelessWidget{
  final GameController c; final VoidCallback onNext,onRetry,onLobby;
  const ResultScreen({super.key,required this.c,required this.onNext,required this.onRetry,required this.onLobby});
  @override Widget build(BuildContext context){
    final win=c.won;
    return ColoredBox(color:const Color(0x88081013),child:SafeArea(child:LayoutBuilder(builder:(context,b){
      final short=b.maxHeight<440;
      return Center(child:SingleChildScrollView(padding:EdgeInsets.symmetric(horizontal:20,vertical:short?10:24),
        child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:520),child:Column(mainAxisSize:MainAxisSize.min,children:[
          GateSigil(size:short?31:55,color:win?gold:const Color(0xffc7988d)),SizedBox(height:short?8:22),
          Text('CHAMBER ${numerals[c.current]}  /  ${c.level.name.toUpperCase()}',textAlign:TextAlign.center,style:lettering()),
          const SizedBox(height:9),Text(win?'Gate unsealed':'The path fades',textAlign:TextAlign.center,style:display(short?38:48)),
          const SizedBox(height:12),if(win) StarMarks(c.lives,size:26),
          const SizedBox(height:9),Text(win?(c.current==levels.length-1?'The final vault is yours.':'The next chamber is open.'):'Take another look at the map and try a different turn.',
              textAlign:TextAlign.center,style:detail),
          const SizedBox(height:9),Text('SCORE  ${c.score}',style:lettering(color:bone)),
          SizedBox(height:short?13:23),SealAction(win?(c.current==levels.length-1?'View chambers':'Next chamber'):'Try again',win?onNext:onRetry,
              icon:win?Icons.arrow_forward_rounded:Icons.replay_rounded),
          Wrap(alignment:WrapAlignment.center,spacing:12,children:[
            if(win) GhostAction('Replay',onRetry,icon:Icons.replay_rounded),
            GhostAction('Lobby',onLobby,icon:Icons.home_outlined),
          ]),
        ]))));
    })));
  }
}

class CampaignScreen extends StatelessWidget{
  final GameController c;final VoidCallback onBack; final ValueChanged<int> onSelect;
  const CampaignScreen({super.key,required this.c,required this.onBack,required this.onSelect});
  @override Widget build(BuildContext context)=>ColoredBox(color:const Color(0xe90c1519),child:SafeArea(child:
    Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:650),child:Column(children:[
      Padding(padding:const EdgeInsets.fromLTRB(14,8,18,8),child:Row(children:[
        SigilButton('Back to lobby',Icons.arrow_back_rounded,onBack),const SizedBox(width:14),
        Expanded(child:Text('EXPEDITION JOURNAL',style:lettering())),
        Text('${c.completed} / ${levels.length}',style:lettering(size:10,color:mist,spacing:1)),
      ])),
      Expanded(child:ListView.builder(padding:const EdgeInsets.fromLTRB(24,12,24,30),
        itemCount:levels.length,itemBuilder:(context,i){
          final level=levels[i],locked=i>c.unlocked;
          return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            if(i%4==0)...[
              SizedBox(height:i==0?0:24),
              Row(children:[FineRule(width:32,color:realmColors[level.realm]),const SizedBox(width:9),
                Text('REALM ${numerals[level.realm]}',style:lettering(size:9,color:realmColors[level.realm]))]),
              const SizedBox(height:5),Text(realmNames[level.realm],style:display(31)),const SizedBox(height:12),
            ],
            Semantics(button:true,enabled:!locked,label:locked?'${level.name}, locked':null,
              child:Material(color:Colors.transparent,child:InkWell(onTap:locked?null:()=>onSelect(i),child:Container(
                padding:const EdgeInsets.symmetric(vertical:12,horizontal:3),
                decoration:const BoxDecoration(border:Border(bottom:BorderSide(color:Color(0x444f615d),width:.7))),
                child:Row(children:[
                  SizedBox(width:38,child:Text(numerals[i],style:display(19,color:locked?Colors.white38:gold))),
                  Expanded(child:Text(level.name,style:TextStyle(color:locked?Colors.white54:bone,fontSize:16))),
                  if(locked) const Icon(Icons.lock_outline_rounded,size:16,color:Colors.white38)
                  else ...[StarMarks(c.stars[i]),const SizedBox(width:12),const Icon(Icons.chevron_right,size:19,color:gold)],
                ]))))),
          ]);
        })),
    ])))));
}

class SettingsPanel extends StatelessWidget {
  final GameController c; final VoidCallback onClose;
  const SettingsPanel({super.key,required this.c,required this.onClose});
  @override Widget build(BuildContext context)=>_BookPage('OPTIONS','Settings',onClose,[
    _Setting(icon:Icons.volume_up_outlined,label:'Sound & touch',hint:'System taps and haptic feedback.',
        value:c.sound?'On':'Off',onPressed:c.toggleSound),
    _Setting(icon:Icons.accessibility_new_rounded,label:'Camera motion',hint:'Reduce movement, or follow your device setting.',
        value:switch(c.motion){'auto'=>'System','less'=>'Reduced',_=>'Full'},onPressed:c.toggleMotion),
    _Setting(icon:Icons.visibility_outlined,label:'Study mode',hint:'Keep the preview open until you’re ready.',
        value:c.study?'On':'Off',onPressed:c.toggleStudy),
    const SizedBox(height:20),Text('Your expedition is saved on this device.',style:detail.copyWith(fontSize:12)),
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
    _Instruction('03','Keep your light','Wrong gates cost a life and take you back to a checkpoint. Reach the exit to open the next chamber. For an untimed preview, enable Study mode in Settings.'),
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
