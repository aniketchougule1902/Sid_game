import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';
import 'astrolabe.dart';

class ChronicleScreen extends StatelessWidget{
  final GameController c;
  final VoidCallback onClose;
  const ChronicleScreen({super.key,required this.c,required this.onClose});
  @override Widget build(BuildContext context){
    final earned=c.archive;
    return BlockSemantics(child:Material(color:const Color(0xff10211d),child:SafeArea(child:Center(child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:820),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Padding(padding:const EdgeInsets.fromLTRB(12,6,18,0),child:Row(children:[SigilButton('Back',Icons.arrow_back,onClose),const SizedBox(width:12),Expanded(child:Text('THE KEEPER’S RECORD',style:lettering(size:10))),Text('${earned.length} / 12',style:lettering(size:10,color:bone))])),
      Expanded(child:ListView(padding:const EdgeInsets.fromLTRB(24,18,24,34),children:[
        Text('Archive',style:display(42)),const SizedBox(height:7),const Text('The objects Ori brings back remember things the city forgot.',style:detail),
        const SizedBox(height:22),
        if(earned.isEmpty) Container(padding:const EdgeInsets.all(20),decoration:BoxDecoration(border:Border.all(color:brass),borderRadius:BorderRadius.circular(10),color:const Color(0xff26372d)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          const GateSigil(size:40),const SizedBox(height:14),Text('An empty shelf',style:display(26)),const SizedBox(height:8),
          const Text('Reach the exit in Mossgate to recover the first imprint.',style:detail),
        ])),
        for(final record in earned) Container(margin:const EdgeInsets.only(bottom:14),padding:const EdgeInsets.fromLTRB(15,4,4,8),decoration:BoxDecoration(color:const Color(0xff26362d),border:Border.all(color:brass),borderRadius:BorderRadius.circular(8)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[RelicPortrait(index:record.index,size:76),const SizedBox(width:8),Expanded(child:Text('IMPRINT ${(record.index+1).toString().padLeft(2,'0')}  /  ${record.place.toUpperCase()}',style:lettering(size:9,color:realmColors[record.index~/4])))]),
          const SizedBox(height:6),Text(record.artifact,style:display(25)),const SizedBox(height:5),Text(record.recoveredLine,style:detail),
        ])),
        if(earned.length==12) Padding(padding:const EdgeInsets.only(top:14),child:Text(campaignEpilogue,style:display(21))),
      ]))
    ]))))));
  }
}

