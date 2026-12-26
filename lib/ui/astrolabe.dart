import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Materials from the Gemini Neon High visual board, drawn at logical resolution
/// to stay crisp and independent of device density or texture downloads.
const brassLight=Color(0xffe6cd90), brass=Color(0xffab854e),
      brassShade=Color(0xff4d3c2d), jadeLight=Color(0xffb4f3d1),
      jade=Color(0xff4a9f83), jadeDark=Color(0xff143c38);
const _tau=math.pi*2;

void milledRim(Canvas c,Offset o,double r,{bool active=true}){
  final rect=Rect.fromCircle(center:o,radius:r), p=Paint()..isAntiAlias=true;
  p.shader=SweepGradient(transform:const GradientRotation(-.65),colors:active
    ?const [brassShade,brassLight,brass,brassShade,brassLight,brass,brassShade]
    :const [Color(0xff293d3b),Color(0xff688079),Color(0xff263a37),Color(0xff688079),Color(0xff293d3b)]).createShader(rect);
  c.drawCircle(o,r,p);
  p.shader=null;p.color=const Color(0xff132a29);c.drawCircle(o,r*.929,p);
  p..style=PaintingStyle.stroke..strokeWidth=math.max(.5,r*.017)..color=active?brass:const Color(0xff4b6861);
  c.drawCircle(o,r*.905,p);
  for(int i=0;i<48;i++){
    final a=_tau*i/48, v=Offset(math.cos(a),math.sin(a));
    p.color=(i%4==0?brassLight:brass).withAlpha(active?(i%4==0?210:127):62);
    c.drawLine(o+v*r*.89,o+v*r*(i % 4 == 0 ? 0.78 : 0.85),p);
  }
}

void jadeLens(Canvas c,Offset o,double r,{bool lit=true}){
  final p=Paint()..isAntiAlias=true, rect=Rect.fromCircle(center:o,radius:r);
  p.shader=RadialGradient(center:const Alignment(-.37,-.5),radius:1.14,colors:lit
    ?const [Color(0xffaec6ab),Color(0xff638f75),Color(0xff365b49),Color(0xff1c372d),Color(0xff10231e)]
    :const [Color(0xff6b7771),Color(0xff3b4843),Color(0xff1a2523)]).createShader(rect);
  c.drawCircle(o,r,p);p.shader=null;
  p..style=PaintingStyle.stroke..strokeWidth=math.max(.65,r*.055)..color=(lit?jadeLight:brassShade).withAlpha(175);
  c.drawArc(rect.deflate(1),-2.75,1.7,false,p);
  p.color=(lit?jadeLight:Colors.white).withAlpha(lit?190:40);
  c.drawCircle(o,r*.84,p..strokeWidth=.55);
}

class JadeLives extends StatelessWidget{
  final int lives;const JadeLives(this.lives,{super.key});
  @override Widget build(BuildContext context)=>Semantics(label:'$lives lives remaining',child:ExcludeSemantics(child:
    CustomPaint(size:const Size(70,25),painter:_LifePainter(lives))));
}
class _LifePainter extends CustomPainter{
  final int lives;const _LifePainter(this.lives);
  @override void paint(Canvas c,Size s){
    final p=Paint()..color=brassShade..strokeWidth=2;
    c.drawLine(Offset(9,s.height/2),Offset(s.width-9,s.height/2),p);
    for(var i=0;i<3;i++){
      final o=Offset(11+i*24.0,s.height/2),r=9.0;
      c.drawCircle(o,r,p..color=i<lives?brass:brassShade);
      c.drawCircle(o,r-1,p..color=const Color(0xff102321));
      jadeLens(c,o,r-2,lit:i<lives);
    }
  }
  @override bool shouldRepaint(_LifePainter old)=>lives!=old.lives;
}
class AstrolabeClock extends StatelessWidget{
  final bool study;final double remaining,total;final double size;
  const AstrolabeClock({super.key,required this.study,required this.remaining,required this.total,this.size=65});
  @override Widget build(BuildContext context)=>Semantics(label:study?'Study mode, unlimited time':'${remaining.ceil()} seconds remaining',
    child:ExcludeSemantics(child:SizedBox.square(dimension:size,child:CustomPaint(
      painter:_ClockPainter(study?1:(remaining/total).clamp(0.0,1.0).toDouble()),
      child:Center(child:Text(study?'∞':'${remaining.ceil()}',style:TextStyle(color:const Color(0xffe7fbe9),fontFamily:study?'ArchiveSerif':'ArchiveMono',fontSize:size*.31,
        height:1,fontWeight:FontWeight.w600,shadows:const [Shadow(color:Color(0xff17372b),blurRadius:5)])))))));
}
class _ClockPainter extends CustomPainter{
  final double fraction;const _ClockPainter(this.fraction);
  @override void paint(Canvas c,Size s){
    final o=s.center(Offset.zero),r=s.shortestSide*.49,p=Paint()..isAntiAlias=true;
    milledRim(c,o,r);jadeLens(c,o,r*.64);
    p..style=PaintingStyle.stroke..strokeWidth=2.3..strokeCap=StrokeCap.round..color=const Color(0xffb6caaa);
    c.drawArc(Rect.fromCircle(center:o,radius:r*.718),-math.pi/2,_tau*fraction,false,p);
    p..style=PaintingStyle.fill..color=brassLight;
    for(int i=0;i<4;i++){
      final a=i*math.pi/2, v=Offset(math.cos(a),math.sin(a)),t=Offset(-v.dy,v.dx);
      final tip=o+v*r*.70, base=o+v*r*.81;
      c.drawPath(Path()..moveTo(tip.dx,tip.dy)..lineTo(base.dx+t.dx*2.5,base.dy+t.dy*2.5)..lineTo(base.dx-t.dx*2.5,base.dy-t.dy*2.5)..close(),p);
    }
  }
  @override bool shouldRepaint(_ClockPainter old)=>fraction!=old.fraction;
}
class JadeBanner extends StatelessWidget{
  final String text; const JadeBanner(this.text,{super.key});
  @override Widget build(BuildContext context)=>ExcludeSemantics(child:Container(
    constraints:const BoxConstraints(maxWidth:320),padding:const EdgeInsets.symmetric(horizontal:13,vertical:5),
    decoration:const BoxDecoration(gradient:LinearGradient(colors:[Color(0x30172f2a),Color(0xd7193731),Color(0x30172f2a)]),
      border:Border.symmetric(horizontal:BorderSide(color:Color(0x8aab9668),width:.65))),
    child:Text(text,textAlign:TextAlign.center,maxLines:2,style:const TextStyle(fontFamily:'ArchiveMono',fontSize:9,letterSpacing:1.45,color:Color(0xffd4e9d6),fontWeight:FontWeight.w600))));
}

class InstrumentBezel extends CustomPainter{
  const InstrumentBezel();
  @override void paint(Canvas c,Size s){
    final o=s.center(Offset.zero),r=s.shortestSide*.49;
    milledRim(c,o,r);
    jadeLens(c,o,r*.70);
  }
  @override bool shouldRepaint(InstrumentBezel old)=>false;
}

/// Sparse corner filigree keeps the center clear; labels and actions remain
/// independently accessible and are never baked into the game image.
class InstrumentFrame extends StatelessWidget{
  const InstrumentFrame({super.key});
  @override Widget build(BuildContext context)=>IgnorePointer(child:ExcludeSemantics(child:RepaintBoundary(
    child:CustomPaint(painter:const _FramePainter(),child:const SizedBox.expand()))));
}
class _FramePainter extends CustomPainter{
  const _FramePainter();
  @override void paint(Canvas c,Size s){
    if(s.shortestSide<120)return;
    final line=Paint()..style=PaintingStyle.stroke..strokeWidth=.8..isAntiAlias=true;
    for(var i=0;i<4;i++){
      c.save();c.translate(i%2==1?s.width:0,i>=2?s.height:0);c.scale(i%2==1?-1.0:1.0,i>=2?-1.0:1.0);
      line.color=brassLight.withAlpha(150);
      c.drawPath(Path()..moveTo(3,39)..lineTo(3,3)..lineTo(47,3)..moveTo(3,24)..lineTo(23,4)..moveTo(9,31)..lineTo(9,10)..lineTo(31,10),line);
      c.drawCircle(const Offset(12.5,13),3.4,line);
      jadeLens(c,const Offset(12.5,13),2.3);
      c.restore();
    }
  }
  @override bool shouldRepaint(_FramePainter old)=>false;
}

/// Worn metal and smoked glass for the landscape relic controls. Muted patina,
/// fine engravings and a narrow highlight avoid toy-like saturated surfaces.
class RelicBezel extends CustomPainter {
  final bool active;
  const RelicBezel({this.active=true});
  @override void paint(Canvas c,Size s){
    final o=s.center(Offset.zero),r=s.shortestSide*.49,rect=Rect.fromCircle(center:o,radius:r);
    canvasShadow(c,o,r);
    final p=Paint()..shader=SweepGradient(colors:active?
      const [Color(0xff3c362b),Color(0xff9a8660),Color(0xffc7b68a),Color(0xff574630),Color(0xff82785b),Color(0xff3c362b)]:
      const [Color(0xff29302a),Color(0xff495044),Color(0xff29302a)]).createShader(rect);
    c.drawCircle(o,r,p);
    p.shader=null;p.color=const Color(0xff171c17);c.drawCircle(o,r*.925,p);
    p.color=const Color(0xff9b8b64);c.drawCircle(o,r*.902,p);
    p.color=const Color(0xff182a25);c.drawCircle(o,r*.878,p);
    p.shader=const RadialGradient(center:Alignment(-.5,-.65),colors:[Color(0xff34413a),Color(0xff172421),Color(0xff0a1412)]).createShader(rect);
    c.drawCircle(o,r*.83,p);
    p.shader=null;
    final random=math.Random(7164);
    for(var i=0;i<84;i++){
      final a=random.nextDouble()*math.pi*2;
      final d=r*(.845+random.nextDouble()*.14);
      final v=Offset(math.cos(a),math.sin(a));
      p.color=i.isEven?const Color(0x9b3d3828):const Color(0x66b2a382);
      c.drawCircle(o+v*d,.27+random.nextDouble()*.35,p);
    }
    for(var i=0;i<34;i++){
      final a=random.nextDouble()*math.pi*2;
      final d=r*.76*math.sqrt(random.nextDouble());
      p.color=i.isEven?const Color(0x423a6652):const Color(0x4509110f);
      c.drawCircle(o+Offset(math.cos(a),math.sin(a))*d,.26+random.nextDouble()*.36,p);
    }
    p..style=PaintingStyle.stroke..strokeWidth=.8..color=const Color(0xff617e6b);
    c.drawCircle(o,r*.83,p);
    for(var i=0;i<28;i++){
      final a=i*math.pi/14,v=Offset(math.cos(a),math.sin(a));
      p.color=(i%7==0?const Color(0xffb7aa85):const Color(0xff786e51)).withAlpha(active?155:70);
      c.drawLine(o+v*r*.86,o+v*r*(i % 7 == 0 ? 0.95 : 0.91),p);
    }
    p.color=const Color(0x805d6653);p.strokeWidth=.5;
    for(var i=0;i<10;i++){
      final a=i*2.39996,v=Offset(math.cos(a),math.sin(a)),t=Offset(-v.dy,v.dx);
      c.drawLine(o+v*r*.94-t*1.4,o+v*r*.94+t*1.4,p);
    }
  }
  void canvasShadow(Canvas c,Offset o,double r){
    c.drawShadow(Path()..addOval(Rect.fromCircle(center:o,radius:r)),Colors.black,3,false);
  }
  @override bool shouldRepaint(RelicBezel old)=>active!=old.active;
}
