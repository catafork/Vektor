import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/vektor_models.dart';
import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Warm Paper side drawer with white cards, colored topic dots, and clear titles.
class HistoryDrawer extends StatelessWidget {
  final VektorController controller;

  const HistoryDrawer({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final items = controller.history;
    return Drawer(
      backgroundColor: VektorTheme.background,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
              child: Row(
                children: [
                  const Text(
                    'Recent',
                    style: TextStyle(
                      color: VektorTheme.primaryText,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${items.length}',
                    style: VektorTheme.mutedText(size: 14, weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Expanded(
              child: items.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Your solved problems will appear here.',
                          style: VektorTheme.mutedText(size: 14),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: items.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        return _HistoryCard(
                          item: items[index],
                          onTap: () {
                            HapticFeedback.selectionClick();
                            controller.loadFromHistory(items[index]);
                            Navigator.of(context).pop();
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final SolutionResult item;
  final VoidCallback onTap;

  const _HistoryCard({required this.item, required this.onTap});

  String _relativeTimestamp(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${time.month}/${time.day}';
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = VektorTheme.engineColor(item.engineLabel);
    return Material(
      color: VektorTheme.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: VektorTheme.border),
            boxShadow: const [VektorTheme.cardShadow],
          ),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: dotColor,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: VektorTheme.bodyText(
                        size: 15,
                        weight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.engineLabel} · ${_relativeTimestamp(item.timestamp)}',
                      style: VektorTheme.mutedText(size: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                color: VektorTheme.secondaryText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
