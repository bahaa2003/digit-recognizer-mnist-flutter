import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About the model')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: const [
                  Expanded(child: _Stat(value: '99.67%', label: 'Test accuracy')),
                  SizedBox(width: 8),
                  Expanded(child: _Stat(value: '33', label: 'Errors / 10,000')),
                  SizedBox(width: 8),
                  Expanded(child: _Stat(value: 'Offline', label: 'Runs on device')),
                ],
              ),
              const SizedBox(height: 16),
              const _Section(
                title: 'Dataset',
                body: 'MNIST: 70,000 handwritten digits (28×28, grayscale). '
                    '54,000 for training, 6,000 for validation and 10,000 for the final test.',
              ),
              const _Section(
                title: 'Model',
                body: 'An ensemble of 5 CNNs. Each CNN has 3 blocks (32 → 64 → 128 filters) '
                    'of Conv2D + BatchNorm + ReLU, MaxPooling and Dropout. They are trained with data '
                    'augmentation, label smoothing and a cosine learning-rate schedule. '
                    'The app averages the 5 models\' outputs to get the final prediction.',
              ),
              const _Section(
                title: 'How a drawing is prepared',
                body: '1. Crop the drawing and scale it to fit a 20×20 box.\n'
                    '2. Place it on a 28×28 black image, centred by its centre of mass (same as MNIST).\n'
                    '3. Send the 784 pixels (0–255) to the TFLite model.\n'
                    '4. The model returns 10 probabilities, and the highest one is the answer.',
              ),
              _Chart(title: 'Single models vs ensemble', asset: 'assets/images/ensemble_comparison.png'),
              _Chart(title: 'Training curves', asset: 'assets/images/training_curves.png'),
              _Chart(title: 'Confusion matrix (test set)', asset: 'assets/images/confusion_matrix.png'),
              _Chart(title: 'Some of the mistakes', asset: 'assets/images/errors.png'),
              const SizedBox(height: 8),
              Text(
                'Trained with TensorFlow/Keras on Google Colab, exported to TensorFlow Lite.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        child: Column(
          children: [
            Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onPrimaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(body, style: theme.textTheme.bodyMedium?.copyWith(height: 1.4)),
        ],
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.title, required this.asset});

  final String title;
  final String asset;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(title, style: Theme.of(context).textTheme.titleSmall),
          ),
          InteractiveViewer(
            maxScale: 4,
            child: Container(color: Colors.white, child: Image.asset(asset)),
          ),
        ],
      ),
    );
  }
}
