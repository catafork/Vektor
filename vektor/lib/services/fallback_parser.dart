import '../models/vektor_models.dart';

class FallbackParser {
  static ParsedExtraction parse(String rawText) {
    final text = _clean(rawText);
    final lower = text.toLowerCase();

    if (RegExp(
      r'derivative|differentiate|tangent|slope|d/dx|rate of change|f.? ?\(x\)',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return ParsedExtraction(
        type: SimulationType.derivative,
        rawParams: {
          'coeffs': _parsePolynomial(text),
          'evalX': _extractEvalX(text),
        },
        usedFallbackParser: true,
      );
    }

    if (RegExp(
      r'projectile|thrown|launched|ball|cannon|angle|cliff|maximum height|max height|velocity|m\s*/?\s*s|ms[-\^]?1|gravity',
      caseSensitive: false,
    ).hasMatch(lower)) {
      final height = _extractLaunchHeight(text);
      final maxHeight = _extractMaxHeight(text);
      final angle = _extractAngle(text);
      final explicitAngle = angle != null;
      final projectileParams = <String, dynamic>{
        'v0': _extractVelocity(text),
        'angleDeg': angle ?? 45.0,
        'height': height,
        'gravity': _extractGravity(text),
      };
      if (maxHeight != null) projectileParams['givenMaxHeight'] = maxHeight;
      if (explicitAngle) projectileParams['angleExplicit'] = true;
      return ParsedExtraction(
        type: SimulationType.projectile,
        rawParams: projectileParams,
        usedFallbackParser: true,
      );
    }

    if (RegExp(
      r'polynomial|plot|graph|roots|cubic|quadratic|parabola|y\s*=|f\(x\)\s*=',
      caseSensitive: false,
    ).hasMatch(lower)) {
      return ParsedExtraction(
        type: SimulationType.polynomial,
        rawParams: {
          'coeffs': _parsePolynomial(text),
          'xMin': -6.0,
          'xMax': 6.0,
        },
        usedFallbackParser: true,
      );
    }

    return ParsedExtraction(
      type: SimulationType.polynomial,
      rawParams: {'coeffs': _parsePolynomial(text), 'xMin': -6.0, 'xMax': 6.0},
      usedFallbackParser: true,
    );
  }

  static String _clean(String text) => text
      .replaceAll(RegExp(r'[×]'), '*')
      .replaceAll('²', '^2')
      .replaceAll('³', '^3')
      .replaceAll('⁴', '^4')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static double _extractVelocity(String text) {
    final patterns = [
      RegExp(
        r'(?:initial\s+(?:speed|velocity)\s*(?:is)?|velocity\s*(?:is)?|speed\s*(?:is)?)\s*([+-]?\d+(?:\.\d+)?)',
        caseSensitive: false,
      ),
      RegExp(
        r'([+-]?\d+(?:\.\d+)?)\s*(?:m\s*/?\s*s(?:econds?\s*/\s*)?(?:-?1)?|ms[-\^]?1)',
        caseSensitive: false,
      ),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) return double.parse(match.group(1)!);
    }
    return 25.0;
  }

  static double? _extractAngle(String text) {
    final match = RegExp(
      r'([+-]?\d+(?:\.\d+)?)\s*(?:°|degrees?|deg)',
      caseSensitive: false,
    ).firstMatch(text);
    return match == null ? null : double.parse(match.group(1)!);
  }

  static double _extractGravity(String text) {
    final match = RegExp(
      r'(?:g\s*(?:=|is)\s*|gravity\s*(?:of\s*)?)([+-]?\d+(?:\.\d+)?)',
      caseSensitive: false,
    ).firstMatch(text);
    if (match != null) return double.parse(match.group(1)!);
    final lower = text.toLowerCase();
    if (lower.contains('moon')) return 1.62;
    if (lower.contains('mars')) return 3.71;
    if (lower.contains('jupiter')) return 24.79;
    return 9.8;
  }

  static double _extractLaunchHeight(String text) {
    final patterns = [
      RegExp(
        r'(?:from\s+a|from\s+an|at\s+a\s+height\s+of|height\s+of)\s*([+-]?\d+(?:\.\d+)?)\s*m',
        caseSensitive: false,
      ),
      RegExp(
        r'([+-]?\d+(?:\.\d+)?)\s*m\s+(?:cliff|tower)',
        caseSensitive: false,
      ),
      RegExp(r'cliff.{0,20}?([+-]?\d+(?:\.\d+)?)\s*m', caseSensitive: false),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) return double.parse(match.group(1)!);
    }
    return 0.0;
  }

  static double? _extractMaxHeight(String text) {
    final patterns = [
      RegExp(
        r'(?:maximum\s+(?:vertical\s+)?height|max(?:imum)?\s+height)\s*(?:is|of|=)?\s*([+-]?\d+(?:\.\d+)?)\s*m',
        caseSensitive: false,
      ),
      RegExp(
        r'(?:maximum\s+(?:vertical\s+)?height)\b.{0,80}?\b([+-]?\d+(?:\.\d+)?)\s*m',
        caseSensitive: false,
      ),
      RegExp(
        r'([+-]?\d+(?:\.\d+)?)\s*m(?:eters)?\s+(?:maximum\s+)?(?:vertical\s+)?height',
        caseSensitive: false,
      ),
    ];
    for (final pattern in patterns) {
      final match = pattern.firstMatch(text);
      if (match != null) return double.parse(match.group(1)!);
    }
    return null;
  }

  static double _extractEvalX(String text) {
    final match = RegExp(
      r'(?:at\s*)?x\s*(?:=|is)\s*([+-]?\d+(?:\.\d+)?)',
      caseSensitive: false,
    ).firstMatch(text);
    return match == null ? 1.0 : double.parse(match.group(1)!);
  }

  static List<double> _parsePolynomial(String text) {
    var expression = text;
    final equalsIndex = expression.indexOf('=');
    if (equalsIndex >= 0) {
      expression = expression.substring(equalsIndex + 1);
    }
    expression = expression
        .replaceFirst(RegExp(r'\bat\s+x\s*=.*$', caseSensitive: false), '')
        .replaceFirst(RegExp(r'\s+(?:at|where)\s.*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'[;,].*$'), '')
        .replaceAll('−', '-')
        .replaceAll('–', '-')
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('x²', 'x^2')
        .replaceAll('x³', 'x^3')
        .replaceAll('²', '^2')
        .replaceAll('³', '^3');
    expression = expression.replaceAll(RegExp(r'^[fy]\(x\)'), '');
    expression = expression.replaceAll(RegExp(r'[;,].*$'), '');

    final coeffs = <int, double>{};
    final terms = RegExp(r'[+-]?[^+-]+').allMatches(expression);
    for (final termMatch in terms) {
      var term = termMatch.group(0)!.trim();
      if (term.isEmpty) continue;
      var sign = 1.0;
      if (term.startsWith('-')) {
        sign = -1.0;
        term = term.substring(1);
      } else if (term.startsWith('+')) {
        term = term.substring(1);
      }

      if (term.startsWith('x')) {
        final powerMatch = RegExp(
          r'^\^(\d+)$',
        ).firstMatch(term.length > 1 ? term.substring(1) : '');
        final power = powerMatch == null
            ? 1
            : int.tryParse(powerMatch.group(1)!) ?? 1;
        coeffs.update(power, (old) => old + sign, ifAbsent: () => sign);
        continue;
      }

      final monomial = RegExp(
        r'^([+-]?(\d+(?:\.\d*)?))?(?:\*)?x(?:\^(\d+))?$',
      ).firstMatch(term);
      if (monomial != null) {
        final coefficientText = monomial.group(2);
        final coefficient = coefficientText == null
            ? 1.0
            : double.parse(coefficientText);
        final power = int.tryParse(monomial.group(3) ?? '1') ?? 1;
        coeffs.update(
          power,
          (old) => old + sign * coefficient,
          ifAbsent: () => sign * coefficient,
        );
        continue;
      }

      final constant = double.tryParse(term);
      if (constant != null) {
        coeffs.update(
          0,
          (old) => old + sign * constant,
          ifAbsent: () => sign * constant,
        );
      }
    }

    if (coeffs.isEmpty) return [0.0];
    final degree = coeffs.keys.reduce((a, b) => a > b ? a : b);
    return List<double>.generate(degree + 1, (index) => coeffs[index] ?? 0.0);
  }
}
