import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Turns the user's strokes into a 28x28 image that looks like an MNIST digit.
///
/// MNIST digits are white on black, scaled to fit a 20x20 box and centred by
/// their centre of mass inside a 28x28 image. We repeat the same steps here so
/// the model sees drawings in the format it was trained on:
///   1. Find the bounding box of the drawing.
///   2. Re-draw it, scaled to fit a 20x20 box, on a 280x280 black canvas
///      (10x the final size, so the strokes are smooth).
///   3. Downsample 280x280 -> 28x28 by averaging every 10x10 block.
///   4. Shift the digit so its centre of mass sits in the middle.
///
/// Returns 784 pixel values in the range 0..255 (row-major), or null if
/// nothing was drawn.
Future<Float32List?> strokesToMnist(List<List<Offset>> strokes) async {
  final points = strokes.expand((s) => s).toList();
  if (points.isEmpty) return null;

  const renderSize = 280; // 10x the model input
  const digitBox = 200.0; // digit fits a 20x20 box inside 28x28 (MNIST style)
  const strokeWidth = 24.0; // ~2.4 px after downsampling, like MNIST pen strokes

  var minX = points.first.dx, maxX = points.first.dx;
  var minY = points.first.dy, maxY = points.first.dy;
  for (final p in points) {
    minX = math.min(minX, p.dx);
    maxX = math.max(maxX, p.dx);
    minY = math.min(minY, p.dy);
    maxY = math.max(maxY, p.dy);
  }
  final width = maxX - minX;
  final height = maxY - minY;
  // Keep the aspect ratio (a "1" stays thin). Leave room for the stroke itself.
  final scale = (digitBox - strokeWidth) / math.max(math.max(width, height), 1.0);

  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 280, 280),
    Paint()..color = Colors.black,
  );
  canvas.translate(renderSize / 2, renderSize / 2);
  canvas.scale(scale);
  canvas.translate(-(minX + width / 2), -(minY + height / 2));

  final pen = Paint()
    ..color = Colors.white
    ..strokeWidth = strokeWidth / scale
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke
    ..isAntiAlias = true;
  final dot = Paint()
    ..color = Colors.white
    ..isAntiAlias = true;

  for (final stroke in strokes) {
    if (stroke.isEmpty) continue;
    if (stroke.length == 1) {
      canvas.drawCircle(stroke.first, strokeWidth / scale / 2, dot);
      continue;
    }
    final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
    for (final p in stroke.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, pen);
  }

  final image = await recorder.endRecording().toImage(renderSize, renderSize);
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  if (data == null) return null;
  final rgba = data.buffer.asUint8List();

  // Downsample 280x280 -> 28x28 (average of each 10x10 block, red channel).
  final small = Float64List(28 * 28);
  for (var y = 0; y < 28; y++) {
    for (var x = 0; x < 28; x++) {
      var sum = 0;
      for (var dy = 0; dy < 10; dy++) {
        final row = (y * 10 + dy) * renderSize;
        for (var dx = 0; dx < 10; dx++) {
          sum += rgba[(row + x * 10 + dx) * 4];
        }
      }
      small[y * 28 + x] = sum / 100.0;
    }
  }

  // Centre of mass -> shift it to the middle of the 28x28 image.
  var total = 0.0, cx = 0.0, cy = 0.0;
  for (var y = 0; y < 28; y++) {
    for (var x = 0; x < 28; x++) {
      final v = small[y * 28 + x];
      total += v;
      cx += v * (x + 0.5);
      cy += v * (y + 0.5);
    }
  }
  if (total == 0) return null;
  final shiftX = (14 - cx / total).round();
  final shiftY = (14 - cy / total).round();

  final out = Float32List(28 * 28);
  for (var y = 0; y < 28; y++) {
    for (var x = 0; x < 28; x++) {
      final sx = x - shiftX, sy = y - shiftY;
      if (sx < 0 || sx >= 28 || sy < 0 || sy >= 28) continue;
      out[y * 28 + x] = small[sy * 28 + sx];
    }
  }
  return out;
}
