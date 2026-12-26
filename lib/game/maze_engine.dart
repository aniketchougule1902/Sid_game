/// Deterministic campaign simulation. No Flutter, clock, file or plug-in dependencies.
library;

import 'dart:convert';
import 'dart:math' as math;

const dirX = [0, 1, 0, -1];
const dirZ = [-1, 0, 1, 0];
const cardinal = ['North', 'East', 'South', 'West'];

class GameLevel {
  const GameLevel(this.index, this.name, this.w, this.h, this.steps,
      this.seconds, this.forks, this.seed);
  final int index, w, h, steps, seconds, forks, seed;
  final String name;
  int get realm => index ~/ 4;
}

const levels = [
  GameLevel(0, 'Mossgate', 4, 3, 3, 10, 0, 512),
  GameLevel(1, 'Rune Bridge', 4, 4, 4, 10, 0, 2451),
  GameLevel(2, 'Dewfall', 5, 4, 5, 9, 1, 307),
  GameLevel(3, 'Rootbound', 5, 5, 5, 9, 2, 884),
  GameLevel(4, 'Violet Veil', 6, 5, 6, 8, 2, 45),
  GameLevel(5, 'Hollow Spire', 6, 5, 7, 8, 2, 324),
  GameLevel(6, 'Echo Pool', 6, 6, 7, 7, 3, 7353),
  GameLevel(7, 'Twilight Run', 7, 6, 8, 7, 3, 480),
  GameLevel(8, 'Ember Steps', 7, 6, 8, 6, 4, 914),
  GameLevel(9, 'Cinder Grove', 7, 7, 9, 6, 4, 887),
  GameLevel(10, 'Star Vault', 8, 7, 10, 5, 5, 743),
  GameLevel(11, 'The Last Gate', 8, 7, 11, 5, 6, 1001),
];

class MazeDoor {
  const MazeDoor(this.dir, this.to);
  final int dir, to;
  Map<String, Object> toMap() => {'dir': dir, 'to': to};
}

class MazeCell {
  MazeCell(this.id, this.x, this.y);
  final int id, x, y;
  int? parent;
  final List<MazeDoor> doors = [];
  Map<String, Object?> toMap() => {
        'id': id, 'x': x, 'y': y, 'doors': doors.map((d) => d.toMap()).toList(),
        'parent': parent,
      };
}

class MazeData {
  MazeData(this.cells, this.path, this.route, this.level, this.seed, this.triples);
  final List<MazeCell> cells;
  final List<int> path, route;
  final GameLevel level;
  final int seed, triples;
  int get startId => path.first;
  int get endId => path.last;
  late final List<Map<String, Object?>> serializedCells =
      cells.map((c) => c.toMap()).toList(growable: false);
}

class _CampaignRandom {
  _CampaignRandom(int seed) : _state = seed & 0xffffffff;
  int _state;
  double next() {
    _state = (1664525 * _state + 1013904223) & 0xffffffff;
    return _state / 4294967296;
  }
  T pick<T>(List<T> values) => values[(next() * values.length).floor()];
}

/// Exact native port of the existing generator, including search-budget fallback.
MazeData makeMaze(GameLevel level, [int? overrideSeed]) {
  final w = level.w, h = level.h, steps = level.steps, forks = level.forks;
  final seed = overrideSeed ?? level.seed;
  final rand = _CampaignRandom(seed);
  List<MazeDoor> open(List<MazeCell> cells, MazeCell c) {
    final exits = <MazeDoor>[];
    for (var dir = 0; dir < 4; dir++) {
      final x = c.x + dirX[dir], y = c.y + dirZ[dir];
      if (x < 0 || x >= w || y < 0 || y >= h) continue;
      final to = cells[y * w + x];
      if (to.parent == null) exits.add(MazeDoor(dir, to.id));
    }
    return exits;
  }
  int connect(List<MazeCell> cells, int from, MazeDoor edge) {
    cells[from].doors.add(edge);
    cells[edge.to].parent = from;
    return edge.to;
  }

  var bestScore = double.negativeInfinity;
  MazeData? best;
  for (var attempt = 0; attempt < 360; attempt++) {
    final cells = List.generate(w*h, (i) => MazeCell(i, i % w, i ~/ w));
    final start = rand.pick(cells.where((c) => c.y >= h ~/ 2).toList());
    start.parent = -1;
    final path = [start.id], route = <int>[];
    for (var i = 0; i < steps; i++) {
      final from = path[i];
      final exits = open(cells, cells[from]);
      if (exits.length < 2) break;
      final viable = exits.where((e) => i == steps-1 ||
          open(cells, cells[e.to]).length >= 2).toList();
      if (viable.isEmpty) break;
      final forward = rand.pick(viable);
      route.add(forward.dir);
      path.add(connect(cells, from, forward));
      final spare = exits.where((e) => e != forward).toList();
      final border = spare.where((e) {
        final c = cells[e.to];
        return c.x == 0 || c.x == w-1 || c.y == 0 || c.y == h-1;
      }).toList();
      connect(cells, from, rand.pick(border.isNotEmpty && rand.next() < 0.7
          ? border : spare));
    }
    if (route.length != steps) continue;
    final junctions = path.take(steps).map((id) => cells[id]).toList();
    var triples = 0;
    while (triples < forks) {
      final candidates = junctions.where((c) =>
          c.doors.length == 2 && open(cells, c).isNotEmpty).toList();
      if (candidates.isEmpty) break;
      final c = rand.pick(candidates);
      connect(cells, c.id, rand.pick(open(cells, c)));
      triples++;
    }
    var turns = 0;
    for (var i = 1; i < route.length; i++) {
      if (route[i] != route[i-1]) turns++;
    }
    final end = cells[path[steps]];
    final reach = (start.x-end.x).abs() + start.y-end.y;
    final score = triples*100 + reach*1.25 +
        math.min(turns, (steps*0.68).ceil())*1.7 + rand.next();
    if (score > bestScore) {
      best = MazeData(cells,path,route,level,seed,triples);
      bestScore = score;
    }
    if (triples == forks && attempt >= 40 && bestScore > forks*100) break;
  }
  if (best == null || best.triples < forks) {
    if (seed == level.seed) throw StateError('No suitable layout for ${level.name}');
    final fallback = makeMaze(level);
    return MazeData(fallback.cells, fallback.path, fallback.route, level,
        seed, fallback.triples);
  }
  final cells = best.cells, spine = best.path.toSet();
  final target = (w*h*(level.index < 2 ? 0.82 : 0.96)).floor();
  var used = cells.where((c) => c.parent != null).length;
  while (used < target) {
    final fringe = cells.where((c) => c.parent != null &&
        !spine.contains(c.id) && open(cells,c).isNotEmpty).toList();
    if (fringe.isEmpty) break;
    final branch = rand.pick(fringe);
    connect(cells, branch.id, rand.pick(open(cells, branch)));
    used++;
  }
  for (final c in cells) {
    c.doors.sort((a,b) => a.dir.compareTo(b.dir));
  }
  return best;
}

int checkpoint(int step) => step - step % 3;
int points(int step, int lives, [bool done = false]) =>
    step*100 + (done ? lives*200 : 0);

class RunState {
  const RunState(this.maze, {this.step = 0, this.lives = 3, this.score = 0,
      this.status = 'playing'});
  final MazeData maze;
  final int step, lives, score;
  final String status;
  MazeCell get active => maze.cells[maze.path[step]];

  RunState choose(int dir) {
    if (status != 'playing' || !active.doors.any((e) => e.dir == dir)) return this;
    if (dir != maze.route[step]) {
      final back = checkpoint(step);
      return RunState(maze, step:back, lives:lives-1, score:points(back,lives-1),
          status:lives == 1 ? 'lost' : 'playing');
    }
    final won = step + 1 == maze.route.length;
    return RunState(maze, step:step+1, lives:lives, score:points(step+1,lives,won),
        status:won ? 'won' : 'playing');
  }
}

class CampaignSave {
  CampaignSave() : stars = List.filled(levels.length, 0);
  final List<int> stars;
  int current = 0;
  bool study = false, sound = true;
  String motion = 'auto';
  int get unlocked => math.min(levels.length-1, stars.takeWhile((s) => s>0).length);

  factory CampaignSave.decode(String? raw) {
    final save = CampaignSave();
    Object? data;
    try { if (raw != null) data = jsonDecode(raw); } on FormatException { return save; }
    if (data is! Map) return save;
    final medals = data['stars'];
    if (medals is List) {
      for (var i = 0; i < math.min(medals.length, save.stars.length); i++) {
        final n = medals[i];
        if (n is! int || n < 1 || n > 3) break;
        save.stars[i] = n;
      }
    }
    final index = data['current'];
    save.current = index is int ? index.clamp(0,save.unlocked) : save.unlocked;
    save.sound = data['sound'] != false;
    save.study = data['study'] == true;
    final motion = data['motion'];
    if (motion is String && ['auto','full','less'].contains(motion)) save.motion = motion;
    return save;
  }

  String encode() => jsonEncode({'stars':stars,'current':current,'sound':sound,
      'study':study,'motion':motion});
  void record(int index, int lives) {
    if (index < 0 || index > unlocked || lives < 1 || lives > 3) return;
    stars[index] = math.max(stars[index], lives);
    current = math.min(levels.length-1,index+1);
  }
}
