import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';

/// Player-written memory aid. Never reads the solution or fills a knot for the player.
class ThreadNotebook extends StatelessWidget {
  final GameController c;
  final VoidCallback onClose;
  const ThreadNotebook({super.key,required this.c,required this.onClose});
  @override Widget build(BuildContext context) => BlockSemantics(child:Material(
    color:const Color(0xf50c181d),child:SafeArea(child:Center(child:SingleChildScrollView(
      padding:const EdgeInsets.all(22),child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:460),
      child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
        Row(children:[const GateSigil(size:26),const SizedBox(width:12),Expanded(child:Text('MEMORY TOOL  /  OPTIONAL',style:lettering(size:9))),SigilButton('Close knots',Icons.close,onClose)]),
        const SizedBox(height:12),Text('Thread knots',style:display(36)),const SizedBox(height:8),
        const Text('Tie up to three directions you want to remember. These are your notes, not hints. The preview clock keeps running.',style:detail),
        const SizedBox(height:18),Row(children:[
          for(int i=0;i<3;i++) Expanded(child:Container(margin:const EdgeInsets.only(right:6),padding:const EdgeInsets.symmetric(vertical:10),
            decoration:BoxDecoration(border:Border.all(color:i<c.knots.length?gold:const Color(0xff4b5a5b))),
            child:Column(children:[Text('${i+1}',style:lettering(size:9,color:mist)),Text(i<c.knots.length?cardinal[c.knots[i]]:'·',style:display(18))]))),
        ]),
        const SizedBox(height:12),Wrap(spacing:6,runSpacing:6,children:[for(int i=0;i<4;i++)
          Semantics(label:'Tie ${cardinal[i]}',button:true,child:FinishedPlate(radius:10,child:OutlinedButton(onPressed:c.knots.length==3?null:()=>c.tieKnot(i),
            style:OutlinedButton.styleFrom(minimumSize:const Size(52,48),foregroundColor:bone),child:Text(cardinal[i][0]))))]),
        Row(children:[TextButton(onPressed:c.knots.isEmpty?null:c.undoKnot,child:const Text('Undo knot')),const Spacer(),GhostAction('Done',onClose,icon:Icons.check)]),
      ])))))));
}

