import 'dart:math';

/// Evaluate polynomial `sum(coeffs[i] * x^i)` using Horner's method.
/// Returns 0.0 for empty coefficient lists.
double evalPoly(List<double> coeffs, double x) {
  if (coeffs.isEmpty) return 0.0;
  double result = 0.0;
  for (int i = coeffs.length - 1; i >= 0; i--) {
    result = result * x + coeffs[i];
  }
  return result;
}

/// Coefficients of f'(x): out[i] = coeffs[i + 1] * (i + 1).
/// Returns [0.0] for constant or empty input.
List<double> derivativeCoeffs(List<double> coeffs) {
  if (coeffs.length <= 1) return [0.0];
  return List<double>.generate(coeffs.length - 1, (i) => coeffs[i + 1] * (i + 1));
}

/// Value of f'(x).
double derivativeAt(List<double> coeffs, double x) {
  return evalPoly(derivativeCoeffs(coeffs), x);
}

/// Highest index with a nonzero coefficient (the polynomial degree).
/// Returns -1 for empty or all-zero coefficient lists.
int polynomialDegree(List<double> coeffs) {
  for (int i = coeffs.length - 1; i >= 0; i--) {
    if (coeffs[i].abs() > 1e-9) return i;
  }
  return -1;
}

/// Format a coefficient for display.
String _term(double c, int power) {
  final cAbs = c.abs();
  final isOne = (cAbs - 1.0).abs() < 1e-6;
  String coeffText;
  if (power == 0) {
    final isInt = cAbs == cAbs.roundToDouble();
    coeffText = cAbs.toStringAsFixed(isInt ? 0 : 2);
  } else if (isOne) {
    coeffText = '';
  } else {
    final isInt = cAbs == cAbs.roundToDouble();
    coeffText = cAbs.toStringAsFixed(isInt ? 0 : 2);
  }
  if (power == 0) return coeffText;
  final varPart = power == 1 ? 'x' : 'x^$power';
  return coeffText.isEmpty ? varPart : '$coeffText$varPart';
}

/// Human-readable expression `f(x) = ...` from `coeffs[i] * x^i`.
String formatExpression(List<double> coeffs) {
  final terms = <String>[];
  var first = true;
  for (int i = coeffs.length - 1; i >= 0; i--) {
    final c = coeffs[i];
    if (c.abs() < 1e-9) continue;
    final part = _term(c, i);
    if (first) {
      terms.add(c < 0 ? '-$part' : part);
      first = false;
    } else {
      terms.add(c < 0 ? ' - $part' : ' + $part');
    }
  }
  if (terms.isEmpty) return 'f(x) = 0';
  return 'f(x) = ${terms.join()}';
}

/// All real roots of f(x) = 0 within [xMin, xMax].
///
/// Uses sign-change sampling followed by bisection refinement, so it works
/// for any polynomial degree.
List<double> realRootsInRange(List<double> coeffs, double xMin, double xMax) {
  if (xMax < xMin) return <double>[];
  if (coeffs.isEmpty) return <double>[];

  final roots = <double>[];
  const samples = 2000;
  final step = (xMax - xMin) / samples;
  double prevX = xMin;
  double prevY = evalPoly(coeffs, prevX);
  if (prevY.abs() < 1e-9) roots.add(prevX);

  for (var i = 1; i <= samples; i++) {
    final x = xMin + step * i;
    final y = evalPoly(coeffs, x);
    if (y.abs() < 1e-9) {
      if (roots.isEmpty || (x - roots.last).abs() > 1e-6) roots.add(x);
      prevX = x;
      prevY = y;
      continue;
    }
    if (prevY * y < 0) {
      double a = prevX, b = x, fa = prevY;
      for (var it = 0; it < 60; it++) {
        final m = (a + b) / 2;
        final fm = evalPoly(coeffs, m);
        if (fm.abs() < 1e-12) {
          a = m;
          break;
        }
        if (fa * fm < 0) {
          b = m;
        } else {
          a = m;
          fa = fm;
        }
      }
      final r = (a + b) / 2;
      if (roots.isEmpty || (r - roots.last).abs() > 1e-5) roots.add(r);
    }
    prevX = x;
    prevY = y;
  }
  return roots;
}

/// All x in [xMin, xMax] where f'(x) = 0 (turning-point candidates).
List<double> extremaXInRange(List<double> coeffs, double xMin, double xMax) {
  final d = derivativeCoeffs(coeffs);
  final deg = polynomialDegree(d);
  if (deg < 0) return <double>[];
  return realRootsInRange(d, xMin, xMax);
}

/// x-coordinate of the quadratic vertex (f'(x) = 0), or null when not a
/// proper quadratic (coeffs[2] ~ 0).
double? quadraticVertexX(List<double> coeffs) {
  if (coeffs.length < 3) return null;
  final a = coeffs[2];
  final b = coeffs[1];
  if (a.abs() < 1e-9) return null;
  return -b / (2 * a);
}

/// Real roots of quadratic ax^2 + bx + c = 0 (coeffs[0] = c, [1] = b, [2] = a).
List<double> quadraticRoots(List<double> coeffs) {
  if (coeffs.length < 3) return <double>[];
  final a = coeffs[2];
  final b = coeffs[1];
  final c = coeffs[0];
  if (a.abs() < 1e-9) {
    if (b.abs() < 1e-9) return <double>[];
    return <double>[-c / b];
  }
  final disc = b * b - 4 * a * c;
  if (disc < 0) return <double>[];
  final sd = sqrt(disc);
  return <double>[(-b - sd) / (2 * a), (-b + sd) / (2 * a)];
}
