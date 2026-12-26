import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'astrolabe.dart';
import 'material_finish.dart';
export 'material_finish.dart';

const gold = Color(0xffe4ca8a);
const bone = Color(0xfff2eee1);
const mist = Color(0xffc5cbc3);
const ink = Color(0xff101719);
const realmNames = ['Verdant Ruins','Twilight Hollow','The Ember Vault'];
const realmColors = [Color(0xffa3dbbe), Color(0xffc9b8eb), Color(0xfff2b28c)];
const numerals = ['I','II','III','IV','V','VI','VII','VIII','IX','X','XI','XII'];

TextStyle lettering({double size=10, Color color=gold, double spacing=2.2}) =>
    TextStyle(fontFamily:'ArchiveMono',fontSize:size, letterSpacing:spacing, fontWeight:FontWeight.w700,
        color:color, height:1.3, shadows:const [Shadow(color:Colors.black,blurRadius:5)]);
TextStyle display(double size,{Color color=bone}) => TextStyle(fontFamily:'ArchiveSerif',
    fontSize:size, color:color, fontWeight:FontWeight.w700, height:1.03,
    letterSpacing:-.7, shadows:const [Shadow(color:Color(0x66000000),blurRadius:12)]);
const detail = TextStyle(color:mist,fontSize:14,height:1.5,letterSpacing:.15);

class GateSigil extends StatelessWidget {
  final double size;
  final Color color;
  const GateSigil({super.key, this.size=32, this.color=gold});
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension:size,
    child: CustomPaint(painter:_SigilPainter(color)));
}
class _SigilPainter extends CustomPainter {
  final Color color;
  const _SigilPainter(this.color);
  @override void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 48, size.height / 48);
    final outline = Paint()..color=color..style=PaintingStyle.stroke..strokeWidth=1.5..strokeJoin=StrokeJoin.round;
    Path shape(List<Offset> points, [bool close=false]) {
      final path=Path()..moveTo(points.first.dx,points.first.dy);
      for(final e in points.skip(1)) { path.lineTo(e.dx,e.dy); }
      if(close) path.close();
      return path;
    }
    canvas.drawPath(shape(const [Offset(24,2),Offset(45,24),Offset(24,46),Offset(3,24)],true),outline);
    canvas.drawPath(shape(const [Offset(12,29),Offset(12,21),Offset(24,9),Offset(36,21),Offset(36,29)]),outline);
    canvas.drawPath(shape(const [Offset(18,31),Offset(18,23),Offset(24,17),Offset(30,23),Offset(30,31),Offset(24,37),Offset(18,31)]),outline);
    canvas.drawPath(shape(const [Offset(24,22),Offset(27,26),Offset(24,30),Offset(21,26)],true),Paint()..color=color);
  }
  @override bool shouldRepaint(_SigilPainter old)=>color!=old.color;
}

class FineRule extends StatelessWidget {
  final double width;
  final Color color;
  const FineRule({super.key,this.width=70,this.color=gold});
  @override Widget build(BuildContext context) => SizedBox(width:width,height:8,
    child:CustomPaint(painter:_RulePainter(color)));
}
class _RulePainter extends CustomPainter {
  final Color color;
  const _RulePainter(this.color);
  @override void paint(Canvas c, Size s) {
    final p=Paint()..color=color..strokeWidth=.8;
    c.drawLine(Offset(0,s.height/2),Offset(s.width-9,s.height/2),p);
    c.drawPath(Path()..moveTo(s.width-8,4)..lineTo(s.width-4,.5)..lineTo(s.width,4)..lineTo(s.width-4,7.5)..close(),p);
  }
  @override bool shouldRepaint(_RulePainter old)=>old.color!=color;
}

String? gameControlId(String s)=>switch(s.toLowerCase()){'skip intro'=>'mm_skip_intro','enter the maze'||'continue journey'=>'mm_begin','pause game'=>'mm_pause','resume'=>'mm_resume','i’m ready'||'begin run'=>'mm_skip_preview',_=>null};

class SigilButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  const SigilButton(this.label,this.icon,this.onPressed,{super.key});
  @override Widget build(BuildContext context) => Semantics(identifier:gameControlId(label),container:true,button:true,label:label,
    child:Tooltip(message:label,excludeFromSemantics:true,
      child:Material(color:const Color(0xa1151b1d),shape:const CircleBorder(side:BorderSide(color:Color(0x667c8374),width:.8)),
        child:InkWell(customBorder:const CircleBorder(),onTap:onPressed,
            child:SizedBox.square(dimension:48,child:CustomPaint(painter:const RelicBezel(),child:Icon(icon,color:bone,size:21)))))));
}

class SealAction extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  const SealAction(this.label,this.onPressed,{super.key,this.icon=Icons.chevron_right_rounded});
  @override State<SealAction> createState()=>_SealActionState();
}
class _SealActionState extends State<SealAction>{
  bool _pressed=false;
  @override Widget build(BuildContext context) {
    final active=widget.onPressed!=null;
    return Semantics(identifier:gameControlId(widget.label),container:true,button:true,enabled:active,
      child:Material(color:Colors.transparent,shape:const StadiumBorder(),clipBehavior:Clip.antiAlias,
        child:InkWell(onTap:widget.onPressed,onHighlightChanged:(v)=>setState(()=>_pressed=v),
          child:CustomPaint(painter:MaterialFinish(enabled:active,pressed:_pressed),
            child:ConstrainedBox(constraints:const BoxConstraints(minHeight:52),child:Padding(padding:const EdgeInsets.symmetric(horizontal:22,vertical:12),
              child:Row(mainAxisSize:MainAxisSize.min,children:[
                Flexible(child:Text(widget.label.toUpperCase(),maxLines:2,style:TextStyle(color:active?bone:mist,fontFamily:'ArchiveSerif',fontSize:15,letterSpacing:1.4,fontWeight:FontWeight.w700,shadows:const [Shadow(color:Colors.black,blurRadius:2,offset:Offset(0,1))]))),
                const SizedBox(width:24),Icon(widget.icon,color:brassLight,size:20),
              ])))))));
  }
}

class GhostAction extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  const GhostAction(this.label,this.onPressed,{super.key,this.icon});
  @override Widget build(BuildContext context)=>Semantics(identifier:gameControlId(label),container:true,child:FinishedPlate(radius:26,child:TextButton(
    style:TextButton.styleFrom(foregroundColor:bone,minimumSize:const Size(48,48),
        padding:const EdgeInsets.symmetric(horizontal:8),shape:const StadiumBorder(),backgroundColor:Colors.transparent),
    onPressed:onPressed,child:Row(mainAxisSize:MainAxisSize.min,mainAxisAlignment:MainAxisAlignment.center,children:[
      if(icon!=null)...[Icon(icon,size:18,color:brassLight),const SizedBox(width:8)],
      Flexible(child:Text(label,style:const TextStyle(letterSpacing:.5,fontSize:14,fontWeight:FontWeight.w500)))
    ]))));
}

class SceneScrim extends StatelessWidget {
  final bool forte;
  const SceneScrim({super.key,this.forte=false});
  @override Widget build(BuildContext context) => IgnorePointer(child:SizedBox.expand(child:DecoratedBox(
    decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topCenter,end:Alignment.bottomCenter,
      colors:forte ? const [Color(0xa3071012), Color(0x16071012), Color(0xd0071012), Color(0xfa070e10)] :
      const [Color(0xb3070c10),Color(0x00070c10),Color(0x00070c10),Color(0x9c070c10)],
      stops:forte ? const [0,.3,.78,1]:const [0,.24,.7,1],
    )))));
}

class StarMarks extends StatelessWidget {
  final int count;
  final double size;
  const StarMarks(this.count,{super.key,this.size=17});
  @override Widget build(BuildContext context)=>Semantics(label:'$count of 3 seals',child: ExcludeSemantics(child:
    Row(mainAxisSize:MainAxisSize.min,children:List.generate(3,(i)=>Padding(
      padding:const EdgeInsets.symmetric(horizontal:2),child:Transform.rotate(angle:math.pi/4,
        child:Container(width:size*.55,height:size*.55,decoration:BoxDecoration(
          border:Border.all(color:i<count ? gold : const Color(0xff777f72),width:.9),
          color:i<count ? gold : Colors.transparent))))))));
}


/// A real campaign reward, shown only where callers establish it was earned.
class RelicPortrait extends StatelessWidget {
  final int index;
  final double size;
  const RelicPortrait({super.key,required this.index,required this.size});
  @override Widget build(BuildContext context)=>SizedBox.square(dimension:size,child:CustomPaint(
    painter:const RelicBezel(),child:Center(child:ClipOval(child:SizedBox.square(dimension:size*.76,
      child:Image.asset('assets/art/relic_${(index+1).toString().padLeft(2,'0')}.webp',fit:BoxFit.cover,
        errorBuilder:(ctx,e,st)=>const ColoredBox(color:Color(0xff172824))))))));
}
