import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'blue_skin.dart';

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);

Radius _less(Radius r, double d) =>
    Radius.elliptical(math.max(0, r.x - d), math.max(0, r.y - d));

BorderRadius _shrink(BorderRadius r, double d) => BorderRadius.only(
  topLeft: _less(r.topLeft, d),
  topRight: _less(r.topRight, d),
  bottomLeft: _less(r.bottomLeft, d),
  bottomRight: _less(r.bottomRight, d),
);

class SkinBorder extends OutlinedBorder {
  const SkinBorder({
    this.edge = SkinEdge.soft,
    this.radius = BorderRadius.zero,
    this.role = SkinRole.card,
    this.pressed = false,
    this.tone = _black,
    super.side,
  });

  final SkinEdge edge;
  final BorderRadius radius;
  final SkinRole role;
  final bool pressed;
  final Color tone;

  RoundedSuperellipseBorder get _base =>
      RoundedSuperellipseBorder(borderRadius: radius, side: side);

  bool get _cuts => edge == SkinEdge.neon || edge == SkinEdge.pixel;

  @override
  EdgeInsetsGeometry get dimensions => _base.dimensions;

  Path _cutPath(Rect r) {
    if (edge == SkinEdge.pixel) {
      final s = math.min(4.0, math.min(r.width, r.height) / 6);
      final h = s / 2;
      return Path()
        ..moveTo(r.left + s, r.top)
        ..lineTo(r.right - s, r.top)
        ..lineTo(r.right - s, r.top + h)
        ..lineTo(r.right - h, r.top + h)
        ..lineTo(r.right - h, r.top + s)
        ..lineTo(r.right, r.top + s)
        ..lineTo(r.right, r.bottom - s)
        ..lineTo(r.right - h, r.bottom - s)
        ..lineTo(r.right - h, r.bottom - h)
        ..lineTo(r.right - s, r.bottom - h)
        ..lineTo(r.right - s, r.bottom)
        ..lineTo(r.left + s, r.bottom)
        ..lineTo(r.left + s, r.bottom - h)
        ..lineTo(r.left + h, r.bottom - h)
        ..lineTo(r.left + h, r.bottom - s)
        ..lineTo(r.left, r.bottom - s)
        ..lineTo(r.left, r.top + s)
        ..lineTo(r.left + h, r.top + s)
        ..lineTo(r.left + h, r.top + h)
        ..lineTo(r.left + s, r.top + h)
        ..close();
    }
    final c = (math.min(r.width, r.height) * 0.22).clamp(3.0, 13.0);
    final small = c * 0.35;
    return Path()
      ..moveTo(r.left + c, r.top)
      ..lineTo(r.right - small, r.top)
      ..lineTo(r.right, r.top + small)
      ..lineTo(r.right, r.bottom - c)
      ..lineTo(r.right - c, r.bottom)
      ..lineTo(r.left + small, r.bottom)
      ..lineTo(r.left, r.bottom - small)
      ..lineTo(r.left, r.top + c)
      ..close();
  }

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    if (_cuts) return _cutPath(rect);
    if (radius == BorderRadius.zero) return Path()..addRect(rect);
    return _base.getOuterPath(rect, textDirection: textDirection);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) {
    if (_cuts) return _cutPath(rect.deflate(side.strokeInset));
    if (radius == BorderRadius.zero) {
      return Path()..addRect(rect.deflate(side.strokeInset));
    }
    return _base.getInnerPath(rect, textDirection: textDirection);
  }

  void _line(Canvas c, Offset a, Offset b, Color col, [double w = 1]) {
    c.drawLine(
      a,
      b,
      Paint()
        ..color = col
        ..strokeWidth = w
        ..isAntiAlias = false,
    );
  }

  void _bevel(Canvas c, Rect r, {required bool sunken, required bool etched}) {
    if (r.width < 4 || r.height < 4) return;
    final l = r.left + 0.5, t = r.top + 0.5, rt = r.right - 0.5;
    final b = r.bottom - 0.5;
    if (etched) {
      final o = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..isAntiAlias = false;
      c.drawRect(
        Rect.fromLTRB(l, t, rt - 1, b - 1),
        o..color = const Color(0xFF808080),
      );
      c.drawRect(Rect.fromLTRB(l + 1, t + 1, rt, b), o..color = _white);
      return;
    }
    final hiO = sunken ? const Color(0xFF808080) : _white;
    final loO = sunken ? _white : _black;
    final hiI = sunken ? const Color(0xFF404040) : const Color(0xFFDFDFDF);
    final loI = sunken ? const Color(0xFFDFDFDF) : const Color(0xFF808080);
    _line(c, Offset(l, b), Offset(l, t), hiO);
    _line(c, Offset(l, t), Offset(rt, t), hiO);
    _line(c, Offset(rt, t), Offset(rt, b), loO);
    _line(c, Offset(rt, b), Offset(l, b), loO);
    _line(c, Offset(l + 1, b - 1), Offset(l + 1, t + 1), hiI);
    _line(c, Offset(l + 1, t + 1), Offset(rt - 1, t + 1), hiI);
    _line(c, Offset(rt - 1, t + 1), Offset(rt - 1, b - 1), loI);
    _line(c, Offset(rt - 1, b - 1), Offset(l + 1, b - 1), loI);
  }

  void _brackets(Canvas c, Rect r, Color col, double len, double w) {
    final p = Paint()
      ..color = col
      ..strokeWidth = w
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.square;
    final l = math.min(len, math.min(r.width, r.height) / 3);
    c.drawPath(
      Path()
        ..moveTo(r.left, r.top + l)
        ..lineTo(r.left, r.top)
        ..lineTo(r.left + l, r.top)
        ..moveTo(r.right - l, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.bottom - l),
      p,
    );
  }

  void _ticks(Canvas c, Rect r, Color col) {
    final p = Paint()
      ..color = col
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    const l = 7.0;
    for (final (pt, dx, dy) in <(Offset, double, double)>[
      (r.topLeft, 1, 1),
      (r.topRight, -1, 1),
      (r.bottomLeft, 1, -1),
      (r.bottomRight, -1, -1),
    ]) {
      c.drawPath(
        Path()
          ..moveTo(pt.dx, pt.dy + l * dy)
          ..lineTo(pt.dx, pt.dy)
          ..lineTo(pt.dx + l * dx, pt.dy),
        p,
      );
    }
  }

  void _diamond(Canvas c, Offset o, double s, Paint p) {
    c.drawPath(
      Path()
        ..moveTo(o.dx, o.dy - s)
        ..lineTo(o.dx + s, o.dy)
        ..lineTo(o.dx, o.dy + s)
        ..lineTo(o.dx - s, o.dy)
        ..close(),
      p,
    );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    switch (edge) {
      case SkinEdge.bevel:
        final etched = role == SkinRole.block && !pressed;
        final sunken = pressed || role == SkinRole.input;
        _bevel(canvas, rect, sunken: sunken, etched: etched);
      case SkinEdge.dos:
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = side.style == BorderStyle.none ? tone : side.color;
        if (role == SkinRole.card) {
          canvas.drawRect(rect.deflate(3), p);
          canvas.drawRect(rect.deflate(6), p);
        } else if (role == SkinRole.block || pressed) {
          canvas.drawRect(rect.deflate(2), p);
        }
      case SkinEdge.neon:
        final col = side.style == BorderStyle.none ? tone : side.color;
        final path = _cutPath(rect.deflate(0.6));
        if (role == SkinRole.card) {
          canvas.drawPath(
            path,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.4
              ..color = col.withValues(alpha: 0.35)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
          );
        }
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = col.withValues(alpha: 0.85),
        );
        if (role == SkinRole.card || role == SkinRole.solid) {
          _brackets(canvas, rect.deflate(3.5), col, 14, 2);
        }
      case SkinEdge.gilded:
        final col = side.style == BorderStyle.none ? tone : side.color;
        final outer = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = col.withValues(alpha: 0.9);
        canvas.drawPath(getOuterPath(rect.deflate(0.5)), outer);
        if (role == SkinRole.card && rect.shortestSide > 60) {
          final inset = rect.deflate(4.5);
          canvas.drawPath(
            RoundedSuperellipseBorder(
              borderRadius: _shrink(radius, 4),
            ).getOuterPath(inset),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.7
              ..color = col.withValues(alpha: 0.6),
          );
          final fp = Paint()..color = col.withValues(alpha: 0.85);
          final d = 4.5 + radius.topLeft.x * 0.3 + 6;
          for (final o in <Offset>[
            Offset(rect.left + d, rect.top + d),
            Offset(rect.right - d, rect.top + d),
            Offset(rect.left + d, rect.bottom - d),
            Offset(rect.right - d, rect.bottom - d),
          ]) {
            _diamond(canvas, o, 2.6, fp);
          }
          final mid = Paint()
            ..color = col.withValues(alpha: 0.7)
            ..strokeWidth = 0.8;
          final cx = rect.center.dx;
          canvas.drawLine(
            Offset(cx - 18, rect.top + 4.5),
            Offset(cx + 18, rect.top + 4.5),
            mid..strokeWidth = 1.6,
          );
          _diamond(canvas, Offset(cx, rect.top + 4.5), 3, fp);
        } else if (role == SkinRole.solid) {
          canvas.drawPath(
            getOuterPath(rect.deflate(2.5)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.6
              ..color = const Color(0x99FFF4D6),
          );
        }
      case SkinEdge.ink:
        final col = side.style == BorderStyle.none ? tone : side.color;
        final path = getOuterPath(rect.deflate(0.8));
        canvas.drawPath(
          path.shift(const Offset(0.7, 0.9)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = col.withValues(alpha: col.a * 0.32)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.1),
        );
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.1
            ..color = col,
        );
        if (role == SkinRole.card && rect.width > 120) {
          final y = rect.top + 1.2;
          final x0 = rect.left + radius.topLeft.x + 10;
          canvas.drawPath(
            Path()
              ..moveTo(x0, y + 0.8)
              ..quadraticBezierTo(x0 + 18, y - 1.6, x0 + 46, y + 0.4)
              ..quadraticBezierTo(x0 + 22, y + 2.6, x0, y + 0.8)
              ..close(),
            Paint()..color = col.withValues(alpha: math.min(1.0, col.a * 2.2)),
          );
        }
      case SkinEdge.crt:
        _base.paint(canvas, rect, textDirection: textDirection);
        if (role == SkinRole.card) {
          _ticks(canvas, rect.deflate(2.5), tone.withValues(alpha: 0.95));
        }
      case SkinEdge.pixel:
        final col = side.style == BorderStyle.none ? tone : side.color;
        canvas.drawPath(
          _cutPath(rect.deflate(1.25)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = role == SkinRole.card ? 2.5 : 2
            ..color = col
            ..isAntiAlias = false,
        );
        if (pressed || role == SkinRole.input) {
          final inner = rect.deflate(4);
          canvas.drawLine(
            inner.topLeft,
            inner.topRight,
            Paint()
              ..color = col.withValues(alpha: 0.45)
              ..strokeWidth = 2,
          );
        }
      case SkinEdge.aero:
        if (role == SkinRole.card || role == SkinRole.solid) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect));
          final sheenH = role == SkinRole.card
              ? math.min(rect.height * 0.5, 64.0)
              : rect.height * 0.5;
          canvas.drawRect(
            Rect.fromLTWH(rect.left, rect.top, rect.width, sheenH),
            Paint()
              ..shader = ui.Gradient.linear(
                rect.topLeft,
                Offset(rect.left, rect.top + sheenH),
                <Color>[
                  _white.withValues(alpha: role == SkinRole.solid ? 0.42 : 0.6),
                  _white.withValues(alpha: 0.0),
                ],
              ),
          );
          canvas.restore();
        }
        canvas.drawPath(
          getOuterPath(rect.deflate(0.5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = side.style == BorderStyle.none
                ? const Color(0x5A0B2A4A)
                : side.color,
        );
        if (radius != BorderRadius.zero) {
          canvas.drawPath(
            RoundedSuperellipseBorder(
              borderRadius: _shrink(radius, 1),
            ).getOuterPath(rect.deflate(1.5)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = const Color(0x99FFFFFF),
          );
        }
      case SkinEdge.luna:
        _base.paint(canvas, rect, textDirection: textDirection);
        if (role == SkinRole.button || role == SkinRole.solid) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect.deflate(1)));
          canvas.drawRect(
            Rect.fromLTWH(rect.left, rect.top, rect.width, rect.height * 0.45),
            Paint()
              ..shader = ui.Gradient.linear(
                rect.topLeft,
                Offset(rect.left, rect.top + rect.height * 0.45),
                <Color>[
                  _white.withValues(alpha: pressed ? 0.05 : 0.55),
                  _white.withValues(alpha: 0.0),
                ],
              ),
          );
          canvas.restore();
        }
      case SkinEdge.fluent:
        _base.paint(canvas, rect, textDirection: textDirection);
        if ((role == SkinRole.button || role == SkinRole.solid) &&
            rect.height > 12) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect));
          canvas.drawRect(
            Rect.fromLTWH(rect.left, rect.bottom - 1.2, rect.width, 1.2),
            Paint()
              ..color = role == SkinRole.solid
                  ? const Color(0x33000000)
                  : const Color(0x1F000000),
          );
          canvas.restore();
        }
      case SkinEdge.vapor:
        _base.paint(canvas, rect, textDirection: textDirection);
        if (role == SkinRole.card) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect));
          canvas.drawRect(
            Rect.fromLTWH(rect.left, rect.top, rect.width, 2.2),
            Paint()
              ..shader = ui.Gradient.linear(
                rect.topLeft,
                rect.topRight,
                const <Color>[
                  Color(0xFFFF71CE),
                  Color(0xFFB967FF),
                  Color(0xFF01CDFE),
                ],
                const <double>[0, 0.5, 1],
              ),
          );
          canvas.restore();
        }
      case SkinEdge.soft || SkinEdge.flat:
        _base.paint(canvas, rect, textDirection: textDirection);
    }
  }

  @override
  ShapeBorder scale(double t) => SkinBorder(
    edge: edge,
    radius: radius * t,
    role: role,
    pressed: pressed,
    tone: tone,
    side: side.scale(t),
  );

  @override
  SkinBorder copyWith({BorderSide? side}) => SkinBorder(
    edge: edge,
    radius: radius,
    role: role,
    pressed: pressed,
    tone: tone,
    side: side ?? this.side,
  );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) {
    if (a is SkinBorder && a.edge == edge && a.role == role) {
      return SkinBorder(
        edge: edge,
        radius: BorderRadius.lerp(a.radius, radius, t)!,
        role: role,
        pressed: t < 0.5 ? a.pressed : pressed,
        tone: Color.lerp(a.tone, tone, t)!,
        side: BorderSide.lerp(a.side, side, t),
      );
    }
    return super.lerpFrom(a, t);
  }

  @override
  bool operator ==(Object other) =>
      other is SkinBorder &&
      other.edge == edge &&
      other.radius == radius &&
      other.role == role &&
      other.pressed == pressed &&
      other.tone == tone &&
      other.side == side;

  @override
  int get hashCode => Object.hash(edge, radius, role, pressed, tone, side);
}

void _radial(
  Canvas c,
  Offset center,
  double r,
  Color col, {
  double sx = 1,
  double sy = 1,
}) {
  if (r <= 0) return;
  c.save();
  c.translate(center.dx, center.dy);
  c.scale(sx, sy);
  c.drawCircle(
    Offset.zero,
    r,
    Paint()
      ..shader = ui.Gradient.radial(Offset.zero, r, <Color>[
        col,
        col.withValues(alpha: 0),
      ]),
  );
  c.restore();
}

void _fibers(Canvas c, Size s, Color col, int count, int seed) {
  final rnd = math.Random(seed);
  final p = Paint()
    ..color = col
    ..strokeWidth = 0.6
    ..strokeCap = StrokeCap.round;
  for (var i = 0; i < count; i++) {
    final x = rnd.nextDouble() * s.width, y = rnd.nextDouble() * s.height;
    final a = rnd.nextDouble() * math.pi, l = 4 + rnd.nextDouble() * 14;
    c.drawLine(
      Offset(x, y),
      Offset(x + math.cos(a) * l, y + math.sin(a) * l),
      p,
    );
  }
}

void _floorGrid(
  Canvas c,
  Size s,
  double horizon,
  double phase,
  Color col, {
  int verticals = 22,
  int rows = 14,
  double alpha = 0.4,
}) {
  final w = s.width, h = s.height;
  if (h - horizon < 8) return;
  final vp = Offset(w / 2, horizon);
  final p = Paint()
    ..strokeWidth = 1
    ..style = PaintingStyle.stroke;
  for (var i = -verticals; i <= verticals; i++) {
    final x = w / 2 + i * (w / verticals) * 1.6;
    p.color = col.withValues(alpha: alpha * 0.8);
    c.drawLine(vp, Offset(x, h), p);
  }
  for (var i = 0; i < rows; i++) {
    final z = ((i + phase * rows) % rows) / rows;
    final y = horizon + (h - horizon) * math.pow(z, 2.1);
    p.color = col.withValues(alpha: alpha * (0.15 + 0.85 * z));
    c.drawLine(Offset(0, y), Offset(w, y), p);
  }
}

void _mountains(
  Canvas c,
  Size s,
  double base,
  double amp,
  Color col,
  int seed,
) {
  final w = s.width;
  final rnd = math.Random(seed);
  final f1 = 1.5 + rnd.nextDouble() * 2, f2 = 4 + rnd.nextDouble() * 5;
  final p1 = rnd.nextDouble() * 6, p2 = rnd.nextDouble() * 6;
  final path = Path()..moveTo(0, s.height);
  for (var x = 0.0; x <= w + 8; x += 8) {
    final u = x / w;
    final y =
        base -
        amp *
            (0.62 * math.sin(u * math.pi * f1 + p1).abs() +
                0.38 * math.sin(u * math.pi * f2 + p2));
    path.lineTo(x, y);
  }
  path
    ..lineTo(w, s.height)
    ..close();
  c.drawPath(
    path,
    Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, base - amp),
        Offset(0, s.height),
        <Color>[col, col.withValues(alpha: 0)],
      ),
  );
}

void paintSkinBackdrop(
  Canvas c,
  Size s,
  BlueSkin skin,
  bool dark,
  Color page, {
  required bool animated,
}) {
  final w = s.width, h = s.height;
  if (w <= 0 || h <= 0) return;
  final full = Offset.zero & s;
  final short = math.min(w, h);
  switch (skin.id) {
    case BlueSkinId.win98:
      c.drawRect(full, Paint()..color = const Color(0xFF008080));
    case BlueSkinId.dos:
      c.drawRect(full, Paint()..color = const Color(0xFF000080));
    case BlueSkinId.winxp:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h * 0.72),
            const <Color>[
              Color(0xFF2F6FD6),
              Color(0xFF5E9FEA),
              Color(0xFFB4D6F7),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      _radial(
        c,
        Offset(w * 0.18, h * 0.16),
        short * 0.22,
        const Color(0xCCFFFFFF),
        sx: 2.2,
        sy: 0.7,
      );
      _radial(
        c,
        Offset(w * 0.72, h * 0.1),
        short * 0.18,
        const Color(0xB3FFFFFF),
        sx: 2.6,
        sy: 0.6,
      );
      _radial(
        c,
        Offset(w * 0.5, h * 0.3),
        short * 0.14,
        const Color(0x80FFFFFF),
        sx: 2.4,
        sy: 0.5,
      );
      final back = Path()
        ..moveTo(0, h * 0.7)
        ..quadraticBezierTo(w * 0.62, h * 0.5, w, h * 0.62)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        back,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, h * 0.55),
            Offset(0, h),
            const <Color>[Color(0xFF6DB54A), Color(0xFF2F7A1E)],
          ),
      );
      final hill = Path()
        ..moveTo(0, h * 0.64)
        ..quadraticBezierTo(w * 0.3, h * 0.5, w * 0.62, h * 0.66)
        ..quadraticBezierTo(w * 0.85, h * 0.76, w, h * 0.74)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        hill,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, h * 0.52),
            Offset(0, h),
            const <Color>[
              Color(0xFF8ED04F),
              Color(0xFF4C9A26),
              Color(0xFF2D6A14),
            ],
            const <double>[0, 0.45, 1],
          ),
      );
      _radial(
        c,
        Offset(w * 0.3, h * 0.58),
        short * 0.3,
        const Color(0x33E8FFB0),
        sx: 2.4,
        sy: 0.4,
      );
    case BlueSkinId.win7:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(w * 0.4, h * 0.35),
            math.max(w, h) * 0.9,
            const <Color>[
              Color(0xFF2B95E6),
              Color(0xFF0C4C96),
              Color(0xFF05264F),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      final rib = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
      for (final (k, col, sw) in <(double, Color, double)>[
        (0.0, const Color(0x2E9FE8FF), 80),
        (0.14, const Color(0x24FFFFFF), 46),
        (0.3, const Color(0x1F6CF0C2), 64),
      ]) {
        c.drawPath(
          Path()
            ..moveTo(-w * 0.1, h * (0.72 - k))
            ..cubicTo(
              w * 0.3,
              h * (0.35 - k),
              w * 0.6,
              h * (1.0 - k),
              w * 1.1,
              h * (0.45 - k),
            ),
          rib
            ..color = col
            ..strokeWidth = sw,
        );
      }
      _radial(
        c,
        Offset(w * 0.5, h * 0.45),
        short * 0.32,
        const Color(0x2EFFFFFF),
      );
    case BlueSkinId.metro:
      c.drawRect(full, Paint()..color = const Color(0xFF1E0E3E));
      final tile = Paint()..color = const Color(0x0DFFFFFF);
      final ts = math.max(60.0, short / 6);
      for (var y = 0.0; y < h; y += ts) {
        for (var x = 0.0; x < w; x += ts) {
          if (((x / ts).floor() * 7 + (y / ts).floor() * 3) % 5 == 0) {
            c.drawRect(Rect.fromLTWH(x + 4, y + 4, ts - 8, ts - 8), tile);
          }
        }
      }
    case BlueSkinId.win11:
      c.drawRect(full, Paint()..color = page);
      c.save();
      final cx = w * 0.6, cy = h * 0.62, rr = short * 0.62;
      final petals = dark
          ? const <Color>[
              Color(0xB31846A8),
              Color(0x992D6FE0),
              Color(0x800E2E6E),
              Color(0x8C3B82F6),
            ]
          : const <Color>[
              Color(0x998AB4F8),
              Color(0x8C4C8DF6),
              Color(0x731E5BD6),
              Color(0x80B9D3FF),
            ];
      for (var i = 0; i < 6; i++) {
        c.save();
        c.translate(cx, cy);
        c.rotate(-0.9 + i * 0.52);
        c.drawOval(
          Rect.fromCenter(
            center: Offset(rr * 0.32, 0),
            width: rr * 0.95,
            height: rr * 0.34,
          ),
          Paint()
            ..color = petals[i % petals.length]
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
        );
        c.restore();
      }
      c.restore();
      c.drawRect(full, Paint()..color = page.withValues(alpha: 0.42));
    case BlueSkinId.glass:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, h),
            dark
                ? const <Color>[
                    Color(0xFF0B1530),
                    Color(0xFF151A3E),
                    Color(0xFF241240),
                  ]
                : const <Color>[
                    Color(0xFFA9D0F8),
                    Color(0xFFC8D6FA),
                    Color(0xFFD7C4F6),
                  ],
            const <double>[0, 0.5, 1],
          ),
      );
    case BlueSkinId.cyberpunk:
      c.drawRect(full, Paint()..color = const Color(0xFF070913));
      _radial(
        c,
        Offset(w * 0.5, -h * 0.05),
        short * 0.9,
        const Color(0x5A2A1F6E),
        sx: 1.6,
      );
      _radial(
        c,
        Offset(w * 0.95, h * 0.9),
        short * 0.5,
        const Color(0x33FF2A85),
      );
      final grid = Paint()
        ..color = const Color(0x0F00F0FF)
        ..strokeWidth = 1;
      for (var x = 0.0; x < w; x += 28) {
        c.drawLine(Offset(x, 0), Offset(x, h), grid);
      }
      for (var y = 0.0; y < h; y += 28) {
        c.drawLine(Offset(0, y), Offset(w, y), grid);
      }
    case BlueSkinId.classical:
      c.drawRect(full, Paint()..color = const Color(0xFFEFE6D2));
      _fibers(
        c,
        s,
        const Color(0x0F6B4E2E),
        (w * h / 2600).round().clamp(80, 700),
        7,
      );
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(w / 2, h * 0.45),
            math.max(w, h) * 0.75,
            const <Color>[Color(0x00000000), Color(0x2E6B4E2E)],
          ),
      );
      if (w > 520) {
        final g = Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x99B08D57)
          ..strokeWidth = 1;
        c.drawRect(full.deflate(7), g);
        c.drawRect(full.deflate(11), g..strokeWidth = 0.6);
      }
    case BlueSkinId.inkwash:
      c.drawRect(full, Paint()..color = const Color(0xFFF2EEE4));
      _fibers(
        c,
        s,
        const Color(0x0D1C1A18),
        (w * h / 2400).round().clamp(80, 700),
        11,
      );
      _radial(
        c,
        Offset(w * 0.84, h * 0.14),
        short * 0.085,
        const Color(0xD9C23B22),
      );
      c.drawCircle(
        Offset(w * 0.84, h * 0.14),
        short * 0.05,
        Paint()..color = const Color(0xE6C23B22),
      );
      _mountains(c, s, h * 0.66, h * 0.2, const Color(0x241C1A18), 3);
      _mountains(c, s, h * 0.78, h * 0.16, const Color(0x381C1A18), 5);
      _mountains(c, s, h * 0.9, h * 0.12, const Color(0x521C1A18), 9);
    case BlueSkinId.vaporwave:
      final hz = h * 0.62;
      c.drawRect(
        Rect.fromLTWH(0, 0, w, hz),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, hz),
            const <Color>[
              Color(0xFF12002A),
              Color(0xFF3B0F5C),
              Color(0xFF8E2A8C),
              Color(0xFFFF6AD5),
            ],
            const <double>[0, 0.38, 0.75, 1],
          ),
      );
      final sr = short * 0.24;
      final sun = Path()
        ..addOval(
          Rect.fromCircle(center: Offset(w / 2, hz - sr * 0.35), radius: sr),
        );
      final cut = Path();
      for (var i = 0; i < 6; i++) {
        final y = hz - sr * 0.35 + sr * (0.05 + i * 0.16);
        cut.addRect(Rect.fromLTWH(0, y, w, 2.0 + i * 1.6));
      }
      c.drawPath(
        Path.combine(PathOperation.difference, sun, cut),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, hz - sr * 1.35),
            Offset(0, hz + sr * 0.65),
            const <Color>[
              Color(0xFFFFE66D),
              Color(0xFFFF9A8B),
              Color(0xFFFF6AD5),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      c.drawRect(
        Rect.fromLTWH(0, hz, w, h - hz),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, hz),
            Offset(0, h),
            const <Color>[Color(0xFF2A0845), Color(0xFF0D0221)],
          ),
      );
      c.drawLine(
        Offset(0, hz),
        Offset(w, hz),
        Paint()
          ..color = const Color(0xFFFF71CE)
          ..strokeWidth = 2
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
    case BlueSkinId.terminal:
      c.drawRect(full, Paint()..color = const Color(0xFF020A03));
      _radial(
        c,
        Offset(w / 2, h / 2),
        math.max(w, h) * 0.7,
        const Color(0x2433FF66),
      );
    case BlueSkinId.gameboy:
      c.drawRect(full, Paint()..color = const Color(0xFF9BBC0F));
      final dot = Paint()
        ..color = const Color(0x120F380F)
        ..strokeWidth = 1;
      for (var x = 0.0; x < w; x += 3) {
        c.drawLine(Offset(x, 0), Offset(x, h), dot);
      }
      for (var y = 0.0; y < h; y += 3) {
        c.drawLine(Offset(0, y), Offset(w, y), dot);
      }
    case BlueSkinId.aurora:
      c.drawRect(full, Paint()..color = page);
  }
  if (!animated) paintSkinAmbient(c, s, skin, dark, 0.0);
}

void paintSkinAmbient(Canvas c, Size s, BlueSkin skin, bool dark, double t) {
  final w = s.width, h = s.height;
  if (w <= 0 || h <= 0) return;
  final short = math.min(w, h);
  const tau = math.pi * 2;
  switch (skin.id) {
    case BlueSkinId.winxp:
      for (var i = 0; i < 2; i++) {
        final x = ((t * (i + 1) + i * 0.45) % 1.0) * (w * 1.4) - w * 0.2;
        _radial(
          c,
          Offset(x, h * (0.08 + i * 0.14)),
          short * 0.12,
          const Color(0x8CFFFFFF),
          sx: 2.6,
          sy: 0.55,
        );
      }
    case BlueSkinId.win7:
      final x = (t * 2 % 1.0) * (w + 600) - 300;
      c.save();
      c.translate(x, 0);
      c.skew(-0.35, 0);
      c.drawRect(
        Rect.fromLTWH(0, 0, 180, h),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            const Offset(180, 0),
            const <Color>[
              Color(0x00FFFFFF),
              Color(0x14FFFFFF),
              Color(0x00FFFFFF),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      c.restore();
    case BlueSkinId.glass:
      final cols = dark
          ? const <Color>[
              Color(0x663B82F6),
              Color(0x598B5CF6),
              Color(0x4DEC4899),
            ]
          : const <Color>[
              Color(0x8C7DD3FC),
              Color(0x80C4B5FD),
              Color(0x73F9A8D4),
            ];
      for (var i = 0; i < 3; i++) {
        final a = t * tau * (i == 1 ? 2 : 1) + i * 2.1;
        final o = Offset(
          w * (0.5 + 0.34 * math.cos(a + i)),
          h * (0.45 + 0.3 * math.sin(a * (i == 2 ? 2 : 1) + i * 0.7)),
        );
        _radial(c, o, short * (0.42 + 0.06 * i), cols[i]);
      }
    case BlueSkinId.cyberpunk:
      _floorGrid(
        c,
        s,
        h * 0.72,
        t * 6 % 1.0,
        const Color(0xFFFF2A85),
        alpha: 0.32,
      );
      final sy = (t * 5 % 1.0) * (h + 160) - 80;
      c.drawRect(
        Rect.fromLTWH(0, sy - 60, w, 120),
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, sy - 60),
            Offset(0, sy + 60),
            const <Color>[
              Color(0x0000F0FF),
              Color(0x1400F0FF),
              Color(0x0000F0FF),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      final g = (t * 40).floor() % 11;
      if (g == 3 || g == 7) {
        final gy = h * ((t * 17) % 1.0);
        c.drawRect(
          Rect.fromLTWH(0, gy, w, 2),
          Paint()..color = const Color(0x40FF2A85),
        );
        c.drawRect(
          Rect.fromLTWH(w * 0.2, gy + 4, w * 0.4, 1),
          Paint()..color = const Color(0x5500F0FF),
        );
      }
    case BlueSkinId.inkwash:
      for (var i = 0; i < 2; i++) {
        final x =
            ((t * (i == 0 ? 1 : 2) + i * 0.5) % 1.0) * (w * 1.6) - w * 0.3;
        _radial(
          c,
          Offset(x, h * (0.72 + i * 0.1)),
          short * 0.28,
          const Color(0x8CF8F5EE),
          sx: 2.8,
          sy: 0.45,
        );
      }
    case BlueSkinId.vaporwave:
      _floorGrid(
        c,
        s,
        h * 0.62,
        t * 8 % 1.0,
        const Color(0xFF01CDFE),
        verticals: 18,
        rows: 12,
        alpha: 0.55,
      );
    case BlueSkinId.terminal:
      const col = 18.0;
      final cols = (w / col).ceil();
      final cell = Paint();
      for (var i = 0; i < cols; i++) {
        final seed = (i * 7919) % 97;
        final speed = 1 + seed % 3;
        final head = ((t * speed + seed / 97.0) % 1.3) * (h + 200) - 100;
        for (var k = 0; k < 12; k++) {
          final y = head - k * 13.0;
          if (y < -12 || y > h) continue;
          final a = k == 0 ? 0.42 : 0.26 * (1 - k / 12);
          final gw = 3.0 + ((seed + k * 13) % 5);
          cell.color =
              (k == 0 ? const Color(0xFFB8FFC8) : const Color(0xFF33FF66))
                  .withValues(alpha: a);
          c.drawRect(Rect.fromLTWH(i * col + 5, y, gw, 8), cell);
        }
      }
    default:
      break;
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.skin, this.dark, this.page, this.animated);
  final BlueSkin skin;
  final bool dark;
  final Color page;
  final bool animated;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSkinBackdrop(canvas, size, skin, dark, page, animated: animated);

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.skin.id != skin.id ||
      old.dark != dark ||
      old.page != page ||
      old.animated != animated;
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter(this.skin, this.dark, this.t);
  final BlueSkin skin;
  final bool dark;
  final double t;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSkinAmbient(canvas, size, skin, dark, t);

  @override
  bool shouldRepaint(covariant _AmbientPainter old) =>
      old.t != t || old.skin.id != skin.id || old.dark != dark;
}

class _ScanlinePainter extends CustomPainter {
  const _ScanlinePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (var y = 0.0; y < size.height; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant _ScanlinePainter old) => old.color != color;
}

class SkinScanlines extends StatelessWidget {
  const SkinScanlines({super.key, required this.skin});
  final BlueSkin skin;

  @override
  Widget build(BuildContext context) {
    final col = switch (skin.id) {
      BlueSkinId.terminal => const Color(0x14000000),
      BlueSkinId.cyberpunk => const Color(0x0A000000),
      _ => null,
    };
    if (col == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(painter: _ScanlinePainter(col), size: Size.infinite),
      ),
    );
  }
}

class SkinBackdrop extends StatefulWidget {
  const SkinBackdrop({
    super.key,
    required this.skin,
    required this.dark,
    required this.page,
    required this.animate,
    this.fps = 30,
  });

  final BlueSkin skin;
  final bool dark;
  final Color page;
  final bool animate;
  final int fps;

  @override
  State<SkinBackdrop> createState() => _SkinBackdropState();
}

class _SkinBackdropState extends State<SkinBackdrop>
    with SingleTickerProviderStateMixin {
  static const _period = Duration(seconds: 60);
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: _period,
  );

  bool get _live => widget.animate && widget.skin.ambient;

  @override
  void initState() {
    super.initState();
    if (_live) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant SkinBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_live && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!_live && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = _live;
    final steps = _period.inSeconds * widget.fps;
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        RepaintBoundary(
          child: CustomPaint(
            painter: _BackdropPainter(
              widget.skin,
              widget.dark,
              widget.page,
              live,
            ),
          ),
        ),
        if (live)
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (ctx, _) => CustomPaint(
                painter: _AmbientPainter(
                  widget.skin,
                  widget.dark,
                  (_ctrl.value * steps).floorToDouble() / steps,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThumbPainter extends CustomPainter {
  const _ThumbPainter(this.skin, this.dark);
  final BlueSkin skin;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final b = dark ? Brightness.dark : Brightness.light;
    final sf = skin.surfacesFor(skin.resolve(b));
    final page =
        sf?.page ?? (dark ? const Color(0xFF0F1420) : const Color(0xFFEFF3FA));
    final card = sf?.card ?? (dark ? const Color(0xFF1A2130) : _white);
    final fg = sf?.fg ?? (dark ? _white : const Color(0xFF0F172A));
    final dk = skin.resolve(b) == Brightness.dark;
    canvas.save();
    canvas.scale(0.5);
    final big = Size(size.width * 2, size.height * 2);
    paintSkinBackdrop(canvas, big, skin, dk, page, animated: false);
    canvas.restore();
    final w = size.width, h = size.height;
    final win = Rect.fromLTWH(w * 0.12, h * 0.14, w * 0.76, h * 0.58);
    final edge = SkinBorder(
      edge: skin.edge,
      radius: BorderRadius.circular(skin.r(10)),
      tone: sf?.line ?? skin.primary,
      side: skin.edge == SkinEdge.soft || skin.edge == SkinEdge.fluent
          ? BorderSide(color: fg.withValues(alpha: 0.1))
          : BorderSide.none,
    );
    canvas.drawPath(
      edge.getOuterPath(win),
      Paint()..color = card.withValues(alpha: 1),
    );
    edge.paint(canvas, win);
    if (skin.windows && skin.framed) {
      final bar = Rect.fromLTWH(win.left + 2, win.top + 2, win.width - 4, 9);
      canvas.drawRect(
        bar,
        Paint()
          ..shader = ui.Gradient.linear(
            bar.topLeft,
            bar.topRight,
            skin.gradPrimary,
          ),
      );
    }
    final pillR = Rect.fromLTWH(
      win.left + 8,
      win.bottom - 18,
      win.width * 0.42,
      9,
    );
    canvas.drawPath(
      RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(skin.r(99) > 20 ? 6 : skin.r(4)),
      ).getOuterPath(pillR),
      Paint()
        ..shader = ui.Gradient.linear(
          pillR.topLeft,
          pillR.topRight,
          skin.gradPrimary,
        ),
    );
    final orbC = Offset(win.right - 16, win.center.dy + 2);
    canvas.drawCircle(orbC, 8.5, Paint()..color = skin.gradRun.last);
    canvas.drawCircle(orbC, 3, Paint()..color = skin.onPrimary);
    final line = Paint()..color = fg.withValues(alpha: 0.28);
    canvas.drawRect(
      Rect.fromLTWH(win.left + 8, win.top + 17, win.width * 0.38, 3),
      line,
    );
    canvas.drawRect(
      Rect.fromLTWH(win.left + 8, win.top + 24, win.width * 0.26, 3),
      line,
    );
    final dock = Rect.fromLTWH(w * 0.2, h * 0.8, w * 0.6, 8);
    canvas.drawPath(
      RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(skin.r(99) > 20 ? 4 : 0),
      ).getOuterPath(dock),
      Paint()..color = card.withValues(alpha: 0.92),
    );
    canvas.drawRect(
      Rect.fromLTWH(dock.left + 4, dock.top + 2, dock.width * 0.16, 4),
      Paint()..color = skin.primaryFor(dk),
    );
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter old) =>
      old.skin.id != skin.id || old.dark != dark;
}

class SkinThumb extends StatelessWidget {
  const SkinThumb({super.key, required this.skin, required this.dark});
  final BlueSkin skin;
  final bool dark;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: _ThumbPainter(skin, dark), size: Size.infinite),
  );
}

Color skinOrbInk(BlueSkin skin, {required bool running, required bool busy}) =>
    switch (skin.id) {
      BlueSkinId.win98 => running ? _white : _black,
      BlueSkinId.dos => running ? _black : _white,
      BlueSkinId.terminal =>
        running ? const Color(0xFF001A08) : const Color(0xFF33FF66),
      BlueSkinId.gameboy => const Color(0xFF9BBC0F),
      BlueSkinId.win11 => running ? skin.onPrimary : skin.primary,
      BlueSkinId.classical =>
        running ? const Color(0xFF4A3410) : const Color(0xFF7A6A50),
      BlueSkinId.inkwash =>
        running ? const Color(0xFFF6F2E8) : const Color(0xFFC23B22),
      BlueSkinId.cyberpunk =>
        busy
            ? const Color(0xFFFCEE0A)
            : (running ? const Color(0xFF00F0FF) : const Color(0xFF8C9BC8)),
      BlueSkinId.vaporwave =>
        running ? const Color(0xFF2A0A3A) : const Color(0xFFFFF0FB),
      _ => _white,
    };

class SkinOrbPainter extends CustomPainter {
  const SkinOrbPainter({
    required this.skin,
    required this.phase,
    required this.morph,
    required this.running,
    required this.busy,
  });

  final BlueSkin skin;
  final double phase;
  final double morph;
  final bool running;
  final bool busy;

  static bool handles(BlueSkinId id) =>
      id != BlueSkinId.aurora && id != BlueSkinId.glass;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    switch (skin.id) {
      case BlueSkinId.win98:
        _win98(canvas, c, r);
      case BlueSkinId.dos:
        _dos(canvas, c, r);
      case BlueSkinId.terminal:
        _terminal(canvas, c, r);
      case BlueSkinId.gameboy:
        _gameboy(canvas, c, r);
      case BlueSkinId.winxp || BlueSkinId.win7 || BlueSkinId.vaporwave:
        _glossy(canvas, c, r);
      case BlueSkinId.metro:
        _metro(canvas, c, r);
      case BlueSkinId.win11:
        _fluent(canvas, c, r);
      case BlueSkinId.cyberpunk:
        _neon(canvas, c, r);
      case BlueSkinId.classical:
        _wax(canvas, c, r);
      case BlueSkinId.inkwash:
        _seal(canvas, c, r);
      case BlueSkinId.aurora || BlueSkinId.glass:
        break;
    }
  }

  Paint _fill(Color col) => Paint()..color = col;

  void _win98(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.56, height: r * 1.56);
    final border = SkinBorder(
      edge: SkinEdge.bevel,
      role: SkinRole.button,
      pressed: running,
    );
    if (running) {
      c.drawRect(
        face.deflate(2),
        Paint()
          ..shader = ui.Gradient.linear(
            face.topLeft,
            face.bottomRight,
            skin.gradPrimary,
          ),
      );
    } else {
      c.drawRect(face, _fill(const Color(0xFFC0C0C0)));
    }
    border.paint(c, face);
    final led = Rect.fromLTWH(face.right - 13, face.bottom - 13, 7, 7);
    final blink = (phase * 8).floor().isEven;
    final ledCol = busy
        ? (blink ? const Color(0xFFFFFF00) : const Color(0xFF808000))
        : (running ? const Color(0xFF00FF00) : const Color(0xFF404040));
    c.drawRect(led, _fill(ledCol));
    const SkinBorder(
      edge: SkinEdge.bevel,
      role: SkinRole.input,
    ).paint(c, led.inflate(1));
  }

  void _dos(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.6, height: r * 1.3);
    c.drawRect(face.shift(const Offset(6, 6)), _fill(_black));
    c.drawRect(
      face,
      _fill(running ? const Color(0xFF00AAAA) : const Color(0xFF0000AA)),
    );
    final blink = (phase * 6).floor().isEven;
    final line = busy
        ? (blink ? const Color(0xFFFFFF55) : const Color(0xFF0000AA))
        : (running ? _black : const Color(0xFF55FFFF));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = line;
    c.drawRect(face.deflate(3), p);
    c.drawRect(face.deflate(6), p);
  }

  void _terminal(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.6, height: r * 1.6);
    const g = Color(0xFF33FF66);
    if (running) {
      c.drawRect(
        face,
        _fill(g.withValues(alpha: 0.35))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      c.drawRect(face, _fill(g));
    } else {
      c.drawRect(face, _fill(const Color(0xFF000000)));
    }
    final blink = (phase * 10).floor().isEven;
    c.drawRect(
      face.deflate(0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = busy
            ? (blink ? const Color(0xFFFFB000) : g.withValues(alpha: 0.3))
            : g,
    );
    const SkinBorder(
      edge: SkinEdge.crt,
      tone: g,
      side: BorderSide.none,
    )._ticks(c, face.inflate(4), g);
    if (!running && blink) {
      c.drawRect(
        Rect.fromLTWH(face.right - 12, face.bottom - 8, 7, 3),
        _fill(g),
      );
    }
  }

  void _gameboy(Canvas c, Offset o, double r) {
    const px = 4.0;
    final rad = r * 0.8;
    final n = (rad / px).floor();
    final body = running
        ? (busy && (phase * 8).floor().isEven
              ? const Color(0xFF306230)
              : const Color(0xFF9A2257))
        : const Color(0xFF306230);
    final edge = Paint()..color = const Color(0xFF0F380F);
    final fill = Paint()..color = body;
    final hi = Paint()
      ..color = running ? const Color(0xFFD9779F) : const Color(0xFF8BAC0F);
    for (var y = -n; y <= n; y++) {
      for (var x = -n; x <= n; x++) {
        final d = math.sqrt((x + 0.5) * (x + 0.5) + (y + 0.5) * (y + 0.5));
        if (d > n + 0.2) continue;
        final rect = Rect.fromLTWH(o.dx + x * px, o.dy + y * px, px, px);
        if (d > n - 0.8) {
          c.drawRect(rect, edge);
        } else if (x < -n * 0.2 &&
            y < -n * 0.2 &&
            d > n * 0.45 &&
            d < n * 0.75) {
          c.drawRect(rect, hi);
        } else {
          c.drawRect(rect, fill);
        }
      }
    }
  }

  void _glossy(Canvas c, Offset o, double r) {
    final rad = r * 0.8;
    final (List<Color> body, Color aura) = switch (skin.id) {
      BlueSkinId.winxp =>
        busy
            ? (
                const <Color>[Color(0xFFFFC85A), Color(0xFFD9760B)],
                const Color(0xFFF6A623),
              )
            : (running
                  ? (
                      const <Color>[Color(0xFF7FD86A), Color(0xFF2E8B22)],
                      const Color(0xFF5BC04A),
                    )
                  : (
                      const <Color>[Color(0xFF6FAEFA), Color(0xFF0E52D8)],
                      const Color(0xFF3C8CF7),
                    )),
      BlueSkinId.win7 =>
        busy
            ? (
                const <Color>[Color(0xFFFFD27A), Color(0xFF8A4B00)],
                const Color(0xFFFFB238),
              )
            : (running
                  ? (
                      const <Color>[Color(0xFF7FE3FF), Color(0xFF0A3C7A)],
                      const Color(0xFF4FD1FF),
                    )
                  : (
                      const <Color>[Color(0xFF5C8FC4), Color(0xFF0A2A52)],
                      const Color(0xFF2B6CB0),
                    )),
      _ =>
        busy
            ? (
                const <Color>[Color(0xFF8EF7FF), Color(0xFF01CDFE)],
                const Color(0xFF01CDFE),
              )
            : (running
                  ? (
                      const <Color>[Color(0xFFFFE66D), Color(0xFFFF6AD5)],
                      const Color(0xFFFF71CE),
                    )
                  : (
                      const <Color>[Color(0xFF8E6FB8), Color(0xFF4A2A6E)],
                      const Color(0xFFB967FF),
                    )),
    };
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 2 * (busy ? 6 : 2));
    if (running || busy) {
      c.drawCircle(
        o,
        rad * (1.08 + 0.06 * pulse),
        _fill(aura.withValues(alpha: 0.35 + 0.2 * pulse))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
      final wp = (phase * 2) % 1.0;
      c.drawCircle(
        o,
        rad * (1.0 + wp * 0.32),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2 * (1 - wp)
          ..color = aura.withValues(alpha: (1 - wp) * 0.5),
      );
    }
    final ball = Rect.fromCircle(center: o, radius: rad);
    if (skin.id == BlueSkinId.vaporwave) {
      final sun = Path()..addOval(ball);
      final cut = Path();
      for (var i = 0; i < 4; i++) {
        cut.addRect(
          Rect.fromLTWH(
            ball.left,
            o.dy + rad * (0.12 + i * 0.22),
            ball.width,
            1.6 + i * 1.3,
          ),
        );
      }
      c.drawPath(
        Path.combine(PathOperation.difference, sun, cut),
        Paint()
          ..shader = ui.Gradient.linear(
            ball.topCenter,
            ball.bottomCenter,
            body,
          ),
      );
      return;
    }
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.radial(
          o + Offset(-rad * 0.25, -rad * 0.35),
          rad * 1.35,
          body,
        ),
    );
    c.drawCircle(
      o,
      rad - 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = body.last.withValues(alpha: 0.9),
    );
    final hl = Rect.fromCenter(
      center: o + Offset(0, -rad * 0.42),
      width: rad * 1.3,
      height: rad * 0.9,
    );
    c.drawOval(
      hl,
      Paint()
        ..shader = ui.Gradient.linear(
          hl.topCenter,
          hl.bottomCenter,
          const <Color>[Color(0xD9FFFFFF), Color(0x14FFFFFF)],
        ),
    );
    if (skin.id == BlueSkinId.win7) {
      c.drawCircle(
        o + Offset(0, rad * 0.45),
        rad * 0.42,
        _fill(aura.withValues(alpha: 0.35))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
  }

  void _metro(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.62, height: r * 1.62);
    final col = busy
        ? const Color(0xFFDA532C)
        : (running ? const Color(0xFF00ABA9) : const Color(0xFF3A2766));
    c.drawRect(face, _fill(col));
    if (busy) {
      for (var i = 0; i < 5; i++) {
        var p = (phase * 3 - i * 0.07) % 1.0;
        if (p < 0) p += 1;
        final e = p < 0.5 ? 2 * p * p : 1 - math.pow(-2 * p + 2, 2) / 2;
        final a = -math.pi / 2 + e * math.pi * 2;
        c.drawCircle(
          o + Offset(math.cos(a), math.sin(a)) * (r * 0.62),
          2.4,
          _fill(_white),
        );
      }
    } else if (running) {
      final x = (phase * 4 % 1.0) * (face.width + 30) - 30;
      c.save();
      c.clipRect(face);
      c.drawRect(
        Rect.fromLTWH(face.left + x, face.bottom - 4, 30, 2.5),
        _fill(_white.withValues(alpha: 0.85)),
      );
      c.restore();
    }
  }

  void _fluent(Canvas c, Offset o, double r) {
    final rad = r * 0.72;
    final dkCol = skin.primary;
    if (running) {
      c.drawCircle(o, rad, _fill(dkCol));
    } else {
      c.drawCircle(o, rad, _fill(const Color(0x14808080)));
      c.drawCircle(
        o,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = const Color(0x33808080),
      );
    }
    if (busy) {
      final start = phase * math.pi * 2 * 6;
      final sweep =
          math.pi *
          (0.25 + 0.6 * (0.5 + 0.5 * math.sin(phase * math.pi * 2 * 3)));
      c.drawArc(
        Rect.fromCircle(center: o, radius: rad + 6),
        start,
        sweep,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = dkCol,
      );
    }
  }

  void _neon(Canvas c, Offset o, double r) {
    final col = busy
        ? const Color(0xFFFCEE0A)
        : (running ? const Color(0xFF00F0FF) : const Color(0xFF3A4A7A));
    const mag = Color(0xFFFF2A85);
    final flick = running || busy
        ? 1.0
        : (0.75 + 0.25 * math.sin(phase * math.pi * 2 * 9).abs());
    final rot = phase * math.pi * 2 * (busy ? 6 : 1.5);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = col.withValues(alpha: 0.9 * flick);
    final glow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = col.withValues(alpha: 0.35 * flick)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final outer = Rect.fromCircle(center: o, radius: r * 0.9);
    for (var i = 0; i < 10; i++) {
      final a = rot + i * math.pi * 2 / 10;
      c.drawArc(outer, a, 0.42, false, glow);
      c.drawArc(outer, a, 0.42, false, ring);
    }
    c.drawArc(
      Rect.fromCircle(center: o, radius: r * 0.74),
      -rot * 1.4,
      math.pi * 1.2,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = mag.withValues(alpha: running ? 0.9 : 0.45),
    );
    c.drawCircle(o, r * 0.62, _fill(const Color(0xFF0B1020)));
    c.drawCircle(
      o,
      r * 0.62,
      Paint()
        ..shader = ui.Gradient.radial(o, r * 0.62, <Color>[
          col.withValues(alpha: running ? 0.34 : 0.12),
          col.withValues(alpha: 0.0),
        ]),
    );
    c.drawCircle(
      o,
      r * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = col.withValues(alpha: 0.8 * flick),
    );
  }

  Path _scallop(Offset o, double rad, double amp, int lobes) {
    final path = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final rr = rad * (1 + amp * math.cos(lobes * a));
      final pt = o + Offset(math.cos(a), math.sin(a)) * rr;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    return path..close();
  }

  void _wax(Canvas c, Offset o, double r) {
    final rad = r * 0.78;
    final body = _scallop(o, rad, 0.05, 14);
    c.drawPath(
      body.shift(const Offset(0, 2.5)),
      _fill(const Color(0x40402A10))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    final cols = running || busy
        ? const <Color>[Color(0xFFF1D58E), Color(0xFFC79A45), Color(0xFF7A5A22)]
        : const <Color>[
            Color(0xFFEDE3CD),
            Color(0xFFC9B795),
            Color(0xFF9C8A68),
          ];
    c.drawPath(
      body,
      Paint()
        ..shader = ui.Gradient.radial(
          o + Offset(-rad * 0.3, -rad * 0.35),
          rad * 1.5,
          cols,
          const <double>[0, 0.55, 1],
        ),
    );
    final ringP = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..color = cols.last.withValues(alpha: 0.75);
    if (busy) {
      final rot = phase * math.pi * 2 * 4;
      for (var i = 0; i < 12; i++) {
        c.drawArc(
          Rect.fromCircle(center: o, radius: rad * 0.7),
          rot + i * math.pi / 6,
          0.3,
          false,
          ringP,
        );
      }
    } else {
      c.drawCircle(o, rad * 0.7, ringP);
    }
    c.drawArc(
      Rect.fromCircle(center: o, radius: rad * 0.7 - 1.5),
      math.pi * 1.1,
      math.pi * 0.7,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x99FFF6DC),
    );
  }

  void _seal(Canvas c, Offset o, double r) {
    const red = Color(0xFFC23B22);
    final side = r * 1.4;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(-0.06);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: side,
      height: side,
    );
    final path = const RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(9)),
    ).getOuterPath(rect);
    if (busy) {
      final wp = (phase * 3) % 1.0;
      c.drawCircle(
        Offset.zero,
        side * (0.55 + wp * 0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * (1 - wp)
          ..color = const Color(0xFF1C1A18).withValues(alpha: 0.35 * (1 - wp))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    if (running) {
      c.drawPath(
        path,
        _fill(red.withValues(alpha: 0.35))
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      c.drawPath(path, _fill(red));
      c.drawPath(
        const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(Radius.circular(6)),
        ).getOuterPath(rect.deflate(5)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0xCCF6F2E8),
      );
    } else {
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..color = red.withValues(alpha: 0.85),
      );
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5
          ..color = red.withValues(alpha: 0.12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
    }
    c.restore();
  }

  @override
  bool shouldRepaint(covariant SkinOrbPainter old) =>
      old.phase != phase ||
      old.morph != morph ||
      old.running != running ||
      old.busy != busy ||
      old.skin.id != skin.id;
}

class SkinVeil extends StatefulWidget {
  const SkinVeil({super.key, required this.color, required this.token});
  final Color color;
  final Object token;

  @override
  State<SkinVeil> createState() => _SkinVeilState();
}

class _SkinVeilState extends State<SkinVeil>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );

  @override
  void didUpdateWidget(covariant SkinVeil oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.token != widget.token) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _ctrl.forward(from: 0);
      });
      _ctrl.value = 0;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _ctrl,
      builder: (ctx, _) {
        final v = Curves.easeOutCubic.transform(_ctrl.value);
        if (v >= 0.999) return const SizedBox.shrink();
        return ColoredBox(
          color: widget.color.withValues(alpha: (1 - v) * 0.85),
        );
      },
    ),
  );
}
