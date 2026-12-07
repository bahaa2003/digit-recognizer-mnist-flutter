import 'package:flutter/material.dart';

/// A square black pad the user draws a digit on with their finger.
class DrawingPad extends StatelessWidget {
  const DrawingPad({
    super.key,
    required this.strokes,
    required this.onStrokeStart,
    required this.onStrokeUpdate,
    required this.onStrokeEnd,
  });

  final List<List<Offset>> strokes;
  final ValueChanged<Offset> onStrokeStart;
  final ValueChanged<Offset> onStrokeUpdate;
  final VoidCallback onStrokeEnd;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            Offset clamp(Offset p) => Offset(
                  p.dx.clamp(0, size.width),
                  p.dy.clamp(0, size.height),
                );
            return GestureDetector(
              onPanStart: (d) => onStrokeStart(clamp(d.localPosition)),
              onPanUpdate: (d) => onStrokeUpdate(clamp(d.localPosition)),
              onPanEnd: (_) => onStrokeEnd(),
              child: CustomPaint(
                painter: _StrokePainter(strokes),
                child: Container(
                  color: Colors.black,
                  alignment: Alignment.center,
                  child: strokes.isEmpty
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.gesture, size: 48, color: Colors.white.withValues(alpha: 0.35)),
                            const SizedBox(height: 8),
                            Text(
                              'Draw a digit (0–9) here',
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 16),
                            ),
                          ],
                        )
                      : null,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _StrokePainter extends CustomPainter {
  _StrokePainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final strokeWidth = size.width / 16;
    final pen = Paint()
      ..color = Colors.white
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(stroke.first, strokeWidth / 2, Paint()..color = Colors.white);
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (final p in stroke.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, pen);
    }
  }

  // Strokes are mutated in place, so always repaint.
  @override
  bool shouldRepaint(_StrokePainter oldDelegate) => true;
}
