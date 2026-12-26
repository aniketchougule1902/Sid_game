import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_maze/game/game_controller.dart';
import 'package:memory_maze/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const renderer = MethodChannel('sidgame/renderer');
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(renderer,(call) async=>call.method=='initialize'?17:null);
  });
  tearDown(()=>messenger.setMockMethodCallHandler(renderer,null));

  for(final size in [const Size(390,844),const Size(844,390)]){
    testWidgets('Native session, settings, preview and traversal at $size',(tester) async {
      tester.view.physicalSize=size;
      tester.view.devicePixelRatio=1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final c=GameController();
      await c.initialize();
      await tester.pumpWidget(MemoryMazeApp(controller:c));
      await tester.pump(const Duration(milliseconds:80));
      await tester.tap(find.text('Skip intro'));
      await tester.pump();
      expect(c.phase,'lobby');
      await tester.tap(find.byTooltip('Settings'));
      await tester.pump();
      await tester.tap(find.text('Study mode'));
      await tester.pump();
      expect(c.study,true);
      await tester.tap(find.byTooltip('Back'));await tester.pump();
      await tester.tap(find.text('Chambers'));await tester.pump();
      expect(c.phase,'campaign');
      await tester.tap(find.text('Mossgate'));await tester.pump();
      expect(c.phase,'preview');
      expect(find.text('Circle → diamond. North is up.'),findsOneWidget);
      await tester.tap(find.byTooltip('3D view'));await tester.pump();
      expect(find.text('Trace the path from start to exit.'),findsOneWidget);
      await tester.tap(find.byTooltip('Read map'));await tester.pump();
      expect(find.text('Circle → diamond. North is up.'),findsOneWidget);
      await tester.tap(find.text('Begin run'));await tester.pump();
      expect(c.phase,'play');
      await tester.tap(find.byTooltip('Pause game'));await tester.pump();
      expect(c.isPaused,true);
      await tester.tap(find.text('RESUME'));await tester.pump();
      expect(c.isPaused,false);
      final direction=c.maze.route.first, oldStep=c.step;
      await tester.tap(find.byTooltip(cardinal[direction]));await tester.pump();
      expect(c.isTraveling,true);
      expect(c.step,oldStep);
      for(var i=0;i<26;i++){await tester.pump(const Duration(milliseconds:90));}
      expect(c.step,oldStep+1);
      for(var gate=0;gate<c.maze.route.length && c.phase=='play';gate++){
        final next=c.maze.route[c.step];
        await tester.tap(find.byTooltip(cardinal[next]));
        for(var i=0;i<26;i++){await tester.pump(const Duration(milliseconds:90));}
      }
      expect(c.phase,'result');
      expect(find.text('Gate unsealed'),findsOneWidget);
      await tester.tap(find.text('NEXT CHAMBER'));await tester.pump();
      expect(c.current,1);
      expect(c.phase,'preview');
      await tester.pumpWidget(const SizedBox.shrink());await tester.pump();
      c.dispose();
      expect(tester.takeException(),isNull);
    });
  }
  testWidgets('Native frames park behind menus, wake for play and resize on rotate',(tester) async {
    final calls=<MethodCall>[];
    messenger.setMockMethodCallHandler(renderer,(call)async{
      calls.add(call);
      return call.method=='initialize'?17:null;
    });
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(390,844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final c=GameController();
    await tester.pumpWidget(MemoryMazeApp(controller:c));
    await tester.pump();
    for(var i=0;i<64;i++){await tester.pump(const Duration(milliseconds:16));}
    List<Map> captured() => calls.where((e)=>e.method=='update')
        .map((e)=>(e.arguments as Map)['frame'] as Map).toList();
    final menus=captured();
    expect(menus,hasLength(1),reason:'Opaque art must not drive a hidden GLES scene.');
    expect(menus.first['cells'],isNotEmpty);
    expect(menus.first['path'],isNotEmpty);
    c.startLevel(0);await tester.pump();
    for(var i=0;i<64;i++){await tester.pump(const Duration(milliseconds:16));}
    final previews=captured().where((f)=>f['phase']=='preview').toList();
    expect(previews.length,inInclusiveRange(25,32),reason:'Camera and countdown resume.');
    expect(previews.every((f)=>!f.containsKey('cells')&&!f.containsKey('path')),true);
    c.showLobby();await tester.pump();
    for(var i=0;i<28;i++){await tester.pump(const Duration(milliseconds:16));}
    expect(captured().where((f)=>f['phase']=='lobby'),hasLength(1));
    tester.view.physicalSize=const Size(844,390);
    await tester.pump();await tester.pump();
    expect(calls.lastWhere((e)=>e.method=='resize').arguments,{'width':844,'height':390});
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();c.dispose();
  });

  testWidgets('A play tap during warm-up starts the chamber once ready',(tester) async {
    final ready=Completer<int>();
    messenger.setMockMethodCallHandler(renderer,(call)async{
      if(call.method=='initialize')return await ready.future;
      return null;
    });
    final c=GameController();
    await tester.pumpWidget(MemoryMazeApp(controller:c));
    await tester.tap(find.text('Skip intro'));await tester.pump();
    await tester.tap(find.text('ENTER THE MAZE'));await tester.pump();
    expect(c.phase,'lobby');
    expect(find.text('Waking the ruins'),findsOneWidget);
    ready.complete(17);await tester.pump();await tester.pump();
    expect(c.phase,'preview');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();c.dispose();
  });
  testWidgets('Unsupported native graphics surface cannot start pretend gameplay',(tester) async {
    messenger.setMockMethodCallHandler(renderer,(call)async{
      if(call.method=='initialize')throw PlatformException(code:'native_graphics');
      return null;
    });
    final c=GameController();
    await tester.pumpWidget(MemoryMazeApp(controller:c));
    await tester.pump(const Duration(milliseconds:100));
    await tester.tap(find.text('Skip intro'));await tester.pump();
    await tester.tap(find.text('ENTER THE MAZE'));await tester.pump();
    expect(find.text('Graphics unavailable'),findsOneWidget);
    expect(c.phase,'lobby');
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();c.dispose();
    expect(tester.takeException(),isNull);
  });
}
