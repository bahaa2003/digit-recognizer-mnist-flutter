import 'package:flutter/material.dart';

/// Vertical bars showing the model's probability for every digit 0..9.
class ProbabilityBars extends StatelessWidget {
  const ProbabilityBars({super.key, required this.probabilities, required this.best});

  final List<double> probabilities;
  final int best;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 130,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(10, (i) {
          final p = probabilities[i];
          final isBest = i == best;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (p >= 0.01)
                    Text(
                      '${(p * 100).round()}%',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: isBest ? FontWeight.bold : FontWeight.normal,
                        color: isBest ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                    ),
                  const SizedBox(height: 2),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                    height: 2 + 80 * p,
                    decoration: BoxDecoration(
                      color: isBest ? scheme.primary : scheme.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$i',
                    style: TextStyle(
                      fontWeight: isBest ? FontWeight.bold : FontWeight.w500,
                      color: isBest ? scheme.primary : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
