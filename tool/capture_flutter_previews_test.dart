// Run explicitly with flutter test (not part of normal tests). This is a host
// widget render, never an Android-device screenshot. No mock in the shipped app.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:memory_maze/game/game_controller.dart';
import 'package:memory_maze/main.dart';
import 'package:memory_maze/ui/hud.dart';

Future<void> _loadFont(String family,List<String> files) async {
  final loader=FontLoader(family);
  var any=false;
  for(final path in files){
    final file=File(path);
    if(await file.exists()){
      final bytes=await file.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));any=true;
    }
  }
  if(any) await loader.load();
}

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Capture native Flutter UI preview evidence',(tester)async{
    final opt=Platform.environment;
    final dir=Directory(opt['SID_PREVIEW_OUTPUT']??'build/widget-previews');
    final sdk=opt['FLUTTER_ROOT']!;
    final fonts='$sdk/bin/cache/artifacts/material_fonts';
    await tester.runAsync(()async{
      await dir.create(recursive:true);
      await _loadFont('Roboto',['$fonts/Roboto-Regular.ttf','$fonts/Roboto-Medium.ttf','$fonts/Roboto-Bold.ttf']);
      await _loadFont('ArchiveSerif',['assets/fonts/CormorantGaramond_400Regular.ttf','assets/fonts/CormorantGaramond_700Bold.ttf']);
      await _loadFont('ArchiveMono',['assets/fonts/DMMono_400Regular.ttf']);
      await _loadFont('ArchiveSans',['assets/fonts/IBMPlexSans_400Regular.ttf','assets/fonts/IBMPlexSans_700Bold.ttf']);
      await _loadFont('MaterialIcons',['$fonts/MaterialIcons-Regular.otf']);
    });
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(1280,720);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const channel=MethodChannel('sidgame/renderer');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call) async=> call.method=='initialize'?11:null);
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    SharedPreferences.setMockInitialValues({});
    final c=GameController(), root=GlobalKey();
    await c.initialize();
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SizedBox.shrink())));
    await tester.runAsync(() async{
      final ctx=tester.element(find.byType(Scaffold));
      for(final name in ['landscape_title.webp','landscape_lobby.webp','landscape_briefing.webp','landscape_act_1.webp','landscape_act_2.webp','landscape_act_3.webp', for(var n=1;n<=12;n++) 'relic_${n.toString().padLeft(2,'0')}.webp']){
        if(ctx.mounted) await precacheImage(AssetImage('assets/art/$name'),ctx);
      }
    });
    await tester.pumpWidget(RepaintBoundary(key:root,child:MemoryMazeApp(controller:c)));
    await tester.pump(const Duration(milliseconds:1300));
    Future<void> save(String name,{double ratio=1})async{
      await tester.runAsync(()async{
        final layer=root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img=await layer.toImage(pixelRatio:ratio);
        try{
          final bytes=(await img.toByteData(format:ui.ImageByteFormat.png))!;
          await File('${dir.path}/$name.png').writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes));
        }finally{img.dispose();}
      });
    }
    Future<void> tap(Finder target) async {
      await tester.tap(target);await tester.pump();
      await tester.pump(const Duration(milliseconds:500));
    }
    await save('01-title-flutter');
    await tap(find.text('Skip intro'));
    await save('02-lobby-flutter');
    await tap(find.text('Chambers'));
    await save('03-atlas-flutter');
    c.showLobby();await tester.pump();await tester.pump(const Duration(milliseconds:500));
    await tap(find.text('Briefing'));
    await save('04-briefing-flutter');
    await tap(find.byTooltip('Back'));
    await tap(find.byTooltip('Settings'));
    await save('05-settings-flutter');
    await tap(find.text('Study mode'));
    await tap(find.byTooltip('Back'));
    await tap(find.text('ENTER THE MAZE'));
    expect(c.phase,'preview');
    await save('06-route-study-flutter');
    await tap(find.text('Begin run'));
    expect(c.phase,'play');
    await tap(find.byTooltip('Pause game'));
    expect(c.isPaused,isTrue);
    await save('07-pause-flutter');
    await tap(find.text('RESUME'));
    for(var gate=0;gate<c.maze.route.length && c.phase=='play';gate++){
      await tester.tap(find.byTooltip(cardinal[c.maze.route[c.step]]));
      for(var i=0;i<26;i++){await tester.pump(const Duration(milliseconds:90));}
    }
    expect(c.won,isTrue);
    await tester.pump(const Duration(milliseconds:500));
    await save('08-victory-flutter');
    await tap(find.text('Lobby'));
    await tap(find.text('Archive'));
    expect(find.text(campaignStory.first.artifact),findsOneWidget);
    await save('09-earned-archive-flutter');
    // Host-only composition: exact 1280x720 native GLES frame plus real HUD.
    // This is not an Android device frame or a replacement gameplay renderer.
    final frame=opt['SID_GAMEPLAY_FRAME'];
    if(frame!=null){
      final raw=await tester.runAsync(()=>File(frame).readAsBytes());
      final image=MemoryImage(raw!);
      await tester.runAsync(()=>precacheImage(image,tester.element(find.byType(Scaffold))));
      c.startLevel(0);c.skipPreview();
      await tester.pumpWidget(RepaintBoundary(key:root,child:MaterialApp(
        debugShowCheckedModeBanner:false,
        theme:ThemeData(useMaterial3:true,brightness:Brightness.dark,fontFamily:'ArchiveSans'),
        home:Scaffold(body:Stack(fit:StackFit.expand,children:[
          Image(image:image,fit:BoxFit.cover),
          GameHud(c:c,onPause:(){},onSkip:(){},onGate:(_){}),
        ])))));
      await tester.pump(const Duration(milliseconds:48));
      await save('10-gameplay-host-gles-composition');
    }
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();c.dispose();
  });
}
