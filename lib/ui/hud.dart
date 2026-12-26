import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../game/game_controller.dart';
import 'ornaments.dart';
import 'astrolabe.dart';
import 'knots.dart';

class GameHud extends StatefulWidget {
  final GameController c;
  final VoidCallback onPause,onSkip;
  final ValueChanged<int> onGate;
  const GameHud({super.key,required this.c,required this.onPause,required this.onSkip,required this.onGate});
  @override State<GameHud> createState()=>_GameHudState();
}

class _GameHudState extends State<GameHud> {
  bool _chart=false, _notes=false;
  @override void didUpdateWidget(GameHud old){
    super.didUpdateWidget(old);
    if(widget.c.phase!='preview'){_chart=false;_notes=false;}
  }
  @override Widget build(BuildContext context){
    final c=widget.c, preview=c.phase=='preview';
    return Stack(fit:StackFit.expand,children:[
      const SceneScrim(),
      const SafeArea(child:InstrumentFrame()),
      if(_chart && preview) ColoredBox(color:const Color(0xf4111a20),child:SafeArea(child:
        Padding(padding:const EdgeInsets.fromLTRB(26,77,26,94),child:CustomPaint(painter:_MapPainter(c.maze),
          child:Semantics(image:true,label:'North-up map. Start is the green circle, exit is the gold diamond.',child:const SizedBox.expand()))))),
      SafeArea(child:LayoutBuilder(builder:(context,b){
        if(!preview && b.maxWidth>=500 && b.maxWidth>b.maxHeight*1.18) {
          return _WidePlay(c:c,onPause:widget.onPause,onGate:widget.onGate);
        }
        final short=b.maxHeight<430;
        return Padding(padding:EdgeInsets.fromLTRB(short?18:16,short?5:12,short?18:16,short?8:13),child:Column(children:[
          Container(padding:const EdgeInsets.symmetric(horizontal:4,vertical:2),decoration:BoxDecoration(
            color:const Color(0xa6112324),border:Border.symmetric(horizontal:BorderSide(color:brass.withAlpha(150),width:.65))),
            child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
            SigilButton('Pause game',Icons.pause_rounded,widget.onPause),const SizedBox(width:8),
            Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Text('CHAMBER ${numerals[c.current]}',style:lettering(size:8,spacing:1.15)),
              Text(c.level.name,maxLines:1,overflow:TextOverflow.ellipsis,style:display(short?21:23)),
            ])),
            if(preview) AstrolabeClock(study:c.study,remaining:c.previewRemaining,total:c.previewTotal,size:short?54:64),
            if(preview) const Spacer(),
            Column(mainAxisSize:MainAxisSize.min,children:[
              JadeLives(c.lives),
              if(!short) Text('LAMPLIGHT',style:lettering(size:7,color:mist,spacing:1.2)),
            ]),
          ])),
          if(preview) Padding(padding:const EdgeInsets.only(top:4),child:JadeBanner(c.study?'STUDY MODE   /   TRACE THE CROSSING':'MEMORIZE THE CROSSING')),
          if(!preview) Align(alignment:Alignment.topLeft,child:Padding(padding:const EdgeInsets.only(top:6),child:
            Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              _GateTrack(value:c.step,total:c.maze.route.length),
              const SizedBox(height:5),Text('GATE ${math.min(c.step+1,c.maze.route.length)} / ${c.maze.route.length}',style:lettering(size:9,color:mist,spacing:1.4)),
              if(c.currentKnot!=null) Text('YOUR KNOT  /  ${cardinal[c.currentKnot!].toUpperCase()}',style:lettering(size:9,color:gold,spacing:1.2)),
            ]))),
          const Spacer(),
          if(preview)...[
            Row(children:[Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
              Text('OBSERVATION   /   MAP PLATE ${(c.current+1).toString().padLeft(2,'0')}',style:lettering(size:9,color:realmColors[c.level.realm])),
              if(!short) Text(c.story.objective,style:detail.copyWith(fontSize:12,color:bone),maxLines:2,overflow:TextOverflow.ellipsis),
            ])),GhostAction('Thread knots',()=>setState(()=>_notes=true),icon:Icons.edit_outlined)]),
            const SizedBox(height:4),
            Row(children:[
              SigilButton(_chart?'3D view':'Read map',_chart?Icons.view_in_ar:Icons.map_outlined,()=>setState(()=>_chart=!_chart)),const SizedBox(width:10),
              Expanded(child:Text(_chart?'Circle → diamond. North is up.':'Trace the path\nfrom start to exit.',
                style:detail.copyWith(color:bone,fontSize:short?12:14),maxLines:3)),
              GhostAction(c.study?'Begin run':'I’m ready',widget.onSkip,icon:Icons.play_arrow_rounded),
            ]),
          ]else...[
            if(!short) Padding(padding:const EdgeInsets.only(bottom:12),child:_Feedback(c.feedback)),
            Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
              Column(mainAxisSize:MainAxisSize.min,children:[
                _Joystick(size:short?98:112,onMove:c.moveJoystick,enabled:!c.isPaused && !c.isTraveling),
                if(!short) ExcludeSemantics(child:Text('MOVE',style:lettering(size:8,color:bone,spacing:1.5))),
              ]),
              Expanded(child:short?_Feedback(c.feedback,small:true):const SizedBox.shrink()),
              Column(mainAxisSize:MainAxisSize.min,children:[
                _GatePad(directions:c.availableDirections,enabled:!c.isTraveling && !c.isPaused,onSelect:widget.onGate),
                if(!short) ExcludeSemantics(child:Text('ENGAGE GATE',style:lettering(size:8,color:bone,spacing:1.5))),
              ]),
            ]),
          ],
        ]));
      })),
      if(preview && _notes) ThreadNotebook(c:c,onClose:()=>setState(()=>_notes=false)),
    ]);
  }
}

/// Wide instrument layout deliberately leaves the center of the native view free.
class _WidePlay extends StatelessWidget {
  final GameController c;
  final VoidCallback onPause;
  final ValueChanged<int> onGate;
  const _WidePlay({required this.c,required this.onPause,required this.onGate});
  @override Widget build(BuildContext context)=>LayoutBuilder(builder:(context,b){
    final compact=b.maxHeight<340, narrow=b.maxWidth<670;
    final controlsEnabled=!c.isPaused&&!c.isTraveling;
    return Padding(padding:EdgeInsets.fromLTRB(16,compact?6:12,16,compact?6:12),
      child:Column(children:[
        Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
            Text('${c.story.chapterLabel}  /  CHAMBER ${numerals[c.current]}',style:lettering(size:8.5,spacing:.9),maxLines:1,overflow:TextOverflow.ellipsis),
            Text(c.level.name,style:display(compact?21:26),maxLines:1,overflow:TextOverflow.ellipsis),
            Text(c.story.objective,maxLines:2,overflow:TextOverflow.ellipsis,style:detail.copyWith(color:bone,fontSize:11)),
            const SizedBox(height:4),Wrap(spacing:8,runSpacing:2,children:[
              Semantics(label:'${c.step} of ${c.maze.route.length} gates crossed',child:ExcludeSemantics(child:Text('GATE ${math.min(c.step+1,c.maze.route.length)} / ${c.maze.route.length}',style:lettering(size:8,color:mist,spacing:.9)))),
              if(c.currentKnot!=null)Text('YOUR KNOT  /  ${cardinal[c.currentKnot!].toUpperCase()}',style:lettering(size:8,color:gold,spacing:.6)),
            ]),
          ])),
          const SizedBox(width:7),const _NorthCompass(),const SizedBox(width:7),
          Expanded(child:Row(mainAxisAlignment:MainAxisAlignment.end,children:[
            Flexible(child:Column(mainAxisSize:MainAxisSize.min,children:[
              const SizedBox(height:3),JadeLives(c.lives),
              Text('LAMPLIGHT',style:lettering(size:7.5,color:mist,spacing:.5)),
            ])),const SizedBox(width:6),SigilButton('Pause game',Icons.pause_rounded,onPause),
          ])),
        ]),
        const Spacer(),
        Row(crossAxisAlignment:CrossAxisAlignment.end,children:[
          Column(mainAxisSize:MainAxisSize.min,children:[
            _Joystick(size:compact?94:116,onMove:c.moveJoystick,enabled:controlsEnabled,relic:true),
            if(!compact)ExcludeSemantics(child:Text('MOVE',style:lettering(size:9,color:bone,spacing:1.3))),
          ]),
          Expanded(child:_Feedback(c.feedback,small:true)),
          Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.end,children:[
            _WideGateSeals(directions:c.availableDirections,enabled:controlsEnabled,onSelect:onGate,singleRow:!narrow,diameter:compact?48:54),
            if(!compact)ExcludeSemantics(child:Text('ENGAGE GATE',style:lettering(size:9,color:bone,spacing:1.3))),
          ]),
        ]),
      ]));
  });
}

/// Constant north-up orientation only; this compass has no knowledge of doors,
/// the maze route, or the selected direction.
class _NorthCompass extends StatelessWidget {
  const _NorthCompass();
  @override Widget build(BuildContext context)=>Semantics(label:'Compass, north is up',child:ExcludeSemantics(child:
    SizedBox(width:96,height:62,child:Stack(alignment:Alignment.center,children:[
      const Positioned(top:3,child:CustomPaint(size:Size.square(54),painter:RelicBezel())),
      Positioned(top:0,child:Text('N',style:lettering(size:9,color:jadeLight,spacing:0))),
      Positioned(left:0,child:Text('W',style:lettering(size:8,color:bone,spacing:0))),
      Positioned(right:0,child:Text('E',style:lettering(size:8,color:bone,spacing:0))),
      Positioned(bottom:0,child:Text('S',style:lettering(size:8,color:bone,spacing:0))),
      const Icon(Icons.navigation_rounded,color:brassLight,size:25),
    ]))));
}

class _WideGateSeals extends StatelessWidget {
  final List<int> directions;final bool enabled,singleRow;final double diameter;
  final ValueChanged<int> onSelect;
  const _WideGateSeals({required this.directions,required this.enabled,required this.onSelect,required this.singleRow,required this.diameter});
  @override Widget build(BuildContext context){
    const arrows=[Icons.keyboard_arrow_up,Icons.keyboard_arrow_right,Icons.keyboard_arrow_down,Icons.keyboard_arrow_left];
    return SizedBox(width:(diameter+6)*(singleRow?4:2)-6,child:Wrap(spacing:6,runSpacing:4,children:[
      for(var i=0;i<4;i++) Semantics(button:true,enabled:enabled&&directions.contains(i),label:'${cardinal[i]} gate',
        child:Tooltip(message:cardinal[i],excludeFromSemantics:true,child:Material(color:Colors.transparent,
          shape:const CircleBorder(),child:InkWell(customBorder:const CircleBorder(),
            onTap:enabled&&directions.contains(i)?()=>onSelect(i):null,
            child:SizedBox.square(dimension:diameter,child:CustomPaint(
              painter:RelicBezel(active:directions.contains(i)),
              child:Opacity(opacity:enabled&&directions.contains(i)?1:.42,child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
                Icon(arrows[i],color:bone,size:21),
                ExcludeSemantics(child:Text(cardinal[i][0],style:lettering(size:9,color:brassLight,spacing:0))),
              ])))))))),
    ]));
  }
}

class _GateTrack extends StatelessWidget{
  final int value,total;const _GateTrack({required this.value,required this.total});
  @override Widget build(BuildContext context)=>Semantics(label:'${value} of ${total} gates crossed',child:Row(mainAxisSize:MainAxisSize.min,children:[
    for(int i=0;i<total;i++) Container(margin:const EdgeInsets.only(right:3),width:9,height:3,color:i<value?gold:const Color(0x88869898)),
  ]));
}

class _Feedback extends StatelessWidget {
  final String text; final bool small;
  const _Feedback(this.text,{this.small=false});
  @override Widget build(BuildContext context)=>Padding(padding:EdgeInsets.symmetric(horizontal:small?6:12),child:
    Semantics(liveRegion:true,child:Text(text,maxLines:small?3:2,overflow:TextOverflow.ellipsis,textAlign:TextAlign.center,
      style:TextStyle(fontSize:small?11:13,color:bone,height:1.35,shadows:const [Shadow(color:Colors.black,blurRadius:6),Shadow(color:Colors.black,blurRadius:3)]))));
}

class _Joystick extends StatefulWidget {
  final double size;final bool enabled,relic;final void Function(double,double) onMove;
  const _Joystick({required this.size,required this.onMove,required this.enabled,this.relic=false});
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
  @override Widget build(BuildContext context)=>Semantics(identifier:'mm_move',container:true,label:'Movement stick',hint:'Drag toward a gate, or use the labelled compass buttons.',
    child:Listener(behavior:HitTestBehavior.opaque,
      onPointerDown:(e){if(_pointer==null && widget.enabled){_pointer=e.pointer;_move(e.localPosition);}},
      onPointerMove:(e){if(e.pointer==_pointer)_move(e.localPosition);},
      onPointerUp:(e){if(e.pointer==_pointer)_end();},onPointerCancel:(e){if(e.pointer==_pointer)_end();},
      child:CustomPaint(size:Size.square(widget.size),painter:_StickPainter(_offset,widget.enabled,widget.relic))));
}
class _StickPainter extends CustomPainter{
  final Offset knob;final bool enabled,relic; const _StickPainter(this.knob,this.enabled,this.relic);
  @override void paint(Canvas c,Size s){
    final r=s.width/2, center=Offset(r,r), ink=Paint()..color=const Color(0x8c0b1619);
    c.drawCircle(center,r-1,ink);
    if(relic){RelicBezel(active:enabled).paint(c,s);}else{milledRim(c,center,r-1,active:enabled);}
    final line=Paint()..color=enabled?const Color(0xaac8c4a7):Colors.white24..style=PaintingStyle.stroke..strokeWidth=1;
    c.drawCircle(center,r-2,line);line.color=const Color(0x557b8b80);c.drawCircle(center,r*.67,line);
    for(int i=0;i<40;i++){final a=math.pi*2*i/40,v=Offset(math.cos(a),math.sin(a));line.color=i%5==0?gold.withAlpha(160):const Color(0x568aabac);
      c.drawLine(center+v*(r-(i%5==0?8:5)),center+v*(r-3),line);}
    for(var i=0;i<4;i++){
      final a=math.pi/2*i,v=Offset(math.cos(a),math.sin(a));
      c.drawLine(center+v*(r-9),center+v*(r-4),line..color=gold);
    }
    final k=center+knob;
    c.drawCircle(k,r*.36,Paint()..color=enabled?brass:brassShade);
    if(relic){
      final rect=Rect.fromCircle(center:k,radius:r*.325);
      c.drawCircle(k,r*.325,Paint()..shader=const RadialGradient(center:Alignment(-.4,-.5),colors:[Color(0xff53675a),Color(0xff263b32),Color(0xff152520)]).createShader(rect));
      c.drawCircle(k,r*.31,Paint()..style=PaintingStyle.stroke..strokeWidth=.8..color=const Color(0xff809077));
    }else{jadeLens(c,k,r*.325,lit:enabled);}
    c.drawCircle(center+knob,2,Paint()..color=gold);
  }
  @override bool shouldRepaint(_StickPainter p)=>p.knob!=knob||p.enabled!=enabled||p.relic!=relic;
}

class _GatePad extends StatelessWidget{
  final List<int> directions; final bool enabled; final ValueChanged<int> onSelect;
  const _GatePad({required this.directions,required this.enabled,required this.onSelect});
  @override Widget build(BuildContext context){
    const pos=[Alignment.topCenter,Alignment.centerRight,Alignment.bottomCenter,Alignment.centerLeft];
    const glyph=[Icons.keyboard_arrow_up,Icons.keyboard_arrow_right,Icons.keyboard_arrow_down,Icons.keyboard_arrow_left];
    return SizedBox.square(dimension:144,child:Stack(alignment:Alignment.center,children:[
      IgnorePointer(child:CustomPaint(size:const Size.square(132),painter:_CompassEtching())),
      const GateSigil(size:18,color:Color(0xccb6c4b1)),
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

class _CompassEtching extends CustomPainter {
  @override void paint(Canvas c,Size s){
    final mid=s.center(Offset.zero),r=s.shortestSide*.36;
    final line=Paint()..color=const Color(0xa69b9872)..style=PaintingStyle.stroke..strokeWidth=.8;
    milledRim(c,mid,r+4);
    jadeLens(c,mid,r*.28);
    c.drawCircle(mid,r,line);
    for(int i=0;i<32;i++){final a=i*math.pi/16,v=Offset(math.cos(a),math.sin(a));c.drawLine(mid+v*(r-2),mid+v*(r+(i%4==0?5:1.6)),line);}
    for(int i=0;i<4;i++){final a=i*math.pi/2+math.pi/4,v=Offset(math.cos(a),math.sin(a));c.drawLine(mid+v*10,mid+v*(r-6),line..color=const Color(0x808ba298));}
  }
  @override bool shouldRepaint(covariant _CompassEtching p)=>false;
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
    // Every connected path is drawn alike: this chart never identifies the solution.
    for(final cell in maze.cells){for(final door in cell.doors){
      if(cell.id>=door.to)continue;
      final a=p(cell.id),b=p(door.to);
      c.drawLine(a,b,shadow);c.drawLine(a,b,line);
      for(var k=1;k<=5;k++){c.drawCircle(Offset.lerp(a,b,k/6)!,math.max(.8,pitch*.025),Paint()..color=jadeLight);}
    }}
    for(final cell in maze.cells){
      final at=p(cell.id);
      c.drawCircle(at,pitch*.085,Paint()..color=const Color(0xff244a41));
      c.drawCircle(at,pitch*.044,Paint()..color=jadeLight);
      if(cell.doors.length>2){c.drawCircle(at,pitch*.092,Paint()..color=brassLight..style=PaintingStyle.stroke..strokeWidth=.8);}
    }
    final r=pitch*.14;
    c.drawCircle(p(maze.startId),r,Paint()..color=const Color(0xffabdfc4));
    final e=p(maze.endId);
    c.drawPath(Path()..moveTo(e.dx,e.dy-r*1.4)..lineTo(e.dx+r*1.4,e.dy)..lineTo(e.dx,e.dy+r*1.4)..lineTo(e.dx-r*1.4,e.dy)..close(),Paint()..color=gold);
  }
  @override bool shouldRepaint(_MapPainter old)=>!identical(maze,old.maze);
}

