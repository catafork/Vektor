library steps_panel;

import 'package:flutter/material.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Step-by-step derivation panel: collapsible recognized-input quote block,
/// numbered deterministic steps, and a '0 Hallucinations' badge.
class StepsPanel extends StatelessWidget {
  final VektorController controller;

  const StepsPanel({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final result = controller.currentResult;
    if (result == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExpansionTile(
          title: Text(
            'Recognized input',
            style: VektorTheme.bodyText(size: 15).copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            result.rawInput,
            style: VektorTheme.mutedText(size: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          initiallyExpanded: true,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: VektorTheme.surface,
                border: Border(left: BorderSide(color: VektorTheme.accent2, width: 3)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                result.rawInput,
                style: VektorTheme.monoText(size: 12.5, color: VektorTheme.secondaryText),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: VektorTheme.accent3.withOpacity(0.10),
                border: Border.all(color: VektorTheme.accent3.withOpacity(0.35)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Deterministic Dart Solver • 0 Hallucinations',
                style: VektorTheme.monoText(size: 10.5, color: VektorTheme.accent3, weight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...result.steps.asMap().entries.map((e) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _StepRow(number: e.key + 1, text: e.value),
            )),
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  final int number;
  final String text;

  const _StepRow({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(color: VektorTheme.accent1, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text(
            '$number',
            style: VektorTheme.monoText(size: 11, color: VektorTheme.background, weight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: VektorTheme.monoText(size: 13, color: VektorTheme.primaryText)),
        ),
      ],
    );
  }
}
