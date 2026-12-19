import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

import '../models/vektor_models.dart';

const Color kBg = Color(0xFF0D1017);
const Color kBorder = Color(0xFF1F242D);
const Color kGridMinor = Color(0xFF1A202C);
const Color kGridAxis = Color(0xFF2A3242);
const Color kCurve = Color(0xFFF59E0B);
const Color kSecondary = Color(0xFF3B82F6);
const Color kHighlight = Color(0xFF10B981);
const Color kText = Color(0xFFF3F4F6);
const Color kTextMuted = Color(0xFF9CA3AF);
const Color kCard = Color(0xD9111318);

class Projectile3DCanvas extends StatefulWidget {
  final ProjectileParams params;
  final bool autoPlay;
  const Projectile3DCanvas({super.key, required this.params, this.autoPlay = true});

  @override
  State<Projectile3DCanvas> createState() => _Projectile3DCanvasState();
}

class _Projectile3DCanvasState extends State<Projectile3DCanvas> {
  static const double _loopSeconds = 10.0;
  double _progress = 0.0;
  bool _playing = true;
  double _speed = 1.0;
  double _yaw = -0.45;
  double _pitch = 0.32;
  Offset? _lastPanPos;
  Timer? _timer;
  bool _mounted = false;

  @override
  void initState() {
    super.initState();
    _mounted = true;
    if (widget.autoPlay) _startTimer();
  }

  @override
  void didUpdateWidget(Projectile3DCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.params.v0 != widget.params.v0 ||
        oldWidget.params.angleDeg != widget.params.angleDeg ||
        oldWidget.params.height != widget.params.height ||
        oldWidget.params.gravity != widget.params.gravity) {
      // Recompute geometry on next paint; keep animation running seamlessly.
      setState(() {});
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _mounted = false;
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 16), (_onTick));
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _onTick(Timer _) {
    if (!_mounted) return;
    setState(() {
      _progress = (_progress + 0.016 * _speed / _loopSeconds) % 1.0;
      if (_progress < 0) _progress += 1.0;
    });
  }

  void _togglePlay() {
    setState(() {
      _playing = !_playing;
      if (_playing) _startTimer();
      else _stopTimer();
    });
  }

  void _replay() {
    setState(() {
      _progress = 0.0;
    });
  }

  void _cycleSpeed() {
    setState(() {
      if (_speed == 0.5) _speed = 1.0;
      else if (_speed == 1.0) _speed = 2.0;
      else _speed = 0.5;
    });
  }

  void _resetCamera() {
    setState(() {
      _yaw = -0.45;
      _pitch = 0.32;
    });
  }

  double _gravity() => widget.params.gravity <= 0 ? 9.81 : widget.params.gravity;

  /// Flight time solving height + vy0*t - 0.5*g*t^2 = 0 (positive root).
  double _flightTime() {
    final p = widget.params;
    final g = _gravity();
    final rad = p.angleDeg * pi / 180;
    final vy0 = p.v0 * sin(rad);
    if (g <= 0) return 0;
    final disc = vy0 * vy0 + 2 * g * p.height;
    final t = (vy0 + sqrt(max(disc, 0.0))) / g;
    return t < 0 ? 0 : t;
  }

  double _range() =>
      (widget.params.v0 * cos(widget.params.angleDeg * pi / 180)) * _flightTime();

  /// State at animation progress [0,1].
  (double t, double x, double y, double vx, double vy, double speed) _stateAt(
      double progress) {
    final p = widget.params;
    final g = _gravity();
    final rad = p.angleDeg * pi / 180;
    final vx = p.v0 * cos(rad);
    final vy0 = p.v0 * sin(rad);
    final T = _flightTime();
    final t = (progress * T).clamp(0, T).toDouble();
    final x = (vx * t).clamp(0, _range()).toDouble();
    final y = (p.height + vy0 * t - 0.5 * g * t * t).clamp(0, double.infinity).toDouble();
    final vy = vy0 - g * t;
    final speed = sqrt(vx * vx + vy * vy);
    return (t, x, y, vx, vy, speed);
  }

  @override
  Widget build(BuildContext context) {
    final (t, x, y, vx, vy, speed) = _stateAt(_progress);
    final T = _flightTime();
    final R = _range();

    return GestureDetector(
      onPanUpdate: (details) {
        if (_lastPanPos == null) {
          _lastPanPos = details.localPosition;
          return;
        }
        final delta = details.localPosition - _lastPanPos!;
        _lastPanPos = details.localPosition;
        setState(() {
          _yaw += delta.dx * 0.005;
          _pitch = (_pitch - delta.dy * 0.005).clamp(-pi / 2 + 0.02, pi / 2 - 0.02);
        });
      },
      onPanDown: (details) => _lastPanPos = details.localPosition,
      onPanEnd: (_) => _lastPanPos = null,
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ProjectilePainter(
                params: widget.params,
                progress: _progress,
                t: t,
                x: x,
                y: y,
                vx: vx,
                vy: vy,
                speed: speed,
                T: T,
                R: R,
                yaw: _yaw,
                pitch: _pitch,
              ),
            ),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: _HudCard(t: t, T: T, x: x, y: y, speed: speed),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: _ControlsBar(
              playing: _playing,
              onTogglePlay: _togglePlay,
              onReplay: _replay,
              speed: _speed,
              onCycleSpeed: _cycleSpeed,
            ),
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: _ResetCamera(onReset: _resetCamera),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3D math helpers
// ---------------------------------------------------------------------------

class Vector3 {
  final double x, y, z;
  const Vector3(this.x, this.y, this.z);
  Vector3 operator +(Vector3 o) => Vector3(x + o.x, y + o.y, z + o.z);
  Vector3 operator -(Vector3 o) => Vector3(x - o.x, y - o.y, z - o.z);
  Vector3 operator *(double s) => Vector3(x * s, y * s, z * s);
  double dot(Vector3 o) => x * o.x + y * o.y + z * o.z;
  Vector3 cross(Vector3 o) =>
      Vector3(y * o.z - z * o.y, z * o.x - x * o.z, x * o.y - y * o.x);
  double get distance => sqrt(x * x + y * y + z * z);
  Vector3 get normalized {
    final d = distance;
    if (d == 0) return const Vector3(0, 0, 0);
    return Vector3(x / d, y / d, z / d);
  }
}

// ---------------------------------------------------------------------------
// Painter
// ---------------------------------------------------------------------------

class _ProjectilePainter extends CustomPainter {
  final ProjectileParams params;
  final double progress;
  final double t, x, y, vx, vy, speed;
  final double T, R;
  final double yaw, pitch;

  _ProjectilePainter({
    required this.params,
    required this.progress,
    required this.t,
    required this.x,
    required this.y,
    required this.vx,
    required this.vy,
    required this.speed,
    required this.T,
    required this.R,
    required this.yaw,
    required this.pitch,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Background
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

    final center = size.center(Offset.zero);
    final g = params.gravity <= 0 ? 9.81 : params.gravity;
    final rad = params.angleDeg * pi / 180;
    final vy0 = params.v0 * sin(rad);
    final vx0 = params.v0 * cos(rad);
    final hmax = vy0 <= 0 ? params.height : params.height + vy0 * vy0 / (2 * g);
    final ta = vy0 > 0 ? vy0 / g : 0;
    final xApex = params.v0 * cos(rad) * ta;
    final maxH = max(hmax, params.height);
    final sceneSize = max(R, maxH) + 2.0;
    final target = Vector3(R / 2, maxH / 2, 0);
    final distance = (sceneSize * 1.5 + 3.0).clamp(4.0, 400.0);
    final dir =
        Vector3(cos(pitch) * sin(yaw), sin(pitch), cos(pitch) * cos(yaw)) * distance;
    final eye = target + dir;
    final forward = (target - eye).normalized;
    final worldUp = const Vector3(0, 1, 0);
    final right = forward.cross(worldUp).normalized;
    final up = right.cross(forward).normalized;
    final f = 1.0 / tan(pi * 45.0 / 360.0);
    final scale = min(size.width, size.height) / (sceneSize * 2.4);

    Offset? project(Vector3 p) {
      final v = p - eye;
      final vx = v.dot(right);
      final vy = v.dot(up);
      final vz = v.dot(forward);
      if (vz < 0.001) return null;
      final sx = vx * f / vz;
      final sy = vy * f / vz;
      return center + Offset(sx, -sy) * scale;
    }

    void drawText(Offset pos, String text,
        {Color color = kText, double fontSize = 11, TextAlign align = TextAlign.left}) {
      final tp = TextPainter(
        text: TextSpan(
            text: text,
            style: TextStyle(fontFamily: 'monospace', color: color, fontSize: fontSize)),
        textAlign: align,
        textDirection: TextDirection.ltr,
      )..layout();
      var drawPos = pos;
      if (align == TextAlign.center) {
        drawPos = Offset(pos.dx - tp.width / 2, pos.dy);
      }
      if (align == TextAlign.right) {
        drawPos = Offset(pos.dx - tp.width, pos.dy);
      }
      tp.paint(canvas, drawPos);
    }

    void drawArrow(Offset from, Offset to, Paint paint,
        {double headLen = 9, double headW = 5}) {
      canvas.drawLine(from, to, paint);
      final dir = to - from;
      final len = dir.distance;
      if (len < 1) return;
      final u = Offset(dir.dx / len, dir.dy / len);
      final perp = Offset(-u.dy, u.dx);
      final p1 = to - u * headLen + perp * headW;
      final p2 = to - u * headLen - perp * headW;
      final head = Path()
        ..moveTo(to.dx, to.dy)
        ..lineTo(p1.dx, p1.dy)
        ..lineTo(p2.dx, p2.dy)
        ..close();
      canvas.drawPath(head, paint);
    }

    void drawPoly(List<Offset?> pts, Paint paint, {bool close = true}) {
      if (pts.any((e) => e == null)) return;
      final path = Path()..moveTo(pts.first!.dx, pts.first!.dy);
      for (var i = 1; i < pts.length; i++) {
        path.lineTo(pts[i]!.dx, pts[i]!.dy);
      }
      if (close) path.close();
      canvas.drawPath(path, paint);
    }

    final gridPaint = Paint()
      ..color = kGridMinor.withValues(alpha: 0.6)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final axisPaint = Paint()
      ..color = kGridAxis
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // ---- ground plane grid (y = 0) ----
    final gxMin = -R * 0.15;
    final gxMax = R * 1.15;
    final gz = maxH * 0.8 + 2.0;
    final step = sceneSize / 10;
    for (var xx = gxMin; xx <= gxMax; xx += step) {
      final a = project(Vector3(xx, 0, -gz));
      final b = project(Vector3(xx, 0, gz));
      if (a != null && b != null) canvas.drawLine(a, b, gridPaint);
    }
    for (var zz = -gz; zz <= gz; zz += step) {
      final a = project(Vector3(gxMin, 0, zz));
      final b = project(Vector3(gxMax, 0, zz));
      if (a != null && b != null) canvas.drawLine(a, b, gridPaint);
    }

    // ---- axes ----
    final o = project(Vector3(0, 0, 0));
    final xEnd = project(Vector3(R, 0, 0));
    final yEnd = project(Vector3(0, maxH, 0));
    if (o != null && xEnd != null) {
      final ap = Paint()..color = kGridAxis..strokeWidth = 1.5..style = PaintingStyle.stroke;
      drawArrow(o, xEnd, ap);
      drawText(Offset(xEnd.dx + 6, xEnd.dy - 6), 'x (m)',
          color: kTextMuted, fontSize: 10);
      for (var xx = step; xx <= R; xx += step) {
        final p = project(Vector3(xx, 0, 0));
        if (p == null) continue;
        canvas.drawLine(p, Offset(p.dx, p.dy + 4), axisPaint);
        drawText(Offset(p.dx, p.dy + 8), '${xx.round()}',
            color: kTextMuted, fontSize: 9, align: TextAlign.center);
      }
    }
    if (o != null && yEnd != null) {
      final ap = Paint()..color = kGridAxis..strokeWidth = 1.5..style = PaintingStyle.stroke;
      drawArrow(o, yEnd, ap);
      drawText(Offset(yEnd.dx - 6, yEnd.dy - 10), 'y (m)',
          color: kTextMuted, fontSize: 10, align: TextAlign.right);
      for (var yy = step; yy <= maxH; yy += step) {
        final p = project(Vector3(0, yy, 0));
        if (p == null) continue;
        canvas.drawLine(p, Offset(p.dx - 4, p.dy), axisPaint);
        drawText(Offset(p.dx - 10, p.dy), '${yy.round()}',
            color: kTextMuted, fontSize: 9, align: TextAlign.right);
      }
    }

    // ---- launch platform / cliff ----
    if (params.height > 0.1) {
      final w = R * 0.08 + 0.5;
      final d = gz * 0.55;
      final top = Paint()..color = const Color(0xFF374151);
      final side = Paint()..color = const Color(0xFF1F2933);
      final topPts = [
        project(Vector3(-w, params.height, -d)),
        project(Vector3(w, params.height, -d)),
        project(Vector3(w, params.height, d)),
        project(Vector3(-w, params.height, d)),
      ];
      final leftPts = [
        project(Vector3(-w, 0, -d)),
        project(Vector3(-w, 0, d)),
        project(Vector3(-w, params.height, d)),
        project(Vector3(-w, params.height, -d)),
      ];
      final rightPts = [
        project(Vector3(w, 0, d)),
        project(Vector3(w, 0, -d)),
        project(Vector3(w, params.height, -d)),
        project(Vector3(w, params.height, d)),
      ];
      drawPoly(topPts, top);
      final showLeft = eye.x < target.x;
      if (showLeft) drawPoly(leftPts, side);
      if (!showLeft) drawPoly(rightPts, side);
      final b1 = project(Vector3(-w, 0, -d));
      final b2 = project(Vector3(w, 0, -d));
      final b3 = project(Vector3(w, 0, d));
      final b4 = project(Vector3(-w, 0, d));
      if (b1 != null && b2 != null && b3 != null && b4 != null) {
        final edge = Paint()
          ..color = kGridAxis.withValues(alpha: 0.5)
          ..strokeWidth = 1
          ..style = PaintingStyle.stroke;
        canvas.drawLine(b1, b2, edge);
        canvas.drawLine(b2, b3, edge);
        canvas.drawLine(b3, b4, edge);
        canvas.drawLine(b4, b1, edge);
      }
    }

    // ---- full trajectory (dashed, subtle) ----
    final fullPath = Path();
    var first = true;
    const samples = 200;
    for (var i = 0; i <= samples; i++) {
      final tt = T * i / samples;
      final xx = (vx0 * tt).clamp(0, R).toDouble();
      final yy = (params.height + vy0 * tt - 0.5 * g * tt * tt)
          .clamp(0, double.infinity)
          .toDouble();
      final p = project(Vector3(xx, yy, 0));
      if (p == null) continue;
      if (first) {
        fullPath.moveTo(p.dx, p.dy);
        first = false;
      } else {
        fullPath.lineTo(p.dx, p.dy);
      }
    }
    final dashPaint = Paint()
      ..color = kCurve.withValues(alpha: 0.18)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    _drawDashedPath(canvas, fullPath, dashPaint);

    // ---- ground shadow + drop line ----
    final shadow = project(Vector3(x, 0, 0));
    final ball = project(Vector3(x, y, 0));
    if (shadow != null && ball != null) {
      final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.35);
      final rx = 5.0, ry = 2.6;
      canvas.drawOval(
          Rect.fromCenter(center: shadow, width: rx * 2, height: ry * 2), shadowPaint);
      final drop = Paint()
        ..color = kSecondary.withValues(alpha: 0.35)
        ..strokeWidth = 1
        ..style = PaintingStyle.stroke;
      canvas.drawLine(ball, shadow, drop);
    }

    // ---- solid trail up to current progress ----
    final trail = Path();
    first = true;
    final trailEnd = (progress * T).clamp(0, T).toDouble();
    for (var i = 0; i <= samples; i++) {
      final tt = trailEnd * i / samples;
      if (tt > trailEnd) break;
      final xx = (vx0 * tt).clamp(0, R).toDouble();
      final yy = (params.height + vy0 * tt - 0.5 * g * tt * tt)
          .clamp(0, double.infinity)
          .toDouble();
      final p = project(Vector3(xx, yy, 0));
      if (p == null) continue;
      if (first) {
        trail.moveTo(p.dx, p.dy);
        first = false;
      } else {
        trail.lineTo(p.dx, p.dy);
      }
    }
    final trailRect = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawPath(trail, Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [kCurve, Color(0xFF78350F)],
      ).createShader(trailRect)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round);
    canvas.drawPath(trail, Paint()
      ..color = kCurve.withValues(alpha: 0.35)
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3));

    // ---- projectile sphere (pseudo-Blinn-Phong) ----
    if (ball != null) {
      final radius = 9.0;
      final sphereRect = Rect.fromCircle(center: ball, radius: radius);
      final spherePaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.topLeft,
          radius: 0.65,
          colors: [
            const Color(0xFFFBBF24),
            kCurve,
            const Color(0xFF78350F),
            const Color(0xFF451A03),
          ],
        ).createShader(sphereRect)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1);
      canvas.drawCircle(ball, radius, spherePaint);
      canvas.drawCircle(ball, radius * 0.35,
          Paint()..color = const Color(0x80FFFFFF));
    }

    // ---- velocity vector ----
    if (ball != null) {
      final scaleV = speed * 0.35;
      final vEnd = project(Vector3(x + vx * scaleV, y + vy * scaleV, 0));
      if (vEnd != null) {
        drawArrow(ball, vEnd, Paint()
          ..color = kSecondary
          ..strokeWidth = 2.2
          ..style = PaintingStyle.stroke);
      }
    }

    // ---- apex marker ----
    final apexWorld = Vector3(xApex, hmax, 0);
    final apex = project(apexWorld);
    final apexGround = project(Vector3(xApex, 0, 0));
    if (apex != null && apexGround != null) {
      final apexLine = Paint()
        ..color = kHighlight.withValues(alpha: 0.5)
        ..strokeWidth = 1.4
        ..style = PaintingStyle.stroke;
      _drawDashedLine(canvas, apex, apexGround, apexLine);
      canvas.drawCircle(apex, 4.5, Paint()..color = kHighlight);
      drawText(Offset(apex.dx, apex.dy - 16), 'H_max = ${hmax.toStringAsFixed(1)} m',
          color: kHighlight, fontSize: 11, align: TextAlign.center);
    }

    // ---- landing marker ----
    final land = project(Vector3(R, 0, 0));
    if (land != null) {
      canvas.drawCircle(land, 4.5, Paint()..color = kHighlight);
      drawText(Offset(land.dx, land.dy - 16), 'R = ${R.toStringAsFixed(1)} m',
          color: kHighlight, fontSize: 11, align: TextAlign.center);
    }
  }

  void _drawDashedPath(Canvas canvas, Path path, Paint paint) {
    const dash = 6.0, gap = 5.0;
    final metrics = path.computeMetrics();
    for (final metric in metrics) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = min(distance + dash, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint) {
    final dir = b - a;
    final len = dir.distance;
    if (len < 1) return;
    final u = Offset(dir.dx / len, dir.dy / len);
    const dash = 6.0, gap = 4.0;
    var d = 0.0;
    while (d < len) {
      final e = min(d + dash, len);
      canvas.drawLine(a + u * d, a + u * e, paint);
      d += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _ProjectilePainter old) =>
      old.progress != progress ||
      old.t != t ||
      old.x != x ||
      old.y != y ||
      old.vx != vx ||
      old.vy != vy ||
      old.speed != speed ||
      old.T != T ||
      old.R != R ||
      old.yaw != yaw ||
      old.pitch != pitch ||
      old.params != params;
}

// ---------------------------------------------------------------------------
// Overlay widgets
// ---------------------------------------------------------------------------

class _HudCard extends StatelessWidget {
  final double t, T, x, y, speed;
  const _HudCard(
      {required this.t,
      required this.T,
      required this.x,
      required this.y,
      required this.speed});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kCard,
        border: Border.all(color: kBorder, width: 1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HudRow(label: 't', value: '${t.toStringAsFixed(2)}s', slash: '/ ${T.toStringAsFixed(2)}s'),
          _HudRow(
              label: 'x',
              value: '${x.toStringAsFixed(1)}m',
              second: 'y',
              secondValue: '${y.toStringAsFixed(1)}m'),
          _HudRow(label: 'v', value: '${speed.toStringAsFixed(2)} m/s'),
        ],
      ),
    );
  }
}

class _HudRow extends StatelessWidget {
  final String label, value, slash, second, secondValue;
  const _HudRow({
    required this.label,
    required this.value,
    this.slash = '',
    this.second = '',
    this.secondValue = '',
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Text(label.padLeft(2),
              style: const TextStyle(fontFamily: 'monospace', color: kTextMuted, fontSize: 11)),
          const SizedBox(width: 4),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                      text: value,
                      style: const TextStyle(fontFamily: 'monospace', color: kText, fontSize: 12)),
                  if (slash.isNotEmpty)
                    TextSpan(
                        text: ' $slash',
                        style: const TextStyle(
                            fontFamily: 'monospace', color: kTextMuted, fontSize: 11)),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (second.isNotEmpty) ...[
            const SizedBox(width: 10),
            Text(second.padLeft(2),
                style: const TextStyle(fontFamily: 'monospace', color: kTextMuted, fontSize: 11)),
            const SizedBox(width: 4),
            Text(secondValue,
                style: const TextStyle(fontFamily: 'monospace', color: kText, fontSize: 12)),
          ],
        ],
      ),
    );
  }
}

class _ControlsBar extends StatelessWidget {
  final bool playing;
  final VoidCallback onTogglePlay, onReplay, onCycleSpeed;
  final double speed;
  const _ControlsBar({
    required this.playing,
    required this.onTogglePlay,
    required this.onReplay,
    required this.speed,
    required this.onCycleSpeed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: kCard,
        border: Border.all(color: kBorder, width: 1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: playing ? 'Pause' : 'Play',
            child: IconButton(
              icon: Icon(playing ? Icons.pause : Icons.play_arrow,
                  color: kText, size: 20),
              onPressed: onTogglePlay,
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ),
          Tooltip(
            message: 'Replay',
            child: IconButton(
              icon: const Icon(Icons.replay, color: kText, size: 20),
              onPressed: onReplay,
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ),
          const SizedBox(width: 8),
          Text('${speed.toStringAsFixed(1)}x',
              style: const TextStyle(fontFamily: 'monospace', color: kTextMuted, fontSize: 11)),
          const SizedBox(width: 6),
          Tooltip(
            message: 'Speed',
            child: IconButton(
              icon: const Icon(Icons.speed, color: kSecondary, size: 18),
              onPressed: onCycleSpeed,
              constraints: const BoxConstraints(),
              padding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResetCamera extends StatelessWidget {
  final VoidCallback onReset;
  const _ResetCamera({required this.onReset});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Reset camera',
      child: IconButton(
        icon: const Icon(Icons.refresh, color: kTextMuted, size: 20),
        onPressed: onReset,
        constraints: const BoxConstraints(),
        padding: EdgeInsets.zero,
      ),
    );
  }
}
