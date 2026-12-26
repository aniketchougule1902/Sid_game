import 'dart:ui' as ui;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/game/imprint_art.dart';

void main() {
  testWidgets('all twelve story relics rasterize as distinct original marks',
      (tester) async {
    final shapes = <int>{};
    for (var i = 0; i < 12; i++) {
      await tester.pumpWidget(Center(child: ImprintSeal(index: i, size: 72)));
      final art = tester.widget<CustomPaint>(find.byType(CustomPaint)).painter!;
      final digest = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        art.paint(ui.Canvas(recorder), const Size(72, 72));
        final picture = recorder.endRecording();
        final image = await picture.toImage(72, 72);
        try {
          final rgba = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
          final bytes = rgba!.buffer.asUint8List(rgba.offsetInBytes, rgba.lengthInBytes);
          var count = 0, value = 17;
          for (var j = 3; j < bytes.length; j += 4) {
            final alpha = bytes[j];
            if (alpha > 20) count++;
            value = (value * 31 + alpha) % 1000000007;
          }
          expect(count, inInclusiveRange(140, 2600), reason: 'artwork $i is neither blank nor filled');
          return value;
        } finally {
          image.dispose(); picture.dispose();
        }
      });
      expect(shapes.add(digest!), isTrue, reason: 'artifact $i has a unique silhouette');
    }
    expect(shapes, hasLength(12)); expect(tester.takeException(), isNull);
  });
}
