import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';

class GameHud extends StatefulWidget {
  final GameController c;
  final VoidCallback onPause,onSkip;
  final ValueChanged<int> onGate;
  const GameHud({super.key,required this.c,required this.onPause,required this.onSkip,required this.onGate});
  @override State<GameHud> createState()=>_GameHudState();
}

class _GameHudState extends State<GameHud> {
  bool _chart=false;
  @override void didUpdateWidget(GameHud old){
    super.didUpdateWidget(old);
    if(widget.c.phase!='preview') _chart=false;
  }
  @override Widget build(BuildContext context){
    final c=widget.c, preview=c.phase=='preview';
    return Stack(fit:StackFit.expand,children:[
      const SceneScrim(),
      if(_chart && preview) ColoredBox(color:const Color(0xf4111a20),child:SafeArea(child:
        Padding(padding:const EdgeInsets.fromLTRB(26,77,26,94),child:CustomPaint(painter:_MapPainter(c.maze),
          child:Semantics(image:true,label:'North-up map. Start is the green circle, exit is the gold diamond.',child:const SizedBox.expand()))))),
      SafeArea(child:LayoutBuilder(builder:(context,b){
        final short=b.maxHeight<430;
        return Padding(padding:EdgeInsets.fromLTRB(short?18:16,short?5:12,short?18:16,short?8:13),child:Column(children:[
          Row(children:[
            Flexible(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Text('CHAMBER ${numerals[c.current]}',style:lettering(size:9,spacing:1.7)),
              Text(c.level.name,maxLines:1,overflow:TextOverflow.ellipsis,style:display(short?23:26)),
            ])),
            const SizedBox(width:12),const Spacer(),
            if(preview)...[SigilButton(_chart?'3D view':'Read map',_chart?Icons.view_in_ar:Icons.map_outlined,
              ()=>setState(()=>_chart=!_chart)),const SizedBox(width:7)],
            if(!preview)...[Semantics(label:'${c.lives} lives remaining',child:ExcludeSemantics(child:
              Row(mainAxisSize:MainAxisSize.min,children:List.generate(3,(i)=>Icon(i<c.lives?Icons.favorite:Icons.favorite_border,
              size:16,color:i<c.lives?const Color(0xffe6a49a):Colors.white38))))),const SizedBox(width:12)],
            SigilButton('Pause game',Icons.pause_rounded,widget.onPause),
          ]),
          if(!preview) Align(alignment:Alignment.topLeft,child:Padding(padding:const EdgeInsets.only(top:6),child:
            Text('GATE ${math.min(c.step+1,c.maze.route.length)} / ${c.maze.route.length}',style:lettering(size:9,color:mist,spacing:1.4)))),
          const Spacer(),
          if(preview)...[
            Align(alignment:Alignment.bottomLeft,child:Text('OBSERVATION',style:lettering(size:9,color:realmColors[c.level.realm]))),
            const SizedBox(height:4),
            Row(children:[
              _Countdown(remaining:c.previewRemaining,total:c.previewTotal,study:c.study),const SizedBox(width:12),
              Expanded(child:Text(_chart?'Circle → diamond. North is up.':'Trace the path\nfrom start to exit.',
                style:detail.copyWith(color:bone,fontSize:short?12:14),maxLines:3)),
              GhostAction(c.study?'Begin run':'I’m ready',widget.onSkip,icon:Icons.play_arrow_rounded),
            ]),
          ]else...[
            if(!short) Padding(padding:const EdgeInsets.only(bottom:12),child:_Feedback(c.feedback)),
            Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
              _Joystick(size:short?98:112,onMove:c.moveJoystick,enabled:!c.isPaused && !c.isTraveling),
              Expanded(child:short?_Feedback(c.feedback,small:true):const SizedBox.shrink()),
              _GatePad(directions:c.availableDirections,enabled:!c.isTraveling && !c.isPaused,onSelect:widget.onGate),
            ]),
          ],
        ]));
      })),
    ]);
  }
}

class _Countdown extends StatelessWidget {
  final bool study; final double remaining,total;
  const _Countdown({required this.remaining,required this.total,required this.study});
  @override Widget build(BuildContext context)=>Semantics(label:study?'Study mode, unlimited time':'${remaining.ceil()} seconds remaining',
    child:ExcludeSemantics(child:SizedBox.square(dimension:47,child:Stack(alignment:Alignment.center,children:[
      Positioned.fill(child:CircularProgressIndicator(value:study?1:(remaining/total).clamp(0.0,1.0),strokeWidth:2.5,
        backgroundColor:Colors.white24,color:gold)),Text(study?'∞':'${remaining.ceil()}',style:display(24)),
    ]))));
}

class _Feedback extends StatelessWidget {
  final String text; final bool small;
  const _Feedback(this.text,{this.small=false});
  @override Widget build(BuildContext context)=>Padding(padding:EdgeInsets.symmetric(horizontal:small?6:12),child:
    Semantics(liveRegion:true,child:Text(text,maxLines:small?3:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,
      style:TextStyle(fontSize:small?11:13,color:bone,height:1.35,shadows:const [Shadow(color:Colors.black,blurRadius:6),Shadow(color:Colors.black,blurRadius:3)]))));
}

class _Joystick extends StatefulWidget {
  final double size;final bool enabled;final void Function(double,double) onMove;
  const _Joystick({required this.size,required this.onMove,required this.enabled});
  @override State<_Joystick> createState()=>_JoystickState();
}
class _JoystickState extends State<_Joystick>{
  Offset _offset=Offset.zero;
  int? _pointer;
  void _move(Offset local){
    if(!widget.enabled)return;
    final r=widget.size*.36, p=local-Offset(widget.size/2,widget.size/2);
    final d=p.distance>r?p*(r/p.distance):p;
    setState(()=>_offset=d); widget.onMove(d.dx/r,d.dy/r);
  }
  void _end(){if(!mounted)return;_pointer=null;setState(()=>_offset=Offset.zero);widget.onMove(0,0);}
  @override void didUpdateWidget(_Joystick old){super.didUpdateWidget(old);
    if(!widget.enabled){_pointer=null;_offset=Offset.zero;}}
  @override Widget build(BuildContext context)=>Semantics(label:'Movement stick',hint:'Drag toward a gate, or use the labelled compass buttons.',
    child:Listener(behavior:HitTestBehavior.opaque,
      onPointerDown:(e){if(_pointer==null && widget.enabled){_pointer=e.pointer;_move(e.localPosition);}},
      onPointerMove:(e){if(e.pointer==_pointer)_move(e.localPosition);},
      onPointerUp:(e){if(e.pointer==_pointer)_end();},onPointerCancel:(e){if(e.pointer==_pointer)_end();},
      child:CustomPaint(size:Size.square(widget.size),painter:_StickPainter(_offset,widget.enabled))));
}
class _StickPainter extends CustomPainter{
  final Offset knob;final bool enabled; const _StickPainter(this.knob,this.enabled);
  @override void paint(Canvas c,Size s){
    final r=s.width/2, center=Offset(r,r), ink=Paint()..color=const Color(0x8c0b1619);
    c.drawCircle(center,r-1,ink);
    final line=Paint()..color=enabled?const Color(0xaac8c4a7):Colors.white24..style=PaintingStyle.stroke..strokeWidth=1;
    c.drawCircle(center,r-2,line); line.color=const Color(0x557b8b80);c.drawCircle(center,r*.67,line);
    for(var i=0;i<4;i++){
      final a=math.pi/2*i,v=Offset(math.cos(a),math.sin(a));
      c.drawLine(center+v*(r-9),center+v*(r-4),line..color=gold);
    }
    c.drawCircle(center+knob,r*.34,Paint()..color=const Color(0xff44514c));
    c.drawCircle(center+knob,r*.34,line..color=enabled?gold:Colors.white24);
    c.drawCircle(center+knob,2,Paint()..color=gold);
  }
  @override bool shouldRepaint(_StickPainter p)=>p.knob!=knob||p.enabled!=enabled;
}

class _GatePad extends StatelessWidget{
  final List<int> directions; final bool enabled; final ValueChanged<int> onSelect;
  const _GatePad({required this.directions,required this.enabled,required this.onSelect});
  @override Widget build(BuildContext context){
    const pos=[Alignment.topCenter,Alignment.centerRight,Alignment.bottomCenter,Alignment.centerLeft];
    const glyph=[Icons.keyboard_arrow_up,Icons.keyboard_arrow_right,Icons.keyboard_arrow_down,Icons.keyboard_arrow_left];
    return SizedBox.square(dimension:136,child:Stack(alignment:Alignment.center,children:[
      const GateSigil(size:16,color:Color(0x997b897e)),
      for(int i=0;i<4;i++) Align(alignment:pos[i],child:Semantics(button:true,
        enabled:enabled && directions.contains(i),label:'${cardinal[i]} gate',child:Tooltip(
          message:cardinal[i],excludeFromSemantics:true,child:Material(
            color:directions.contains(i)?const Color(0xb91d2b2e):const Color(0x660d1416),shape:CircleBorder(side:BorderSide(
              color:directions.contains(i)?const Color(0xccdfc88e):const Color(0x447b827a))),
            child:InkWell(customBorder:const CircleBorder(),onTap:enabled&&directions.contains(i)?()=>onSelect(i):null,
              child:SizedBox.square(dimension:48,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                Icon(glyph[i],size:21,color:enabled&&directions.contains(i)?bone:Colors.white30),
                ExcludeSemantics(child:Text(cardinal[i][0],style:lettering(size:8,spacing:0,color:directions.contains(i)?gold:Colors.white30))),
              ]))))))),
    ]));
  }
}

class _MapPainter extends CustomPainter {
  final MazeData maze;const _MapPainter(this.maze);
  @override void paint(Canvas c,Size s){
    if(s.isEmpty) return;
    final pitch=math.min(s.width/(maze.level.w+.4),s.height/(maze.level.h+.4));
    final ox=(s.width-(maze.level.w-1)*pitch)/2,oy=(s.height-(maze.level.h-1)*pitch)/2;
    Offset p(int id)=>Offset(ox+maze.cells[id].x*pitch,oy+maze.cells[id].y*pitch);
    final shadow=Paint()..color=const Color(0xff293b3d)..strokeWidth=pitch*.27..strokeCap=StrokeCap.round;
    final line=Paint()..color=const Color(0xff8ba49a)..strokeWidth=math.max(1,pitch*.04)..strokeCap=StrokeCap.round;
    for(final cell in maze.cells){for(final door in cell.doors){c.drawLine(p(cell.id),p(door.to),shadow);}}
    for(final cell in maze.cells){for(final door in cell.doors){c.drawLine(p(cell.id),p(door.to),line);}}
    final r=pitch*.14;
    c.drawCircle(p(maze.startId),r,Paint()..color=const Color(0xffabdfc4));
    final e=p(maze.endId);
    c.drawPath(Path()..moveTo(e.dx,e.dy-r*1.4)..lineTo(e.dx+r*1.4,e.dy)..lineTo(e.dx,e.dy+r*1.4)..lineTo(e.dx-r*1.4,e.dy)..close(),Paint()..color=gold);
  }
  @override bool shouldRepaint(_MapPainter old)=>!identical(maze,old.maze);
}
