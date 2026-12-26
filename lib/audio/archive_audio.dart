import 'dart:async';
import 'package:flutter/services.dart';

/// Offline Android score/foley bridge. Calls are best effort: audio never blocks input,
/// accessibility, recovery or a widget test without a platform backend.
abstract final class ArchiveAudio {
  static const _port = MethodChannel('sidgame/audio');
  static void scene(String name) => unawaited(_send('scene', {'name': name}));
  static void cue(String name) => unawaited(_send('cue', {'name': name}));
  static void mix({required double music, required double effects}) =>
      unawaited(_send('mix', {'music': music.clamp(0, 1).toDouble(), 'effects': effects.clamp(0, 1).toDouble()}));

  static Future<void> _send(String command, Map<String, Object> args) async {
    try {
      await _port.invokeMethod<void>(command, args);
    } on MissingPluginException {
      // Flutter tests and unsupported platforms can still run the full game.
    } on PlatformException {
      // A temporarily unavailable audio route is not a gameplay failure.
    }
  }
}
