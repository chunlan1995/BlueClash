import 'dart:collection';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'blue_skin.dart';

const _white = Color(0xFFFFFFFF);
const _black = Color(0xFF000000);

final Paint _sharedFill = Paint();
final Paint _sharedStroke = Paint()..style = PaintingStyle.stroke;
final Path _sharedPath = Path();

final class _PictureLruCache {
  _PictureLruCache(this.capacity);
  final int capacity;
  final LinkedHashMap<Object, ui.Picture> _entries =
      LinkedHashMap<Object, ui.Picture>();

  ui.Picture obtain(Object key, ui.Picture Function() build) {
    final existing = _entries.remove(key);
    if (existing != null) {
      _entries[key] = existing;
      return existing;
    }
    final next = build();
    _entries[key] = next;
    if (_entries.length > capacity) {
      final oldestKey = _entries.keys.first;
      final evicted = _entries.remove(oldestKey);
      evicted?.dispose();
    }
    return next;
  }
}

final _backdropPictureCache = _PictureLruCache(6);
final _thumbPictureCache = _PictureLruCache(80);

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
    final p = Paint()
      ..strokeWidth = 1
      ..isAntiAlias = false;
    final hiO = sunken ? const Color(0xFF808080) : _white;
    final loO = sunken ? _white : _black;
    final hiI = sunken ? const Color(0xFF404040) : const Color(0xFFDFDFDF);
    final loI = sunken ? const Color(0xFFDFDFDF) : const Color(0xFF808080);
    p.color = hiO;
    c.drawLine(Offset(l, b), Offset(l, t), p);
    c.drawLine(Offset(l, t), Offset(rt, t), p);
    p.color = loO;
    c.drawLine(Offset(rt, t), Offset(rt, b), p);
    c.drawLine(Offset(rt, b), Offset(l, b), p);
    p.color = hiI;
    c.drawLine(Offset(l + 1, b - 1), Offset(l + 1, t + 1), p);
    c.drawLine(Offset(l + 1, t + 1), Offset(rt - 1, t + 1), p);
    p.color = loI;
    c.drawLine(Offset(rt - 1, t + 1), Offset(rt - 1, b - 1), p);
    c.drawLine(Offset(rt - 1, b - 1), Offset(l + 1, b - 1), p);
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
              ..strokeWidth = 3.6
              ..color = col.withValues(alpha: 0.22),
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
            ..color = col.withValues(alpha: col.a * 0.32),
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
      case SkinEdge.platinum:
        final l = rect.left + 0.5, t = rect.top + 0.5;
        final rt = rect.right - 0.5, b = rect.bottom - 0.5;
        final outerCol = side.style == BorderStyle.none
            ? const Color(0xFF262626)
            : side.color;
        canvas.drawPath(
          getOuterPath(rect.deflate(0.5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = outerCol,
        );
        if (rect.width > 6 && rect.height > 6) {
          final sunken = pressed || role == SkinRole.input;
          final hi = sunken ? const Color(0xFF9E9E9E) : _white;
          final lo = sunken ? _white : const Color(0xFFADADAD);
          _line(canvas, Offset(l + 1, b - 1), Offset(l + 1, t + 1), hi);
          _line(canvas, Offset(l + 1, t + 1), Offset(rt - 1, t + 1), hi);
          _line(canvas, Offset(rt - 1, t + 1), Offset(rt - 1, b - 1), lo);
          _line(canvas, Offset(rt - 1, b - 1), Offset(l + 1, b - 1), lo);
        }
      case SkinEdge.gel:
        final col = side.style == BorderStyle.none ? tone : side.color;
        if (role == SkinRole.button ||
            role == SkinRole.solid ||
            role == SkinRole.card) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect));
          final h = role == SkinRole.card
              ? math.min(rect.height * 0.35, 36.0)
              : rect.height * 0.48;
          canvas.drawRect(
            Rect.fromLTWH(rect.left + 2, rect.top + 1, rect.width - 4, h),
            Paint()
              ..shader = ui.Gradient.linear(
                Offset(rect.left, rect.top + 1),
                Offset(rect.left, rect.top + 1 + h),
                <Color>[
                  _white.withValues(
                    alpha: pressed
                        ? 0.22
                        : (role == SkinRole.card ? 0.55 : 0.78),
                  ),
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
            ..color = col,
        );
      case SkinEdge.sheen:
        if (role == SkinRole.card || role == SkinRole.solid) {
          canvas.save();
          canvas.clipPath(getOuterPath(rect));
          final sh = math.min(rect.height * 0.55, 72.0);
          canvas.drawPath(
            Path()
              ..moveTo(rect.left, rect.top)
              ..lineTo(rect.right, rect.top)
              ..lineTo(rect.right, rect.top + sh * 0.42)
              ..lineTo(rect.left, rect.top + sh)
              ..close(),
            Paint()
              ..shader = ui.Gradient.linear(
                rect.topLeft,
                Offset(rect.left, rect.top + sh),
                const <Color>[Color(0x38FFFFFF), Color(0x05FFFFFF)],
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
                ? tone.withValues(alpha: 0.55)
                : side.color,
        );
        if (radius != BorderRadius.zero && rect.shortestSide > 16) {
          canvas.drawPath(
            RoundedSuperellipseBorder(
              borderRadius: _shrink(radius, 1),
            ).getOuterPath(rect.deflate(1.5)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8
              ..color = const Color(0x38D4F8FF),
          );
        }
      case SkinEdge.rivet:
        final col = side.style == BorderStyle.none ? tone : side.color;
        canvas.drawPath(
          getOuterPath(rect.deflate(0.6)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = role == SkinRole.card ? 1.4 : 1.0
            ..color = col.withValues(alpha: 0.9),
        );
        if (role == SkinRole.card && rect.shortestSide > 52) {
          canvas.drawPath(
            RoundedSuperellipseBorder(
              borderRadius: _shrink(radius, 3.5),
            ).getOuterPath(rect.deflate(3.8)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.7
              ..color = col.withValues(alpha: 0.45),
          );
          final d = 5.5 + radius.topLeft.x * 0.25;
          final brass = Paint()..color = const Color(0xFFE5B15C);
          final rim = Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.8
            ..color = const Color(0xFF4A2B12);
          for (final o in <Offset>[
            Offset(rect.left + d, rect.top + d),
            Offset(rect.right - d, rect.top + d),
            Offset(rect.left + d, rect.bottom - d),
            Offset(rect.right - d, rect.bottom - d),
          ]) {
            canvas.drawCircle(o, 2.3, brass);
            canvas.drawCircle(o, 2.3, rim);
          }
        }
      case SkinEdge.draft:
        final col = side.style == BorderStyle.none ? tone : side.color;
        final def = rect.deflate(0.5);
        canvas.drawRect(
          def,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = role == SkinRole.card ? 1.2 : 0.9
            ..color = col,
        );
        if (role == SkinRole.card && rect.shortestSide > 44) {
          final reg = Paint()
            ..color = _white.withValues(alpha: 0.85)
            ..strokeWidth = 1;
          const arm = 4.0;
          for (final pt in <Offset>[
            def.topLeft,
            def.topRight,
            def.bottomLeft,
            def.bottomRight,
          ]) {
            canvas.drawLine(
              Offset(pt.dx - arm, pt.dy),
              Offset(pt.dx + arm, pt.dy),
              reg,
            );
            canvas.drawLine(
              Offset(pt.dx, pt.dy - arm),
              Offset(pt.dx, pt.dy + arm),
              reg,
            );
          }
        }
      case SkinEdge.mono:
        final col = side.style == BorderStyle.none
            ? const Color(0xFF141414)
            : side.color;
        canvas.drawPath(
          getOuterPath(rect.deflate(0.75)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = role == SkinRole.card || role == SkinRole.solid
                ? 1.5
                : 1.1
            ..color = col,
        );
        if (role == SkinRole.solid && rect.shortestSide > 20) {
          canvas.drawPath(
            RoundedSuperellipseBorder(
              borderRadius: _shrink(radius, 2.5),
            ).getOuterPath(rect.deflate(3)),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 0.8
              ..color = const Color(0xCCF7F6F2),
          );
        }
      case SkinEdge.petal:
        final col = side.style == BorderStyle.none ? tone : side.color;
        canvas.drawPath(
          getOuterPath(rect.deflate(0.5)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = col,
        );
        if (role == SkinRole.card && rect.shortestSide > 56) {
          final o = Offset(
            rect.right - radius.topRight.x * 0.45 - 8,
            rect.top + 6,
          );
          _diamond(
            canvas,
            o,
            2.4,
            Paint()..color = col.withValues(alpha: math.min(1.0, col.a * 1.5)),
          );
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
  _sharedFill
    ..color = _white
    ..shader = ui.Gradient.radial(Offset.zero, r, <Color>[
      col,
      col.withValues(alpha: 0),
    ]);
  c.drawCircle(Offset.zero, r, _sharedFill);
  _sharedFill.shader = null;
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
  _sharedStroke
    ..shader = null
    ..strokeWidth = 1
    ..color = col.withValues(alpha: alpha * 0.8);
  for (var i = -verticals; i <= verticals; i++) {
    final x = w / 2 + i * (w / verticals) * 1.6;
    c.drawLine(vp, Offset(x, h), _sharedStroke);
  }
  for (var i = 0; i < rows; i++) {
    final z = ((i + phase * rows) % rows) / rows;
    final y = horizon + (h - horizon) * math.pow(z, 2.1);
    _sharedStroke.color = col.withValues(alpha: alpha * (0.15 + 0.85 * z));
    c.drawLine(Offset(0, y), Offset(w, y), _sharedStroke);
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
        ..strokeCap = StrokeCap.round;
      for (final (k, col, sw) in <(double, Color, double)>[
        (0.0, const Color(0x1E9FE8FF), 88),
        (0.14, const Color(0x1AFFFFFF), 52),
        (0.3, const Color(0x166CF0C2), 70),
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
      final cx = w * 0.6, cy = h * 0.62, rr = short * 0.62;
      final petals = dark
          ? const <Color>[
              Color(0x991846A8),
              Color(0x882D6FE0),
              Color(0x700E2E6E),
              Color(0x7A3B82F6),
            ]
          : const <Color>[
              Color(0x888AB4F8),
              Color(0x7A4C8DF6),
              Color(0x661E5BD6),
              Color(0x70B9D3FF),
            ];
      for (var i = 0; i < 6; i++) {
        final a = -0.9 + i * 0.52;
        _radial(
          c,
          Offset(cx + math.cos(a) * rr * 0.3, cy + math.sin(a) * rr * 0.3),
          rr * 0.52,
          petals[i % petals.length],
          sx: 1.5,
          sy: 0.65,
        );
      }
      c.drawRect(full, Paint()..color = page.withValues(alpha: 0.36));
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
          ..color = const Color(0x66FF71CE)
          ..strokeWidth = 6,
      );
      c.drawLine(
        Offset(0, hz),
        Offset(w, hz),
        Paint()
          ..color = const Color(0xFFFF71CE)
          ..strokeWidth = 2,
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
        ..color = const Color(0x160F380F)
        ..strokeWidth = 1;
      for (var x = 0.0; x < w; x += 6) {
        c.drawLine(Offset(x, 0), Offset(x, h), dot);
      }
      for (var y = 0.0; y < h; y += 6) {
        c.drawLine(Offset(0, y), Offset(w, y), dot);
      }
    case BlueSkinId.win95:
      c.drawRect(full, Paint()..color = const Color(0xFF008080));
      final dither = Paint()
        ..color = const Color(0x10003838)
        ..strokeWidth = 1;
      for (var y = 0.0; y < h; y += 6) {
        c.drawLine(Offset(0, y), Offset(w, y), dither);
      }
    case BlueSkinId.vista:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w * 0.4, h),
            const <Color>[
              Color(0xFF041016),
              Color(0xFF0B2933),
              Color(0xFF071B24),
            ],
            const <double>[0, 0.52, 1],
          ),
      );
      final aur = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (final (k, col, sw) in <(double, Color, double)>[
        (0.0, const Color(0x2E28B8A0), 96),
        (0.16, const Color(0x245CE1E6), 60),
        (0.32, const Color(0x1C64DF6E), 76),
      ]) {
        c.drawPath(
          Path()
            ..moveTo(-w * 0.1, h * (0.78 - k))
            ..cubicTo(
              w * 0.28,
              h * (0.36 - k),
              w * 0.64,
              h * (0.96 - k),
              w * 1.12,
              h * (0.38 - k),
            ),
          aur
            ..color = col
            ..strokeWidth = sw,
        );
      }
      _radial(
        c,
        Offset(w * 0.68, h * 0.28),
        short * 0.36,
        const Color(0x245CE1E6),
      );
    case BlueSkinId.win10:
      c.drawRect(full, Paint()..color = page);
      final beamCol = dark ? const Color(0x260078D7) : const Color(0x1C0078D7);
      c.save();
      c.translate(w * 0.72, h * 0.48);
      for (final ang in <double>[-0.42, 0.38]) {
        c.save();
        c.rotate(ang);
        c.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: w * 1.3,
            height: short * 0.24,
          ),
          Paint()
            ..shader = ui.Gradient.linear(
              Offset(-w * 0.65, 0),
              Offset(w * 0.65, 0),
              <Color>[
                beamCol.withValues(alpha: 0),
                beamCol,
                beamCol.withValues(alpha: 0),
              ],
              const <double>[0, 0.55, 1],
            ),
        );
        c.restore();
      }
      c.restore();
    case BlueSkinId.platinum:
      c.drawRect(full, Paint()..color = const Color(0xFF6688BB));
      final stripe = Paint()
        ..color = const Color(0x14FFFFFF)
        ..strokeWidth = 1;
      for (var y = 0.0; y < h; y += 3) {
        c.drawLine(Offset(0, y), Offset(w, y), stripe);
      }
    case BlueSkinId.aqua:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, h),
            const <Color>[
              Color(0xFFD6E6FA),
              Color(0xFFEAF2FC),
              Color(0xFFD0E3FB),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      final pin = Paint()
        ..color = const Color(0x4DFFFFFF)
        ..strokeWidth = 1;
      for (var y = 0.0; y < h; y += 4) {
        c.drawLine(Offset(0, y), Offset(w, y), pin);
      }
      for (final (dy, col) in <(double, Color)>[
        (0.45, const Color(0x220A6CFF)),
        (0.68, const Color(0x1C38A8FF)),
      ]) {
        c.drawPath(
          Path()
            ..moveTo(0, h * dy)
            ..cubicTo(
              w * 0.35,
              h * (dy - 0.14),
              w * 0.65,
              h * (dy + 0.14),
              w,
              h * (dy - 0.06),
            )
            ..lineTo(w, h)
            ..lineTo(0, h)
            ..close(),
          Paint()..color = col,
        );
      }
    case BlueSkinId.material:
      c.drawRect(full, Paint()..color = page);
      final blobs = dark
          ? const <(double, double, Color)>[
              (0.18, 0.16, Color(0x2E6750A4)),
              (0.84, 0.24, Color(0x247D5260)),
              (0.55, 0.85, Color(0x264F378B)),
            ]
          : const <(double, double, Color)>[
              (0.18, 0.16, Color(0x5CEADDFF)),
              (0.84, 0.24, Color(0x4AFFD8E4)),
              (0.55, 0.85, Color(0x4DE8DEF8)),
            ];
      for (final (fx, fy, col) in blobs) {
        _radial(c, Offset(w * fx, h * fy), short * 0.48, col);
      }
    case BlueSkinId.steampunk:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(w * 0.5, h * 0.4),
            math.max(w, h) * 0.85,
            const <Color>[Color(0xFF2B1D13), Color(0xFF140C07)],
          ),
      );
      _fibers(
        c,
        s,
        const Color(0x14D4953B),
        (w * h / 3200).round().clamp(60, 500),
        19,
      );
      final gearP = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0x1CD4953B);
      for (final (gx, gy, gr) in <(double, double, double)>[
        (w * 0.12, h * 0.18, short * 0.22),
        (w * 0.88, h * 0.78, short * 0.28),
      ]) {
        c.drawCircle(Offset(gx, gy), gr, gearP);
        c.drawCircle(Offset(gx, gy), gr * 0.68, gearP);
      }
    case BlueSkinId.blueprint:
      c.drawRect(full, Paint()..color = const Color(0xFF0A3D7A));
      final minor = Paint()
        ..color = const Color(0x1ACBE4FF)
        ..strokeWidth = 0.8;
      final major = Paint()
        ..color = const Color(0x36FFFFFF)
        ..strokeWidth = 1;
      for (var i = 0; i * 16.0 < w; i++) {
        final x = i * 16.0;
        c.drawLine(Offset(x, 0), Offset(x, h), i % 5 == 0 ? major : minor);
      }
      for (var j = 0; j * 16.0 < h; j++) {
        final y = j * 16.0;
        c.drawLine(Offset(0, y), Offset(w, y), j % 5 == 0 ? major : minor);
      }
    case BlueSkinId.sakura:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w * 0.3, h),
            dark
                ? const <Color>[
                    Color(0xFF1F1219),
                    Color(0xFF180E14),
                    Color(0xFF26141F),
                  ]
                : const <Color>[
                    Color(0xFFFFEBF1),
                    Color(0xFFFFF5F8),
                    Color(0xFFFCE2EB),
                  ],
            const <double>[0, 0.55, 1],
          ),
      );
      _radial(
        c,
        Offset(w * 0.82, h * 0.16),
        short * 0.42,
        dark ? const Color(0x2EFF8EB3) : const Color(0x4DF9A8C4),
      );
    case BlueSkinId.eink:
      c.drawRect(full, Paint()..color = const Color(0xFFF2F0EA));
      _fibers(
        c,
        s,
        const Color(0x0A111111),
        (w * h / 3600).round().clamp(50, 420),
        29,
      );
    case BlueSkinId.cinnamoroll:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            dark
                ? const <Color>[
                    Color(0xFF101C2B),
                    Color(0xFF16263A),
                    Color(0xFF1B2E45),
                  ]
                : const <Color>[
                    Color(0xFFCDEAFF),
                    Color(0xFFE7F5FF),
                    Color(0xFFF8FCFF),
                  ],
            const <double>[0, 0.55, 1],
          ),
      );
      final cloudCol = dark ? const Color(0x1C9ED8FF) : const Color(0xCCFFFFFF);
      for (final (cx, cy, cr) in <(double, double, double)>[
        (w * 0.16, h * 0.18, short * 0.14),
        (w * 0.24, h * 0.16, short * 0.18),
        (w * 0.34, h * 0.19, short * 0.13),
        (w * 0.72, h * 0.84, short * 0.17),
        (w * 0.83, h * 0.8, short * 0.22),
        (w * 0.94, h * 0.85, short * 0.15),
      ]) {
        c.drawCircle(Offset(cx, cy), cr, Paint()..color = cloudCol);
      }
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.22),
        short * 0.15,
        BlueSkinId.cinnamoroll,
        dark: dark,
        opacity: dark ? 0.52 : 0.72,
      );
    case BlueSkinId.melody:
      c.drawRect(
        full,
        Paint()
          ..color = dark ? const Color(0xFF21121A) : const Color(0xFFFFEDF3),
      );
      final stripe = Paint()
        ..color = dark ? const Color(0x14FF8DB0) : const Color(0x52FFD1E2);
      for (var x = 0.0; x < w; x += 28) {
        c.drawRect(Rect.fromLTWH(x, 0, 12, h), stripe);
      }
      final lace = Paint()
        ..color = dark ? const Color(0x24FF96B4) : const Color(0xD9FFFFFF);
      for (var x = 0.0; x < w + 24; x += 26) {
        c.drawCircle(Offset(x, 4), 13, lace);
      }
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.22),
        short * 0.15,
        BlueSkinId.melody,
        dark: dark,
        opacity: dark ? 0.52 : 0.74,
      );
    case BlueSkinId.kuromi:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, h),
            const <Color>[
              Color(0xFF120C1B),
              Color(0xFF1D132B),
              Color(0xFF140D1F),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      final argyle = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x1EC68BFF);
      const step = 52.0;
      for (var x = -h; x < w + h; x += step) {
        c.drawLine(Offset(x, 0), Offset(x + h, h), argyle);
        c.drawLine(Offset(x, 0), Offset(x - h, h), argyle);
      }
      _radial(
        c,
        Offset(w * 0.82, h * 0.18),
        short * 0.42,
        const Color(0x36FF5CA8),
      );
      _radial(
        c,
        Offset(w * 0.18, h * 0.84),
        short * 0.44,
        const Color(0x30B46BFF),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.76),
        short * 0.16,
        BlueSkinId.kuromi,
        dark: true,
        opacity: 0.68,
      );
    case BlueSkinId.pompompurin:
      c.drawRect(
        full,
        Paint()
          ..color = dark ? const Color(0xFF21180F) : const Color(0xFFFFF5D4),
      );
      final ging = Paint()
        ..color = dark ? const Color(0x14F5B82E) : const Color(0x29F5B82E);
      for (var x = 0.0; x < w; x += 36) {
        c.drawRect(Rect.fromLTWH(x, 0, 18, h), ging);
      }
      for (var y = 0.0; y < h; y += 36) {
        c.drawRect(Rect.fromLTWH(0, y, w, 18), ging);
      }
      final drip = Path()
        ..moveTo(0, 0)
        ..lineTo(w, 0);
      final dripY = math.min(34.0, h * 0.12);
      drip.lineTo(w, dripY);
      for (var x = w; x > -40; x -= 48) {
        drip.quadraticBezierTo(x - 12, dripY + 18, x - 24, dripY + 2);
        drip.quadraticBezierTo(x - 36, dripY - 6, x - 48, dripY + 6);
      }
      drip.close();
      c.drawPath(
        drip,
        Paint()
          ..color = dark ? const Color(0x597A4424) : const Color(0x3D8C4E27),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.24),
        short * 0.15,
        BlueSkinId.pompompurin,
        dark: dark,
        opacity: dark ? 0.58 : 0.76,
      );
    case BlueSkinId.paladin:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            dark
                ? const <Color>[
                    Color(0xFF0C1519),
                    Color(0xFF132227),
                    Color(0xFF0D191E),
                  ]
                : const <Color>[
                    Color(0xFFE7DFCE),
                    Color(0xFFF3EEE2),
                    Color(0xFFE5ECE6),
                  ],
            const <double>[0, 0.55, 1],
          ),
      );
      final mtn1 = Path()
        ..moveTo(0, h * 0.72)
        ..quadraticBezierTo(w * 0.22, h * 0.5, w * 0.48, h * 0.68)
        ..quadraticBezierTo(w * 0.76, h * 0.46, w, h * 0.64)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        mtn1,
        Paint()
          ..color = dark ? const Color(0x33237A6E) : const Color(0x29237A6E),
      );
      final mtn2 = Path()
        ..moveTo(0, h * 0.82)
        ..quadraticBezierTo(w * 0.34, h * 0.64, w * 0.66, h * 0.8)
        ..quadraticBezierTo(w * 0.86, h * 0.7, w, h * 0.78)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        mtn2,
        Paint()
          ..color = dark ? const Color(0x47174B45) : const Color(0x381D5E55),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.82, h * 0.24),
        short * 0.17,
        BlueSkinId.paladin,
        dark: dark,
        opacity: dark ? 0.68 : 0.72,
      );
    case BlueSkinId.rct:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            const <Color>[Color(0xFF5D9A52), Color(0xFF477E3F)],
          ),
      );
      final grid = Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x2B254A20)
        ..strokeWidth = 1;
      const iso = 44.0;
      final gridPath = Path();
      for (var x = -h; x < w + h; x += iso) {
        gridPath
          ..moveTo(x, 0)
          ..lineTo(x + h * 0.9, h)
          ..moveTo(x, 0)
          ..lineTo(x - h * 0.9, h);
      }
      c.drawPath(gridPath, grid);
      final track = Path()
        ..moveTo(-10, h * 0.74)
        ..cubicTo(w * 0.2, h * 0.74, w * 0.28, h * 0.22, w * 0.46, h * 0.34)
        ..cubicTo(w * 0.62, h * 0.44, w * 0.7, h * 0.76, w * 0.84, h * 0.56)
        ..quadraticBezierTo(w * 0.94, h * 0.44, w + 10, h * 0.62);
      final pillar = Paint()
        ..color = const Color(0x66D5DAD0)
        ..strokeWidth = 2.4;
      for (final (px, py) in <(double, double)>[
        (w * 0.28, h * 0.42),
        (w * 0.44, h * 0.34),
        (w * 0.58, h * 0.48),
        (w * 0.84, h * 0.56),
      ]) {
        c.drawLine(Offset(px, py), Offset(px, h), pillar);
      }
      c.drawPath(
        track,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..color = const Color(0xB3FFFFFF),
      );
      c.drawPath(
        track,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.6
          ..color = const Color(0xD9D93829),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.82, h * 0.24),
        short * 0.17,
        BlueSkinId.rct,
        dark: false,
        opacity: 0.82,
      );
    case BlueSkinId.minecraft:
      c.drawRect(
        full,
        Paint()
          ..color = dark ? const Color(0xFF1B1F24) : const Color(0xFF83C2EE),
      );
      final cell = (short * 0.055).clamp(16.0, 28.0);
      final grassY = h * 0.72;
      final dirtY = grassY + cell;
      final cols = (w / cell).ceil() + 1;
      final rows = ((h - grassY) / cell).ceil() + 1;
      final tileP = Paint();
      for (var r = 0; r < rows; r++) {
        for (var col = 0; col < cols; col++) {
          final seed = (r * 31 + col * 17) % 11;
          Color tile;
          if (r == 0) {
            tile = seed < 4
                ? const Color(0xFF5D9B3A)
                : (seed < 8
                      ? const Color(0xFF4F8930)
                      : const Color(0xFF6BB045));
          } else if (r < 3) {
            tile = seed < 5
                ? const Color(0xFF866043)
                : (seed < 9
                      ? const Color(0xFF77543A)
                      : const Color(0xFF966D4D));
          } else {
            tile = seed == 10
                ? const Color(0xFF3FE0D0)
                : (seed < 5
                      ? const Color(0xFF6B6F73)
                      : const Color(0xFF595D61));
          }
          tileP.color = dark ? tile.withValues(alpha: 0.45) : tile;
          c.drawRect(
            Rect.fromLTWH(
              col * cell,
              grassY + r * cell,
              cell + 0.5,
              cell + 0.5,
            ),
            tileP,
          );
        }
      }
      if (dirtY < h) {
        c.drawRect(
          Rect.fromLTWH(0, grassY, w, 3),
          Paint()..color = const Color(0x552A4D18),
        );
      }
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.24),
        short * 0.14,
        BlueSkinId.minecraft,
        dark: dark,
        opacity: dark ? 0.65 : 0.8,
      );
    case BlueSkinId.zelda:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(w, h),
            const <Color>[
              Color(0xFF0E141B),
              Color(0xFF151E28),
              Color(0xFF0D131A),
            ],
            const <double>[0, 0.5, 1],
          ),
      );
      _radial(
        c,
        Offset(w * 0.5, h * 0.36),
        short * 0.48,
        const Color(0x2638C9FF),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.82, h * 0.26),
        short * 0.17,
        BlueSkinId.zelda,
        dark: true,
        opacity: 0.78,
      );
    case BlueSkinId.pokemon:
      c.drawRect(
        full,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset.zero,
            Offset(0, h),
            dark
                ? const <Color>[Color(0xFF141822), Color(0xFF1C2233)]
                : const <Color>[Color(0xFFF6F8FC), Color(0xFFE9EFF8)],
          ),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.82, h * 0.76),
        short * 0.2,
        BlueSkinId.pokemon,
        dark: dark,
        opacity: dark ? 0.55 : 0.65,
      );
    case BlueSkinId.animalcrossing:
      c.drawRect(
        full,
        Paint()
          ..color = dark ? const Color(0xFF17221E) : const Color(0xFFF9F2DE),
      );
      final dotP = Paint()
        ..color = dark ? const Color(0x225AD4A1) : const Color(0x33C88A55)
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round;
      final dots = <Offset>[];
      for (var y = 18.0; y < h; y += 34) {
        for (var x = 18.0; x < w; x += 34) {
          dots.add(Offset(x, y));
        }
      }
      if (dots.isNotEmpty) {
        c.drawPoints(ui.PointMode.points, dots, dotP);
      }
      final wave1 = Path()
        ..moveTo(0, h * 0.84)
        ..quadraticBezierTo(w * 0.25, h * 0.76, w * 0.5, h * 0.84)
        ..quadraticBezierTo(w * 0.75, h * 0.92, w, h * 0.82)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      c.drawPath(
        wave1,
        Paint()
          ..color = dark ? const Color(0x265AD4A1) : const Color(0x3336B37E),
      );
      paintSkinEmblem(
        c,
        Offset(w * 0.83, h * 0.22),
        short * 0.16,
        BlueSkinId.animalcrossing,
        dark: dark,
        opacity: dark ? 0.65 : 0.78,
      );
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
    case BlueSkinId.vista:
      for (var i = 0; i < 2; i++) {
        final x = ((t * (1.5 + i) + i * 0.4) % 1.0) * (w + 480) - 240;
        _radial(
          c,
          Offset(x, h * (0.28 + i * 0.3)),
          short * 0.34,
          i == 0 ? const Color(0x265CE1E6) : const Color(0x223ED67E),
          sx: 1.9,
          sy: 0.65,
        );
      }
    case BlueSkinId.aqua:
      for (var i = 0; i < 2; i++) {
        final a = t * tau * (i + 1) + i * 1.7;
        _radial(
          c,
          Offset(
            w * (0.5 + 0.32 * math.cos(a)),
            h * (0.35 + 0.22 * math.sin(a)),
          ),
          short * 0.36,
          const Color(0x2638A8FF),
          sx: 1.8,
          sy: 0.7,
        );
      }
    case BlueSkinId.steampunk:
      for (var i = 0; i < 6; i++) {
        final seed = (i * 37) % 19;
        final prog = (t * (2 + i % 2) + seed / 19.0) % 1.0;
        final x = w * ((0.12 + i * 0.15 + math.sin(prog * tau) * 0.03) % 1.0);
        final y = h * (1.05 - prog * 1.1);
        _radial(c, Offset(x, y), 6.0 + (i % 3) * 3.0, const Color(0x55E8A838));
      }
    case BlueSkinId.sakura:
      final petalCol = dark ? const Color(0x99FF9EBF) : const Color(0xB3F48FB1);
      final p = Paint()..color = petalCol;
      for (var i = 0; i < 12; i++) {
        final seed = (i * 53) % 29;
        final prog = (t * (1.5 + (i % 3) * 0.5) + seed / 29.0) % 1.0;
        final x =
            ((seed / 29.0 + prog * 0.35 + 0.04 * math.sin(prog * tau * 2)) %
                1.0) *
            w;
        final y = prog * (h + 32) - 16;
        c.save();
        c.translate(x, y);
        c.rotate(prog * tau + i);
        c.drawOval(
          Rect.fromCenter(center: Offset.zero, width: 8.5, height: 5),
          p,
        );
        c.restore();
      }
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
        _radial(c, o, short * (0.31 + 0.04 * i), cols[i]);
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
          short * 0.24,
          const Color(0x8CF8F5EE),
          sx: 2.5,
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
        verticals: 16,
        rows: 10,
        alpha: 0.55,
      );
    case BlueSkinId.terminal:
      const col = 36.0;
      final cols = (w / col).ceil();
      final cell = Paint();
      for (var i = 0; i < cols; i++) {
        final seed = (i * 7919) % 97;
        final speed = 1 + seed % 3;
        final head = ((t * speed + seed / 97.0) % 1.3) * (h + 200) - 100;
        for (var k = 0; k < 6; k++) {
          final y = head - k * 18.0;
          if (y < -12 || y > h) continue;
          final a = k == 0 ? 0.42 : 0.26 * (1 - k / 6);
          final gw = 3.0 + ((seed + k * 13) % 5);
          cell.color =
              (k == 0 ? const Color(0xFFB8FFC8) : const Color(0xFF33FF66))
                  .withValues(alpha: a);
          c.drawRect(Rect.fromLTWH(i * col + 5, y, gw, 8), cell);
        }
      }
    case BlueSkinId.cinnamoroll:
      final p = Paint()
        ..color = dark ? const Color(0x1E8BD3FF) : const Color(0x88FFFFFF);
      for (var i = 0; i < 4; i++) {
        final x = ((t * (0.9 + i * 0.3) + i * 0.27) % 1.0) * (w + 160) - 80;
        final y = h * (0.14 + (i % 3) * 0.28) + math.sin(t * tau * 2 + i) * 6;
        final r = short * (0.045 + (i % 2) * 0.02);
        c.drawCircle(Offset(x, y), r, p);
        c.drawCircle(Offset(x + r * 0.8, y + r * 0.15), r * 0.72, p);
      }
    case BlueSkinId.melody:
      final p = Paint();
      for (var i = 0; i < 6; i++) {
        final seed = (i * 41) % 23;
        final prog = (t * (1.2 + i % 2) + seed / 23.0) % 1.0;
        final x = w * ((0.12 + i * 0.16 + math.sin(prog * tau) * 0.04) % 1.0);
        final y = h * prog;
        final r = 3.5 + (i % 3) * 1.5;
        p.color = (i.isEven ? const Color(0xFFFF8DB0) : const Color(0xFFFFFFFF))
            .withValues(alpha: dark ? 0.24 : 0.48);
        c.drawCircle(Offset(x, y), r, p);
      }
    case BlueSkinId.kuromi:
      _sharedFill.shader = null;
      for (var i = 0; i < 7; i++) {
        final a = t * tau * (1 + i % 2) + i * 1.1;
        final x = w * (0.14 + (i * 0.13) % 0.76) + math.cos(a) * 10;
        final y = h * (0.18 + (i * 0.19) % 0.68) + math.sin(a) * 8;
        final sz = 4.0 + (i % 3) * 1.6;
        _sharedPath
          ..reset()
          ..moveTo(x, y - sz)
          ..lineTo(x + sz, y)
          ..lineTo(x, y + sz)
          ..lineTo(x - sz, y)
          ..close();
        _sharedFill.color =
            (i.isEven ? const Color(0xFFFF5CA8) : const Color(0xFFC68BFF))
                .withValues(alpha: 0.32 + 0.18 * math.sin(a * 2));
        c.drawPath(_sharedPath, _sharedFill);
      }
    case BlueSkinId.pompompurin:
      for (var i = 0; i < 5; i++) {
        final a = t * tau + i * 1.3;
        final x = w * (0.15 + i * 0.17);
        final y = h * (0.24 + (i % 3) * 0.25) + math.sin(a * 2) * 8;
        _radial(
          c,
          Offset(x, y),
          short * 0.07,
          dark ? const Color(0x28F5B82E) : const Color(0x3DF5B82E),
        );
      }
    case BlueSkinId.paladin:
      for (var i = 0; i < 6; i++) {
        final prog = (t * (1.2 + (i % 3) * 0.5) + i * 0.17) % 1.0;
        final x = w * (0.1 + i * 0.15) + math.sin(prog * tau) * 14;
        final y = h * (0.95 - prog * 0.9);
        _radial(
          c,
          Offset(x, y),
          short * 0.045,
          dark ? const Color(0x4756C9B5) : const Color(0x3D237A6E),
        );
      }
    case BlueSkinId.rct:
      final prog = (t * 4) % 1.0;
      final cx = -10 + (w + 20) * prog;
      _sharedFill.shader = null;
      for (var k = 0; k < 3; k++) {
        final kx = cx - k * 12;
        final ky = h * (0.54 - 0.18 * math.sin((prog - k * 0.025) * tau));
        _sharedFill.color = k == 0
            ? const Color(0xFFF2B705)
            : const Color(0xFFD93829);
        c.drawRect(
          Rect.fromCenter(center: Offset(kx, ky), width: 9, height: 6),
          _sharedFill,
        );
      }
    case BlueSkinId.minecraft:
      _sharedFill
        ..shader = null
        ..color = dark ? const Color(0x1EFFFFFF) : const Color(0xCCFFFFFF);
      for (var i = 0; i < 3; i++) {
        final x = ((t * (0.8 + i * 0.25) + i * 0.34) % 1.0) * (w + 180) - 90;
        final y = h * (0.12 + i * 0.11);
        c.drawRect(Rect.fromLTWH(x, y, 56 + i * 14.0, 14), _sharedFill);
      }
    case BlueSkinId.zelda:
      final pulse = 0.5 + 0.5 * math.sin(t * tau * 3);
      final zc = Offset(w * 0.78, h * 0.28);
      final zr = short * (0.16 + 0.03 * pulse);
      _sharedStroke
        ..shader = null
        ..strokeWidth = 1.6
        ..color = const Color(
          0xFF38C9FF,
        ).withValues(alpha: 0.22 + 0.24 * pulse);
      c.drawCircle(zc, zr, _sharedStroke);
      _sharedFill
        ..shader = null
        ..color = const Color(0x6638C9FF);
      for (var i = 0; i < 5; i++) {
        final prog = (t * 1.6 + i * 0.2) % 1.0;
        c.drawCircle(
          Offset(w * (0.18 + i * 0.16), h * (0.92 - prog * 0.82)),
          2.2,
          _sharedFill,
        );
      }
    case BlueSkinId.pokemon:
      _sharedFill.shader = null;
      for (var i = 0; i < 5; i++) {
        final a = t * tau * 2 + i * 1.25;
        final x = w * (0.14 + i * 0.18) + math.cos(a) * 12;
        final y = h * (0.2 + (i % 3) * 0.26) + math.sin(a) * 10;
        _sharedFill.color =
            (i.isEven ? const Color(0xFFFFCB05) : const Color(0xFFE03434))
                .withValues(alpha: dark ? 0.35 : 0.4);
        c.drawCircle(Offset(x, y), 3.2, _sharedFill);
      }
    case BlueSkinId.animalcrossing:
      _sharedFill
        ..shader = null
        ..color = dark ? const Color(0x475AD4A1) : const Color(0x4D2EA374);
      for (var i = 0; i < 5; i++) {
        final prog = (t * 1.1 + i * 0.21) % 1.0;
        final x = w * ((0.1 + i * 0.19 + math.sin(prog * tau) * 0.04) % 1.0);
        final y = h * prog;
        c.drawOval(
          Rect.fromCenter(center: Offset(x, y), width: 9, height: 5),
          _sharedFill,
        );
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
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    final key = (
      skin.id,
      dark,
      page.toARGB32(),
      animated,
      size.width.round(),
      size.height.round(),
    );
    final pic = _backdropPictureCache.obtain(key, () {
      final rec = ui.PictureRecorder();
      final c = Canvas(rec, Offset.zero & size);
      paintSkinBackdrop(c, size, skin, dark, page, animated: animated);
      return rec.endRecording();
    });
    canvas.drawPicture(pic);
  }

  @override
  bool shouldRepaint(covariant _BackdropPainter old) =>
      old.skin.id != skin.id ||
      old.dark != dark ||
      old.page != page ||
      old.animated != animated;
}

class _AmbientPainter extends CustomPainter {
  const _AmbientPainter(this.skin, this.dark, this.tick) : super(repaint: tick);
  final BlueSkin skin;
  final bool dark;
  final ValueListenable<double> tick;

  @override
  void paint(Canvas canvas, Size size) =>
      paintSkinAmbient(canvas, size, skin, dark, tick.value);

  @override
  bool shouldRepaint(covariant _AmbientPainter old) =>
      old.skin.id != skin.id || old.dark != dark || !identical(old.tick, tick);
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

bool hasSkinEmblem(BlueSkinId id) => switch (id) {
  BlueSkinId.cinnamoroll ||
  BlueSkinId.melody ||
  BlueSkinId.kuromi ||
  BlueSkinId.pompompurin ||
  BlueSkinId.paladin ||
  BlueSkinId.rct ||
  BlueSkinId.minecraft ||
  BlueSkinId.zelda ||
  BlueSkinId.pokemon ||
  BlueSkinId.animalcrossing => true,
  _ => false,
};

bool hasSkinEmblemOrAsset(BlueSkinId id) =>
    hasSkinEmblem(id) ||
    BlueSkinController.instance.assetPathFor(id, SkinAssetSlot.emblem) != null;

void paintSkinEmblem(
  Canvas c,
  Offset center,
  double r,
  BlueSkinId id, {
  required bool dark,
  double opacity = 1.0,
}) {
  if (r <= 1 || opacity <= 0 || !hasSkinEmblem(id)) return;
  Color al(Color col, [double f = 1.0]) =>
      col.withValues(alpha: (col.a * opacity * f).clamp(0.0, 1.0));
  Paint fill(Color col, [double f = 1.0]) => Paint()..color = al(col, f);
  Paint stroke(Color col, double sw, [double f = 1.0]) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = sw
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..color = al(col, f);

  c.save();
  c.translate(center.dx, center.dy);
  switch (id) {
    case BlueSkinId.cinnamoroll:
      final line = stroke(
        dark ? const Color(0xFF9AD8FF) : const Color(0xFF4AA8EC),
        math.max(1.2, r * 0.085),
      );
      final whiteFill = fill(const Color(0xFFFFFFFF));
      final earL = Path()
        ..moveTo(-r * 0.42, -r * 0.08)
        ..cubicTo(
          -r * 1.18,
          -r * 0.16,
          -r * 1.24,
          r * 0.54,
          -r * 0.68,
          r * 0.48,
        )
        ..quadraticBezierTo(-r * 0.42, r * 0.44, -r * 0.36, r * 0.18)
        ..close();
      final earR = Path()
        ..moveTo(r * 0.42, -r * 0.08)
        ..cubicTo(r * 1.18, -r * 0.16, r * 1.24, r * 0.54, r * 0.68, r * 0.48)
        ..quadraticBezierTo(r * 0.42, r * 0.44, r * 0.36, r * 0.18)
        ..close();
      c.drawPath(earL, whiteFill);
      c.drawPath(earL, line);
      c.drawPath(earR, whiteFill);
      c.drawPath(earR, line);
      final head = Rect.fromCenter(
        center: Offset(0, r * 0.02),
        width: r * 1.12,
        height: r * 0.86,
      );
      c.drawOval(head, whiteFill);
      c.drawOval(head, line);
      final eyeFill = fill(const Color(0xFF3E9BE0));
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-r * 0.22, -r * 0.02),
          width: r * 0.14,
          height: r * 0.2,
        ),
        eyeFill,
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(r * 0.22, -r * 0.02),
          width: r * 0.14,
          height: r * 0.2,
        ),
        eyeFill,
      );
      c.drawCircle(Offset(-r * 0.24, -r * 0.06), r * 0.035, whiteFill);
      c.drawCircle(Offset(r * 0.2, -r * 0.06), r * 0.035, whiteFill);
      final cheek = fill(const Color(0xFFFFA6C1), 0.88);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(-r * 0.34, r * 0.13),
          width: r * 0.2,
          height: r * 0.11,
        ),
        cheek,
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(r * 0.34, r * 0.13),
          width: r * 0.2,
          height: r * 0.11,
        ),
        cheek,
      );
      final smile = Path()
        ..moveTo(-r * 0.1, r * 0.13)
        ..quadraticBezierTo(-r * 0.05, r * 0.21, 0, r * 0.14)
        ..quadraticBezierTo(r * 0.05, r * 0.21, r * 0.1, r * 0.13);
      c.drawPath(
        smile,
        stroke(const Color(0xFF4A7DA8), math.max(1.0, r * 0.055)),
      );
      c.drawArc(
        Rect.fromCenter(
          center: Offset(0, r * 0.62),
          width: r * 0.34,
          height: r * 0.26,
        ),
        0,
        math.pi * 1.55,
        false,
        stroke(const Color(0xFFD99B72), math.max(1.1, r * 0.075)),
      );

    case BlueSkinId.melody:
      final hoodFill = fill(const Color(0xFFF26D99));
      final hoodLine = stroke(
        const Color(0xFFB83462),
        math.max(1.2, r * 0.075),
      );
      final earL = Path()
        ..moveTo(-r * 0.36, -r * 0.25)
        ..cubicTo(
          -r * 0.56,
          -r * 0.96,
          -r * 0.16,
          -r * 1.02,
          -r * 0.08,
          -r * 0.34,
        )
        ..close();
      final earR = Path()
        ..moveTo(r * 0.16, -r * 0.34)
        ..cubicTo(r * 0.42, -r * 0.98, r * 0.88, -r * 0.58, r * 0.82, -r * 0.14)
        ..quadraticBezierTo(r * 0.64, -r * 0.02, r * 0.44, -r * 0.26)
        ..close();
      c.drawPath(earL, hoodFill);
      c.drawPath(earL, hoodLine);
      c.drawPath(earR, hoodFill);
      c.drawPath(earR, hoodLine);
      final hood = Rect.fromCenter(
        center: Offset(0, r * 0.12),
        width: r * 1.18,
        height: r * 0.98,
      );
      c.drawOval(hood, hoodFill);
      c.drawOval(hood, hoodLine);
      final face = Rect.fromCenter(
        center: Offset(0, r * 0.2),
        width: r * 0.84,
        height: r * 0.64,
      );
      c.drawOval(face, fill(const Color(0xFFFFFCF7)));
      final ink = fill(const Color(0xFF3E222E));
      c.drawCircle(Offset(-r * 0.2, r * 0.16), r * 0.065, ink);
      c.drawCircle(Offset(r * 0.2, r * 0.16), r * 0.065, ink);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.25),
          width: r * 0.13,
          height: r * 0.09,
        ),
        fill(const Color(0xFFF5B82E)),
      );
      final fc = Offset(-r * 0.34, -r * 0.24);
      for (var i = 0; i < 5; i++) {
        final a = i * math.pi * 2 / 5;
        c.drawCircle(
          fc + Offset(math.cos(a) * r * 0.12, math.sin(a) * r * 0.12),
          r * 0.09,
          fill(const Color(0xFFFFFFFF)),
        );
      }
      c.drawCircle(fc, r * 0.08, fill(const Color(0xFFFFD54F)));

    case BlueSkinId.kuromi:
      final hoodFill = fill(const Color(0xFF1F162B));
      final hoodLine = stroke(
        const Color(0xFFC68BFF),
        math.max(1.2, r * 0.075),
      );
      final earL = Path()
        ..moveTo(-r * 0.44, -r * 0.06)
        ..lineTo(-r * 0.72, -r * 0.88)
        ..lineTo(-r * 0.08, -r * 0.36)
        ..close();
      final earR = Path()
        ..moveTo(r * 0.44, -r * 0.06)
        ..lineTo(r * 0.72, -r * 0.88)
        ..lineTo(r * 0.08, -r * 0.36)
        ..close();
      c.drawPath(earL, hoodFill);
      c.drawPath(earL, hoodLine);
      c.drawPath(earR, hoodFill);
      c.drawPath(earR, hoodLine);
      final pink = fill(const Color(0xFFFF5CA8));
      c.drawCircle(Offset(-r * 0.72, -r * 0.88), r * 0.14, pink);
      c.drawCircle(Offset(r * 0.72, -r * 0.88), r * 0.14, pink);
      final hood = Rect.fromCenter(
        center: Offset(0, r * 0.12),
        width: r * 1.14,
        height: r * 0.94,
      );
      c.drawOval(hood, hoodFill);
      c.drawOval(hood, hoodLine);
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.24),
          width: r * 0.78,
          height: r * 0.56,
        ),
        fill(const Color(0xFFFDF8FF)),
      );
      c.drawCircle(
        Offset(-r * 0.18, r * 0.24),
        r * 0.06,
        fill(const Color(0xFF1F162B)),
      );
      c.drawCircle(
        Offset(r * 0.18, r * 0.24),
        r * 0.06,
        fill(const Color(0xFF1F162B)),
      );
      c.drawOval(
        Rect.fromCenter(
          center: Offset(0, r * 0.32),
          width: r * 0.11,
          height: r * 0.08,
        ),
        pink,
      );
      c.drawCircle(Offset(0, -r * 0.14), r * 0.18, pink);
      c.drawRect(
        Rect.fromCenter(
          center: Offset(0, -r * 0.01),
          width: r * 0.22,
          height: r * 0.12,
        ),
        pink,
      );
      c.drawCircle(
        Offset(-r * 0.065, -r * 0.15),
        r * 0.04,
        fill(const Color(0xFF1F162B)),
      );
      c.drawCircle(
        Offset(r * 0.065, -r * 0.15),
        r * 0.04,
        fill(const Color(0xFF1F162B)),
      );

    case BlueSkinId.pompompurin:
      final yellow = fill(const Color(0xFFF8CA47));
      final brown = fill(const Color(0xFF7A4424));
      final line = stroke(const Color(0xFF6B391C), math.max(1.2, r * 0.08));
      final earL = Path()
        ..moveTo(-r * 0.48, -r * 0.08)
        ..cubicTo(-r * 0.92, r * 0.04, -r * 0.9, r * 0.44, -r * 0.56, r * 0.36)
        ..close();
      final earR = Path()
        ..moveTo(r * 0.48, -r * 0.08)
        ..cubicTo(r * 0.92, r * 0.04, r * 0.9, r * 0.44, r * 0.56, r * 0.36)
        ..close();
      c.drawPath(earL, yellow);
      c.drawPath(earL, line);
      c.drawPath(earR, yellow);
      c.drawPath(earR, line);
      final head = Rect.fromCenter(
        center: Offset(0, r * 0.14),
        width: r * 1.18,
        height: r * 0.94,
      );
      c.drawOval(head, yellow);
      c.drawOval(head, line);
      final beret = Rect.fromCenter(
        center: Offset(0, -r * 0.34),
        width: r * 0.88,
        height: r * 0.36,
      );
      c.drawOval(beret, brown);
      c.drawRSuperellipse(
        RSuperellipse.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(0, -r * 0.54),
            width: r * 0.12,
            height: r * 0.18,
          ),
          Radius.circular(r * 0.05),
        ),
        brown,
      );
      c.drawCircle(Offset(-r * 0.22, r * 0.1), r * 0.065, brown);
      c.drawCircle(Offset(r * 0.22, r * 0.1), r * 0.065, brown);
      c.drawCircle(Offset(0, r * 0.17), r * 0.05, brown);
      final mouth = Path()
        ..moveTo(-r * 0.1, r * 0.23)
        ..quadraticBezierTo(-r * 0.05, r * 0.31, 0, r * 0.22)
        ..quadraticBezierTo(r * 0.05, r * 0.31, r * 0.1, r * 0.23);
      c.drawPath(
        mouth,
        stroke(const Color(0xFF6B391C), math.max(1.0, r * 0.055)),
      );

    case BlueSkinId.paladin:
      final jade = const Color(0xFF56C9B5);
      final gold = const Color(0xFFD4AC62);
      c.drawCircle(
        Offset.zero,
        r * 0.78,
        stroke(gold, math.max(1.1, r * 0.06), 0.75),
      );
      c.drawArc(
        Rect.fromCircle(center: Offset.zero, radius: r * 0.92),
        -math.pi * 0.75,
        math.pi * 1.15,
        false,
        stroke(jade, math.max(1.5, r * 0.085), 0.9),
      );
      c.save();
      c.rotate(-math.pi / 4);
      final blade = Path()
        ..moveTo(0, -r * 0.95)
        ..lineTo(r * 0.14, -r * 0.62)
        ..lineTo(r * 0.1, r * 0.32)
        ..lineTo(-r * 0.1, r * 0.32)
        ..lineTo(-r * 0.14, -r * 0.62)
        ..close();
      c.drawPath(blade, fill(const Color(0xFFEAF7F4)));
      c.drawPath(blade, stroke(jade, math.max(1.0, r * 0.055)));
      c.drawLine(
        Offset(0, -r * 0.85),
        Offset(0, r * 0.26),
        stroke(jade, math.max(0.9, r * 0.045)),
      );
      final guard = Path()
        ..moveTo(-r * 0.34, r * 0.28)
        ..quadraticBezierTo(0, r * 0.44, r * 0.34, r * 0.28)
        ..lineTo(r * 0.24, r * 0.42)
        ..lineTo(-r * 0.24, r * 0.42)
        ..close();
      c.drawPath(guard, fill(gold));
      c.drawRect(
        Rect.fromCenter(
          center: Offset(0, r * 0.62),
          width: r * 0.12,
          height: r * 0.4,
        ),
        fill(const Color(0xFF237A6E)),
      );
      c.drawCircle(Offset(0, r * 0.84), r * 0.1, fill(gold));
      c.restore();
      const beads = <Color>[
        Color(0xFF42C47C),
        Color(0xFF38BDF8),
        Color(0xFFE8534A),
        Color(0xFFF5B82E),
        Color(0xFFB48CF2),
      ];
      for (var i = 0; i < 5; i++) {
        final a = -math.pi / 2 + i * math.pi * 2 / 5;
        c.drawCircle(
          Offset(math.cos(a) * r * 0.78, math.sin(a) * r * 0.78),
          r * 0.095,
          fill(beads[i]),
        );
      }

    case BlueSkinId.rct:
      final wheelC = Offset(-r * 0.38, -r * 0.18);
      final wr = r * 0.42;
      final wp = stroke(const Color(0xFFF2B705), math.max(1.1, r * 0.06));
      c.drawCircle(wheelC, wr, wp);
      for (var i = 0; i < 6; i++) {
        final a = i * math.pi / 3;
        c.drawLine(
          wheelC,
          wheelC + Offset(math.cos(a) * wr, math.sin(a) * wr),
          wp,
        );
      }
      c.drawLine(
        Offset(-r * 0.9, r * 0.65),
        Offset(r * 0.9, r * 0.65),
        stroke(const Color(0xFFFFFFFF), math.max(2.0, r * 0.14)),
      );
      c.drawLine(
        Offset(-r * 0.9, r * 0.65),
        Offset(r * 0.9, r * 0.65),
        stroke(const Color(0xFFD93829), math.max(1.2, r * 0.08)),
      );
      final loopC = Offset(r * 0.16, r * 0.05);
      final lr = r * 0.58;
      c.drawLine(
        Offset(loopC.dx - lr * 0.55, loopC.dy + lr * 0.8),
        Offset(loopC.dx - lr * 0.55, r * 0.72),
        stroke(const Color(0xFFD5DAD0), math.max(1.4, r * 0.08)),
      );
      c.drawLine(
        Offset(loopC.dx + lr * 0.55, loopC.dy + lr * 0.8),
        Offset(loopC.dx + lr * 0.55, r * 0.72),
        stroke(const Color(0xFFD5DAD0), math.max(1.4, r * 0.08)),
      );
      c.drawCircle(
        loopC,
        lr,
        stroke(const Color(0xFFFFFFFF), math.max(2.4, r * 0.17)),
      );
      c.drawCircle(
        loopC,
        lr,
        stroke(const Color(0xFFD93829), math.max(1.4, r * 0.095)),
      );
      c.drawRSuperellipse(
        RSuperellipse.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(loopC.dx, loopC.dy - lr),
            width: r * 0.34,
            height: r * 0.19,
          ),
          Radius.circular(r * 0.05),
        ),
        fill(const Color(0xFFF2B705)),
      );
      c.drawCircle(
        Offset(loopC.dx - r * 0.08, loopC.dy - lr),
        r * 0.045,
        fill(const Color(0xFFD93829)),
      );
      c.drawCircle(
        Offset(loopC.dx + r * 0.08, loopC.dy - lr),
        r * 0.045,
        fill(const Color(0xFFD93829)),
      );

    case BlueSkinId.minecraft:
      final side = r * 1.6;
      final u = side / 8;
      final ox = -side / 2, oy = -side / 2;
      for (var row = 0; row < 8; row++) {
        for (var col = 0; col < 8; col++) {
          final seed = (row * 13 + col * 7) % 5;
          final g = switch (seed) {
            0 => const Color(0xFF4B8E2F),
            1 => const Color(0xFF63AD40),
            2 => const Color(0xFF569C36),
            3 => const Color(0xFF72BF4D),
            _ => const Color(0xFF3E7A25),
          };
          c.drawRect(
            Rect.fromLTWH(ox + col * u, oy + row * u, u + 0.4, u + 0.4),
            fill(g),
          );
        }
      }
      final blk = fill(const Color(0xFF141814));
      c.drawRect(Rect.fromLTWH(ox + 1 * u, oy + 2 * u, 2 * u, 2 * u), blk);
      c.drawRect(Rect.fromLTWH(ox + 5 * u, oy + 2 * u, 2 * u, 2 * u), blk);
      c.drawRect(Rect.fromLTWH(ox + 3 * u, oy + 3 * u, 2 * u, 2 * u), blk);
      c.drawRect(Rect.fromLTWH(ox + 2 * u, oy + 4 * u, 4 * u, 2 * u), blk);
      c.drawRect(Rect.fromLTWH(ox + 2 * u, oy + 6 * u, 1 * u, 1.5 * u), blk);
      c.drawRect(Rect.fromLTWH(ox + 5 * u, oy + 6 * u, 1 * u, 1.5 * u), blk);
      c.drawRect(
        Rect.fromLTWH(ox, oy, side, side),
        stroke(const Color(0xFF1D1D1D), math.max(1.2, r * 0.08)),
      );

    case BlueSkinId.zelda:
      final cyan = const Color(0xFF38C9FF);
      final gold = const Color(0xFFE5C158);
      final eye = Path()
        ..moveTo(-r * 0.92, -r * 0.04)
        ..quadraticBezierTo(0, -r * 0.72, r * 0.92, -r * 0.04)
        ..quadraticBezierTo(0, r * 0.56, -r * 0.92, -r * 0.04)
        ..close();
      c.drawPath(eye, stroke(cyan, math.max(1.4, r * 0.085), 0.9));
      for (final dx in <double>[-0.45, 0.0, 0.45]) {
        c.drawLine(
          Offset(r * dx * 0.75, -r * 0.42),
          Offset(r * dx * 1.05, -r * 0.78),
          stroke(cyan, math.max(1.2, r * 0.075), 0.85),
        );
      }
      final tear = Path()
        ..moveTo(0, r * 0.42)
        ..quadraticBezierTo(r * 0.16, r * 0.7, 0, r * 0.86)
        ..quadraticBezierTo(-r * 0.16, r * 0.7, 0, r * 0.42)
        ..close();
      c.drawPath(tear, fill(cyan, 0.9));
      void tri(Offset top, double side) {
        final th = side * 0.866;
        final p = Path()
          ..moveTo(top.dx, top.dy)
          ..lineTo(top.dx - side / 2, top.dy + th)
          ..lineTo(top.dx + side / 2, top.dy + th)
          ..close();
        c.drawPath(p, fill(gold));
        c.drawPath(p, stroke(const Color(0xFFFFF2B2), math.max(0.8, r * 0.04)));
      }
      final ts = r * 0.44;
      final th = ts * 0.866;
      tri(Offset(0, -th), ts);
      tri(Offset(-ts / 2, 0), ts);
      tri(Offset(ts / 2, 0), ts);

    case BlueSkinId.pokemon:
      final bolt = Path()
        ..moveTo(r * 0.36, -r * 0.92)
        ..lineTo(r * 0.96, -r * 0.62)
        ..lineTo(r * 0.54, -r * 0.16)
        ..lineTo(r * 0.86, -r * 0.02)
        ..lineTo(r * 0.2, r * 0.55)
        ..lineTo(r * 0.46, r * 0.05)
        ..lineTo(r * 0.18, -r * 0.12)
        ..close();
      c.drawPath(bolt, fill(const Color(0xFFFFCB05)));
      c.drawPath(
        bolt,
        stroke(const Color(0xFFB8860B), math.max(0.9, r * 0.05)),
      );
      final br = r * 0.72;
      final bc = Offset(-r * 0.1, r * 0.06);
      final rect = Rect.fromCircle(center: bc, radius: br);
      c.drawArc(rect, math.pi, math.pi, true, fill(const Color(0xFFE03434)));
      c.drawArc(rect, 0, math.pi, true, fill(const Color(0xFFFDFEFF)));
      c.drawArc(
        Rect.fromCircle(center: bc, radius: br * 0.74),
        math.pi * 1.15,
        math.pi * 0.35,
        false,
        stroke(const Color(0xFFFFFFFF), math.max(1.2, r * 0.08), 0.65),
      );
      final band = const Color(0xFF1E2430);
      c.drawLine(
        Offset(bc.dx - br, bc.dy),
        Offset(bc.dx + br, bc.dy),
        stroke(band, math.max(2.0, r * 0.15)),
      );
      c.drawCircle(bc, br, stroke(band, math.max(1.4, r * 0.095)));
      c.drawCircle(bc, br * 0.34, fill(band));
      c.drawCircle(bc, br * 0.22, fill(const Color(0xFFFFFFFF)));

    case BlueSkinId.animalcrossing:
      final leaf = Path()
        ..moveTo(-r * 0.68, r * 0.58)
        ..cubicTo(
          -r * 0.84,
          -r * 0.34,
          -r * 0.08,
          -r * 0.94,
          r * 0.78,
          -r * 0.66,
        )
        ..cubicTo(r * 0.88, -r * 0.32, r * 0.76, -r * 0.02, r * 0.56, r * 0.14)
        ..quadraticBezierTo(r * 0.22, r * 0.08, r * 0.38, r * 0.36)
        ..cubicTo(r * 0.14, r * 0.74, -r * 0.38, r * 0.76, -r * 0.68, r * 0.58)
        ..close();
      c.drawPath(leaf, fill(const Color(0xFF36B37E)));
      c.drawPath(
        leaf,
        stroke(const Color(0xFF1F7A53), math.max(1.2, r * 0.075)),
      );
      final vein = stroke(const Color(0xFFE9FBF2), math.max(1.2, r * 0.075));
      c.drawLine(
        Offset(-r * 0.84, r * 0.76),
        Offset(r * 0.44, -r * 0.36),
        vein,
      );
      c.drawLine(
        Offset(-r * 0.22, r * 0.22),
        Offset(-r * 0.34, -r * 0.18),
        vein,
      );
      c.drawLine(
        Offset(r * 0.08, -r * 0.04),
        Offset(-r * 0.02, -r * 0.4),
        vein,
      );
      final balC = Offset(-r * 0.62, -r * 0.56);
      c.drawCircle(balC, r * 0.18, fill(const Color(0xFFE85D5A)));
      c.drawLine(
        balC + Offset(0, r * 0.18),
        balC + Offset(0, r * 0.38),
        stroke(const Color(0xFFC88A55), math.max(0.9, r * 0.045)),
      );
      c.drawRect(
        Rect.fromCenter(
          center: balC + Offset(0, r * 0.44),
          width: r * 0.18,
          height: r * 0.14,
        ),
        fill(const Color(0xFFF5B82E)),
      );

    default:
      break;
  }
  c.restore();
}

class _EmblemPainter extends CustomPainter {
  const _EmblemPainter(this.id, this.dark, this.opacity);
  final BlueSkinId id;
  final bool dark;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) => paintSkinEmblem(
    canvas,
    size.center(Offset.zero),
    math.min(size.width, size.height) * 0.46,
    id,
    dark: dark,
    opacity: opacity,
  );

  @override
  bool shouldRepaint(covariant _EmblemPainter old) =>
      old.id != id || old.dark != dark || old.opacity != opacity;
}

class SkinEmblem extends StatelessWidget {
  const SkinEmblem({
    super.key,
    required this.id,
    required this.dark,
    this.size = 20,
    this.opacity = 1.0,
  });

  final BlueSkinId id;
  final bool dark;
  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final ctrl = BlueSkinController.instance;
    final realPath = ctrl.assetPathFor(id, SkinAssetSlot.emblem);
    if (realPath != null) {
      final pixelArt = BlueSkinController.isPixelArtSkin(id);
      final img = Image.file(
        File(realPath),
        key: ValueKey<String>('$realPath#${ctrl.assetRevFor(id)}'),
        width: size,
        height: size,
        fit: BoxFit.contain,
        cacheWidth: (size * 3).round().clamp(32, 256),
        cacheHeight: (size * 3).round().clamp(32, 256),
        gaplessPlayback: true,
        filterQuality: pixelArt ? FilterQuality.none : FilterQuality.medium,
        errorBuilder: (_, _, _) => hasSkinEmblem(id)
            ? CustomPaint(
                size: Size.square(size),
                painter: _EmblemPainter(id, dark, opacity),
              )
            : const SizedBox.shrink(),
      );
      return RepaintBoundary(
        child: opacity < 0.999 ? Opacity(opacity: opacity, child: img) : img,
      );
    }
    if (!hasSkinEmblem(id)) return const SizedBox.shrink();
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _EmblemPainter(id, dark, opacity),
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
    this.fps = 0,
    this.customBgPath,
    this.customBgOpacity = 0.55,
    this.customBgBlur = 0.0,
    this.customBgRev = 0,
    this.skinAssetBgPath,
    this.assetPackRev = 0,
  });

  final BlueSkin skin;
  final bool dark;
  final Color page;
  final bool animate;
  final int fps;
  final String? customBgPath;
  final double customBgOpacity;
  final double customBgBlur;
  final int customBgRev;
  final String? skinAssetBgPath;
  final int assetPackRev;

  @override
  State<SkinBackdrop> createState() => _SkinBackdropState();
}

class _SkinBackdropState extends State<SkinBackdrop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _period = Duration(seconds: 60);
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: _period,
  );
  ValueNotifier<double>? _tick;
  bool _appActive = true;
  bool _tickerEnabled = true;

  String get _resolvedSkinBgPath =>
      (widget.skinAssetBgPath ??
              BlueSkinController.instance.assetPathFor(
                widget.skin.id,
                SkinAssetSlot.backdrop,
              ))
          ?.trim() ??
      '';

  bool get _usingCustomBg => (widget.customBgPath?.trim() ?? '').isNotEmpty;

  bool get _hasRealSkinBg => !_usingCustomBg && _resolvedSkinBgPath.isNotEmpty;

  bool get _live => widget.animate && widget.skin.ambient && !_hasRealSkinBg;

  bool get _shouldTick => _live && _appActive && _tickerEnabled;

  ValueListenable<double> get _ambientSource {
    if (widget.fps <= 0) return _ctrl;
    return _tick ??= ValueNotifier<double>(_ctrl.value);
  }

  void _syncListener() {
    _ctrl.removeListener(_onTick);
    if (widget.fps > 0) {
      _tick ??= ValueNotifier<double>(_ctrl.value);
      _ctrl.addListener(_onTick);
    }
  }

  void _syncPlayback() {
    if (_shouldTick && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!_shouldTick && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  void _onTick() {
    final steps = _period.inSeconds * widget.fps;
    final next = (_ctrl.value * steps).floorToDouble() / steps;
    final t = _tick;
    if (t != null && next != t.value) t.value = next;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final st = WidgetsBinding.instance.lifecycleState;
    _appActive = st == null || st == AppLifecycleState.resumed;
    _syncListener();
    _syncPlayback();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerEnabled = TickerMode.valuesOf(context).enabled;
    _syncPlayback();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appActive = state == AppLifecycleState.resumed;
    _syncPlayback();
  }

  @override
  void didUpdateWidget(covariant SkinBackdrop oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fps != widget.fps) {
      _syncListener();
    }
    _syncPlayback();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ctrl.removeListener(_onTick);
    _ctrl.dispose();
    _tick?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = _live;
    final usingCustom = _usingCustomBg;
    final skinBg = _resolvedSkinBgPath;
    final path = usingCustom ? widget.customBgPath!.trim() : skinBg;
    final hasPhoto = path.isNotEmpty;
    final scrimAlpha = usingCustom
        ? (1.0 - widget.customBgOpacity).clamp(0.05, 0.85)
        : (widget.dark ? 0.36 : 0.22);
    final blurSigma = usingCustom ? widget.customBgBlur : 0.0;
    final rev = usingCustom
        ? widget.customBgRev
        : (widget.assetPackRev != 0
              ? widget.assetPackRev
              : BlueSkinController.instance.assetRevFor(widget.skin.id));
    final pixelArt =
        !usingCustom && BlueSkinController.isPixelArtSkin(widget.skin.id);
    Widget staticBackdrop() => RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        willChange: false,
        painter: _BackdropPainter(widget.skin, widget.dark, widget.page, live),
      ),
    );
    Widget photoLayer = const SizedBox.shrink();
    if (hasPhoto) {
      final mq = MediaQuery.maybeOf(context);
      final targetW = mq != null
          ? (mq.size.width * mq.devicePixelRatio).round().clamp(480, 1920)
          : 1280;
      Widget img = Image.file(
        File(path),
        key: ValueKey<String>('$path#$rev'),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        cacheWidth: targetW,
        gaplessPlayback: true,
        filterQuality: pixelArt ? FilterQuality.none : FilterQuality.low,
        errorBuilder: (_, _, _) => staticBackdrop(),
      );
      if (blurSigma > 0.2) {
        img = ClipRect(
          child: ImageFiltered(
            imageFilter: ui.ImageFilter.blur(
              sigmaX: blurSigma,
              sigmaY: blurSigma,
            ),
            child: img,
          ),
        );
      }
      photoLayer = RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            img,
            ColoredBox(color: widget.page.withValues(alpha: scrimAlpha)),
          ],
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (!hasPhoto) staticBackdrop() else photoLayer,
        if (live)
          RepaintBoundary(
            child: CustomPaint(
              willChange: true,
              painter: _AmbientPainter(
                widget.skin,
                widget.dark,
                _ambientSource,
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
    if (size.width <= 0 || size.height <= 0) return;
    final key = (skin.id, dark, size.width.round(), size.height.round());
    final pic = _thumbPictureCache.obtain(key, () {
      final rec = ui.PictureRecorder();
      _paintUncached(Canvas(rec, Offset.zero & size), size);
      return rec.endRecording();
    });
    canvas.drawPicture(pic);
  }

  void _paintUncached(Canvas canvas, Size size) {
    final b = dark ? Brightness.dark : Brightness.light;
    final sf = skin.surfacesFor(skin.resolve(b));
    final page =
        sf?.page ?? (dark ? const Color(0xFF0F1420) : const Color(0xFFEFF3FA));
    final card = sf?.card ?? (dark ? const Color(0xFF1A2130) : _white);
    final fg = sf?.fg ?? (dark ? _white : const Color(0xFF0F172A));
    final dk = skin.resolve(b) == Brightness.dark;
    final w = size.width, h = size.height;
    final full = Offset.zero & size;
    final gradCols = skin.preview.length >= 2
        ? <Color>[
            dk && !skin.fixedBrightness ? page : skin.preview.first,
            Color.lerp(
              dk && !skin.fixedBrightness ? page : skin.preview.first,
              skin.preview.last,
              dk ? 0.34 : 0.26,
            )!,
          ]
        : <Color>[page, page];
    canvas.drawRect(
      full,
      Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(w, h), gradCols),
    );
    _radial(
      canvas,
      Offset(w * 0.82, h * 0.2),
      math.min(w, h) * 0.65,
      skin.primaryFor(dk).withValues(alpha: dk ? 0.24 : 0.2),
    );
    final win = Rect.fromLTWH(w * 0.12, h * 0.14, w * 0.76, h * 0.58);
    final edge = SkinBorder(
      edge: skin.edge,
      radius: BorderRadius.circular(skin.r(10)),
      tone: sf?.line ?? skin.primary,
      side:
          skin.edge == SkinEdge.soft ||
              skin.edge == SkinEdge.fluent ||
              skin.edge == SkinEdge.flat
          ? BorderSide(color: fg.withValues(alpha: 0.14))
          : BorderSide.none,
    );
    canvas.drawPath(
      edge.getOuterPath(win),
      Paint()..color = card.withValues(alpha: 1),
    );
    edge.paint(canvas, win);
    if (skin.framed) {
      final bar = Rect.fromLTWH(win.left + 2, win.top + 2, win.width - 4, 9);
      if (skin.id == BlueSkinId.aqua) {
        canvas.drawRect(bar, Paint()..color = const Color(0xFFE8ECF2));
        for (final (dx, tc) in <(double, Color)>[
          (5, const Color(0xFFFF5F57)),
          (11, const Color(0xFFFEBC2E)),
          (17, const Color(0xFF28C840)),
        ]) {
          canvas.drawCircle(
            Offset(bar.left + dx, bar.center.dy),
            2.1,
            Paint()..color = tc,
          );
        }
      } else if (skin.id == BlueSkinId.platinum) {
        canvas.drawRect(bar, Paint()..color = const Color(0xFFDDDDDD));
        final st = Paint()..color = const Color(0xFF9E9E9E);
        for (var y = bar.top + 2; y < bar.bottom - 1; y += 2) {
          canvas.drawLine(
            Offset(bar.left + 4, y),
            Offset(bar.right - 4, y),
            st,
          );
        }
      } else {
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
    if (hasSkinEmblem(skin.id)) {
      paintSkinEmblem(
        canvas,
        Offset(win.right - 22, win.center.dy + 1),
        16,
        skin.id,
        dark: dk,
      );
    } else {
      final orbC = Offset(win.right - 16, win.center.dy + 2);
      canvas.drawCircle(orbC, 8.5, Paint()..color = skin.gradRun.last);
      canvas.drawCircle(orbC, 3, Paint()..color = skin.onPrimary);
    }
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
  Widget build(BuildContext context) {
    final ctrl = BlueSkinController.instance;
    final thumbPath =
        ctrl.assetPathFor(skin.id, SkinAssetSlot.thumb) ??
        ctrl.assetPathFor(skin.id, SkinAssetSlot.backdrop);
    if (thumbPath != null) {
      final pixelArt = BlueSkinController.isPixelArtSkin(skin.id);
      final emblemPath = ctrl.assetPathFor(skin.id, SkinAssetSlot.emblem);
      return RepaintBoundary(
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            Image.file(
              File(thumbPath),
              key: ValueKey<String>('$thumbPath#${ctrl.assetRevFor(skin.id)}'),
              fit: BoxFit.cover,
              cacheWidth: 240,
              gaplessPlayback: true,
              filterQuality: pixelArt ? FilterQuality.none : FilterQuality.low,
              errorBuilder: (_, _, _) => CustomPaint(
                isComplex: true,
                willChange: false,
                painter: _ThumbPainter(skin, dark),
                size: Size.infinite,
              ),
            ),
            if (emblemPath != null)
              Positioned(
                right: 5,
                bottom: 5,
                child: Image.file(
                  File(emblemPath),
                  key: ValueKey<String>(
                    '$emblemPath#${ctrl.assetRevFor(skin.id)}',
                  ),
                  width: 22,
                  height: 22,
                  fit: BoxFit.contain,
                  cacheWidth: 64,
                  cacheHeight: 64,
                  gaplessPlayback: true,
                  filterQuality: pixelArt
                      ? FilterQuality.none
                      : FilterQuality.medium,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
          ],
        ),
      );
    }
    return RepaintBoundary(
      child: CustomPaint(
        isComplex: true,
        willChange: false,
        painter: _ThumbPainter(skin, dark),
        size: Size.infinite,
      ),
    );
  }
}

Color skinOrbInk(
  BlueSkin skin, {
  required bool running,
  required bool busy,
}) => switch (skin.id) {
  BlueSkinId.win95 ||
  BlueSkinId.win98 ||
  BlueSkinId.platinum => running ? _white : _black,
  BlueSkinId.dos => running ? _black : _white,
  BlueSkinId.terminal =>
    running ? const Color(0xFF001A08) : const Color(0xFF33FF66),
  BlueSkinId.gameboy => const Color(0xFF9BBC0F),
  BlueSkinId.win10 =>
    running ? _white : skin.primaryFor(BlueSkinController.instance.dark),
  BlueSkinId.win11 => running ? skin.onPrimary : skin.primary,
  BlueSkinId.material =>
    running
        ? (BlueSkinController.instance.dark ? const Color(0xFF381E72) : _white)
        : skin.primaryFor(BlueSkinController.instance.dark),
  BlueSkinId.steampunk =>
    running ? const Color(0xFF1C1006) : const Color(0xFFF5D89E),
  BlueSkinId.blueprint =>
    running ? const Color(0xFF072B59) : const Color(0xFFF4F9FF),
  BlueSkinId.sakura =>
    running ? _white : skin.primaryFor(BlueSkinController.instance.dark),
  BlueSkinId.eink =>
    running ? const Color(0xFFF7F6F2) : const Color(0xFF111111),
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
  BlueSkinId.cinnamoroll || BlueSkinId.melody || BlueSkinId.animalcrossing =>
    running ? _white : skin.primaryFor(BlueSkinController.instance.dark),
  BlueSkinId.kuromi =>
    running ? const Color(0xFF170E24) : const Color(0xFFFF5CA8),
  BlueSkinId.pompompurin =>
    running ? const Color(0xFFFFFBF0) : const Color(0xFF7A4424),
  BlueSkinId.paladin =>
    running ? const Color(0xFFF7F3E8) : const Color(0xFFD4AC62),
  BlueSkinId.rct => running ? _white : const Color(0xFF182118),
  BlueSkinId.minecraft => _white,
  BlueSkinId.zelda =>
    running ? const Color(0xFF0A141E) : const Color(0xFF38C9FF),
  BlueSkinId.pokemon =>
    running ? const Color(0xFF1B2430) : const Color(0xFFE03434),
  _ => _white,
};

class SkinOrbPainter extends CustomPainter {
  const SkinOrbPainter({
    required this.skin,
    double phase = 0.0,
    double morph = 0.0,
    this.phaseListenable,
    this.morphListenable,
    this.stepped = false,
    required this.running,
    required this.busy,
    super.repaint,
  }) : _staticPhase = phase,
       _staticMorph = morph;

  final BlueSkin skin;
  final double _staticPhase;
  final double _staticMorph;
  final ValueListenable<double>? phaseListenable;
  final ValueListenable<double>? morphListenable;
  final bool stepped;
  final bool running;
  final bool busy;

  double get phase {
    final raw = phaseListenable?.value ?? _staticPhase;
    return stepped ? (raw * 48.0).floorToDouble() / 48.0 : raw;
  }

  double get morph => (morphListenable?.value ?? _staticMorph).clamp(0.0, 1.0);

  static bool handles(BlueSkinId id) =>
      id != BlueSkinId.aurora && id != BlueSkinId.glass;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        _win98(canvas, c, r);
      case BlueSkinId.dos:
        _dos(canvas, c, r);
      case BlueSkinId.terminal:
        _terminal(canvas, c, r);
      case BlueSkinId.gameboy:
        _gameboy(canvas, c, r);
      case BlueSkinId.winxp ||
          BlueSkinId.win7 ||
          BlueSkinId.vaporwave ||
          BlueSkinId.vista ||
          BlueSkinId.aqua:
        _glossy(canvas, c, r);
      case BlueSkinId.metro || BlueSkinId.win10:
        _metro(canvas, c, r);
      case BlueSkinId.win11:
        _fluent(canvas, c, r);
      case BlueSkinId.platinum:
        _platinum(canvas, c, r);
      case BlueSkinId.material:
        _cookie(canvas, c, r);
      case BlueSkinId.steampunk:
        _gear(canvas, c, r);
      case BlueSkinId.blueprint:
        _reticle(canvas, c, r);
      case BlueSkinId.sakura:
        _blossom(canvas, c, r);
      case BlueSkinId.eink:
        _eink(canvas, c, r);
      case BlueSkinId.cyberpunk:
        _neon(canvas, c, r);
      case BlueSkinId.classical:
        _wax(canvas, c, r);
      case BlueSkinId.inkwash:
        _seal(canvas, c, r);
      case BlueSkinId.cinnamoroll:
        _cloudOrb(canvas, c, r);
      case BlueSkinId.melody:
        _blossom(canvas, c, r);
      case BlueSkinId.kuromi:
        _kuromiOrb(canvas, c, r);
      case BlueSkinId.pompompurin:
        _puddingOrb(canvas, c, r);
      case BlueSkinId.paladin:
        _jadeOrb(canvas, c, r);
      case BlueSkinId.rct:
        _coasterOrb(canvas, c, r);
      case BlueSkinId.minecraft:
        _mcBlockOrb(canvas, c, r);
      case BlueSkinId.zelda:
        _sheikahOrb(canvas, c, r);
      case BlueSkinId.pokemon:
        _pokeballOrb(canvas, c, r);
      case BlueSkinId.animalcrossing:
        _leafOrb(canvas, c, r);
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
      c.drawRect(face, _fill(g.withValues(alpha: 0.35)));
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
      BlueSkinId.vista =>
        busy
            ? (
                const <Color>[Color(0xFFFFD87A), Color(0xFF7A4B08)],
                const Color(0xFFF5B841),
              )
            : (running
                  ? (
                      const <Color>[Color(0xFF7FF5D8), Color(0xFF0A4D46)],
                      const Color(0xFF28B8A0),
                    )
                  : (
                      const <Color>[Color(0xFF3E6578), Color(0xFF0B1C26)],
                      const Color(0xFF5CE1E6),
                    )),
      BlueSkinId.aqua =>
        busy
            ? (
                const <Color>[Color(0xFFFFD978), Color(0xFFE08800)],
                const Color(0xFFE59900),
              )
            : (running
                  ? (
                      const <Color>[Color(0xFF8BE2FF), Color(0xFF0A5FE0)],
                      const Color(0xFF0A6CFF),
                    )
                  : (
                      const <Color>[Color(0xFFA8CCF8), Color(0xFF2D6FD6)],
                      const Color(0xFF38A8FF),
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
        _fill(aura.withValues(alpha: 0.35 + 0.2 * pulse)),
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
    if (skin.id == BlueSkinId.win7 ||
        skin.id == BlueSkinId.vista ||
        skin.id == BlueSkinId.aqua) {
      c.drawCircle(
        o + Offset(0, rad * 0.45),
        rad * 0.42,
        _fill(aura.withValues(alpha: 0.38)),
      );
    }
  }

  void _metro(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.62, height: r * 1.62);
    final is10 = skin.id == BlueSkinId.win10;
    final dk = BlueSkinController.instance.dark;
    final col = is10
        ? (busy
              ? const Color(0xFFD88400)
              : (running
                    ? skin.primaryFor(dk)
                    : (dk ? const Color(0xFF292929) : const Color(0xFFE8EEF5))))
        : (busy
              ? const Color(0xFFDA532C)
              : (running ? const Color(0xFF00ABA9) : const Color(0xFF3A2766)));
    c.drawRect(face, _fill(col));
    if (is10 && !running && !busy) {
      c.drawRect(
        face.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = skin.primaryFor(dk).withValues(alpha: 0.65),
      );
    }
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
      ..color = col.withValues(alpha: 0.35 * flick);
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
      _fill(const Color(0x40402A10)),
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
          ..color = const Color(0xFF1C1A18).withValues(alpha: 0.35 * (1 - wp)),
      );
    }
    if (running) {
      c.drawPath(path, _fill(red.withValues(alpha: 0.35)));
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
          ..color = red.withValues(alpha: 0.12),
      );
    }
    c.restore();
  }

  void _platinum(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.54, height: r * 1.54);
    final border = SkinBorder(
      edge: SkinEdge.platinum,
      radius: const BorderRadius.all(Radius.circular(4)),
      role: SkinRole.button,
      pressed: running,
    );
    c.drawPath(
      border.getOuterPath(face),
      Paint()
        ..shader = ui.Gradient.linear(
          face.topCenter,
          face.bottomCenter,
          running
              ? const <Color>[Color(0xFF6666CC), Color(0xFF333399)]
              : const <Color>[Color(0xFFF4F4F4), Color(0xFFD6D6D6)],
        ),
    );
    border.paint(c, face);
    if (busy) {
      final bar = Rect.fromLTWH(
        face.left + 5,
        face.bottom - 9,
        face.width - 10,
        4,
      );
      c.save();
      c.clipRect(bar);
      final shift = (phase * 24) % 8;
      final p = Paint()..color = const Color(0xFF6666CC);
      for (var x = bar.left - 8 + shift; x < bar.right + 8; x += 8) {
        c.drawPath(
          Path()
            ..moveTo(x, bar.bottom)
            ..lineTo(x + 4, bar.top)
            ..lineTo(x + 8, bar.top)
            ..lineTo(x + 4, bar.bottom)
            ..close(),
          p,
        );
      }
      c.restore();
    }
  }

  void _cookie(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final prim = skin.primaryFor(dk);
    final rad = r * 0.78;
    c.save();
    c.translate(o.dx, o.dy);
    if (running || busy) {
      c.rotate(phase * math.pi * 2 * (busy ? 3 : 0.5));
    }
    final amp = 0.08 * (running || busy ? 1.0 : 0.35 + 0.65 * morph);
    final path = _scallop(Offset.zero, rad, amp, 9);
    c.drawPath(
      path,
      _fill(
        running
            ? prim
            : (dk ? const Color(0xFF363242) : const Color(0xFFEADDFF)),
      ),
    );
    c.restore();
  }

  void _gear(Canvas c, Offset o, double r) {
    final rad = r * 0.78;
    const teeth = 12;
    c.save();
    c.translate(o.dx, o.dy);
    final rot = phase * math.pi * 2 * (busy ? 4 : (running ? 0.8 : 0.0));
    c.rotate(rot);
    final gear = Path();
    const steps = teeth * 4;
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2;
      final outer = (i % 4 == 1 || i % 4 == 2) ? rad * 1.08 : rad * 0.9;
      final pt = Offset(math.cos(a) * outer, math.sin(a) * outer);
      i == 0 ? gear.moveTo(pt.dx, pt.dy) : gear.lineTo(pt.dx, pt.dy);
    }
    gear.close();
    c.drawPath(
      gear,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-rad * 0.25, -rad * 0.25),
          rad * 1.4,
          running
              ? const <Color>[
                  Color(0xFFF5CA76),
                  Color(0xFFC8822E),
                  Color(0xFF6B3E14),
                ]
              : const <Color>[
                  Color(0xFF8C6A42),
                  Color(0xFF4F3720),
                  Color(0xFF2B1C10),
                ],
          const <double>[0, 0.6, 1],
        ),
    );
    c.drawPath(
      gear,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = const Color(0xFFE8B866).withValues(alpha: 0.75),
    );
    c.drawCircle(
      Offset.zero,
      rad * 0.62,
      _fill(running ? const Color(0xFFD4953B) : const Color(0xFF1E140D)),
    );
    c.drawCircle(
      Offset.zero,
      rad * 0.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = const Color(0xFFE8B866),
    );
    c.restore();
  }

  void _reticle(Canvas c, Offset o, double r) {
    final rad = r * 0.78;
    const lineCol = Color(0xFFD8ECFF);
    if (running) {
      c.drawCircle(o, rad * 0.86, _fill(const Color(0xFF8CC8FF)));
    } else {
      c.drawCircle(o, rad * 0.86, _fill(const Color(0xFF072D5C)));
    }
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = lineCol;
    c.drawCircle(o, rad, stroke);
    c.drawCircle(o, rad * 0.86, stroke);
    for (var i = 0; i < 12; i++) {
      final a = i * math.pi / 6 + (busy ? phase * math.pi * 4 : 0);
      final r0 = i % 3 == 0 ? rad * 0.88 : rad * 0.94;
      c.drawLine(
        o + Offset(math.cos(a), math.sin(a)) * r0,
        o + Offset(math.cos(a), math.sin(a)) * (rad + 3),
        stroke,
      );
    }
  }

  void _blossom(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final rad = r * 0.78;
    c.save();
    c.translate(o.dx, o.dy);
    if (running || busy) {
      c.rotate(phase * math.pi * 2 * (busy ? 2.5 : 0.35));
    }
    final path = _scallop(Offset.zero, rad, 0.11, 5);
    final cols = running
        ? const <Color>[Color(0xFFFFA8C5), Color(0xFFD84B78)]
        : (dk
              ? const <Color>[Color(0xFF472838), Color(0xFF2B1822)]
              : const <Color>[Color(0xFFFFEBF1), Color(0xFFFAD1DF)]);
    c.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.radial(
          Offset(-rad * 0.2, -rad * 0.25),
          rad * 1.35,
          cols,
        ),
    );
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = skin.primaryFor(dk).withValues(alpha: 0.65),
    );
    c.restore();
  }

  void _eink(Canvas c, Offset o, double r) {
    final rad = r * 0.76;
    const ink = Color(0xFF141414);
    const paper = Color(0xFFFAF9F5);
    if (running) {
      c.drawCircle(o, rad, _fill(ink));
      c.drawCircle(
        o,
        rad - 3.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = paper,
      );
    } else {
      c.drawCircle(o, rad, _fill(paper));
      c.drawCircle(
        o,
        rad,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ink,
      );
      c.drawCircle(
        o,
        rad - 4,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9
          ..color = ink,
      );
    }
    if (busy && (phase * 6).floor().isEven) {
      c.drawArc(
        Rect.fromCircle(center: o, radius: rad + 4),
        0,
        math.pi,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = ink,
      );
    }
  }

  void _cloudOrb(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final rad = r * 0.78;
    final path = _scallop(o, rad, 0.09, 8);
    final cols = running
        ? const <Color>[Color(0xFF8BD3FF), Color(0xFF4AA8EC)]
        : (dk
              ? const <Color>[Color(0xFF233852), Color(0xFF172638)]
              : const <Color>[Color(0xFFFFFFFF), Color(0xFFDDF1FF)]);
    c.drawPath(
      path,
      Paint()
        ..shader = ui.Gradient.radial(
          o - Offset(rad * 0.2, rad * 0.25),
          rad * 1.35,
          cols,
        ),
    );
    c.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = skin.primaryFor(dk).withValues(alpha: 0.72),
    );
  }

  void _kuromiOrb(Canvas c, Offset o, double r) {
    final rad = r * 0.78;
    final body = running
        ? const <Color>[Color(0xFFFF5CA8), Color(0xFFB46BFF)]
        : const <Color>[Color(0xFF322247), Color(0xFF1A1126)];
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.linear(
          o - Offset(rad, rad),
          o + Offset(rad, rad),
          body,
        ),
    );
    c.drawCircle(
      o,
      rad + 1.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = running ? const Color(0xFFFF9BD0) : const Color(0xCCFF5CA8),
    );
  }

  void _puddingOrb(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final rad = r * 0.78;
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.linear(
          o - Offset(0, rad),
          o + Offset(0, rad),
          running
              ? const <Color>[Color(0xFF9E5A2E), Color(0xFF6B391C)]
              : (dk
                    ? const <Color>[Color(0xFF4A3622), Color(0xFF2B1E12)]
                    : const <Color>[Color(0xFFFFE58F), Color(0xFFF5B82E)]),
        ),
    );
    c.drawArc(
      Rect.fromCircle(center: o, radius: rad),
      math.pi * 1.08,
      math.pi * 0.84,
      true,
      _fill(const Color(0xFF7A4424).withValues(alpha: running ? 0.55 : 0.85)),
    );
    c.drawCircle(
      o,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF7A4424),
    );
  }

  void _jadeOrb(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final rad = r * 0.76;
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.radial(
          o - Offset(rad * 0.25, rad * 0.25),
          rad * 1.3,
          running
              ? const <Color>[Color(0xFF56C9B5), Color(0xFF1D665C)]
              : (dk
                    ? const <Color>[Color(0xFF20383E), Color(0xFF112024)]
                    : const <Color>[Color(0xFFEEE8D8), Color(0xFFD5CCB8)]),
        ),
    );
    c.drawCircle(
      o,
      rad + 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFD4AC62),
    );
    c.drawArc(
      Rect.fromCircle(center: o, radius: rad + 6),
      phase * math.pi * 2,
      math.pi * 0.75,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xCC56C9B5),
    );
  }

  void _coasterOrb(Canvas c, Offset o, double r) {
    final face = Rect.fromCenter(center: o, width: r * 1.56, height: r * 1.56);
    c.drawRect(
      face,
      Paint()
        ..shader = ui.Gradient.linear(
          face.topCenter,
          face.bottomCenter,
          running
              ? const <Color>[Color(0xFFE54937), Color(0xFFB3281C)]
              : const <Color>[Color(0xFFE1E5DC), Color(0xFFC2C9BD)],
        ),
    );
    SkinBorder(
      edge: SkinEdge.bevel,
      role: SkinRole.button,
      pressed: running,
    ).paint(c, face);
  }

  void _mcBlockOrb(Canvas c, Offset o, double r) {
    final side = r * 1.52;
    final face = Rect.fromCenter(center: o, width: side, height: side);
    c.drawRect(
      face,
      _fill(running ? const Color(0xFF3FE0D0) : const Color(0xFF5D9B3A)),
    );
    c.drawRect(
      Rect.fromLTWH(face.left, face.top, side, side * 0.24),
      _fill(running ? const Color(0xFF7AF2E6) : const Color(0xFF74BF4B)),
    );
    SkinBorder(
      edge: SkinEdge.pixel,
      role: SkinRole.button,
      pressed: running,
      tone: const Color(0xFF1D1D1D),
    ).paint(c, face);
  }

  void _sheikahOrb(Canvas c, Offset o, double r) {
    final rad = r * 0.78;
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.radial(
          o,
          rad,
          running
              ? const <Color>[Color(0xFF5CE1FF), Color(0xFF1D8AC8)]
              : const <Color>[Color(0xFF222E3D), Color(0xFF121820)],
        ),
    );
    c.drawCircle(
      o,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFFD4AF5A),
    );
    c.drawArc(
      Rect.fromCircle(center: o, radius: rad + 5),
      phase * math.pi * 2,
      math.pi * 1.1,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = const Color(0xFF38C9FF),
    );
  }

  void _pokeballOrb(Canvas c, Offset o, double r) {
    final rad = r * 0.8;
    final rect = Rect.fromCircle(center: o, radius: rad);
    c.drawArc(
      rect,
      math.pi,
      math.pi,
      true,
      _fill(running ? const Color(0xFFFF4B42) : const Color(0xFFD62E2E)),
    );
    c.drawArc(rect, 0, math.pi, true, _fill(const Color(0xFFF7F9FC)));
    c.drawLine(
      Offset(o.dx - rad, o.dy),
      Offset(o.dx + rad, o.dy),
      Paint()
        ..color = const Color(0xFF1E2430)
        ..strokeWidth = 4,
    );
    c.drawCircle(
      o,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFF1E2430),
    );
    c.drawCircle(o, rad * 0.34, _fill(const Color(0xFF1E2430)));
    c.drawCircle(
      o,
      rad * 0.26,
      _fill(running ? const Color(0xFFFFE047) : const Color(0xFFFFFFFF)),
    );
  }

  void _leafOrb(Canvas c, Offset o, double r) {
    final dk = BlueSkinController.instance.dark;
    final rad = r * 0.78;
    c.drawCircle(
      o,
      rad,
      Paint()
        ..shader = ui.Gradient.linear(
          o - Offset(rad, rad),
          o + Offset(rad, rad),
          running
              ? const <Color>[Color(0xFF5AD4A1), Color(0xFF289669)]
              : (dk
                    ? const <Color>[Color(0xFF263B33), Color(0xFF192822)]
                    : const <Color>[Color(0xFFFFFDF7), Color(0xFFE9F7EE)]),
        ),
    );
    c.drawCircle(
      o,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = skin.primaryFor(dk).withValues(alpha: 0.75),
    );
  }

  @override
  bool shouldRepaint(covariant SkinOrbPainter old) =>
      old.skin.id != skin.id ||
      old.running != running ||
      old.busy != busy ||
      old.stepped != stepped ||
      !identical(old.phaseListenable, phaseListenable) ||
      !identical(old.morphListenable, morphListenable) ||
      (phaseListenable == null && old._staticPhase != _staticPhase) ||
      (morphListenable == null && old._staticMorph != _staticMorph);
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
