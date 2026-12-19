import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Flat Swiss-utility top bar (52px):
///   Left:  Vektor wordmark + quiet 6px green dot & Offline label
///   Right: Flat IconButtons for Home (when active) and History
class HeaderBar extends StatelessWidget {
  final VektorController controller;
  final bool isSimulationActive;
  final VoidCallback? onResetToEmpty;

  const HeaderBar({
    super.key,
    required this.controller,
    this.isSimulationActive = false,
    this.onResetToEmpty,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        decoration: const BoxDecoration(
          color: VektorTheme.background,
          border: Border(
            bottom: BorderSide(color: VektorTheme.border, width: 1),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Text(
              'Vektor',
              style: TextStyle(
                color: VektorTheme.primaryText,
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: VektorTheme.offlineDot,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 5),
            const Text(
              'Offline',
              style: TextStyle(
                color: VektorTheme.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            if (isSimulationActive)
              IconButton(
                icon: const Icon(
                  Icons.home_outlined,
                  color: VektorTheme.primaryText,
                  size: 21,
                ),
                tooltip: 'Home',
                onPressed: () {
                  HapticFeedback.lightImpact();
                  onResetToEmpty?.call();
                },
                constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                padding: EdgeInsets.zero,
              ),
            IconButton(
              icon: const Icon(
                Icons.history,
                color: VektorTheme.primaryText,
                size: 21,
              ),
              tooltip: 'History',
              onPressed: () {
                HapticFeedback.lightImpact();
                Scaffold.of(context).openEndDrawer();
              },
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}
