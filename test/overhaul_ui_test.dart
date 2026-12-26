import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:memory_maze/game/game_controller.dart';
import 'package:memory_maze/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main(){
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger=TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const r=MethodChannel('sidgame/renderer');
  setUp((){
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(r,(m)async=>m.method=='initialize'?41:null);
  });
  tearDown(()=>messenger.setMockMethodCallHandler(r,null));

  testWidgets('Records are earned; player notes survive only the current run', (t)async{
    t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;
    addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);
    final c=GameController();await c.initialize();c.toggleStudy();
    await t.pumpWidget(MemoryMazeApp(controller:c));await t.pump();
    await t.tap(find.text('Skip intro'));await t.pump();
    await t.tap(find.text('Archive'));await t.pump();
    expect(find.text('An empty shelf'),findsOneWidget);expect(find.text(campaignStory.first.artifact),findsNothing);
    await t.tap(find.byTooltip('Back'));await t.pump();
    await t.tap(find.text('ENTER THE MAZE'));await t.pump();
    await t.tap(find.text('Thread knots'));await t.pump();
    await t.tap(find.widgetWithText(OutlinedButton,'W'));await t.pump();
    await t.tap(find.widgetWithText(OutlinedButton,'E'));await t.pump();
    await t.tap(find.text('Undo knot'));await t.pump();expect(c.knots,[3]);
    await t.tap(find.text('Done'));await t.pump();await t.tap(find.text('Begin run'));await t.pump();
    expect(find.text('YOUR KNOT  /  WEST'),findsOneWidget);expect(find.byType(OutlinedButton),findsNothing);
    for(final dir in c.maze.route){await t.tap(find.byTooltip(cardinal[dir]));for(int i=0;i<27;i++){await t.pump(const Duration(milliseconds:90));}}
    expect(c.won,isTrue);expect(find.text(c.story.recoveredLine),findsOneWidget);
    await t.tap(find.text('Lobby'));await t.pump();await t.tap(find.text('Archive'));await t.pump();
    expect(find.text(campaignStory.first.artifact),findsOneWidget);expect(find.text(campaignStory[1].artifact),findsNothing);
    await t.pumpWidget(const SizedBox.shrink());await t.pump();c.dispose();
    expect(t.takeException(),isNull);
  });

  testWidgets('Time still expires while knot notebook is open', (t)async{
    final c=GameController();await c.initialize();
    await t.pumpWidget(MemoryMazeApp(controller:c));await t.pump();
    await t.tap(find.text('Skip intro'));await t.pump();
    await t.tap(find.text('ENTER THE MAZE'));await t.pump();await t.pump();
    await t.tap(find.text('Thread knots'));await t.pump();
    for(var i=0;i<115;i++){await t.pump(const Duration(milliseconds:100));}
    expect(c.phase,'play');expect(find.text('Undo knot'),findsNothing);expect(find.byTooltip('Read map'),findsNothing);
    await t.pumpWidget(const SizedBox.shrink());await t.pump();c.dispose();
  });
}

