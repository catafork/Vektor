import 'package:flutter_test/flutter_test.dart';
import 'package:vektor/services/fallback_parser.dart';
import 'package:vektor/solver/math_physics_solver.dart';

void main() {
  test('textbook maximum-height projectile inverse angle', () {
    const text =
        'The maximum vertical height of a projectile is 10 m. If the magnitude of the initial velocity is 28 ms^-1, what is the direction of the initial velocity? Take g = 9.8 ms^-2';

    final extraction = FallbackParser.parse(text);
    final solution = MathPhysicsSolver.solve(extraction, text);

    expect(extraction.type.name, 'projectile');
    expect(solution.projectile!.height, closeTo(0.0, 1e-9));
    expect(solution.projectile!.angleDeg, closeTo(30.0, 0.01));
    expect(solution.projectile!.givenMaxHeight, closeTo(10.0, 1e-9));
    expect(
      double.parse(solution.keyMetrics['Range']!.split(' ').first),
      closeTo(69.28, 0.2),
    );
  });

  test('cliff projectile keeps launch height separate', () {
    const text = 'A ball is launched at 28 m/s at 45 degrees from a 12m cliff';

    final extraction = FallbackParser.parse(text);
    final solution = MathPhysicsSolver.solve(extraction, text);

    expect(extraction.type.name, 'projectile');
    expect(solution.projectile!.height, closeTo(12.0, 1e-9));
    expect(solution.projectile!.angleDeg, closeTo(45.0, 1e-9));
    expect(
      double.parse(solution.keyMetrics['Flight Time']!.split(' ').first),
      greaterThan(4.0),
    );
  });

  test('derivative parser and exact power-rule slope', () {
    const text = 'Find the derivative of f(x) = x^3 - 3x^2 + 2 at x = 2';

    final extraction = FallbackParser.parse(text);
    final solution = MathPhysicsSolver.solve(extraction, text);

    expect(extraction.type.name, 'derivative');
    expect(solution.derivative!.coeffs, [2.0, 0.0, -3.0, 1.0]);
    expect(
      double.parse(solution.keyMetrics["f'(x) slope"]!),
      closeTo(0.0, 1e-9),
    );
  });

  test('polynomial roots', () {
    const text = 'Plot y = x^2 - 4x + 3';

    final extraction = FallbackParser.parse(text);
    final solution = MathPhysicsSolver.solve(extraction, text);

    expect(extraction.type.name, 'polynomial');
    final roots = solution.keyMetrics['Real Roots']!;
    expect(roots, contains('1'));
    expect(roots, contains('3'));
  });
}
