import 'package:flutter/material.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Clean white numbered step cards with soft #F3F4F6 formula highlights.
class StepsPanel extends StatelessWidget {
  final VektorController controller;

  const StepsPanel({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final result = controller.currentResult;
    if (result == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VektorTheme.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: VektorTheme.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Question',
                style: VektorTheme.mutedText(
                  size: 13,
                  weight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                result.rawInput,
                style: VektorTheme.bodyText(size: 14.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...result.steps.asMap().entries.map((entry) {
          final stepNum = entry.key + 1;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: VektorTheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: VektorTheme.border),
                boxShadow: const [VektorTheme.cardShadow],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step $stepNum',
                    style: const TextStyle(
                      color: VektorTheme.cobalt,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    entry.value,
                    style: VektorTheme.bodyText(
                      size: 15,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
