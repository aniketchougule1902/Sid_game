import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'game/game_controller.dart';
import 'ui/game_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  final controller = GameController();
  await controller.initialize();
  runApp(MemoryMazeApp(controller: controller));
}

class MemoryMazeApp extends StatelessWidget {
  final GameController controller;
  const MemoryMazeApp({super.key, required this.controller});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Memory Maze',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(useMaterial3: true, brightness: Brightness.dark, fontFamily: 'ArchiveSans').copyWith(
      scaffoldBackgroundColor: const Color(0xff0b1012),
      colorScheme: const ColorScheme.dark(
        primary: Color(0xffe8cf8d), onPrimary: Color(0xff1b1a13),
        surface: Color(0xff161c1e), onSurface: Color(0xfff2eee1),
      ),
    ),
    home: GameShell(controller: controller),
  );
}
