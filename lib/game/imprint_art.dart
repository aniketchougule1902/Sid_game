/// Original, resolution-independent engravings for the twelve story records.
/// No external font, icon package, image download or runtime generation.
library;

import 'dart:math' as math;
import 'package:flutter/widgets.dart';

class ImprintSeal extends StatelessWidget {
  const ImprintSeal({super.key, required this.index, this.size = 52,
    this.color = const Color(0xffe1c38a)});
  final int index;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(dimension: size, child: CustomPaint(
      painter: _Etching(index.clamp(0, 11), color))),
  );
}

class _Etching extends CustomPainter {
  const _Etching(this.index, this.ink);
  final int index;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    final unit = math.min(size.width, size.height) / 72;
    canvas.translate((size.width - 72 * unit) / 2, (size.height - 72 * unit) / 2);
    canvas.scale(unit);
    final nib = Paint()..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round;
    final pigment = Paint()..style = PaintingStyle.fill;
    void trace(Path path, [double weight = 1.8, double alpha = .96]) {
      nib..color = ink.withAlpha((255 * alpha).round())..strokeWidth = weight;
      canvas.drawPath(path, nib);
    }
    void relief(Path path, [double alpha = .15]) {
      pigment.color = ink.withAlpha((255 * alpha).round());
      canvas.drawPath(path, pigment);
      trace(path);
    }
    void slash(double x, double y, double a, double b, [double w = 1.2, double opacity = .8]) =>
        trace(Path()..moveTo(x,y)..lineTo(a,b), w, opacity);
    void oval(double x, double y, double rx, double ry, [double weight = 1.5, double alpha = 1]) =>
        trace(Path()..addOval(Rect.fromCenter(center: Offset(x,y),width:rx*2,height:ry*2)), weight, alpha);
    void rivet(double x, double y) {
      pigment.color = ink; canvas.drawCircle(Offset(x,y), 1.4, pigment);
    }

    switch (index) {
      case 0: // Chalk: chipped mineral prism and a broken chalk line.
        relief(Path()..moveTo(15,45)..lineTo(20,38)..lineTo(48,18)..lineTo(55,21)
          ..lineTo(55,27)..lineTo(28,50)..lineTo(20,51)..close());
        trace(Path()..moveTo(20,38)..lineTo(26,40)..lineTo(28,50)..moveTo(26,40)..lineTo(53,20));
        slash(44,24,50,27,1,.5);slash(35,31,38,32);slash(20,51,17,53,2);
        trace(Path()..moveTo(15,56)..quadraticBezierTo(31,54,43,50),1.8,.65);
        slash(47,49,51,48,1.3,.52);
        break;
      case 1: // Punched brass ferry token; seven rim notches.
        relief(Path()..addOval(Rect.fromCircle(center:const Offset(36,36),radius:21)));
        oval(36,36,17.3,17.3,1,.7);
        for(var i=0;i<7;i++){
          final a=-2.40+i*.31;
          slash(36+15*math.cos(a),36+15*math.sin(a),36+17*math.cos(a),36+17*math.sin(a),1.3);
        }
        trace(Path()..moveTo(24,39)..lineTo(48,39)..lineTo(43,45)..lineTo(31,45)..close()
          ..moveTo(32,37)..lineTo(36,30)..lineTo(41,37),1.7);
        oval(49,26,2,2);slash(27,49,40,49,1,.5);
        break;
      case 2: // A charred end on a length of braided cedar wick.
        trace(Path()..moveTo(19,51)..cubicTo(23,33,45,39,48,21),5,.32);
        trace(Path()..moveTo(16,52)..cubicTo(20,31,43,36,45,21)
          ..moveTo(22,53)..cubicTo(27,37,48,41,51,22),1.8);
        for(final l in const [[22.0,44.0,25.0,48.0],[26.0,39.0,30.0,43.0],[32.0,36.0,35.0,41.0],
          [38.0,33.0,41.0,37.0],[43.0,29.0,46.0,32.0],[46.0,24.0,49.0,27.0]]){slash(l[0],l[1],l[2],l[3]);}
        trace(Path()..moveTo(45,21)..quadraticBezierTo(44,16,47,12)
          ..quadraticBezierTo(47,18,50,19)..quadraticBezierTo(53,21,50,23),1.3);
        slash(18,52,15,56,1);slash(20,53,20,57,1);
        break;
      case 3: // Gauge board: long-short tick rhythm and a high water line.
        relief(Path()..moveTo(28,13)..lineTo(43,14)..lineTo(42,55)..lineTo(36,61)..lineTo(28,56)..close());
        for(var i=0;i<8;i++) { slash(29,19+i*4.3,i.isEven?37:33,19+i*4.3,1.4); }
        trace(Path()..moveTo(15,41)..quadraticBezierTo(20,37,25,40)
          ..moveTo(45,39)..quadraticBezierTo(50,42,57,38),2,.73);
        rivet(39,17);slash(38,49,38,54,.8,.5);break;
      case 4: // A split civic seal with an engraved fingerprint.
        relief(Path()..moveTo(19,24)..quadraticBezierTo(25,15,37,17)
          ..lineTo(33,27)..lineTo(38,33)..lineTo(32,39)..lineTo(34,53)
          ..quadraticBezierTo(22,54,17,46)..quadraticBezierTo(10,33,19,24)..close());
        relief(Path()..moveTo(41,18)..quadraticBezierTo(55,18,56,34)
          ..quadraticBezierTo(56,48,39,53)..lineTo(37,40)..lineTo(42,34)
          ..lineTo(37,27)..close());
        for(var i=0;i<3;i++){
          trace(Path()..moveTo(20.0+i*2.5,42)..quadraticBezierTo(15.0+i*4,27+i*2.0,30,24+i*3.0),1,.65);
          trace(Path()..moveTo(43,26+i*3.0)..quadraticBezierTo(55-i*3.0,34,43,43-i*1.5),1,.65);
        }
        break;
      case 5: // The keeper’s scarf: folded fabric and an unknotted fringe.
        relief(Path()..moveTo(15,26)..quadraticBezierTo(24,19,35,26)
          ..quadraticBezierTo(46,32,57,24)..lineTo(54,40)
          ..quadraticBezierTo(42,46,30,37)..quadraticBezierTo(23,33,17,38)..close());
        relief(Path()..moveTo(29,36)..lineTo(41,41)..lineTo(33,55)..lineTo(23,52)..close());
        trace(Path()..moveTo(18,30)..quadraticBezierTo(25,25,34,30)
          ..quadraticBezierTo(45,36,55,29),1,.72);
        for(var i=0;i<5;i++){slash(24+i*2.2,52+i*.5,22+i*2.3,56+i*.5,1.15);}
        slash(48,32,46,39,1,.45);slash(51,31,49,38,1,.45);break;
      case 6: // Bell cradle: twin trunnions around a bronze yoke.
        relief(Path()..moveTo(15,29)..lineTo(22,25)..lineTo(24,39)
          ..quadraticBezierTo(36,53,48,39)..lineTo(49,25)..lineTo(56,29)..lineTo(53,44)
          ..quadraticBezierTo(36,62,20,44)..close());
        trace(Path()..moveTo(23,39)..quadraticBezierTo(36,49,49,39),1.1);
        slash(17,26,54,26,2.8);oval(36,24,5,6,1.6);rivet(19,33);rivet(52,33);break;
      case 7: // A tally stick: six cuts and the seventh thumbprint.
        relief(Path()..moveTo(15,44)..lineTo(50,18)..lineTo(58,27)..lineTo(22,55)..close());
        for(var i=0;i<6;i++){ final x=22+i*4.0,y=43-i*3.0; slash(x,y,x+3,y+4,1.65); }
        oval(48,28,2.4,3.4,1.1);slash(17,47,21,52,1,.55);break;
      case 8: // A loop of rescue line with a sailor’s bight.
        for(var i=0;i<3;i++){
          trace(Path()..moveTo(26,48-i*2.0)..cubicTo(4+i*3.0,38,23,11+i*2.0,41,19+i*2.0)
            ..cubicTo(60-i*2.0,26,54,48-i*2.0,36,50-i*2.0),1.4);
        }
        trace(Path()..moveTo(26,48)..cubicTo(36,53,32,38,40,43)
          ..cubicTo(46,48,41,56,51,58),2);
        slash(49,57,48,61,1);slash(51,57,53,60,1);break;
      case 9: // Heavy drop clapper with suspension eye and worn striking face.
        oval(34,17,4.5,4.8,2);
        relief(Path()..moveTo(32,22)..lineTo(37,22)..lineTo(39,39)
          ..cubicTo(48,43,47,53,39,56)..quadraticBezierTo(28,59,25,50)
          ..quadraticBezierTo(23,42,31,39)..close());
        trace(Path()..moveTo(28,48)..quadraticBezierTo(28,44,32,42)
          ..moveTo(29,53)..quadraticBezierTo(34,56,40,53),1.2,.7);
        break;
      case 10: // Overlapping strands at an eyesplice (not a duplicate of the coil).
        trace(Path()..moveTo(18,56)..cubicTo(26,48,36,41,40,34)
          ..cubicTo(46,19,57,23,56,29)..cubicTo(55,36,43,40,39,39)
          ..cubicTo(32,38,28,43,24,47),5,.28);
        trace(Path()..moveTo(16,55)..cubicTo(27,45,35,40,38,33)
          ..cubicTo(45,12,62,19,59,29)..quadraticBezierTo(57,38,41,42)
          ..moveTo(19,58)..quadraticBezierTo(31,48,39,43),1.7);
        trace(Path()..moveTo(43,33)..cubicTo(46,25,54,22,54,28)
          ..quadraticBezierTo(53,32,44,35),1.45);
        for(var i=0;i<4;i++){final x=27+i*2.6,y=46-i*2.1;slash(x,y,x+3.4,y+3,1.3);}
        break;
      case 11: // The warning bell, lip turned out and its clapper restored.
        oval(36,17,4,4.5,1.9);
        relief(Path()..moveTo(18,46)..quadraticBezierTo(24,43,24,33)
          ..cubicTo(25,16,47,16,48,33)..quadraticBezierTo(49,43,54,46)
          ..lineTo(53,49)..quadraticBezierTo(36,54,19,49)..close());
        trace(Path()..moveTo(21,46)..quadraticBezierTo(36,50,51,46)
          ..moveTo(31,53)..quadraticBezierTo(36,62,41,53),1.9);
        trace(Path()..moveTo(28,36)..quadraticBezierTo(28,28,32,26),1.3,.7);
        slash(12,32,10,36,1.1,.65);slash(60,32,62,36,1.1,.65);break;
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(covariant _Etching old) => old.index != index || old.ink != ink;
}
