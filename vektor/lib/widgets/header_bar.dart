library header_bar;

import 'package:flutter/material.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Top workbench bar:
///   Left:  VEKTOR wordmark + vector arrow icon
///   Right: Emerald status pill ('Offline 1B AI • 0 Cloud') + history button
///
/// The status pill is wrapped in [Flexible] with ellipsis so the wordmark,
/// pill, and history icon always fit on narrow (~360 dp) phone screens with
/// zero horizontal overflow.
class HeaderBar extends StatelessWidget {
  final VektorController controller;

  const HeaderBar({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      color: VektorTheme.background,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(Icons.arrow_outward, color: VektorTheme.accent1, size: 18),
          const SizedBox(width: 8),
          // VEKTOR wordmark: ellipsis-guarded so it never pushes the pill off-screen.
          Expanded(
            child: Text(
              'VEKTOR',
              style: VektorTheme.monoText(
                size: 17,
                weight: FontWeight.bold,
                color: VektorTheme.primaryText,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 10),
          // Status pill: flexible width so it shrinks instead of overflowing.
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              decoration: BoxDecoration(
                color: VektorTheme.accent3.withValues(alpha: 0.10),
                border: Border.all(color: VektorTheme.accent3.withValues(alpha: 0.35)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle, color: VektorTheme.accent3, size: 13),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      '${controller.engineStatusLabel} • 0 Cloud',
                      style: VektorTheme.monoText(
                        size: 10,
                        color: VektorTheme.accent3,
                        weight: FontWeight.bold,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.history, color: VektorTheme.secondaryText, size: 20),
            onPressed: () => Scaffold.of(context).openEndDrawer(),
            tooltip: 'History',
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            padding: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }
}
