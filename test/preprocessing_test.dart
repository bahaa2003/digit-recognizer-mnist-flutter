import 'package:digit_recognizer/services/preprocessing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('empty drawing returns null', () async {
    expect(await strokesToMnist([]), isNull);
  });

  test('a small "1" drawn in a corner is scaled up and centred like MNIST', () async {
    // A short vertical line in the top-left corner of a 300x300 pad.
    final strokes = [
      [const Offset(30, 20), const Offset(30, 50), const Offset(30, 80)],
    ];
    final pixels = (await strokesToMnist(strokes))!;
    expect(pixels.length, 28 * 28);

    var total = 0.0, cx = 0.0, cy = 0.0;
    var minY = 28, maxY = -1;
    for (var y = 0; y < 28; y++) {
      for (var x = 0; x < 28; x++) {
        final v = pixels[y * 28 + x];
        expect(v, inInclusiveRange(0, 255));
        if (v > 30) {
          minY = y < minY ? y : minY;
          maxY = y > maxY ? y : maxY;
        }
        total += v;
        cx += v * (x + 0.5);
        cy += v * (y + 0.5);
      }
    }
    // Centre of mass ends up in the middle of the image.
    expect(cx / total, closeTo(14, 1));
    expect(cy / total, closeTo(14, 1));
    // The line was stretched to roughly the 20-pixel MNIST box.
    expect(maxY - minY, inInclusiveRange(17, 22));
  });
}
