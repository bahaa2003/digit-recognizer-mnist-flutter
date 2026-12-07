import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import 'preprocessing.dart';

class Prediction {
  const Prediction({
    required this.digit,
    required this.confidence,
    required this.probabilities,
    required this.modelInput,
  });

  /// The predicted digit (0-9).
  final int digit;

  /// Probability of [digit], 0..1.
  final double confidence;

  /// Probability for every digit 0..9.
  final List<double> probabilities;

  /// The 28x28 image (0..255) that was fed to the model.
  final Float32List modelInput;
}

/// Wraps the TFLite model trained in Colab (5-CNN ensemble, 99.67% on MNIST).
///
/// Model contract (same as in the notebook):
///   input  [1, 28, 28, 1] float32, pixels 0..255, white digit on black
///   output [1, 10] float32, probabilities for digits 0..9
class DigitClassifier {
  static const modelAsset = 'assets/models/mnist_model.tflite';

  Interpreter? _interpreter;

  bool get isLoaded => _interpreter != null;

  Future<void> load() async {
    _interpreter ??= await Interpreter.fromAsset(modelAsset);
  }

  Future<Prediction?> predict(List<List<Offset>> strokes) async {
    final interpreter = _interpreter;
    if (interpreter == null) return null;

    final pixels = await strokesToMnist(strokes);
    if (pixels == null) return null;

    final input = [
      List.generate(
        28,
        (y) => List.generate(28, (x) => [pixels[y * 28 + x]]),
      ),
    ];
    final output = [List<double>.filled(10, 0)];
    interpreter.run(input, output);

    final probs = output.first;
    var best = 0;
    for (var i = 1; i < probs.length; i++) {
      if (probs[i] > probs[best]) best = i;
    }
    return Prediction(
      digit: best,
      confidence: probs[best],
      probabilities: List.unmodifiable(probs),
      modelInput: pixels,
    );
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
  }
}
