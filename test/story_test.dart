import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../lib/game/game_controller.dart';

void arrive(GameController game, int direction) {
  game.chooseGate(direction);
  for (var i = 0; i < 480 && game.isTraveling; i++) {
    game.tick(1 / 60);
  }
  expect(game.isTraveling, isFalse);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('original story maps each artifact and named location to one actual stage', () {
    expect(campaignStory.map((entry) => entry.place), levels.map((level) => level.name));
    expect(campaignStory.map((entry) => entry.index), List.generate(12, (i) => i));
    expect(campaignStory.map((entry) => entry.artifact).toSet(), hasLength(12));
    expect(campaignStory.map((entry) => entry.chapterLabel).toSet(), hasLength(3));
    for (final entry in campaignStory) {
      for (final s in [entry.objective, entry.brief, entry.recoveredLine, entry.tutorial,
        entry.failureLine, entry.chapterTitle]) {
        expect(s.trim(), isNotEmpty);
      }
    }
    expect(campaignPrologue, hasLength(3));
    expect(campaignEpilogue, contains('seven'));
  });

  test('knots only record player input during active preview, never the true route', () {
    final game = GameController(); addTearDown(game.dispose);
    game.tieKnot(2); expect(game.knots, isEmpty);
    game.startLevel(0);
    final falseDir = (game.maze.route.first + 2) % 4;
    game.tieKnot(-1); game.tieKnot(4); expect(game.knots, isEmpty);
    game.tieKnot(falseDir); game.tieKnot(3); game.undoKnot();
    expect(game.knots, [falseDir]);
    game.pause(); game.tieKnot(2); game.undoKnot();
    expect(game.knots, [falseDir]); game.resume();
    game.tieKnot(2); game.tieKnot(1); game.tieKnot(3);
    expect(game.knots, [falseDir, 2, 1]); expect(game.canTieKnot, isFalse);
    expect(game.currentKnot, isNull);
    expect(() => game.knots.clear(), throwsUnsupportedError);
    game.skipPreview();
    expect(game.currentKnot, falseDir);
    game.tieKnot(0); game.undoKnot(); expect(game.knots, [falseDir, 2, 1]);
    arrive(game, game.maze.route[0]); expect(game.currentKnot, 2);
    final wrong = game.availableDoors.firstWhere((d) => d.dir != game.maze.route[1]);
    arrive(game, wrong.dir);
    expect(game.step, 0); expect(game.currentKnot, falseDir);
    expect(game.lives, 2);
    for (final dir in game.maze.route) { arrive(game, dir); }
    expect(game.won, isTrue); expect(game.currentKnot, isNull);
    expect(game.archive.map((r) => r.artifact), ['Chalk nub']);
    game.restart(); expect(game.knots, isEmpty); expect(game.canTieKnot, isTrue);
    game.skipPreview();
    for (final dir in game.maze.route) { arrive(game, dir); }
    expect(game.archive, hasLength(1));
  });

  test('rejection happens at the physical arch, not on tap or life deduction', () {
    final game = GameController(); addTearDown(game.dispose);
    game.startLevel(0); game.skipPreview();
    final d = game.availableDoors.firstWhere((door) => door.dir != game.maze.route[0]).dir;
    final x = game.heroX, z = game.heroZ;
    var rejects = 0, prior = false;
    game.addListener(() {
      if (game.gateRejected && !prior) rejects++;
      prior = game.gateRejected;
    });
    game.chooseGate(d);
    expect(game.gateRejected, isFalse);
    expect((game.frame['travel'] as Map)['crossed'], isFalse);
    for (var i = 0; i < 480 && !game.gateRejected; i++) {
      game.tick(1 / 60);
      final distance = (game.heroX - x) * dirX[d] + (game.heroZ - z) * dirZ[d];
      if (distance < 4.04) expect(game.gateRejected, isFalse);
    }
    final crossedAt = (game.heroX - x) * dirX[d] + (game.heroZ - z) * dirZ[d];
    expect(crossedAt, inInclusiveRange(4.04, 4.3));
    expect(game.lives, 3); expect(game.gateRejected, isTrue);
    expect((game.frame['travel'] as Map)['crossed'], isTrue);
    game.pause(); game.tick(1); game.resume();
    while (game.isTraveling) { game.tick(1 / 60); }
    expect(rejects, 1); expect(game.gateRejected, isFalse); expect(game.lives, 2);
  });

  test('legacy medals restore the correct earned imprints and no story spoilers', () async {
    SharedPreferences.setMockInitialValues({
      GameController.saveKey: '{"stars":[2,3,1],"current":3,"motion":"less"}',
    });
    final game = GameController(); addTearDown(game.dispose);
    expect(game.archive, isEmpty); await game.initialize();
    expect(game.archive.map((r) => r.index), [0, 1, 2]);
    expect(game.story.place, 'Rootbound'); expect(game.knots, isEmpty);
    expect(() => game.archive.removeAt(0), throwsUnsupportedError);
    game.startLevel(3); game.skipPreview();
    for (var i = 0; i < 3; i++) {
      final wrong = game.availableDoors.firstWhere((d) => d.dir != game.maze.route[0]);
      arrive(game, wrong.dir);
    }
    expect(game.lost, isTrue); expect(game.archive, hasLength(3));
    game.restart(); game.skipPreview();
    for (final d in game.maze.route) { arrive(game, d); }
    await game.flushSave();
    final next = GameController(); addTearDown(next.dispose); await next.initialize();
    expect(next.archive.map((r) => r.index), [0, 1, 2, 3]);
    expect(next.story.chapterLabel, 'ACT II');
    expect(next.reducedMotion, isTrue);
  });
}
