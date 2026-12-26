// Run explicitly with flutter test (not part of normal tests). This is a host
// widget render, never an Android-device screenshot. No mock in the shipped app.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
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
      await _loadFont('serif',[opt['SID_PREVIEW_SERIF']??'/usr/share/fonts/truetype/noto/NotoSerif-Regular.ttf']);
      await _loadFont('MaterialIcons',['$fonts/MaterialIcons-Regular.otf']);
    });
    tester.view.devicePixelRatio=1;
    tester.view.physicalSize=const Size(390,844);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const channel=MethodChannel('sidgame/renderer');
    final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel,(call) async=> call.method=='initialize'?11:null);
    addTearDown(()=>messenger.setMockMethodCallHandler(channel,null));
    final c=GameController(), root=GlobalKey();
    await tester.pumpWidget(const MaterialApp(home:Scaffold(body:SizedBox.shrink())));
    await tester.runAsync(() async{
      final ctx=tester.element(find.byType(Scaffold));
      for(final name in ['bell_intro.webp','bell_lobby.webp','act_1.webp','act_2.webp','act_3.webp']){
        if(ctx.mounted) await precacheImage(AssetImage('assets/art/$name'),ctx);
      }
    });
    await tester.pumpWidget(RepaintBoundary(key:root,child:MemoryMazeApp(controller:c)));
    await tester.pump(const Duration(milliseconds:1300));
    Future<void> save(String name,{double ratio=2})async{
      await tester.runAsync(()async{
        final layer=root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img=await layer.toImage(pixelRatio:ratio);
        try{
          final bytes=(await img.toByteData(format:ui.ImageByteFormat.png))!;
          await File('${dir.path}/$name.png').writeAsBytes(bytes.buffer.asUint8List(bytes.offsetInBytes,bytes.lengthInBytes));
        }finally{img.dispose();}
      });
    }
    await save('intro-flutter');
    await tester.tap(find.text('Skip intro'));await tester.pump();
    await tester.pump(const Duration(milliseconds:215));
    await save('lobby-cinematic-flutter');
    await tester.tap(find.text('Chambers'));await tester.pump();await tester.pump(const Duration(milliseconds:700));
    await save('atlas-flutter');
    c.showLobby();await tester.pump();await tester.pump(const Duration(milliseconds:500));
    await tester.tap(find.text('Archive'));await tester.pump();await tester.pump(const Duration(milliseconds:350));
    await save('archive-flutter');
    await tester.tap(find.byTooltip('Back'));await tester.pump();
    await tester.tap(find.byTooltip('Settings'));await tester.pump();await tester.pump(const Duration(milliseconds:350));
    await save('settings-flutter');
    // A real offscreen GLES frame can be supplied as the visual layer because
    // flutter_tester lacks Android's TextureRegistry. Do not substitute artwork.
    final frame=opt['SID_GAMEPLAY_FRAME'];
    if(frame!=null){
      final raw=await tester.runAsync(()=>File(frame).readAsBytes());
      final image=MemoryImage(raw!);
      await tester.runAsync(()=>precacheImage(image,tester.element(find.byType(Scaffold))));
      c.startLevel(0);c.skipPreview();
      await tester.pumpWidget(RepaintBoundary(key:root,child:MaterialApp(theme:ThemeData.dark(useMaterial3:true),
        home:Scaffold(body:Stack(fit:StackFit.expand,children:[
          Image(image:image,fit:BoxFit.cover),
          GameHud(c:c,onPause:(){},onSkip:(){},onGate:(_){}),
        ])))));
      await tester.pump(const Duration(milliseconds:48));
      await save('hud-host-gles-composition',ratio:1);
    }
    await tester.pumpWidget(const SizedBox.shrink());await tester.pump();c.dispose();
  });
}
