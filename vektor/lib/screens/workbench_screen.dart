import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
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

/// Main workbench screen in the "Modern Workbook" light theme.
class WorkbenchScreen extends StatefulWidget {
  const WorkbenchScreen({super.key});

  @override
  State<WorkbenchScreen> createState() => _WorkbenchScreenState();
}

class _WorkbenchScreenState extends State<WorkbenchScreen> {
  bool _forceEmpty = false;
  SolutionResult? _lastSeenResult;

  @override
  Widget build(BuildContext context) {
    return Consumer<VektorController>(
      builder: (context, controller, _) {
        if (!identical(controller.currentResult, _lastSeenResult)) {
          _lastSeenResult = controller.currentResult;
          _forceEmpty = false;
        }

        final showActive = controller.currentResult != null && !_forceEmpty;

        return Scaffold(
          backgroundColor: VektorTheme.background,
          endDrawer: HistoryDrawer(controller: controller),
          appBar: PreferredSize(
            preferredSize: const Size.fromHeight(52),
            child: HeaderBar(
              controller: controller,
              isSimulationActive: showActive,
              onResetToEmpty: () => setState(() => _forceEmpty = true),
            ),
          ),
          body: SafeArea(
            top: false,
            child: Column(
              children: [
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: showActive
                        ? _ActiveState(
                            key: const ValueKey('active'),
                            controller: controller,
                          )
                        : SingleChildScrollView(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
                            child: _EmptyState(controller: controller),
                          ),
                  ),
                ),
                PromptComposerBar(controller: controller),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ----------------------------------------------------------------------------
// Home / Empty State (Swiss-utility / modern textbook)
// ----------------------------------------------------------------------------

class _DemoTopic {
  final String index;
  final String title;
  final String subtitle;
  final String prompt;

  const _DemoTopic({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.prompt,
  });
}

class _EmptyState extends StatelessWidget {
  final VektorController controller;

  const _EmptyState({required this.controller});

  static const List<_DemoTopic> _topics = [
    _DemoTopic(
      index: '01',
      title: 'Ball Throw',
      subtitle: 'Find launch angle · 28 m/s, 10m high',
      prompt: 'Grade 11 Textbook: Max height 10m, v0 = 28 m/s, find angle',
    ),
    _DemoTopic(
      index: '02',
      title: 'Cliff Jump',
      subtitle: 'Launch from a 12m cliff at 45°',
      prompt: 'Cliff Launch: 28 m/s at 45° from a 12m cliff',
    ),
    _DemoTopic(
      index: '03',
      title: 'Tangent Slope',
      subtitle: 'Watch slope change on x² − 4x + 3',
      prompt: 'Derivative: Tangent slope of f(x) = x² - 4x + 3 at x = 3',
    ),
    _DemoTopic(
      index: '04',
      title: 'Curve & Roots',
      subtitle: 'Explore peaks & zeros of x³ − 3x² + 2',
      prompt: 'Polynomial: Plot roots & extrema of f(x) = x³ - 3x² + 2',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _InstrumentBanner(),
        const SizedBox(height: 14),
        const Text(
          'Scan or type a problem',
          style: TextStyle(
            color: VektorTheme.primaryText,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        Text(
          'Works offline. Drag sliders to explore.',
          style: VektorTheme.mutedText(size: 14),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: Material(
                color: VektorTheme.primaryText,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.submitImage(ImageSource.camera);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: const SizedBox(
                    height: 52,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 12),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.camera_alt, color: Colors.white, size: 18),
                            SizedBox(width: 8),
                            Text(
                              'Scan Photo',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: Material(
                color: VektorTheme.surface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    controller.submitImage(ImageSource.gallery);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: VektorTheme.border),
                    ),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.photo_library_outlined,
                            color: VektorTheme.primaryText,
                            size: 18,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Gallery',
                            style: TextStyle(
                              color: VektorTheme.primaryText,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text(
          'Examples',
          style: TextStyle(
            color: VektorTheme.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        const Divider(height: 1, thickness: 1, color: VektorTheme.border),
        for (final topic in _topics) ...[
          _ExampleRow(
            topic: topic,
            onTap: () {
              HapticFeedback.lightImpact();
              controller.submitText(topic.prompt);
            },
          ),
          const Divider(height: 1, thickness: 1, color: VektorTheme.border),
        ],
      ],
    );
  }
}

class _InstrumentBanner extends StatelessWidget {
  const _InstrumentBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      decoration: BoxDecoration(
        color: VektorTheme.bannerBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VektorTheme.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: CustomPaint(
          painter: _InstrumentBannerPainter(),
          size: const Size(double.infinity, 68),
        ),
      ),
    );
  }
}

class _InstrumentBannerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = VektorTheme.gridSubtle
      ..strokeWidth = 1;

    const cols = 12;
    const rows = 4;
    for (var i = 1; i < cols; i++) {
      final x = size.width * i / cols;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (var j = 1; j < rows; j++) {
      final y = size.height * j / rows;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // Minimalist geometric parabola arc in vermilion #D9480F
    final path = Path();
    final startX = size.width * 0.08;
    final endX = size.width * 0.92;
    final baseY = size.height * 0.84;
    final apexY = size.height * 0.16;

    const steps = 48;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = startX + (endX - startX) * t;
      final parabola = 4 * t * (1 - t);
      final y = baseY - (baseY - apexY) * parabola;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = VektorTheme.vermilion
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round,
    );

    // Tangent line + evaluation dot at t = 0.32 in #141414
    const t0 = 0.32;
    final px = startX + (endX - startX) * t0;
    final py = baseY - (baseY - apexY) * (4 * t0 * (1 - t0));
    final dydt = -(baseY - apexY) * (4 * (1 - 2 * t0));
    final dxdt = endX - startX;
    final slope = dydt / dxdt;

    const halfRun = 38.0;
    canvas.drawLine(
      Offset(px - halfRun, py - slope * halfRun),
      Offset(px + halfRun, py + slope * halfRun),
      Paint()
        ..color = VektorTheme.primaryText
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      Offset(px, py),
      4,
      Paint()..color = VektorTheme.primaryText,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _ExampleRow extends StatelessWidget {
  final _DemoTopic topic;
  final VoidCallback onTap;

  const _ExampleRow({required this.topic, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  topic.index,
                  style: VektorTheme.monoText(
                    size: 12,
                    color: VektorTheme.vermilion,
                    weight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      topic.title,
                      style: VektorTheme.bodyText(
                        size: 15,
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      topic.subtitle,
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

// ----------------------------------------------------------------------------
// Active Simulation Screen
// ----------------------------------------------------------------------------

class _ActiveState extends StatefulWidget {
  final VektorController controller;

  const _ActiveState({super.key, required this.controller});

  @override
  State<_ActiveState> createState() => _ActiveStateState();
}

class _ActiveStateState extends State<_ActiveState> {
  int _tab = 0; // 0 = Adjust Values, 1 = Step-by-Step

  @override
  Widget build(BuildContext context) {
    final result = widget.controller.currentResult!;
    final viewportHeight = MediaQuery.of(context).size.height;

    Widget canvas;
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxStage = (constraints.maxHeight - 150).clamp(110.0, viewportHeight * 0.38);
        final stageHeight = (viewportHeight * 0.38).clamp(110.0, maxStage);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Framed dark interactive smart-board inside the bright workbook.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Container(
                height: stageHeight,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x18000000),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Row(
                    children: [
                      Expanded(child: Center(child: canvas)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            _MetricsCard(metrics: result.keyMetrics),
            const SizedBox(height: 12),
            _SegmentedPillTab(
              active: _tab,
              onChanged: (i) {
                HapticFeedback.selectionClick();
                setState(() => _tab = i);
              },
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  child: _tab == 0
                      ? WhatIfControls(
                          key: const ValueKey(0),
                          controller: widget.controller,
                        )
                      : StepsPanel(
                          key: const ValueKey(1),
                          controller: widget.controller,
                        ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _MetricsCard extends StatelessWidget {
  final Map<String, String> metrics;

  const _MetricsCard({required this.metrics});

  @override
  Widget build(BuildContext context) {
    final entries = metrics.entries.toList();
    if (entries.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: VektorTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: VektorTheme.border),
          boxShadow: const [VektorTheme.cardShadow],
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              for (var i = 0; i < entries.length; i++) ...[
                if (i > 0)
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: VektorTheme.border,
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            entries[i].value,
                            style: VektorTheme.monoText(
                              size: 18,
                              weight: FontWeight.w700,
                              color: VektorTheme.primaryText,
                            ),
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          entries[i].key.toUpperCase(),
                          style: const TextStyle(
                            color: VektorTheme.secondaryText,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedPillTab extends StatelessWidget {
  final int active;
  final ValueChanged<int> onChanged;

  const _SegmentedPillTab({required this.active, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: VektorTheme.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VektorTheme.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: _PillTabItem(
                label: 'Adjust Values',
                selected: active == 0,
                onTap: () => onChanged(0),
              ),
            ),
            Expanded(
              child: _PillTabItem(
                label: 'Step-by-Step',
                selected: active == 1,
                onTap: () => onChanged(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillTabItem extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PillTabItem({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        constraints: const BoxConstraints(minHeight: 44),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? VektorTheme.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          boxShadow: selected ? const [VektorTheme.cardShadow] : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            color: selected ? VektorTheme.primaryText : VektorTheme.secondaryText,
          ),
        ),
      ),
    );
  }
}
