// Host-only QA fixture: derive the first level's controls from the shipped
// deterministic engine. Not imported or bundled by the production app.
import 'dart:convert';
import '../lib/game/maze_engine.dart';

void main() {
  final route = makeMaze(levels.first).route.map((d) => cardinal[d]).toList();
  print(jsonEncode(route));
}
