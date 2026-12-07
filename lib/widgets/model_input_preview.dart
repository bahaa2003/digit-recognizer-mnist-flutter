import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Shows the 28x28 image that was actually fed to the model.
class ModelInputPreview extends StatelessWidget {
  const ModelInputPreview({super.key, required this.pixels, this.size = 84});

  final Float32List pixels;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: CustomPaint(size: Size.square(size), painter: _PixelPainter(pixels)),
    );
  }
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(this.pixels);

  final Float32List pixels;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 28;
    final paint = Paint();
    for (var y = 0; y < 28; y++) {
      for (var x = 0; x < 28; x++) {
        final v = pixels[y * 28 + x].clamp(0, 255).round();
        paint.color = Color.fromARGB(255, v, v, v);
        canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + 0.5, cell + 0.5), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_PixelPainter oldDelegate) => oldDelegate.pixels != pixels;
}
