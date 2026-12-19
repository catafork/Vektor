import 'dart:math';
import 'package:flutter/material.dart';

import '../models/vektor_models.dart';
import 'math_eval.dart';

const Color kBg = Color(0xFF0B0C0F);
const Color kBorder = Color(0xFF22252E);
const Color kGridMinor = Color(0xFF171A21);
const Color kGridAxis = Color(0xFF2A2F3A);
const Color kCurve = Color(0xFFFF6B2C);
const Color kSecondary = Color(0xFF3B82F6);
const Color kHighlight = Color(0xFF10B981);
const Color kText = Color(0xFFF4F5F7);
const Color kTextMuted = Color(0xFF8A8F9E);
const Color kCard = Color(0xD914161B);

String _fmt(double v) {
  if (v.abs() < 1e-9) return '0';
  return v.toStringAsFixed(2);
}

String _coord(double x, double y) => '(${_fmt(x)}, ${_fmt(y)})';

class Math2DCanvas extends StatefulWidget {
  final SimulationType type;
  final DerivativeParams? derivative;
  final PolynomialParams? polynomial;
  final ValueChanged<double>? onEvalXChanged;

  const Math2DCanvas({
    super.key,
    required this.type,
    this.derivative,
    this.polynomial,
    this.onEvalXChanged,
  });

  @override
  State<Math2DCanvas> createState() => _Math2DCanvasState();
}

class _Math2DCanvasState extends State<Math2DCanvas>
    with TickerProviderStateMixin {
  late AnimationController _anim;
  bool _showDerivative = false;
  bool _live = false;
  double _evalX = 0.0;

  @override
  void initState() {
    super.initState();
    _evalX = widget.derivative?.evalX ?? 0.0;
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..addListener(() => setState(() {}));
    _anim.forward(from: 0);
  }

  @override
  void didUpdateWidget(Math2DCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    final paramsChanged = widget.derivative != oldWidget.derivative ||
        widget.polynomial != oldWidget.polynomial ||
        widget.type != oldWidget.type;
    if (paramsChanged) {
      _evalX = widget.derivative?.evalX ?? _evalX;
      // Live slider drags: jump to end instantly, skip entrance animation.
      setState(() {
        _live = true;
        _anim.value = 1.0;
      });
      Future.delayed(const Duration(milliseconds: 400), () {
        if (mounted) setState(() => _live = false);
      });
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  void _toggleDerivative() => setState(() => _showDerivative = !_showDerivative);

  List<double> _coeffs() {
    if (widget.type == SimulationType.derivative) {
      return widget.derivative?.coeffs ?? <double>[];
    }
    return widget.polynomial?.coeffs ?? <double>[];
  }

  double _f(double x) => evalPoly(_coeffs(), x);

  (double minY, double maxY) _fitY(double xMin, double xMax) {
    final coeffs = _coeffs();
    if (coeffs.isEmpty) return (-1.0, 1.0);
    double minY = double.infinity, maxY = -double.infinity;
    const samples = 200;
    for (var i = 0; i <= samples; i++) {
      final x = xMin + (xMax - xMin) * i / samples;
      final y = _f(x);
      if (y.isNaN || y.isInfinite) continue;
      minY = min(minY, y);
      maxY = max(maxY, y);
    }
    void consider(double x) {
      if (x < xMin || x > xMax) return;
      final y = _f(x);
      if (y.isNaN || y.isInfinite) return;
      minY = min(minY, y);
      maxY = max(maxY, y);
    }

    if (widget.type == SimulationType.derivative) {
      consider(widget.derivative?.evalX ?? 0);
      final h = widget.derivative?.secantH ?? 0;
      if (h > 0.05) consider((widget.derivative?.evalX ?? 0) + h);
    } else {
      final x0 = widget.polynomial?.xMin ?? xMin;
      final x1 = widget.polynomial?.xMax ?? xMax;
      consider(0);
      final extrema = extremaXInRange(coeffs, x0, x1);
      for (final ex in extrema) consider(ex);
      final roots = realRootsInRange(coeffs, x0, x1);
      for (final r in roots) consider(r);
    }

    if (minY == double.infinity) return (-1.0, 1.0);
    if ((maxY - minY).abs() < 1e-6) {
      final c = minY;
      return (c - 1, c + 1);
    }
    final pad = (maxY - minY) * 0.07 + 0.05;
    return (minY - pad, maxY + pad);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.width < 20 || size.height < 20) {
          return const SizedBox.shrink();
        }
        final coeffs = _coeffs();
        double xMin, xMax;
        if (widget.type == SimulationType.polynomial) {
          xMin = widget.polynomial?.xMin ?? -10;
          xMax = widget.polynomial?.xMax ?? 10;
        } else {
          xMin = -10.0;
          xMax = 10.0;
        }
        if (xMax <= xMin) xMax = xMin + 1;
        final (minY, maxY) = _fitY(xMin, xMax);

        final anim = _live ? 1.0 : _anim.value;
        final drawXMax = xMin + (xMax - xMin) * anim;

        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            if (widget.onEvalXChanged == null && widget.type != SimulationType.polynomial) {
              return;
            }
            final dx = details.delta.dx / size.width * (xMax - xMin);
            final newX = (_evalX + dx).clamp(xMin, xMax);
            setState(() => _evalX = newX);
            widget.onEvalXChanged?.call(newX);
          },
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _MathPainter(
                    type: widget.type,
                    coeffs: coeffs,
                    xMin: xMin,
                    xMax: xMax,
                    minY: minY,
                    maxY: maxY,
                    drawXMax: drawXMax,
                    evalX: _evalX,
                    showDerivative: _showDerivative,
                    derivative: widget.derivative,
                    polynomial: widget.polynomial,
                    size: size,
                  ),
                ),
              ),
              if (widget.type == SimulationType.derivative)
                Positioned(
                  top: 10,
                  right: 10,
                  child: _DerivativeToggle(
                    show: _showDerivative,
                    onToggle: _toggleDerivative,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _DerivativeToggle extends StatelessWidget {
  final bool show;
  final VoidCallback onToggle;
  const _DerivativeToggle({required this.show, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onToggle,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: kCard,
          border: Border.all(color: kBorder, width: 1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Show f\'(x)',
                style: TextStyle(
                  fontFamily: 'monospace',
                  color: show ? kHighlight : kTextMuted,
                  fontSize: 11,
                  fontWeight: show ? FontWeight.bold : FontWeight.normal,
                )),
            const SizedBox(width: 6),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: show ? kHighlight : kGridMinor,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(color: kBorder),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MathPainter extends CustomPainter {
  final SimulationType type;
  final List<double> coeffs;
  final double xMin, xMax, minY, maxY, drawXMax;
  final double evalX;
  final bool showDerivative;
  final DerivativeParams? derivative;
  final PolynomialParams? polynomial;
  final Size size;

  _MathPainter({
    required this.type,
    required this.coeffs,
    required this.xMin,
    required this.xMax,
    required this.minY,
    required this.maxY,
    required this.drawXMax,
    required this.evalX,
    required this.showDerivative,
    this.derivative,
    this.polynomial,
    required this.size,
  });

  double mx(double x) => size.width * (x - xMin) / (xMax - xMin);
  double my(double y) => size.height * (maxY - y) / (maxY - minY);

  void _text(Canvas canvas, Offset pos, String text,
      {Color color = kText, double fontSize = 10, TextAlign align = TextAlign.left}) {
    final tp = TextPainter(
      text: TextSpan(text: text, style: TextStyle(fontFamily: 'monospace', color: color, fontSize: fontSize)),
      textAlign: align,
      textDirection: TextDirection.ltr,
    )..layout();
    var p = pos;
    if (align == TextAlign.center) {
      p = Offset(pos.dx - tp.width / 2, pos.dy);
    }
    if (align == TextAlign.right) {
      p = Offset(pos.dx - tp.width, pos.dy);
    }
    tp.paint(canvas, p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()..color = kBg,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(12)),
      Paint()
        ..style = PaintingStyle.stroke
        ..color = kBorder
        ..strokeWidth = 1,
    );

    final xAxisY = my(0);
    final yAxisX = mx(0);

    final gridPaint = Paint()
      ..color = kGridMinor.withValues(alpha: 0.7)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final axisPaint = Paint()
      ..color = kGridAxis
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    const xSteps = 10;
    final xStep = (xMax - xMin) / xSteps;
    for (var i = 0; i <= xSteps; i++) {
      final x = xMin + xStep * i;
      final px = mx(x);
      canvas.drawLine(Offset(px, 0), Offset(px, size.height), gridPaint);
      if (x.abs() > 1e-6) {
        _text(canvas, Offset(px, size.height - 14), _fmt(x),
            color: kTextMuted, fontSize: 9, align: TextAlign.center);
      }
    }
    const ySteps = 8;
    final yStep = (maxY - minY) / ySteps;
    for (var i = 0; i <= ySteps; i++) {
      final y = minY + yStep * i;
      final py = my(y);
      canvas.drawLine(Offset(0, py), Offset(size.width, py), gridPaint);
      if (y.abs() > 1e-6) {
        _text(canvas, Offset(4, py - 7), _fmt(y),
            color: kTextMuted, fontSize: 9, align: TextAlign.left);
      }
    }

    if (xAxisY >= 0 && xAxisY <= size.height) {
      canvas.drawLine(Offset(0, xAxisY), Offset(size.width, xAxisY),
          axisPaint..strokeWidth = 1.6);
    }
    if (yAxisX >= 0 && yAxisX <= size.width) {
      canvas.drawLine(Offset(yAxisX, 0), Offset(yAxisX, size.height),
          axisPaint..strokeWidth = 1.6);
    }
    final arrowPaint = Paint()
      ..color = kGridAxis
      ..strokeWidth = 1.6
      ..style = PaintingStyle.stroke;
    if (xAxisY >= 0 && xAxisY <= size.height) {
      canvas.drawLine(Offset(size.width - 10, xAxisY), Offset(size.width, xAxisY), arrowPaint);
      canvas.drawLine(Offset(size.width - 14, xAxisY - 4), Offset(size.width, xAxisY),
          arrowPaint);
      canvas.drawLine(Offset(size.width - 14, xAxisY + 4), Offset(size.width, xAxisY),
          arrowPaint);
    }
    if (yAxisX >= 0 && yAxisX <= size.width) {
      canvas.drawLine(Offset(yAxisX, 10), Offset(yAxisX, 0), arrowPaint);
      canvas.drawLine(Offset(yAxisX - 4, 14), Offset(yAxisX, 0), arrowPaint);
      canvas.drawLine(Offset(yAxisX + 4, 14), Offset(yAxisX, 0), arrowPaint);
    }

    // ---- curve f(x) ----
    final curve = Path();
    var first = true;
    const samples = 400;
    for (var i = 0; i <= samples; i++) {
      final x = xMin + (drawXMax - xMin) * i / samples;
      final y = evalPoly(coeffs, x);
      if (y.isNaN || y.isInfinite) continue;
      final p = Offset(mx(x), my(y));
      if (first) {
        curve.moveTo(p.dx, p.dy);
        first = false;
      } else {
        curve.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(curve, Paint()
      ..color = kCurve
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round);

    // ---- derivative curve ----
    if (type == SimulationType.derivative && showDerivative) {
      final dcoeffs = derivativeCoeffs(coeffs);
      final dPath = Path();
      first = true;
      final dMax = drawXMax;
      for (var i = 0; i <= samples; i++) {
        final x = xMin + (dMax - xMin) * i / samples;
        final y = evalPoly(dcoeffs, x);
        if (y.isNaN || y.isInfinite) continue;
        final p = Offset(mx(x), my(y));
        if (first) {
          dPath.moveTo(p.dx, p.dy);
          first = false;
        } else {
          dPath.lineTo(p.dx, p.dy);
        }
      }
      canvas.drawPath(dPath, Paint()
        ..color = kHighlight.withValues(alpha: 0.55)
        ..strokeWidth = 1.6
        ..style = PaintingStyle.stroke);
    }

    // ---- derivative mode: point P, tangent, secant ----
    if (type == SimulationType.derivative) {
      final pX = evalX.clamp(xMin, xMax);
      final pY = evalPoly(coeffs, pX);
      final p = Offset(mx(pX), my(pY));
      canvas.drawCircle(p, 5.5, Paint()..color = kSecondary);
      canvas.drawCircle(p, 5.5, Paint()
        ..color = kSecondary.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));

      final m = derivativeAt(coeffs, pX);
      final len = size.width * 0.9;
      final dx = len / 2 / sqrt(1 + m * m);
      final dy = m * dx;
      final t1 = Offset(p.dx - dx, p.dy - dy);
      final t2 = Offset(p.dx + dx, p.dy + dy);
      canvas.drawLine(t1, t2, Paint()
        ..color = kSecondary
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke);

      final tri = Paint()
        ..color = kTextMuted.withValues(alpha: 0.5)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      final run = dx.clamp(14, 60);
      final rise = m * run;
      final tx = p.dx + run;
      final ty = p.dy + rise;
      canvas.drawLine(p, Offset(tx, p.dy), tri);
      canvas.drawLine(Offset(tx, p.dy), Offset(tx, ty), tri);
      _text(canvas, Offset(p.dx + 8, p.dy - 14), 'Slope f\'(x) = ${_fmt(m)}',
          color: kSecondary, fontSize: 11);

      final h = (derivative?.secantH ?? 0);
      if (h > 0.05) {
        final qX = (pX + h).clamp(xMin, xMax);
        final qY = evalPoly(coeffs, qX);
        final q = Offset(mx(qX), my(qY));
        canvas.drawCircle(q, 4, Paint()..color = kTextMuted.withValues(alpha: 0.6));
        canvas.drawLine(p, q, Paint()
          ..color = kTextMuted.withValues(alpha: 0.45)
          ..strokeWidth = 1.2
          ..style = PaintingStyle.stroke);
      }
    }

    // ---- polynomial mode: features ----
    if (type == SimulationType.polynomial) {
      final x0 = polynomial?.xMin ?? xMin;
      final x1 = polynomial?.xMax ?? xMax;
      final roots = realRootsInRange(coeffs, x0, x1);
      for (final r in roots) {
        final p = Offset(mx(r), my(0));
        canvas.drawCircle(p, 5, Paint()..color = kHighlight);
        _text(canvas, Offset(p.dx + 7, p.dy - 16), _coord(r, 0),
            color: kHighlight, fontSize: 10, align: TextAlign.left);
      }
      final extrema = extremaXInRange(coeffs, x0, x1);
      for (final ex in extrema) {
        final ey = evalPoly(coeffs, ex);
        final p = Offset(mx(ex), my(ey));
        canvas.drawCircle(p, 5, Paint()..color = kSecondary);
        canvas.drawLine(Offset(p.dx - 10, p.dy), Offset(p.dx + 10, p.dy), Paint()
          ..color = kSecondary.withValues(alpha: 0.5)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke);
        _text(canvas, Offset(p.dx + 8, p.dy - 16), _coord(ex, ey),
            color: kSecondary, fontSize: 10);
      }
      final y0 = evalPoly(coeffs, 0);
      if (0 >= x0 && 0 <= x1) {
        final p = Offset(mx(0), my(y0));
        canvas.drawCircle(p, 4, Paint()..color = kTextMuted);
        _text(canvas, Offset(p.dx + 6, p.dy - 14), _coord(0, y0),
            color: kTextMuted, fontSize: 10);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MathPainter old) =>
      old.type != type ||
      old.coeffs != coeffs ||
      old.xMin != xMin ||
      old.xMax != xMax ||
      old.minY != minY ||
      old.maxY != maxY ||
      old.drawXMax != drawXMax ||
      old.evalX != evalX ||
      old.showDerivative != showDerivative;
}
