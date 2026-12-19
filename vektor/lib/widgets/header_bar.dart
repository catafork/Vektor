library header_bar;

import 'package:flutter/material.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Top workbench bar:
///   Left:  VEKTOR wordmark + vector arrow icon
///   Right: Emerald status pill ('Offline 1B AI • 0 Cloud') + history button
class HeaderBar extends StatelessWidget {
  final VektorController controller;

  const HeaderBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
      color: VektorTheme.background,
      child: Row(
        children: [
          Icon(Icons.arrow_outward, color: VektorTheme.accent1, size: 18),
          const SizedBox(width: 8),
          Text(
            'VEKTOR',
            style: VektorTheme.monoText(size: 18, weight: FontWeight.bold, color: VektorTheme.primaryText),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: VektorTheme.accent3.withOpacity(0.10),
              border: Border.all(color: VektorTheme.accent3.withOpacity(0.35)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle, color: VektorTheme.accent3, size: 14),
                const SizedBox(width: 6),
                Text(
                  '${controller.engineStatusLabel} • 0 Cloud',
                  style: VektorTheme.monoText(size: 11, color: VektorTheme.accent3, weight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          IconButton(
            icon: const Icon(Icons.history, color: VektorTheme.secondaryText, size: 20),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
            tooltip: 'History',
          ),
        ],
      ),
    );
  }
}
