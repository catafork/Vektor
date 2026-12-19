library workbench_screen;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../engines/math_2d_canvas.dart';
import '../engines/projectile_3d_canvas.dart';
import '../models/vektor_models.dart';
import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';
import '../widgets/header_bar.dart';
import '../widgets/history_drawer.dart';
import '../widgets/prompt_composer.dart';
import '../widgets/steps_panel.dart';
import '../widgets/what_if_controls.dart';

/// Main workbench screen. Open straight into this — no onboarding carousel.
///
/// Layout:
///   HeaderBar (sticky top) → scrollable stage → pinned PromptComposer (bottom)
class WorkbenchScreen extends StatelessWidget {
  const WorkbenchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<VektorController>(
      builder: (context, controller, _) {
        return Scaffold(
          backgroundColor: VektorTheme.background,
          endDrawer: HistoryDrawer(controller: controller),
          body: SafeArea(
            top: true,
            child: Column(
              children: [
                HeaderBar(controller: controller),
                if (controller.isProcessing) _StatusStrip(controller: controller),
                Expanded(child: _WorkbenchBody(controller: controller)),
                PromptComposerBar(controller: controller),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Small processing status strip shown while OCR / LLM extraction runs.
class _StatusStrip extends StatelessWidget {
  final VektorController controller;

  const _StatusStrip({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      alignment: Alignment.centerLeft,
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: VektorTheme.accent1),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              controller.statusMessage,
              style: VektorTheme.mutedText(size: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrollable stage below the sticky header.
class _WorkbenchBody extends StatelessWidget {
  final VektorController controller;

  const _WorkbenchBody({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          if (controller.errorMessage != null) _ErrorBanner(controller: controller),
          if (controller.errorMessage != null) const SizedBox(height: 10),
          if (controller.currentResult == null)
            _EmptyState(controller: controller)
          else
            _ActiveState(controller: controller),
        ],
      ),
    );
  }
}

/// Dismissible error banner (no red — keeps the dark workbench palette).
class _ErrorBanner extends StatelessWidget {
  final VektorController controller;

  const _ErrorBanner({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VektorTheme.surface,
        border: Border.all(color: VektorTheme.accent1.withOpacity(0.45)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: VektorTheme.accent1, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              controller.errorMessage!,
              style: VektorTheme.mutedText(size: 13),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: controller.clearError,
            child: const Icon(Icons.close, color: VektorTheme.secondaryText, size: 18),
          ),
        ],
      ),
    );
  }
}

/// Empty state: minimal prompt area + 4 one-tap demo preset chips.
class _EmptyState extends StatelessWidget {
  final VektorController controller;

  const _EmptyState({required this.controller});

  static const List<MapEntry<String, String>> _presets = [
    MapEntry(
      'Grade 11 Textbook',
      'Grade 11 Textbook: Max height 10m, v0 = 28 m/s, find angle',
    ),
    MapEntry(
      'Cliff Launch',
      'Cliff Launch: 28 m/s at 45° from a 12m cliff',
    ),
    MapEntry(
      'Derivative',
      'Derivative: Tangent slope of f(x) = x² - 4x + 3 at x = 3',
    ),
    MapEntry(
      'Polynomial',
      'Polynomial: Plot roots & extrema of f(x) = x³ - 3x² + 2',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Workbench',
          style: VektorTheme.bodyText(size: 20).copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Text(
          'Type a problem below, or tap a demo preset to simulate instantly.',
          style: VektorTheme.mutedText(),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _presets
              .map((e) => _DemoChip(label: e.key, prompt: e.value, onTap: () => controller.submitText(e.value)))
              .toList(),
        ),
      ],
    );
  }
}

class _DemoChip extends StatelessWidget {
  final String label;
  final String prompt;
  final VoidCallback onTap;

  const _DemoChip({required this.label, required this.prompt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: TextButton(
        style: TextButton.styleFrom(
          backgroundColor: VektorTheme.surface,
          foregroundColor: VektorTheme.primaryText,
          side: const BorderSide(color: VektorTheme.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          textStyle: VektorTheme.monoText(size: 11.5),
          alignment: Alignment.centerLeft,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label,
                style: VektorTheme.mutedText(size: 10).copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.6,
                )),
            const SizedBox(height: 4),
            Text(prompt,
                style: VektorTheme.monoText(size: 11.5),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}

/// Active simulation state: canvas stage, metrics strip, segmented toggle,
/// What-If Lab / Step-by-Step panels.
class _ActiveState extends StatefulWidget {
  final VektorController controller;

  const _ActiveState({required this.controller});

  @override
  State<_ActiveState> createState() => _ActiveStateState();
}

class _ActiveStateState extends State<_ActiveState> {
  int _tab = 0; // 0 = What-If Lab, 1 = Step-by-Step

  @override
  Widget build(BuildContext context) {
    final result = widget.controller.currentResult!;
    final size = MediaQuery.of(context).size;
    final stageWidth = size.width * 0.92;
    final stageHeight = (size.height * 0.38).clamp(0.0, stageWidth * 11 / 16);

    // Interactive canvas stage (~38% of screen, AspectRatio ~16:11).
    Widget canvas = const SizedBox.shrink();
    switch (result.type) {
      case SimulationType.projectile:
        canvas = Projectile3DCanvas(params: result.projectile!);
        break;
      case SimulationType.derivative:
        canvas = Math2DCanvas(
          type: SimulationType.derivative,
          derivative: result.derivative!,
          onEvalXChanged: (x) => widget.controller.updateDerivativeParams(
            result.derivative!.copyWith(evalX: x),
          ),
        );
        break;
      case SimulationType.polynomial:
        canvas = Math2DCanvas(
          type: SimulationType.polynomial,
          polynomial: result.polynomial!,
          onEvalXChanged: (_) {},
        );
        break;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: SizedBox(
            width: stageWidth,
            height: stageHeight,
            child: canvas,
          ),
        ),
        const SizedBox(height: 12),
        _MetricsStrip(metrics: result.keyMetrics),
        const SizedBox(height: 14),
        _SegmentedTab(active: _tab, onChanged: (i) => setState(() => _tab = i)),
        const SizedBox(height: 12),
        if (_tab == 0) WhatIfControls(controller: widget.controller) else StepsPanel(controller: widget.controller),
      ],
    );
  }
}

/// Horizontal scrollable monospace metric badges (e.g. Angle: 30.0°).
class _MetricsStrip extends StatelessWidget {
  final Map<String, String> metrics;

  const _MetricsStrip({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final entries = metrics.entries.toList();
    return SizedBox(
      height: 34,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: entries.map((e) => _MetricBadge(label: e.key, value: e.value)).toList(),
        ),
      ),
    );
  }
}

class _MetricBadge extends StatelessWidget {
  final String label;
  final String value;

  const _MetricBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: VektorTheme.surface,
        border: Border.all(color: VektorTheme.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: VektorTheme.mutedText(size: 11.5)),
          Text(value, style: VektorTheme.monoText(size: 11.5, weight: FontWeight.bold)),
        ],
      ),
    );
  }
}

/// Segmented toggle bar: 'What-If Lab' | 'Step-by-Step'.
class _SegmentedTab extends StatelessWidget {
  final int active;
  final ValueChanged<int> onChanged;

  const _SegmentedTab({required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: VektorTheme.surface,
        border: Border.all(color: VektorTheme.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              label: 'What-If Lab',
              index: 0,
              accent: VektorTheme.accent1,
              active: active,
              onChanged: onChanged,
            ),
          ),
          Expanded(
            child: _Segment(
              label: 'Step-by-Step',
              index: 1,
              accent: VektorTheme.accent2,
              active: active,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final int index;
  final Color accent;
  final int active;
  final ValueChanged<int> onChanged;

  const _Segment({
    required this.label,
    required this.index,
    required this.accent,
    required this.active,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selected = active == index;
    return GestureDetector(
      onTap: () => onChanged(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: selected
            ? BoxDecoration(color: accent, borderRadius: BorderRadius.circular(8))
            : null,
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        child: Text(
          label,
          style: VektorTheme.monoText(
            size: 12,
            color: selected ? VektorTheme.background : VektorTheme.secondaryText,
            weight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
