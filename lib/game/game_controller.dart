import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'maze_engine.dart';
import 'campaign_story.dart';

export 'maze_engine.dart';
export 'campaign_story.dart';

typedef _Pos = math.Point<double>;

class _Journey {
  _Journey(this.fromId, this.toId, this.dir, this.wrong, this.duration,
      this.next, List<_Pos> positions) {
    path.add(positions.first);
    for (final point in positions.skip(1)) {
      final distance = path.last.distanceTo(point);
      if (distance < 0.00001) continue;
      path.add(point);
      cumulative.add(cumulative.last + distance);
    }
  }
  final int fromId, toId, dir;
  final bool wrong;
  final double duration;
  final RunState next;
  final path = <_Pos>[];
  final cumulative = <double>[0.0];
  double elapsed = 0.0;
  bool crossed = false;
  double get progress => (elapsed/duration).clamp(0.0,1.0);

  // Sample a polyline at arc length, not separate snapped room transforms.
  // Mild speed ramps at start/end do not change the player's selected route.
  (_Pos, double) sample() {
    final t = progress, distance = (t * (0.68 + 0.32*t*(3.0-2.0*t))) * cumulative.last;
    for (var i = 1; i < cumulative.length; i++) {
      if (distance <= cumulative[i] || i == cumulative.length-1) {
        final u = ((distance-cumulative[i-1])/(cumulative[i]-cumulative[i-1])).clamp(0.0,1.0);
        final a = path[i-1], b = path[i];
        return (_Pos(a.x+(b.x-a.x)*u, a.y+(b.y-a.y)*u),
            math.atan2(b.x-a.x, a.y-b.y));
      }
    }
    return (path.last, 0.0);
  }
}

/// Gameplay authority; UI drives [tick] with seconds and sends [frame] to GLES.
/// HUD listeners receive semantic changes, not 60 rebuilds per second.
class GameController extends ChangeNotifier {
  GameController() {
    _maze = _campaignMaze(0);
    _run = RunState(_maze);
    _placeAt(activeCell);
  }
  // World uses east +X, south +Z; yaw is clockwise radians from north.
  static const double roomPitch = 14.0;
  static const String saveKey = 'memory-maze.progress.v1';
  final Map<int, MazeData> _campaignCache = {};
  MazeData _campaignMaze(int index) => _campaignCache.putIfAbsent(
      index, () => makeMaze(levels[index]));
  late MazeData _maze;
  late RunState _run;
  CampaignSave _save = CampaignSave();
  SharedPreferences? _prefs;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();
  int _mutation = 0;
  bool _disposed = false, _frozen = false, _walking = false, _systemLess = false;
  String _phase = 'intro', _feedback = '';
  double _time = 0.0, _remaining = 0.0;
  double _x = 0.0, _z = 0.0, _heading = 0.0, _joyX = 0.0, _joyZ = 0.0;
  _Journey? _travel;
  final List<int> _knots = <int>[];
  /// Three optional directional signs the player inscribes during preview.
  /// These are personal notes, never compared against the route or persisted.
  static const int knotLimit = 3;
  List<int> get knots => List<int>.unmodifiable(_knots);
  int? get currentKnot =>
      _phase == 'play' && step < _knots.length ? _knots[step] : null;
  bool get canTieKnot =>
      _phase == 'preview' && !_frozen && _knots.length < knotLimit;
  void tieKnot(int direction) {
    if (!canTieKnot || direction < 0 || direction > 3) return;
    _knots.add(direction);
    _changed();
  }
  void undoKnot() {
    if (_phase != 'preview' || _frozen || _knots.isEmpty) return;
    _knots.removeLast();
    _changed();
  }

  ChapterRecord get story => campaignStory[current];
  /// Derived from the existing v1 medal record: old saves recover their
  /// earned memories automatically; replaying cannot duplicate a record.
  List<ChapterRecord> get archive => List<ChapterRecord>.unmodifiable(
      campaignStory.where((record) => _save.stars[record.index] > 0));

  String get phase => _phase;
  GameLevel get level => _maze.level;
  MazeData get maze => _maze;
  int get current => level.index;
  MazeCell get activeCell => _run.active;
  List<MazeDoor> get availableDoors => activeCell.doors;
  List<int> get availableDirections => [for (final d in availableDoors) d.dir];
  int get step => _run.step;
  int get lives => _run.lives;
  int get score => _run.score;
  bool get won => _run.status == 'won';
  bool get lost => _run.status == 'lost';
  List<int> get stars => List.unmodifiable(_save.stars);
  int get unlocked => _save.unlocked;
  int get completed => _save.stars.where((s) => s > 0).length;
  int get totalStars => _save.stars.fold(0,(a,b) => a+b);
  bool get isPaused => _frozen;
  bool get isTraveling => _travel != null;
  /// No rejection feedback before the explorer physically passes the arch.
  bool get gateRejected => _travel?.wrong == true && _travel!.crossed;
  double get previewRemaining => _remaining;
  double get previewTotal => level.seconds.toDouble();
  String get feedback => _feedback;
  bool get study => _save.study;
  bool get sound => _save.sound;
  String get motion => _save.motion;
  bool get reducedMotion => motion == 'less' || (motion == 'auto' && _systemLess);
  double get heroX => _x;
  double get heroZ => _z;

  Future<void> initialize() => _loading ??= _load();
  /// Wait for settings/progress already queued to be handed to local storage.
  Future<void> flushSave() => _writes;
  Future<void> _load() async {
    final version = _mutation;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      _prefs = prefs;
      if (version != _mutation) { _persist(); return; }
      _save = CampaignSave.decode(prefs.getString(saveKey));
      if (_phase == 'intro' || _phase == 'lobby' || _phase == 'campaign') {
        _resetRun(_save.current);
      }
      _changed();
    } catch (_) {
      // Offline/device storage unavailable: the current session still plays.
    }
  }
  void _persist() {
    _mutation++;
    final prefs = _prefs, snapshot = _save.encode();
    if (prefs != null) {
      _writes = _writes.then((_) => prefs.setString(saveKey, snapshot)).then<void>((_) {})
          .catchError((Object _) {});
    }
  }
  void _changed() { if (!_disposed) notifyListeners(); }
  _Pos _center(int id) {
    final c = maze.cells[id];
    return _Pos(c.x * roomPitch, c.y * roomPitch);
  }
  void _placeAt(MazeCell c) {
    _x = c.x * roomPitch; _z = c.y * roomPitch;
  }
  void _centerStick() { _joyX = 0; _joyZ = 0; _walking = false; }
  void _resetRun(int index) {
    if (index != current) _maze = _campaignMaze(index);
    _run = RunState(maze);
    _knots.clear();
    _travel = null;
    _frozen = false;
    _remaining = previewTotal;
    _feedback = '';
    _centerStick();
    _placeAt(activeCell);
    _heading = 0;
  }

  void showLobby() {
    _resetRun(_save.current);
    _phase = 'lobby';
    _changed();
  }
  void showCampaign() {
    _resetRun(_save.current);
    _phase = 'campaign';
    _changed();
  }
  void startLevel(int index) {
    if (index < 0 || index > unlocked || index >= levels.length) return;
    _resetRun(index);
    _save.current = index;
    _persist();
    _phase = 'preview';
    _feedback = 'Trace a route from the start to the exit.';
    _changed();
  }
  void restart() => startLevel(current);
  void nextLevel() {
    if (!won) return;
    if (current == levels.length - 1) { showCampaign(); return; }
    startLevel(current+1);
  }
  void skipPreview() {
    if (_phase != 'preview' || _frozen) return;
    _phase = 'play';
    _remaining = 0;
    _feedback = 'Move toward a gate or tap its direction.';
    _changed();
  }
  void pause() {
    if (_frozen || (_phase != 'preview' && _phase != 'play')) return;
    _frozen = true;
    _centerStick();
    _changed();
  }
  void resume() {
    if (!_frozen) return;
    _frozen = false;
    _changed();
  }
  void toggleStudy() {
    _save.study = !study;
    if (_phase == 'preview' && !study) _remaining = previewTotal;
    _persist(); _changed();
  }
  void toggleSound() { _save.sound = !sound; _persist(); _changed(); }
  void toggleMotion() {
    _save.motion = switch (motion) { 'auto' => 'full', 'full' => 'less', _ => 'auto' };
    _persist(); _changed();
  }
  void setSystemReducedMotion(bool value) {
    if (_systemLess == value) return;
    _systemLess = value;
  }
  void moveJoystick(double x, double z) {
    if (!x.isFinite || !z.isFinite || _phase != 'play' || _frozen || isTraveling) {
      _centerStick(); return;
    }
    final size = math.sqrt(x*x+z*z);
    if (size < .10) { _centerStick(); return; }
    final scale = 1 / math.max(1.0,size);
    _joyX = x*scale; _joyZ = z*scale;
  }

  void chooseGate(int dir) {
    if (_phase != 'play' || _frozen || isTraveling) return;
    final next = _run.choose(dir);
    if (identical(next,_run)) return;
    final edge = activeCell.doors.firstWhere((d) => d.dir == dir);
    final wrong = next.lives < lives;
    final origin = _center(activeCell.id);
    final dx = dirX[dir].toDouble(), dz = dirZ[dir].toDouble();
    final path = [
      _Pos(_x,_z),
      _Pos(origin.x+dx*3.4, origin.y+dz*3.4),
      if (!wrong) _center(edge.to)
      else ...[
        // Step over the threshold before learning this gate is a dead end.
        _Pos(origin.x+dx*roomPitch*.51,origin.y+dz*roomPitch*.51), origin,
        for (var i = step - 1; i >= next.step; i--) _center(maze.path[i]),
      ],
    ];
    final rollback = step - next.step;
    // Reduced motion suppresses camera/scene effects in GLES. Never turn it
    // into a fast-forward over a fourteen-unit drop: identical physical
    // pacing keeps both the branch error and the return easy to follow.
    final duration = wrong ? 2.1+rollback*.65 : 1.65;
    _centerStick();
    _travel = _Journey(activeCell.id, edge.to, dir, wrong, duration, next, path);
    _feedback = 'Crossing the ${cardinal[dir].toLowerCase()} gate.';
    _changed();
  }

  void _turn(double target, double seconds) {
    final diff = math.atan2(math.sin(target-_heading),math.cos(target-_heading));
    final maxTurn = 9.5*seconds;
    _heading += diff.clamp(-maxTurn,maxTurn);
    _heading = math.atan2(math.sin(_heading),math.cos(_heading));
  }
  void tick(double dtSeconds) {
    if (_disposed || _frozen || !dtSeconds.isFinite || dtSeconds <= 0) return;
    _time += dtSeconds;
    if (_phase == 'preview' && !study) {
      final prior = _remaining.ceil();
      _remaining = math.max(0.0,_remaining-dtSeconds);
      if (_remaining == 0) { skipPreview(); } else if (_remaining.ceil() != prior) { _changed(); }
      return;
    }
    if (_phase != 'play') return;
    // Limit physically simulated jumps after a stalled raster/engine frame.
    final dt = math.min(dtSeconds,0.1);
    final travel = _travel;
    if (travel != null) {
      travel.elapsed += dt;
      final (p, yaw) = travel.sample();
      _x = p.x; _z = p.y;
      _turn(yaw,dt);
      _walking = true;
      if (!travel.crossed) {
        final origin = _center(travel.fromId);
        final axial = (_x - origin.x) * dirX[travel.dir] +
            (_z - origin.y) * dirZ[travel.dir];
        // Keep the cue anchored to the model, even for a joystick start near
        // a gate or a long rollback whose duration is different.
        if (axial >= 4.04) {
          travel.crossed = true;
          if (travel.wrong) {
            _feedback = 'Dead end. Returning along your thread.';
            _changed();
          }
        }
      }
      if (travel.progress >= 1) {
        _run = travel.next;
        _placeAt(activeCell);
        _walking = false;
        _travel = null;
        if (won || lost) {
          _phase = 'result';
          _feedback = won ? 'Exit reached. Level complete!' : 'No lives left.';
          if (won) { _save.record(current,lives); _persist(); }
        } else if (travel.wrong) {
          _feedback = 'Wrong gate. Back at checkpoint ${step}.';
        } else {
          _feedback = step % 3 == 0 ? 'Checkpoint secured.' : 'Choose your next gate.';
        }
        _changed();
      }
      return;
    }
    _walking = false;
    if (_joyX == 0 && _joyZ == 0) return;
    final c = _center(activeCell.id);
    final ox = (_x-c.x+_joyX*dt*4.2).clamp(-2.7,2.7);
    final oz = (_z-c.y+_joyZ*dt*4.2).clamp(-2.7,2.7);
    final nx = c.x+ox, nz = c.y+oz;
    _walking = (nx-_x).abs()+(nz-_z).abs() > .00001;
    _turn(math.atan2(_joyX,-_joyZ),dt);
    _x = nx; _z = nz;
    for (final door in availableDoors) {
      final dx = dirX[door.dir], dz = dirZ[door.dir];
      if (ox*dx+oz*dz >= 2.58 && (oz*dx-ox*dz).abs() <= 1.16 &&
          _joyX*dx+_joyZ*dz > .42) {
        chooseGate(door.dir); return;
      }
    }
  }

  Map<String,Object?> get frame {
    final travel = _travel;
    return {
      'phase':_phase == 'campaign' ? 'lobby' : _phase,'realm':level.realm,
      'cells':maze.serializedCells,'level':{'w':level.w,'h':level.h,'seed':maze.seed},
      'path':maze.path,'step':step,'currentId':activeCell.id,'startId':maze.startId,
      'endId':maze.endId,'hero':{'x':_x,'z':_z,'heading':_heading,
          'walking':!_frozen && _walking},
      'travel':travel == null ? null : {'fromId':travel.fromId,'toId':travel.toId,
        'dir':travel.dir,'kind':travel.wrong ? 'wrong' : 'correct',
        'crossed':travel.crossed,'progress':travel.progress},
      'time':_time,'paused':isPaused,'reducedMotion':reducedMotion,
    };
  }
  @override
  void dispose() { _disposed = true; super.dispose(); }
}
