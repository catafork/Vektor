library what_if_controls;

import 'package:flutter/material.dart';

import '../models/vektor_models.dart';
import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Interactive "What-If" sliders. Every onChanged tick calls the controller's
/// synchronous solver — zero AI calls, 60 FPS canvas updates.
class WhatIfControls extends StatelessWidget {
  final VektorController controller;

  const WhatIfControls({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final result = controller.currentResult;
    if (result == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What-If Lab',
          style: VektorTheme.bodyText(size: 17).copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        switch (result.type) {
          SimulationType.projectile => _ProjectileLab(
                params: result.projectile!,
                controller: controller,
              ),
          SimulationType.derivative => _DerivativeLab(
                params: result.derivative!,
                controller: controller,
              ),
          SimulationType.polynomial => _PolynomialLab(
                params: result.polynomial!,
                controller: controller,
              ),
        },
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Projectile sliders + planet pills
// ----------------------------------------------------------------------------

class _ProjectileLab extends StatelessWidget {
  final ProjectileParams params;
  final VektorController controller;

  const _ProjectileLab({required this.params, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SliderRow(
          label: 'Initial velocity v₀',
          unit: 'm/s',
          accent: VektorTheme.accent1,
          value: params.v0,
          min: 5,
          max: 80,
          step: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(v0: v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Launch angle',
          unit: '°',
          accent: VektorTheme.accent1,
          value: params.angleDeg,
          min: 5,
          max: 85,
          step: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(angleDeg: v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Launch height',
          unit: 'm',
          accent: VektorTheme.accent1,
          value: params.height,
          min: 0,
          max: 50,
          step: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(height: v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Gravity g',
          unit: 'm/s²',
          accent: VektorTheme.accent1,
          value: params.gravity,
          min: 1,
          max: 25,
          step: 0.5,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(gravity: v)),
        ),
        const SizedBox(height: 16),
        Text('Planet presets', style: VektorTheme.mutedText()),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: const <MapEntry<String, double>>[
            MapEntry('Moon', 1.62),
            MapEntry('Mars', 3.71),
            MapEntry('Earth', 9.8),
            MapEntry('Jupiter', 24.79),
          ].map((e) => ChoiceChip(
                label: Text('${e.key} ${e.value.toStringAsFixed(2)}',
                    style: VektorTheme.monoText(size: 11)),
                selected: params.gravity == e.value,
                selectedColor: VektorTheme.accent1,
                labelStyle: VektorTheme.monoText(size: 11, color: VektorTheme.background),
                onSelected: (_) => controller
                    .updateProjectileParams(params.copyWith(gravity: e.value)),
              ))
              .toList(),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Derivative sliders
// ----------------------------------------------------------------------------

class _DerivativeLab extends StatelessWidget {
  final DerivativeParams params;
  final VektorController controller;

  const _DerivativeLab({required this.params, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SliderRow(
          label: 'Evaluation point x',
          unit: '',
          accent: VektorTheme.accent2,
          value: params.evalX,
          min: -5,
          max: 5,
          step: 0.1,
          onChanged: (v) => controller.updateDerivativeParams(params.copyWith(evalX: v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Secant step h (Δx)',
          unit: '',
          accent: VektorTheme.accent2,
          value: params.secantH,
          min: 0.01,
          max: 2.5,
          step: 0.01,
          onChanged: (v) => controller.updateDerivativeParams(params.copyWith(secantH: v)),
        ),
        const SizedBox(height: 12),
        Text('Slide h → 0 to watch the secant become the tangent',
            style: VektorTheme.mutedText()),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Polynomial coefficient sliders
// ----------------------------------------------------------------------------

class _PolynomialLab extends StatelessWidget {
  final PolynomialParams params;
  final VektorController controller;

  const _PolynomialLab({required this.params, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SliderRow(
          label: 'Coefficient a',
          unit: ' (x³)',
          accent: VektorTheme.accent3,
          value: params.a,
          min: -5,
          max: 5,
          step: 0.5,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 3, v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Coefficient b',
          unit: ' (x²)',
          accent: VektorTheme.accent3,
          value: params.b,
          min: -5,
          max: 5,
          step: 0.5,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 2, v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Coefficient c',
          unit: ' (x)',
          accent: VektorTheme.accent3,
          value: params.c,
          min: -5,
          max: 5,
          step: 0.5,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 1, v)),
        ),
        const SizedBox(height: 14),
        _SliderRow(
          label: 'Coefficient d',
          unit: ' (constant)',
          accent: VektorTheme.accent3,
          value: params.d,
          min: -5,
          max: 5,
          step: 0.5,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 0, v)),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Shared slider row: label + monospace readout + slider
// ----------------------------------------------------------------------------

class _SliderRow extends StatelessWidget {
  final String label;
  final String unit;
  final Color accent;
  final double value;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;

  const _SliderRow({
    required this.label,
    required this.unit,
    required this.accent,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: VektorTheme.bodyText(size: 13.5)),
            Text(
              '${value.toStringAsFixed(step == 1 ? 0 : 2)}$unit',
              style: VektorTheme.monoText(size: 12, color: accent, weight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Slider(
          value: value.clamp(min, max),
          min: min,
          max: max,
          divisions: step == 1 ? (max - min).round() : null,
          activeColor: accent,
          inactiveColor: VektorTheme.border.withOpacity(0.5),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

/// Rebuilds a [PolynomialParams] with coeffs[index] set to [value],
/// growing the coefficient list if needed.
PolynomialParams _setCoeff(PolynomialParams p, int index, double value) {
  final c = List<double>.from(p.coeffs);
  while (c.length <= index) c.add(0.0);
  c[index] = value;
  return p.copyWith(coeffs: c);
}
