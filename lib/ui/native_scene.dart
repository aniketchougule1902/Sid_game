import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../game/game_controller.dart';

/// The game image comes from the Android GLES surface. There is no WebView
/// or Dart imitation of the maze. Only HUD / title elements use Flutter.
class NativeScene extends StatefulWidget {
  final GameController controller;
  final ValueChanged<String?> onError;
  final int retry;
  const NativeScene({super.key, required this.controller, required this.onError, required this.retry});
  @override
  State<NativeScene> createState() => _NativeSceneState();
}

class _NativeSceneState extends State<NativeScene> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _renderer = MethodChannel('sidgame/renderer');
  late final Ticker _ticker;
  int? _texture;
  Size _requested = Size.zero, _applied = Size.zero;
  Duration? _previous;
  Object? _staticMaze;
  bool _busy = false, _building = false, _failed = false, _foreground = true;
  bool _layoutPending = false;
  int _generation = 0;
  double _elapsed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _renderer.setMethodCallHandler((call) async {
      if (call.method == 'rendererError' && mounted) _fail(call.arguments.toString());
    });
    _ticker = createTicker(_tick)..start();
  }

  bool get _underOpaquePlate => const {'intro', 'lobby', 'campaign'}.contains(widget.controller.phase);

  @override
  void didUpdateWidget(NativeScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.retry != widget.retry) unawaited(_restart());
    // The parent rebuilds on every semantic phase transition. An obscured
    // surface remains initialized, so entering preview/play needs no rewarm.
    if (_foreground && !_underOpaquePlate && !_ticker.isActive) {
      _previous = null;
      _elapsed = 0;
      _ticker.start();
    }
  }

  Future<void> _restart() async {
    final gen = ++_generation;
    _failed = false;
    _building = true;
    _texture = null;
    _applied = Size.zero;
    _staticMaze = null;
    try { await _renderer.invokeMethod<void>('dispose'); } catch (_) {}
    if (!mounted || gen != _generation) return;
    _building = false;
    setState(() {});
    _requestSize();
  }

  void _fail(String why) {
    if (_failed || !mounted) return;
    _failed = true;
    _staticMaze = null;
    setState(() => _texture = null);
    widget.onError(why);
  }

  void _requestSize() {
    if (_layoutPending || _failed || !_foreground || _building || _requested.isEmpty) return;
    _layoutPending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _layoutPending = false;
      if (mounted) unawaited(_apply());
    });
  }

  Future<void> _apply() async {
    if (_building || _failed || _requested == _applied || _requested.isEmpty || !_foreground) return;
    _building = true;
    final size = _requested;
    final gen = _generation;
    try {
      final args = {'width':size.width.round(), 'height':size.height.round()};
      if (_texture == null) {
        final value = await _renderer.invokeMethod<dynamic>('initialize', args);
        if (!mounted || gen != _generation) return;
        final id = value is int ? value : value is Map ? value['textureId'] : null;
        if (id is! int || id < 0) throw StateError('Invalid texture');
        setState(() => _texture = id);
        widget.onError(null);
      } else {
        await _renderer.invokeMethod<void>('resize', args);
      }
      if (mounted && gen == _generation) _applied = size;
    } catch (error) {
      if (gen == _generation && mounted) _fail(error.toString());
    } finally {
      if (gen == _generation) {
        _building = false;
        if (mounted && _applied != _requested) _requestSize();
      }
    }
  }

  void _tick(Duration now) {
    final old = _previous;
    _previous = now;
    if (old == null || _texture == null || !_foreground || _failed) return;
    final dt = math.min((now - old).inMicroseconds * .000001, .10);
    widget.controller.tick(dt);
    _elapsed += dt;
    // A moving keeper receives every display tick (capped at 60). Cinematic
    // scenes need fewer bridge updates; a paused game has no moving input.
    final c = widget.controller;
    final period = c.isPaused ? 1 / 12 : (c.phase == 'play' ? 1 / 60 : 1 / 30);
    if (_elapsed < period || _busy || _building) return;
    _elapsed %= period;
    unawaited(_sendFrame());
  }

  Future<void> _sendFrame() async {
    _busy = true;
    final gen = _generation;
    try {
      final c = widget.controller;
      final staticChanged = !identical(_staticMaze, c.maze);
      final full = Map<String,dynamic>.from(c.frame);
      if (!staticChanged) {
        full.remove('cells'); full.remove('path'); full.remove('level');
      }
      final maze = c.maze;
      await _renderer.invokeMethod<void>('update', {'frame': full});
      if (gen == _generation && staticChanged) _staticMaze = maze;
      // A menu needs only one bridge message to park the native GLES worker.
      // Recheck the current phase after the await; a rapid 'Play' tap must
      // never leave an active run without simulation ticks.
      final phase = full['phase'];
      if (mounted && gen == _generation && (phase == 'intro' || phase == 'lobby') &&
          _underOpaquePlate && _ticker.isActive) {
        _ticker.stop();
        _previous = null;
        _elapsed = 0;
      }
    } catch (error) {
      if (gen == _generation && mounted) _fail(error.toString());
    } finally { _busy = false; }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _previous = null;
    if (_foreground) { if (!_ticker.isActive) _ticker.start(); _requestSize(); }
    else { if (_ticker.isActive) _ticker.stop(); }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _renderer.setMethodCallHandler(null);
    unawaited(_renderer.invokeMethod<void>('dispose').catchError((Object _) {}));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, bounds) {
    final density = MediaQuery.devicePixelRatioOf(context);
    // Cap the GPU fill budget on high-density phones, preserving aspect ratio.
    final scale = math.min(density, 1600 / math.max(bounds.maxWidth, bounds.maxHeight));
    final sz = Size(math.max(1,(bounds.maxWidth * scale).round()).toDouble(),
      math.max(1,(bounds.maxHeight * scale).round()).toDouble());
    if (sz != _requested || _texture == null) { _requested = sz; _requestSize(); }
    return _texture == null ? const DecoratedBox(decoration: BoxDecoration(
      gradient: RadialGradient(center: Alignment(.4,-.3), radius: 1.15,
        colors:[Color(0xff253236), Color(0xff10191c), Color(0xff080e11)]),
    ), child: SizedBox.expand()) : Texture(textureId:_texture!, filterQuality:FilterQuality.medium);
  });
}
