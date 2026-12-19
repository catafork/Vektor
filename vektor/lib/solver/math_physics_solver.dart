import 'dart:math' as math;

import '../models/vektor_models.dart';

class MathPhysicsSolver {
  static SolutionResult solve(ParsedExtraction extraction, String rawInput) {
    switch (extraction.type) {
      case SimulationType.projectile:
        final p = extraction.rawParams;
        final params = ProjectileParams(
          v0: _number(p['v0'], 25.0),
          angleDeg: _number(p['angleDeg'], 45.0),
          height: _number(p['height'], 0.0),
          gravity: _number(p['gravity'], 9.8),
          givenMaxHeight: p['givenMaxHeight'] == null
              ? null
              : _number(p['givenMaxHeight'], 0.0),
          givenRange: p['givenRange'] == null
              ? null
              : _number(p['givenRange'], 0.0),
        );
        final angleWasGiven =
            p['angleExplicit'] == true ||
            (p.containsKey('angleDeg') &&
                p['angleDeg'] is num &&
                p['angleDeg'] != 45.0);
        final resolved = !angleWasGiven && params.givenMaxHeight != null
            ? params.copyWith(angleDeg: _inverseAngle(params))
            : params;
        return solveProjectile(
          resolved,
          rawInput: rawInput,
        ).copyUsedFallback(extraction.usedFallbackParser);
      case SimulationType.derivative:
        final p = extraction.rawParams;
        final coeffs =
            (p['coeffs'] as List<dynamic>?)
                ?.map((value) => (value as num).toDouble())
                .toList() ??
            const [0.0];
        return solveDerivative(
          DerivativeParams(
            coeffs: coeffs,
            evalX: _number(p['evalX'], 1.0),
            secantH: _number(p['secantH'], 1.0),
            expressionLabel: p['expressionLabel'] as String? ?? 'f(x)',
          ),
          rawInput: rawInput,
        ).copyUsedFallback(extraction.usedFallbackParser);
      case SimulationType.polynomial:
        final p = extraction.rawParams;
        final coeffs =
            (p['coeffs'] as List<dynamic>?)
                ?.map((value) => (value as num).toDouble())
                .toList() ??
            const [0.0];
        return solvePolynomial(
          PolynomialParams(
            coeffs: coeffs,
            xMin: _number(p['xMin'], -6.0),
            xMax: _number(p['xMax'], 6.0),
            expressionLabel: p['expressionLabel'] as String? ?? 'f(x)',
          ),
          rawInput: rawInput,
        ).copyUsedFallback(extraction.usedFallbackParser);
    }
  }

  static SolutionResult solveProjectile(
    ProjectileParams params, {
    String rawInput = '',
  }) {
    var resolved = params;
    if (params.givenMaxHeight != null && params.givenRange == null) {
      resolved = params.copyWith(angleDeg: _inverseAngle(params));
    }

    final angle = resolved.angleDeg * math.pi / 180.0;
    final vx = resolved.v0 * math.cos(angle);
    final vy = resolved.v0 * math.sin(angle);
    final timeToApex = vy >= 0 ? vy / resolved.gravity : 0.0;
    final discriminant = vy * vy + 2 * resolved.gravity * resolved.height;
    final flightTime = discriminant >= 0
        ? (vy + math.sqrt(discriminant)) / resolved.gravity
        : 0.0;
    final maxHeight = resolved.height + vy * vy / (2 * resolved.gravity);
    final range = vx * flightTime;
    final vyImpact = vy - resolved.gravity * flightTime;
    final impactSpeed = math.sqrt(vx * vx + vyImpact * vyImpact);

    final steps = <String>[
      '1. Resolve components: vx = v0 cos(theta) = ${resolved.v0.toStringAsFixed(1)} cos(${resolved.angleDeg.toStringAsFixed(1)}°) = ${vx.toStringAsFixed(2)} m/s; vy = ${vy.toStringAsFixed(2)} m/s.',
      '2. ${resolved.givenMaxHeight != null ? 'Inverse kinematics' : 'Maximum height'}: H = y0 + vy²/(2g) = ${resolved.height.toStringAsFixed(1)} + ${vy.toStringAsFixed(2)}²/(2 × ${resolved.gravity.toStringAsFixed(1)}) = ${maxHeight.toStringAsFixed(2)} m.',
      '3. Time to apex: t_apex = vy/g = ${vy.toStringAsFixed(2)}/${resolved.gravity.toStringAsFixed(1)} = ${timeToApex.toStringAsFixed(2)} s.',
      '4. Total flight time: y = y0 + vy t - ½gt² gives t = ${flightTime.toStringAsFixed(2)} s.',
      '5. Range and impact: R = vx t = ${range.toStringAsFixed(2)} m; impact speed = ${impactSpeed.toStringAsFixed(2)} m/s.',
    ];

    return SolutionResult(
      id: 'projectile-${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: SimulationType.projectile,
      rawInput: rawInput,
      title: 'Projectile Motion',
      projectile: resolved,
      steps: steps,
      keyMetrics: {
        'Angle': '${resolved.angleDeg.toStringAsFixed(1)}°',
        'Max Height': '${maxHeight.toStringAsFixed(2)} m',
        'Range': '${range.toStringAsFixed(2)} m',
        'Flight Time': '${flightTime.toStringAsFixed(2)} s',
        'Impact Speed': '${impactSpeed.toStringAsFixed(2)} m/s',
      },
      usedFallbackParser: false,
    );
  }

  static double _inverseAngle(ProjectileParams params) {
    final heightDelta =
        (params.givenMaxHeight ?? params.height) - params.height;
    final ratio = heightDelta <= 0
        ? 0.0
        : math.sqrt(2 * params.gravity * heightDelta) / params.v0;
    final sinTheta = ratio.clamp(0.0, 1.0).toDouble();
    return math.asin(sinTheta) * 180 / math.pi;
  }

  static SolutionResult solveDerivative(
    DerivativeParams params, {
    String rawInput = '',
  }) {
    final derivCoeffs = <double>[];
    for (var i = 1; i < params.coeffs.length; i++) {
      derivCoeffs.add(params.coeffs[i] * i);
    }
    if (derivCoeffs.isEmpty) derivCoeffs.add(0.0);

    final fx = _evaluate(params.coeffs, params.evalX);
    final slope = _evaluate(derivCoeffs, params.evalX);
    final intercept = fx - slope * params.evalX;
    final h = params.secantH.clamp(0.01, 2.0).toDouble();
    final secantSlope =
        (_evaluate(params.coeffs, params.evalX + h) -
            _evaluate(params.coeffs, params.evalX)) /
        h;

    final fString = _formatPolynomial(params.coeffs);
    final dfString = _formatPolynomial(derivCoeffs);
    final steps = <String>[
      '1. Apply the power rule d/dx(axⁿ) = anxⁿ⁻¹ to f(x) = $fString.',
      '2. Term-by-term differentiation gives f\'(x) = $dfString.',
      '3. Evaluate at x = ${_fmt(params.evalX)}: f(${_fmt(params.evalX)}) = ${_fmt(fx)}, so f\'(${_fmt(params.evalX)}) = ${_fmt(slope)}.',
      '4. Tangent line: y - ${_fmt(fx)} = ${_fmt(slope)}(x - ${_fmt(params.evalX)}), or y = ${_fmt(slope)}x ${intercept >= 0 ? '+' : '-'} ${_fmt(intercept.abs())}.',
      '5. Secant slope at h = ${_fmt(h)}: [f(${_fmt(params.evalX + h)}) - f(${_fmt(params.evalX)})]/h = ${_fmt(secantSlope)}.',
    ];

    return SolutionResult(
      id: 'derivative-${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: SimulationType.derivative,
      rawInput: rawInput,
      title: 'Derivative',
      derivative: params,
      steps: steps,
      keyMetrics: {
        'f(x)': fString,
        "f'(x)": dfString,
        'f(x) value': _fmt(fx),
        "f'(x) slope": _fmt(slope),
        'Tangent Line':
            'y = ${_fmt(slope)}x ${intercept >= 0 ? '+' : '-'} ${_fmt(intercept.abs())}',
        'Secant Slope': _fmt(secantSlope),
      },
      usedFallbackParser: false,
    );
  }

  static SolutionResult solvePolynomial(
    PolynomialParams params, {
    String rawInput = '',
  }) {
    final roots = _findRoots(params.coeffs, params.xMin, params.xMax);
    final deriv = <double>[];
    for (var i = 1; i < params.coeffs.length; i++) {
      deriv.add(params.coeffs[i] * i);
    }
    if (deriv.isEmpty) deriv.add(0.0);

    final criticalX = _findRoots(deriv, params.xMin, params.xMax);
    final turning = <String>[];
    for (final x in criticalX) {
      final y = _evaluate(params.coeffs, x);
      final type =
          (criticalX.length > 1 &&
              x > params.xMin &&
              x < params.xMax &&
              _evaluate(params.coeffs, x - 0.01) > y &&
              _evaluate(params.coeffs, x + 0.01) > y)
          ? 'local minimum'
          : 'local maximum';
      turning.add('(${_fmt(x)}, ${_fmt(y)}) — $type');
    }

    final degree = params.coeffs.length - 1;
    final fString = _formatPolynomial(params.coeffs);
    final dfString = _formatPolynomial(deriv);
    final rootText = roots.isEmpty
        ? 'No real roots in this interval'
        : roots.map(_fmt).join(', ');
    final turningText = turning.isEmpty
        ? 'No turning points found'
        : turning.join('; ');
    final yIntercept = _evaluate(params.coeffs, 0);
    final steps = <String>[
      '1. Degree: f(x) = $fString is degree $degree.',
      '2. Y-intercept: f(0) = ${_fmt(yIntercept)}.',
      '3. Differentiate: f\'(x) = $dfString.',
      '4. Real roots on [${_fmt(params.xMin)}, ${_fmt(params.xMax)}]: $rootText.',
      '5. Turning points where f\'(x) = 0: $turningText.',
    ];

    return SolutionResult(
      id: 'polynomial-${DateTime.now().microsecondsSinceEpoch}',
      timestamp: DateTime.now(),
      type: SimulationType.polynomial,
      rawInput: rawInput,
      title: 'Polynomial Function',
      polynomial: params,
      steps: steps,
      keyMetrics: {
        'f(x)': fString,
        "f'(x)": dfString,
        'Degree': '$degree',
        'Y-intercept': '(${_fmt(0)}, ${_fmt(yIntercept)})',
        'Real Roots': rootText,
        'Turning Points': turningText,
      },
      usedFallbackParser: false,
    );
  }

  static double _evaluate(List<double> coeffs, double x) {
    var value = 0.0;
    for (var i = coeffs.length - 1; i >= 0; i--) {
      value = value * x + coeffs[i];
    }
    return value;
  }

  static List<double> _findRoots(List<double> coeffs, double xMin, double xMax) {
    const samples = 4000;
    final roots = <double>[];
    var previousX = xMin;
    var previousY = _evaluate(coeffs, previousX);
    final endpointTolerance = 1e-8;
    if (previousY.abs() < endpointTolerance) roots.add(previousX);

    for (var i = 1; i <= samples; i++) {
      final x = xMin + (xMax - xMin) * i / samples;
      final y = _evaluate(coeffs, x);
      if (y.abs() < endpointTolerance) {
        _addDedupedRoot(roots, x);
      } else if (previousY != 0 && y.isFinite && previousY * y < 0) {
        var left = previousX;
        var right = x;
        for (var j = 0; j < 80; j++) {
          final mid = (left + right) / 2;
          final midY = _evaluate(coeffs, mid);
          if (_evaluate(coeffs, left) * midY <= 0) {
            right = mid;
          } else {
            left = mid;
          }
        }
        _addDedupedRoot(roots, (left + right) / 2);
      }
      previousX = x;
      previousY = y;
    }
    if (_evaluate(coeffs, xMax).abs() < endpointTolerance) {
      _addDedupedRoot(roots, xMax);
    }
    roots.sort();
    return roots;
  }

  static void _addDedupedRoot(List<double> roots, double root) {
    if (!roots.any((existing) => (existing - root).abs() < 1e-3)) {
      roots.add(root);
    }
  }

  static String _formatPolynomial(List<double> coeffs) {
    final superscripts = {'2': '²', '3': '³', '4': '⁴', '5': '⁵'};
    final terms = <String>[];
    for (var i = coeffs.length - 1; i >= 0; i--) {
      final coeff = coeffs[i];
      if (coeff.abs() < 1e-10) continue;
      final abs = coeff.abs();
      final coeffText = i == 0 ? _fmt(abs) : (abs == 1 ? '' : _fmt(abs));
      var term = i == 0
          ? coeffText
          : '$coeffText${i == 1 ? 'x' : 'x${superscripts[i.toString()] ?? '^$i'}'}';
      if (terms.isEmpty) {
        terms.add('${coeff < 0 ? '-' : ''}$term');
      } else {
        terms.add('${coeff < 0 ? ' - ' : ' + '}$term');
      }
    }
    return terms.isEmpty ? '0' : terms.join();
  }

  static String _fmt(double value) {
    if (value.abs() < 1e-9) return '0';
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  static double _number(dynamic value, double fallback) =>
      value is num ? value.toDouble() : fallback;
}

extension _UsedFallbackCopy on SolutionResult {
  SolutionResult copyUsedFallback(bool value) => SolutionResult(
    id: id,
    timestamp: timestamp,
    type: type,
    rawInput: rawInput,
    title: title,
    projectile: projectile,
    derivative: derivative,
    polynomial: polynomial,
    steps: steps,
    keyMetrics: keyMetrics,
    usedFallbackParser: value,
  );
}
