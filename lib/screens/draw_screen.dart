import 'package:flutter/material.dart';

import '../services/digit_classifier.dart';
import '../widgets/drawing_pad.dart';
import '../widgets/model_input_preview.dart';
import '../widgets/probability_bars.dart';
import 'about_screen.dart';

class DrawScreen extends StatefulWidget {
  const DrawScreen({super.key});

  @override
  State<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends State<DrawScreen> {
  final _classifier = DigitClassifier();
  final List<List<Offset>> _strokes = [];
  Prediction? _prediction;
  String? _error;

  @override
  void initState() {
    super.initState();
    _classifier.load().then((_) {
      if (mounted) setState(() {});
    }).catchError((Object e) {
      if (mounted) setState(() => _error = 'Could not load the model: $e');
    });
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  Future<void> _predict() async {
    final result = await _classifier.predict(_strokes);
    if (mounted) setState(() => _prediction = result);
  }

  void _clear() => setState(() {
        _strokes.clear();
        _prediction = null;
      });

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() => _strokes.removeLast());
    _strokes.isEmpty ? _clear() : _predict();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Digit Recognizer'),
        actions: [
          IconButton(
            tooltip: 'About the model',
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  'Draw one digit with your finger. The model predicts it as soon as you lift your finger.',
                  style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                DrawingPad(
                  strokes: _strokes,
                  onStrokeStart: (p) => setState(() => _strokes.add([p])),
                  onStrokeUpdate: (p) => setState(() => _strokes.last.add(p)),
                  onStrokeEnd: _predict,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _strokes.isEmpty ? null : _undo,
                        icon: const Icon(Icons.undo),
                        label: const Text('Undo'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _strokes.isEmpty ? null : _clear,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Clear'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildResult(theme),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResult(ThemeData theme) {
    if (_error != null) {
      return Card(
        color: theme.colorScheme.errorContainer,
        child: Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
      );
    }
    if (!_classifier.isLoaded) {
      return const Center(child: CircularProgressIndicator());
    }
    final p = _prediction;
    if (p == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'The prediction will appear here.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final unsure = p.confidence < 0.6;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  '${p.digit}',
                  style: theme.textTheme.displayLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Prediction', style: theme.textTheme.labelLarge),
                      Text(
                        '${(p.confidence * 100).toStringAsFixed(1)}% confident',
                        style: theme.textTheme.titleMedium,
                      ),
                      if (unsure)
                        Text(
                          'Not sure. Try drawing it bigger and clearer.',
                          style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                ),
                Column(
                  children: [
                    ModelInputPreview(pixels: p.modelInput, size: 64),
                    const SizedBox(height: 4),
                    Text('Model input', style: theme.textTheme.labelSmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            ProbabilityBars(probabilities: p.probabilities, best: p.digit),
          ],
        ),
      ),
    );
  }
}
