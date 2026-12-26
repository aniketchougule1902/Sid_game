import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/game/game_controller.dart';

// Captured from the original, previously-shipped JavaScript simulation.
const oldRoutes = ['010','0303','30303','33003','033003','1001101','0110101',
  '03003003','03233330','100111001','0111100100','00333300110'];
const oldTopology = [932075399,917069524,393955433,580657661,857026919,381403492,
  839648155,76755445,973272106,726818631,177980196,849324068];

int topology(MazeData maze) {
  var value = 17;
  for (final c in maze.cells) {
    for (final d in [c.id,c.parent ?? -2,c.doors.length,
      for (final edge in c.doors) ...[edge.dir,edge.to]]) {
      value = (value*31 + d+5)%1000000007;
    }
  }
  return value;
}
void expectTree(MazeData m) {
  final reachable = <int>{};
  void walk(int id) {
    expect(reachable.add(id),isTrue,reason:'Every room has exactly one parent');
    final cell = m.cells[id];
    var previousDir = -1;
    for (final d in cell.doors) {
      expect(d.dir,greaterThan(previousDir));
      previousDir = d.dir;
      final next = m.cells[d.to];
      expect(next.parent,id);
      expect([next.x-cell.x,next.y-cell.y],[dirX[d.dir],dirZ[d.dir]]);
      walk(d.to);
    }
  }
  walk(m.startId);
  expect(m.cells[m.startId].parent,-1);
  expect(m.path.toSet().length,m.path.length);
  expect(reachable.length,m.cells.where((c) => c.parent != null).length);
  expect(m.path.length,m.level.steps+1);
  expect(m.route.length,m.level.steps);
  for (var i=0;i<m.route.length;i++) {
    final c = m.cells[m.path[i]];
    expect(c.doors.length,greaterThanOrEqualTo(2));
    expect(c.doors.singleWhere((d) => d.dir == m.route[i]).to,m.path[i+1]);
  }
  expect(m.path.take(m.level.steps).where((id) => m.cells[id].doors.length>=3)
      .length,greaterThanOrEqualTo(m.level.forks));
}

void settle(GameController g) {
  for (var i=0;i<600 && g.isTraveling;i++) { g.tick(1/60); }
  expect(g.isTraveling,isFalse);
}
GameController playing([int index = 0]) {
  final g = GameController();
  g.startLevel(index);
  g.skipPreview();
  return g;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final level in levels) {
    test('${level.name}: original solution, full topology, legal forks and scoring',() {
      final maze = makeMaze(level);
      expect(maze.route.join(),oldRoutes[level.index]);
      expect(topology(maze),oldTopology[level.index]);
      expectTree(maze);
      var state = RunState(maze);
      for (final dir in maze.route) {
        expect(identical(state.choose(99),state),isTrue);
        final wrong = state.active.doors.firstWhere((d) => d.dir != dir);
        final penalty = state.choose(wrong.dir);
        expect(penalty.step,checkpoint(state.step));
        expect(penalty.score,penalty.step*100); expect(penalty.lives,2);
        state = state.choose(dir);
      }
      expect(state.status,'won'); expect(state.lives,3);
      expect(state.score,level.steps*100+600);
      expect(identical(state.choose(0),state),isTrue);
    });
    test('${level.name}: alternate layouts remain deterministic and solvable',() {
      for (final seed in [level.seed+19,86421]) {
        final maze = makeMaze(level,seed);
        expect(maze.seed,seed);
        expectTree(maze);
        expect(topology(makeMaze(level,seed)),topology(maze));
      }
    });
  }
  test('third mistake ends a run; an invalid or post-loss gate does nothing',() {
    final maze = makeMaze(levels.first);
    var s = RunState(maze);
    final wrong = s.active.doors.firstWhere((e) => e.dir != maze.route.first).dir;
    for (var i=2;i>=0;i--) { s=s.choose(wrong); expect(s.lives,i); }
    expect(s.status,'lost');
    expect(identical(s,s.choose(maze.route.first)),isTrue);
  });
  test('malformed save never bypasses locked levels or lowers an earned medal',() {
    for (final raw in ['not-json','[]','null','{}','{"stars":[0,3,3],"current":11}']) {
      expect(CampaignSave.decode(raw).unlocked,0);
    }
    final save=CampaignSave.decode('{"stars":[2,3,7,3],"current":11,"sound":false,"study":true,"motion":"less"}');
    expect(save.current,2); expect(save.unlocked,2);
    expect(save.stars,[2,3,...List.filled(10,0)]); expect(save.sound,isFalse);
    save.record(9,3); save.record(2,4); expect(save.unlocked,2);
    save.record(1,1); expect(save.stars[1],3);
    save.record(2,2); expect(save.unlocked,3);
    expect(CampaignSave.decode(save.encode()).stars,save.stars);
  });
  test('preview + study + pause; full scene, logic and countdown freeze together',() {
    final g=GameController(); addTearDown(g.dispose);
    g.showLobby(); expect(g.phase,'lobby');
    g.showCampaign(); expect(g.phase,'campaign'); expect(g.frame['phase'],'lobby');
    g.startLevel(3); expect(g.phase,'campaign');
    g.startLevel(0); expect(g.phase,'preview');
    g.tick(3); expect(g.previewRemaining,7);
    g.pause(); final t=g.frame['time']; g.tick(4); g.skipPreview();
    expect(g.previewRemaining,7); expect(g.frame['time'],t); expect(g.phase,'preview');
    g.resume(); g.toggleStudy(); g.tick(12); expect(g.previewRemaining,7);
    g.toggleStudy(); expect(g.previewRemaining,10); g.tick(10);
    expect(g.phase,'play'); expect(g.frame['phase'],'play');
    expect(g.frame.keys.toSet(),{'phase','realm','cells','level','path','step','currentId',
      'startId','endId','hero','travel','time','paused','reducedMotion'});
  });
  test('a gate crosses 14 world units continuously, and commits only on arrival',() {
    final g=playing(); addTearDown(g.dispose);
    final startX=g.heroX,startZ=g.heroZ;
    g.chooseGate(-1); expect(g.isTraveling,isFalse);
    g.chooseGate(g.maze.route.first); g.tick(1/60);
    expect(g.isTraveling,isTrue); expect(g.step,0); expect(g.score,0);
    final x=g.heroX,z=g.heroZ;
    g.pause(); g.tick(3); expect([g.heroX,g.heroZ],[x,z]); expect(g.step,0);
    g.resume();
    var interior=false;
    var px=x,pz=z;
    while (g.isTraveling) {
      g.tick(1/60);
      final travelled=math.sqrt(math.pow(startX-g.heroX,2)+math.pow(startZ-g.heroZ,2));
      interior=interior || (travelled>5 && travelled<9);
      expect(math.sqrt(math.pow(g.heroX-px,2)+math.pow(g.heroZ-pz,2)),lessThan(.3));
      px=g.heroX; pz=g.heroZ;
    }
    expect(interior,isTrue); expect(g.step,1); expect(g.score,100);
    expect(math.sqrt(math.pow(startX-px,2)+math.pow(startZ-pz,2)),14);
  });
  test('reduced motion does not accelerate bridge or camera-relative traversal',() {
    final normal=playing(), reduced=playing();
    addTearDown(normal.dispose); addTearDown(reduced.dispose);
    reduced.toggleMotion(); reduced.toggleMotion();
    expect(reduced.reducedMotion,isTrue);
    normal.chooseGate(normal.maze.route.first);
    reduced.chooseGate(reduced.maze.route.first);
    for(var i=0;i<70;i++){
      normal.tick(1/60); reduced.tick(1/60);
      expect(reduced.heroX,normal.heroX); expect(reduced.heroZ,normal.heroZ);
    }
    expect(normal.isTraveling,isTrue); expect(reduced.isTraveling,isTrue);
  });
  test('joystick takes physical steps, then crosses an aligned open gate',() {
    final g=playing(); addTearDown(g.dispose);
    final d=g.maze.route.first, x=g.heroX, z=g.heroZ;
    g.moveJoystick(dirX[d].toDouble(),dirZ[d].toDouble()); g.tick(.05);
    expect((g.heroX-x).abs()+(g.heroZ-z).abs(),closeTo(.21,.00001));
    for (var i=0;i<60 && !g.isTraveling;i++) { g.tick(1/60); }
    expect(g.isTraveling,isTrue); settle(g); expect(g.step,1);
  });
  test('wrong gate enters its branch, returns via visited rooms, then deducts one life',() {
    final g=playing(); addTearDown(g.dispose);
    for (var i=0;i<2;i++) { g.chooseGate(g.maze.route[i]); settle(g); }
    final start=g.activeCell;
    final wrong=start.doors.firstWhere((d)=>d.dir!=g.maze.route[2]).dir;
    final backward=g.maze.cells[g.maze.path[1]];
    g.chooseGate(wrong);
    var entered=false,revisited=false;
    var px=g.heroX,pz=g.heroZ;
    while (g.isTraveling) {
      expect(g.lives,3); expect(g.step,2);
      g.tick(1/60);
      final amount=(g.heroX-start.x*14)*dirX[wrong]+(g.heroZ-start.y*14)*dirZ[wrong];
      if (amount>6) entered=true;
      if (entered && (g.heroX-backward.x*14).abs()+(g.heroZ-backward.y*14).abs()<.5) {
        revisited=true;
      }
      expect((g.heroX-px).abs()+(g.heroZ-pz).abs(),lessThan(.38));
      px=g.heroX; pz=g.heroZ;
    }
    expect(entered,isTrue); expect(revisited,isTrue); expect(g.lives,2);
    expect(g.step,0); expect(g.score,0);
    expect([g.heroX,g.heroZ],[g.activeCell.x*14,g.activeCell.y*14]);
  });
  test('all twelve playable native levels unlock in sequence and finish the campaign',() {
    final g=GameController(); addTearDown(g.dispose);
    g.startLevel(0);
    for (final level in levels) {
      expect(g.current,level.index);
      expect(g.phase,'preview');
      g.skipPreview();
      for (var i=0;i<g.maze.route.length;i++) {
        g.chooseGate(g.maze.route[i]); settle(g);
      }
      expect(g.won,isTrue); expect(g.score,level.steps*100+600);
      g.nextLevel();
    }
    expect(g.phase,'campaign'); expect(g.completed,12); expect(g.totalStars,36);
    expect(g.unlocked,11);
  });
  test('return from beyond a checkpoint follows only known bridges',() async {
    SharedPreferences.setMockInitialValues({
      GameController.saveKey:'{"stars":[3,3],"current":2}'
    });
    final g=GameController(); addTearDown(g.dispose); await g.initialize();
    g.startLevel(2); g.skipPreview();
    for (var i=0;i<4;i++) { g.chooseGate(g.maze.route[i]); settle(g); }
    final wrong=g.availableDoors.firstWhere((d) => d.dir!=g.maze.route[4]);
    g.chooseGate(wrong.dir); settle(g);
    expect(g.step,3); expect(g.activeCell.id,g.maze.path[3]); expect(g.lives,2);
    expect(g.score,300); expect(g.heroX,g.activeCell.x*14); expect(g.heroZ,g.activeCell.y*14);
    g.restart(); expect(g.phase,'preview'); expect(g.step,0); expect(g.lives,3);
    await g.flushSave();
  });
  test('progress, best medal and accessibility settings survive controller recreation',() async {
    SharedPreferences.setMockInitialValues({});
    final g=GameController(); addTearDown(g.dispose);
    await g.initialize();
    g.showLobby(); g.toggleStudy(); g.toggleSound(); g.toggleMotion();
    g.startLevel(0); g.skipPreview();
    for (final d in g.maze.route) { g.chooseGate(d); settle(g); }
    expect(g.won,isTrue); expect(g.phase,'result'); expect(g.stars.first,3);
    await g.flushSave();
    final h=GameController(); addTearDown(h.dispose); await h.initialize();
    expect(h.current,1); expect(h.unlocked,1); expect(h.stars.first,3);
    expect(h.study,isTrue); expect(h.sound,isFalse); expect(h.motion,'full');
    g.nextLevel(); expect(g.current,1); expect(g.phase,'preview');
  });
}
