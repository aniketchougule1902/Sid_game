import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Original procedurally painted physical surfaces: oxidised bronze rim,
/// smoked-glass insert and irregular micrograin. No image/network dependency.
enum PlateMaterial { bronze, darkMetal, paper }
class MaterialFinish extends CustomPainter {
  final PlateMaterial material;
  final double radius;
  final bool enabled;
  final bool pressed;
  const MaterialFinish({this.material=PlateMaterial.bronze,this.radius=26,this.enabled=true,this.pressed=false});
  @override void paint(Canvas canvas,Size size){
    if(size.isEmpty||size.width<4||size.height<4)return;
    final paper=material==PlateMaterial.paper;
    final dark=material==PlateMaterial.darkMetal;
    final rect=Offset.zero&size;
    final outer=RRect.fromRectAndRadius(rect.deflate(.8),Radius.circular(radius));
    final edge=math.min(3.0,size.shortestSide*.075);
    final inner=RRect.fromRectAndRadius(rect.deflate(edge+1),Radius.circular(math.max(0,radius-edge)));
    final p=Paint()..isAntiAlias=true;
    canvas.drawShadow(Path()..addRRect(outer),Colors.black.withAlpha(215),pressed?1:4,false);
    p.shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:paper?
      const [Color(0xffcdb184),Color(0xff836443),Color(0xffb69768),Color(0xff6d553c)]:
      (enabled?const [Color(0xffd0bb8b),Color(0xff62553b),Color(0xffa39771),Color(0xff4c4933),Color(0xff958466)]:
      const [Color(0xff777461),Color(0xff3b4135),Color(0xff696b57),Color(0xff39392e)])).createShader(rect);
    canvas.drawRRect(outer,p);
    p.shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:paper?
      const [Color(0xffdac9a3),Color(0xffd4b887),Color(0xffe7d5ad),Color(0xffb89a69)]:
      (pressed?const [Color(0xff111c19),Color(0xff17241f),Color(0xff0d1715)]:
      (dark?const [Color(0xff293a32),Color(0xff192823),Color(0xff151f1d)]:
      const [Color(0xff47594a),Color(0xff283b32),Color(0xff152823),Color(0xff10211d)]))).createShader(rect);
    canvas.drawRRect(inner,p);
    canvas.save();canvas.clipRRect(inner);
    final random=math.Random(48117);
    final quantity=(size.width*size.height/48).clamp(40,900).toInt();
    final shadow=<Offset>[],highlight=<Offset>[];
    for(int i=0;i<quantity;i++){
      final pt=Offset(random.nextDouble()*size.width,random.nextDouble()*size.height);
      (i.isEven?shadow:highlight).add(pt);
    }
    p.shader=null;p..strokeCap=StrokeCap.round..strokeWidth=paper ? 0.8 : 0.55..color=paper?const Color(0x3b785b3c):const Color(0x47050e0a);
    canvas.drawPoints(ui.PointMode.points,shadow,p);
    p.color=paper?const Color(0x55fff4d0):const Color(0x4a99ad8a);
    canvas.drawPoints(ui.PointMode.points,highlight,p);
    if(!paper){
      p..color=const Color(0x3d96b49a)..strokeWidth=.45;
      for(var i=0;i<quantity~/11;i++){
        final q=Offset(random.nextDouble()*size.width,random.nextDouble()*size.height);
        canvas.drawLine(q,q+Offset(2+random.nextDouble()*8,random.nextDouble()*.7),p);
      }
    } else {
      p..color=const Color(0x238d7048)..strokeWidth=.6;
      for(var i=0;i<quantity~/9;i++){
        final q=Offset(random.nextDouble()*size.width,random.nextDouble()*size.height);
        canvas.drawLine(q,q+Offset(1+random.nextDouble()*3,1+random.nextDouble()*2),p);
      }
    }
    canvas.restore();
    p..style=PaintingStyle.stroke..strokeWidth=.7..color=paper?const Color(0xffa28761):const Color(0xff677a62);
    canvas.drawRRect(inner,p);
    p..strokeWidth=.6..color=paper?const Color(0xfff1dfbd):const Color(0xffbaac84);
    final r=rect.deflate(1.3);
    canvas.drawRRect(RRect.fromRectAndRadius(r,Radius.circular(math.max(0,radius-1))),p);
    // A narrow upper bevel gives a convincing, not glowing, directional reflection.
    p..strokeWidth=.8..color=paper?const Color(0x80fff4d9):const Color(0x80e0cba0);
    final left=math.min(size.width*.25,radius+3);
    canvas.drawLine(Offset(left,2.5),Offset(size.width-left,2.5),p);
  }
  @override bool shouldRepaint(MaterialFinish old)=>old.material!=material||old.radius!=radius||old.enabled!=enabled||old.pressed!=pressed;
}

/// Layout-neutral wrapper for texture painting under text and tap targets.
class FinishedPlate extends StatelessWidget {
  final Widget child; final PlateMaterial material;final double radius;
  const FinishedPlate({super.key,required this.child,this.material=PlateMaterial.darkMetal,this.radius=10});
  @override Widget build(BuildContext context)=>CustomPaint(painter:MaterialFinish(material:material,radius:radius),child:child);
}
