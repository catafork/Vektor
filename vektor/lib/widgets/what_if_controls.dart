import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/vektor_models.dart';
import '../state/vektor_controller.dart';
import '../theme/vektor_theme.dart';

/// Friendly, high-contrast "Adjust Values" controls with easy-to-grab sliders.
class WhatIfControls extends StatelessWidget {
  final VektorController controller;

  const WhatIfControls({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final result = controller.currentResult;
    if (result == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: VektorTheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: VektorTheme.border),
        boxShadow: const [VektorTheme.cardShadow],
      ),
      child: switch (result.type) {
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

  static const List<MapEntry<String, double>> _gravityPresets = [
    MapEntry('Moon', 1.62),
    MapEntry('Mars', 3.71),
    MapEntry('Earth', 9.8),
    MapEntry('Jupiter', 24.79),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _ControlSlider(
          label: 'Speed',
          unit: ' m/s',
          value: params.v0,
          min: 5,
          max: 80,
          step: 1,
          decimals: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(v0: v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'Launch Angle',
          unit: '°',
          value: params.angleDeg,
          min: 5,
          max: 85,
          step: 1,
          decimals: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(angleDeg: v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'Starting Height',
          unit: ' m',
          value: params.height,
          min: 0,
          max: 50,
          step: 1,
          decimals: 1,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(height: v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'Gravity',
          unit: ' m/s²',
          value: params.gravity,
          min: 1,
          max: 25,
          step: 0.5,
          decimals: 2,
          onChanged: (v) => controller.updateProjectileParams(params.copyWith(gravity: v)),
        ),
        const SizedBox(height: 20),
        Text(
          'Try another planet',
          style: VektorTheme.bodyText(
            size: 14,
            weight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _gravityPresets.map((preset) {
            final selected = (params.gravity - preset.value).abs() < 0.01;
            return _PlanetPill(
              label: preset.key,
              selected: selected,
              onTap: () {
                HapticFeedback.selectionClick();
                controller.updateProjectileParams(
                  params.copyWith(gravity: preset.value),
                );
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _PlanetPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PlanetPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? VektorTheme.cobalt : VektorTheme.surface,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44, minWidth: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? VektorTheme.cobalt : VektorTheme.border,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: selected ? Colors.white : VektorTheme.primaryText,
            ),
          ),
        ),
      ),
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
        _ControlSlider(
          label: 'Point on curve (x)',
          unit: '',
          value: params.evalX,
          min: -5,
          max: 5,
          step: 0.1,
          decimals: 2,
          onChanged: (v) => controller.updateDerivativeParams(params.copyWith(evalX: v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'Step size (h)',
          unit: '',
          value: params.secantH,
          min: 0.01,
          max: 2.5,
          step: 0.01,
          decimals: 2,
          onChanged: (v) => controller.updateDerivativeParams(params.copyWith(secantH: v)),
        ),
        const SizedBox(height: 12),
        Text(
          'Move h toward zero to see the secant line become the tangent.',
          style: VektorTheme.mutedText(size: 14),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Polynomial sliders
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
        _ControlSlider(
          label: 'x³ term (a)',
          unit: '',
          value: params.a,
          min: -5,
          max: 5,
          step: 0.5,
          decimals: 1,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 3, v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'x² term (b)',
          unit: '',
          value: params.b,
          min: -5,
          max: 5,
          step: 0.5,
          decimals: 1,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 2, v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'x term (c)',
          unit: '',
          value: params.c,
          min: -5,
          max: 5,
          step: 0.5,
          decimals: 1,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 1, v)),
        ),
        const SizedBox(height: 18),
        _ControlSlider(
          label: 'Constant (d)',
          unit: '',
          value: params.d,
          min: -5,
          max: 5,
          step: 0.5,
          decimals: 1,
          onChanged: (v) => controller.updatePolynomialParams(_setCoeff(params, 0, v)),
        ),
      ],
    );
  }
}

// ----------------------------------------------------------------------------
// Shared readable slider row
// ----------------------------------------------------------------------------

class _ControlSlider extends StatelessWidget {
  final String label;
  final String unit;
  final double value;
  final double min;
  final double max;
  final double step;
  final int decimals;
  final ValueChanged<double> onChanged;

  const _ControlSlider({
    required this.label,
    required this.unit,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    this.decimals = 1,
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
            Flexible(
              child: Text(
                label,
                style: VektorTheme.bodyText(
                  size: 15,
                  weight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${value.toStringAsFixed(decimals)}$unit',
              style: VektorTheme.monoText(
                size: 15,
                color: VektorTheme.cobalt,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 4,
            activeTrackColor: VektorTheme.cobalt,
            inactiveTrackColor: VektorTheme.border,
            thumbColor: VektorTheme.cobalt,
            overlayColor: VektorTheme.cobalt.withValues(alpha: 0.12),
            thumbShape: const RoundSliderThumbShape(
              enabledThumbRadius: 10,
              elevation: 2,
              pressedElevation: 4,
            ),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            trackShape: const RoundedRectSliderTrackShape(),
            tickMarkShape: SliderTickMarkShape.noTickMark,
            showValueIndicator: ShowValueIndicator.never,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: step == 1 ? (max - min).round() : null,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

PolynomialParams _setCoeff(PolynomialParams p, int index, double value) {
  final c = List<double>.from(p.coeffs);
  while (c.length <= index) {
    c.add(0.0);
  }
  c[index] = value;
  return p.copyWith(coeffs: c);
}
