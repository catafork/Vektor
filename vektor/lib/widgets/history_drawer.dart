library history_drawer;

import 'package:flutter/material.dart';

import '../models/vektor_models.dart';
import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Slide-out history drawer: color-coded engine pill, title, timestamp.
/// Tap any item to load it immediately into the workbench.
class HistoryDrawer extends StatelessWidget {
  final VektorController controller;

  const HistoryDrawer({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: Container(
        color: VektorTheme.surface,
        child: Column(
          children: [
            _DrawerHeader(count: controller.history.length),
            Expanded(
              child: controller.history.isEmpty
                  ? Center(
                      child: Text('No past runs yet', style: VektorTheme.mutedText()),
                    )
                  : ListView.builder(
                      itemCount: controller.history.length,
                      itemBuilder: (context, index) {
                        final item = controller.history[index];
                        return _HistoryItem(item: item, controller: controller);
                      }),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  final int count;

  const _DrawerHeader({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Text('History',
              style: VektorTheme.bodyText(size: 17).copyWith(fontWeight: FontWeight.w600)),
          const Spacer(),
          Text('$count runs', style: VektorTheme.mutedText(size: 11)),
        ],
      ),
    );
  }
}

class _HistoryItem extends StatelessWidget {
  final SolutionResult item;
  final VektorController controller;

  const _HistoryItem({required this.item, required this.controller});

  String _monogram(String label) {
    switch (label) {
      case '3D Physics':
        return '3D';
      case '2D Derivative':
        return '2D';
      case '2D Polynomial':
        return '2D';
      default:
        return '?';
    }
  }

  String _timestamp(DateTime time) {
    return '${_monthAbbrev(time.month)} ${time.day}, ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  String _monthAbbrev(int m) => const ['', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][m];

  @override
  Widget build(BuildContext context) {
    final engineLabel = item.engineLabel;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: CircleAvatar(
        radius: 10,
        backgroundColor: VektorTheme.engineColor(engineLabel),
        child: Text(
          _monogram(engineLabel),
          style: VektorTheme.monoText(size: 9, color: VektorTheme.background, weight: FontWeight.bold),
        ),
      ),
      title: Text(
        item.title,
        style: VektorTheme.bodyText(size: 13.5, color: VektorTheme.primaryText),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 2),
          Text(
            item.rawInput,
            style: VektorTheme.monoText(size: 11, color: VektorTheme.secondaryText),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            _timestamp(item.timestamp),
            style: VektorTheme.mutedText(size: 10),
          ),
        ],
      ),
      onTap: () {
        controller.loadFromHistory(item);
        Navigator.of(context).pop();
      },
    );
  }
}
