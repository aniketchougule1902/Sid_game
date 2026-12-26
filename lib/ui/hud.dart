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
  bool _chart=true, _notes=false;
  String _lastPhase='';
  @override void didUpdateWidget(GameHud old){
    super.didUpdateWidget(old);
    if(widget.c.phase!='preview'){_chart=true;_notes=false;}
  }
  @override Widget build(BuildContext context){
    final c=widget.c, preview=c.phase=='preview';
    if(preview&&_lastPhase!='preview'){_chart=true;_notes=false;}
    _lastPhase=c.phase;
    return Stack(fit:StackFit.expand,children:[
      const SceneScrim(),
      const SafeArea(child:InstrumentFrame()),
      if(!preview) SafeArea(child:_WidePlay(c:c,onPause:widget.onPause,onGate:widget.onGate))
      else SafeArea(child:LayoutBuilder(builder:(context,b){
        final wide=b.maxWidth>b.maxHeight;
        final left=Column(mainAxisAlignment:MainAxisAlignment.center,mainAxisSize:MainAxisSize.min,children:[
          Row(children:[Expanded(child:Text('ROUTE STUDY',textAlign:TextAlign.center,style:display(21,color:gold))),SigilButton('Pause game',Icons.pause_rounded,widget.onPause)]),
          const FineRule(width:110),const SizedBox(height:8),
          AstrolabeClock(study:c.study,remaining:c.previewRemaining,total:c.previewTotal,size:wide?104:76),
          Text('CHAMBER ${numerals[c.current]}',style:lettering(size:9)),
          if(wide) Text(c.story.objective,textAlign:TextAlign.center,style:detail.copyWith(fontSize:11)),
          GhostAction('Thread knots',()=>setState(()=>_notes=true),icon:Icons.edit_outlined),
        ]);
        final right=Column(children:[
          Expanded(child:Stack(fit:StackFit.expand,children:[
            if(_chart) Container(decoration:BoxDecoration(color:const Color(0xf51a2727),border:Border.all(color:brass,width:.8)),
              padding:const EdgeInsets.all(12),child:CustomPaint(painter:_MapPainter(c.maze),
                child:Semantics(image:true,label:'North-up map. Start is the green circle, exit is the gold diamond.',child:const SizedBox.expand()))),
            Positioned(top:5,right:5,child:SigilButton(_chart?'3D view':'Read map',_chart?Icons.view_in_ar:Icons.map_outlined,()=>setState(()=>_chart=!_chart))),
          ])),
          const SizedBox(height:5),
          Text(_chart?'Circle → diamond. North is up.':'Trace the path from start to exit.',style:detail.copyWith(fontSize:12,color:bone),textAlign:TextAlign.center),
          GhostAction(c.study?'Begin run':'I’m ready',widget.onSkip,icon:Icons.play_arrow_rounded),
        ]);
        return Padding(padding:const EdgeInsets.all(13),child:Flex(direction:wide?Axis.horizontal:Axis.vertical,children:[
          SizedBox(width:wide?b.maxWidth*.29-13:b.maxWidth-26,child:Material(color:const Color(0xdf132523),child:Padding(padding:const EdgeInsets.all(7),child:left))),
          const SizedBox(width:8,height:8),Expanded(child:right),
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
    final larger=b.maxWidth>=1100&&b.maxHeight>=500;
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
            _Joystick(size:larger?145:(compact?94:(narrow?98:120)),onMove:c.moveJoystick,enabled:controlsEnabled,relic:true),
            if(!compact)ExcludeSemantics(child:Text('MOVE',style:lettering(size:9,color:bone,spacing:1.3))),
          ]),
          Expanded(child:_Feedback(c.feedback,small:true)),
          Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.end,children:[
            _WideGateSeals(directions:c.availableDirections,enabled:controlsEnabled,onSelect:onGate,singleRow:!narrow,diameter:larger?82:(compact?48:60)),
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
    Container(width:102,height:36,padding:const EdgeInsets.symmetric(horizontal:7),
      decoration:const BoxDecoration(color:Color(0xd41a2924),border:Border.symmetric(horizontal:BorderSide(color:brass,width:.8))),
      child:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          Text('W',style:lettering(size:9,color:mist,spacing:0)),
          Text('N',style:lettering(size:13,color:brassLight,spacing:0)),
          Text('E',style:lettering(size:9,color:mist,spacing:0)),
        ]),
        Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
          for(var i=0;i<9;i++) Container(width:1,height:i==4?7:4,color:i==4?brassLight:brassShade),
        ]),
      ]))));
}

class _WideGateSeals extends StatelessWidget {
  final List<int> directions;final bool enabled,singleRow;final double diameter;
  final ValueChanged<int> onSelect;
  const _WideGateSeals({required this.directions,required this.enabled,required this.onSelect,required this.singleRow,required this.diameter});
  @override Widget build(BuildContext context){
    const arrows=[Icons.keyboard_arrow_up,Icons.keyboard_arrow_right,Icons.keyboard_arrow_down,Icons.keyboard_arrow_left];
    final available=directions.toSet().toList()..sort();
    final tileWidth=math.max(72.0,diameter+10), columns=math.min(singleRow?4:2,available.length);
    if(available.isEmpty)return const SizedBox.shrink();
    return SizedBox(width:tileWidth*columns+8*(columns-1),child:Wrap(alignment:WrapAlignment.end,spacing:8,runSpacing:5,children:[
      for(final i in available) Semantics(button:true,enabled:enabled,label:'${cardinal[i]} gate',
        child:Tooltip(message:cardinal[i],excludeFromSemantics:true,child:Material(color:Colors.transparent,
          child:InkWell(borderRadius:BorderRadius.circular(8),onTap:enabled?()=>onSelect(i):null,
            child:Opacity(opacity:enabled?1:.48,child:SizedBox(width:tileWidth,child:Column(mainAxisSize:MainAxisSize.min,children:[
              SizedBox.square(dimension:diameter,child:CustomPaint(painter:const RelicBezel(),child:Center(child:
                Stack(alignment:Alignment.center,children:[
                  Icon(Icons.door_front_door_outlined,size:diameter*.48,color:brassLight),
                  Align(alignment:const Alignment(0,.61),child:Icon(arrows[i],size:diameter*.35,color:bone)),
                ])))),
              Container(width:tileWidth,padding:const EdgeInsets.symmetric(vertical:4,horizontal:2),
                decoration:BoxDecoration(color:const Color(0xe01b2923),border:Border.all(color:brass,width:.75),borderRadius:BorderRadius.circular(3)),
                child:ExcludeSemantics(child:Text('${cardinal[i].toUpperCase()} GATE',textAlign:TextAlign.center,maxLines:1,
                  style:lettering(size:diameter>=76?10:8,color:brassLight,spacing:0)))),
            ]))))))),
    ]));
  }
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

