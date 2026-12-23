part of 'simple_workbench.dart';

BlueSkin get _sk => BlueSkinController.instance.skin;
bool get _skDk => BlueSkinController.instance.dark;
SkinSurfaces? get _skSurf => _sk.isDefault
    ? null
    : _sk.surfacesFor(_skDk ? Brightness.dark : Brightness.light);

ThemeData? _skThemeBase;
BlueSkinId? _skThemeId;
ThemeData? _skThemeOut;

ThemeData _skinTheme(ThemeData base) {
  final skin = _sk;
  var out = _skThemeOut;
  if (out == null || !identical(base, _skThemeBase) || skin.id != _skThemeId) {
    if (skin.isDefault) {
      out = base;
    } else {
      final scheme = skin.schemeFor(base.colorScheme);
      out = base.copyWith(
        colorScheme: scheme,
        elevatedColorScheme: scheme.brightness == Brightness.dark
            ? scheme.elevated
            : scheme,
        fontFamily: skin.fontFamily,
        fontFamilyFallback: skin.fontFallback,
      );
    }
    _skThemeBase = base;
    _skThemeId = skin.id;
    _skThemeOut = out;
  }
  BlueSkinController.instance.dark = out.brightness == Brightness.dark;
  return out;
}

Color _skBg(BuildContext c, SurfaceLevel lvl) {
  final sf = _skSurf;
  final base = sf == null
      ? lvl.colorOf(c.colorScheme)
      : switch (lvl) {
          SurfaceLevel.page => sf.page,
          SurfaceLevel.card => sf.card,
          SurfaceLevel.block => sf.block,
          SurfaceLevel.inset => sf.inset,
        };
  if (BlueSkinController.instance.hasCustomBg) {
    if (lvl == SurfaceLevel.card) {
      return base.withValues(alpha: math.min(base.a, 0.84));
    }
    if (lvl == SurfaceLevel.block) {
      return base.withValues(alpha: math.min(base.a, 0.78));
    }
  }
  return base;
}

bool get _skRetro => switch (_sk.edge) {
  SkinEdge.bevel ||
  SkinEdge.dos ||
  SkinEdge.pixel ||
  SkinEdge.crt ||
  SkinEdge.platinum ||
  SkinEdge.mono => true,
  _ => false,
};

bool get _skBouncy =>
    _sk.motion > 0 && _sk.motionKind != SkinMotion.stepped && !_skRetro;

OutlinedBorder _skShape(
  double r, {
  Color? border,
  double borderWidth = 1.0,
  SkinRole? role,
  bool pressed = false,
  bool keepRound = false,
  BorderRadius? br,
}) {
  final s = _sk;
  final side = border != null
      ? BorderSide(color: border, width: borderWidth)
      : BorderSide.none;
  if (s.isDefault) {
    return RoundedSuperellipseBorder(
      borderRadius: br ?? BorderRadius.circular(r < 1 ? 1 : r),
      side: side,
    );
  }
  final rad = br != null
      ? (keepRound ? br : br * s.radius)
      : BorderRadius.circular(keepRound ? r : s.r(r));
  if (role == null || keepRound || s.edge == SkinEdge.soft) {
    return RoundedSuperellipseBorder(borderRadius: rad, side: side);
  }
  return SkinBorder(
    edge: s.edge,
    radius: rad,
    role: role,
    pressed: pressed,
    tone: _skLine(role),
    side: side,
  );
}

Color _skLine(SkinRole role) {
  final s = _sk;
  double a(double card, double block, double button, double input) =>
      switch (role) {
        SkinRole.card || SkinRole.solid => card,
        SkinRole.block => block,
        SkinRole.button => button,
        SkinRole.input => input,
      };
  return switch (s.id) {
    BlueSkinId.winxp => switch (role) {
      SkinRole.card => const Color(0xFF9DB2D6),
      SkinRole.block => const Color(0xFFC5D3E8),
      SkinRole.button || SkinRole.solid => const Color(0xFF003C74),
      SkinRole.input => const Color(0xFF7F9DB9),
    },
    BlueSkinId.win7 => switch (role) {
      SkinRole.card => const Color(0xFFABB8C8),
      SkinRole.block => const Color(0xFFC9D6E5),
      SkinRole.button => const Color(0xFF707070),
      SkinRole.solid => const Color(0xFF3C7FB1),
      SkinRole.input => const Color(0xFFABADB3),
    },
    BlueSkinId.vista => const Color(
      0xFF7AD7E8,
    ).withValues(alpha: a(0.5, 0.28, 0.45, 0.35)),
    BlueSkinId.win10 =>
      (_skDk ? const Color(0xFFFFFFFF) : const Color(0xFF000000)).withValues(
        alpha: a(0.22, 0.14, 0.28, 0.24),
      ),
    BlueSkinId.platinum => const Color(0xFF262626),
    BlueSkinId.aqua => switch (role) {
      SkinRole.card => const Color(0xFFB4C5DC),
      SkinRole.block => const Color(0xFFCBD8EA),
      SkinRole.button || SkinRole.solid => const Color(0xFF0B53B8),
      SkinRole.input => const Color(0xFF8EA4C2),
    },
    BlueSkinId.steampunk => const Color(
      0xFFD4953B,
    ).withValues(alpha: a(0.85, 0.5, 0.75, 0.55)),
    BlueSkinId.blueprint => const Color(
      0xFFD6EAFF,
    ).withValues(alpha: a(0.75, 0.45, 0.65, 0.55)),
    BlueSkinId.sakura =>
      (_skDk ? const Color(0xFFFF8EB3) : const Color(0xFFE07A9A)).withValues(
        alpha: a(0.45, 0.28, 0.42, 0.35),
      ),
    BlueSkinId.eink => const Color(0xFF141414),
    BlueSkinId.metro => const Color(0x00000000),
    BlueSkinId.cyberpunk => s.primary.withValues(
      alpha: a(0.55, 0.28, 0.4, 0.3),
    ),
    BlueSkinId.classical => const Color(
      0xFFC9A461,
    ).withValues(alpha: a(1, 0.7, 0.85, 0.7)),
    BlueSkinId.inkwash => const Color(
      0xFF1C1A18,
    ).withValues(alpha: a(0.55, 0.32, 0.45, 0.4)),
    BlueSkinId.vaporwave => const Color(
      0xFFFF71CE,
    ).withValues(alpha: a(0.6, 0.35, 0.5, 0.4)),
    BlueSkinId.terminal => const Color(
      0xFF33FF66,
    ).withValues(alpha: a(0.6, 0.3, 0.5, 0.4)),
    BlueSkinId.gameboy => const Color(0xFF0F380F),
    BlueSkinId.dos => const Color(0xFF55FFFF),
    BlueSkinId.win95 ||
    BlueSkinId.win98 ||
    BlueSkinId.rct => const Color(0xFF808080),
    BlueSkinId.cinnamoroll =>
      (_skDk ? const Color(0xFF8BD3FF) : const Color(0xFF5DB7F0)).withValues(
        alpha: a(0.5, 0.3, 0.45, 0.38),
      ),
    BlueSkinId.melody =>
      (_skDk ? const Color(0xFFFF8DB0) : const Color(0xFFE85D8A)).withValues(
        alpha: a(0.5, 0.3, 0.45, 0.38),
      ),
    BlueSkinId.kuromi => const Color(
      0xFFFF5CA8,
    ).withValues(alpha: a(0.6, 0.32, 0.5, 0.38)),
    BlueSkinId.pompompurin =>
      (_skDk ? const Color(0xFFF5B82E) : const Color(0xFF8C4E27)).withValues(
        alpha: a(0.55, 0.32, 0.5, 0.4),
      ),
    BlueSkinId.paladin =>
      (_skDk ? const Color(0xFFD4AC62) : const Color(0xFF237A6E)).withValues(
        alpha: a(0.8, 0.48, 0.68, 0.52),
      ),
    BlueSkinId.minecraft =>
      _skDk ? const Color(0xFF666E68) : const Color(0xFF3A3A3A),
    BlueSkinId.zelda => const Color(
      0xFFD4AF5A,
    ).withValues(alpha: a(0.85, 0.5, 0.72, 0.55)),
    BlueSkinId.pokemon =>
      (_skDk ? const Color(0xFFFFCB05) : const Color(0xFF2A75BB)).withValues(
        alpha: a(0.55, 0.34, 0.5, 0.4),
      ),
    BlueSkinId.animalcrossing =>
      (_skDk ? const Color(0xFF5AD4A1) : const Color(0xFF2EA374)).withValues(
        alpha: a(0.5, 0.3, 0.46, 0.38),
      ),
    _ => _skSurf?.line ?? const Color(0x1F000000),
  };
}

List<BoxShadow>? _skShadows(int lvl) {
  final s = _sk;
  final hi = lvl > 1;
  if (s.isDefault) return null;
  switch (s.edge) {
    case SkinEdge.soft:
      return null;
    case SkinEdge.bevel ||
        SkinEdge.dos ||
        SkinEdge.crt ||
        SkinEdge.pixel ||
        SkinEdge.flat ||
        SkinEdge.ink ||
        SkinEdge.draft ||
        SkinEdge.mono:
      return const <BoxShadow>[];
    case SkinEdge.platinum:
      return <BoxShadow>[
        BoxShadow(
          color: const Color(0x26000000),
          offset: Offset(hi ? 2 : 1, hi ? 2 : 1),
        ),
      ];
    case SkinEdge.vapor:
      return <BoxShadow>[
        BoxShadow(
          color: Color(hi ? 0xCC01CDFE : 0x9901CDFE),
          offset: Offset(hi ? 6 : 4, hi ? 6 : 4),
        ),
      ];
    case SkinEdge.neon:
      return <BoxShadow>[
        BoxShadow(
          color: s.primary.withValues(alpha: hi ? 0.22 : 0.12),
          blurRadius: hi ? 12 : 7,
        ),
      ];
    case SkinEdge.gilded || SkinEdge.rivet:
      return <BoxShadow>[
        BoxShadow(
          color: const Color(0x381A0E05),
          offset: Offset(0, hi ? 6 : 3),
          blurRadius: hi ? 12 : 6,
        ),
      ];
    case SkinEdge.luna:
      return <BoxShadow>[
        BoxShadow(
          color: Color(hi ? 0x4D000000 : 0x33000000),
          offset: Offset(hi ? 2 : 1, hi ? 4 : 2),
          blurRadius: hi ? 8 : 3,
        ),
      ];
    case SkinEdge.aero || SkinEdge.sheen || SkinEdge.gel:
      return <BoxShadow>[
        BoxShadow(
          color: Color(hi ? 0x3D000000 : 0x22000000),
          offset: Offset(0, hi ? 5 : 2.5),
          blurRadius: hi ? 12 : 6,
        ),
      ];
    case SkinEdge.petal:
      return <BoxShadow>[
        BoxShadow(
          color: const Color(0x1FD84B78),
          offset: Offset(0, hi ? 5 : 2.5),
          blurRadius: hi ? 12 : 6,
        ),
      ];
    case SkinEdge.fluent:
      final dk = _skDk;
      return <BoxShadow>[
        BoxShadow(
          color: Color(
            hi
                ? (dk ? 0x59000000 : 0x20000000)
                : (dk ? 0x38000000 : 0x0E000000),
          ),
          offset: Offset(0, hi ? 5 : 2),
          blurRadius: hi ? 12 : 4,
        ),
      ];
  }
}

List<BoxShadow>? _skSolidShadow(Color ac) {
  final s = _sk;
  if (s.isDefault || s.edge == SkinEdge.soft || s.edge == SkinEdge.petal) {
    return <BoxShadow>[
      BoxShadow(
        color: ac.withValues(alpha: 0.28),
        blurRadius: 12,
        offset: const Offset(0, 4),
      ),
    ];
  }
  return switch (s.edge) {
    SkinEdge.neon => <BoxShadow>[
      BoxShadow(color: ac.withValues(alpha: 0.45), blurRadius: 14),
    ],
    SkinEdge.vapor => const <BoxShadow>[
      BoxShadow(color: Color(0xCC01CDFE), offset: Offset(3, 3)),
    ],
    SkinEdge.aero ||
    SkinEdge.luna ||
    SkinEdge.sheen ||
    SkinEdge.gel ||
    SkinEdge.rivet => <BoxShadow>[
      BoxShadow(
        color: ac.withValues(alpha: 0.34),
        blurRadius: 8,
        offset: const Offset(0, 2),
      ),
    ],
    _ => null,
  };
}

Gradient? _skBtnGrad() => switch (_sk.id) {
  BlueSkinId.winxp => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFFFFFFFF), Color(0xFFF3F2EC), Color(0xFFE3E0D3)],
  ),
  BlueSkinId.win7 => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      Color(0xFFF2F2F2),
      Color(0xFFEBEBEB),
      Color(0xFFDDDDDD),
      Color(0xFFCFCFCF),
    ],
    stops: <double>[0, 0.45, 0.5, 1],
  ),
  BlueSkinId.vista => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFF2D4352), Color(0xFF1D2E3B), Color(0xFF101C24)],
    stops: <double>[0, 0.48, 1],
  ),
  BlueSkinId.aqua => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFFFFFFFF), Color(0xFFEAF1FC), Color(0xFFD6E6FD)],
  ),
  BlueSkinId.platinum => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[Color(0xFFF5F5F5), Color(0xFFDDDDDD)],
  ),
  _ => null,
};

typedef _WaveInk = ({
  Color line,
  Color? badge,
  Color? fg,
  Color? bg,
  Color? grid,
});

_WaveInk _skWaveInk(bool up, bool dk) {
  final s = _sk;
  return switch (s.id) {
    BlueSkinId.aurora => (
      line: up
          ? const Color(0xFF38BDF8)
          : (dk ? const Color(0xFF60A5FA) : const Color(0xFF2563EB)),
      badge: null,
      fg: null,
      bg: null,
      grid: null,
    ),
    BlueSkinId.win95 || BlueSkinId.win98 => (
      line: up ? const Color(0xFFFFFF00) : const Color(0xFF00FF00),
      badge: up ? const Color(0xFF000080) : const Color(0xFF006B3C),
      fg: up ? const Color(0xFFFFFF55) : const Color(0xFF55FF55),
      bg: const Color(0xFF000000),
      grid: const Color(0xFF008040),
    ),
    BlueSkinId.dos => (
      line: up ? const Color(0xFFFFFF55) : const Color(0xFF55FF55),
      badge: null,
      fg: up ? const Color(0xFFFFFF55) : const Color(0xFF55FF55),
      bg: const Color(0xFF000000),
      grid: const Color(0xFF008040),
    ),
    BlueSkinId.terminal => (
      line: up ? const Color(0xFF2EE6C5) : const Color(0xFF33FF66),
      badge: null,
      fg: null,
      bg: null,
      grid: const Color(0x3333FF66),
    ),
    BlueSkinId.blueprint => (
      line: up ? const Color(0xFFFFFFFF) : const Color(0xFF8CC8FF),
      badge: null,
      fg: const Color(0xFFFFFFFF),
      bg: const Color(0xFF072D5C),
      grid: const Color(0x2ECBE4FF),
    ),
    BlueSkinId.gameboy => (
      line: up ? const Color(0xFF306230) : const Color(0xFF0F380F),
      badge: null,
      fg: null,
      bg: null,
      grid: const Color(0x40306230),
    ),
    BlueSkinId.eink => (
      line: const Color(0xFF141414),
      badge: null,
      fg: null,
      bg: null,
      grid: const Color(0x26141414),
    ),
    _ => (
      line: up ? s.accentFor(dk) : s.primaryFor(dk),
      badge: null,
      fg: null,
      bg: null,
      grid: null,
    ),
  };
}

bool _skHasTaskbar(BlueSkin s) => switch (s.id) {
  BlueSkinId.dos ||
  BlueSkinId.win95 ||
  BlueSkinId.win98 ||
  BlueSkinId.winxp ||
  BlueSkinId.vista ||
  BlueSkinId.win7 ||
  BlueSkinId.metro ||
  BlueSkinId.win10 ||
  BlueSkinId.win11 ||
  BlueSkinId.terminal ||
  BlueSkinId.gameboy => true,
  _ => false,
};

double _skTaskbarH(BlueSkin s, bool wide) {
  if (s.id == BlueSkinId.metro) return 60;
  if (!wide) return 60;
  return s.id == BlueSkinId.win95 ||
          s.id == BlueSkinId.win98 ||
          s.id == BlueSkinId.dos
      ? 40
      : 46;
}

String _skClockText(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class _SkClock extends StatefulWidget {
  const _SkClock({required this.style});
  final TextStyle style;
  @override
  State<_SkClock> createState() => _SkClockState();
}

class _SkClockState extends State<_SkClock> {
  Timer? _timer;
  String _txt = _skClockText(DateTime.now());

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      final next = _skClockText(DateTime.now());
      if (mounted && next != _txt) setState(() => _txt = next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Text(_txt, maxLines: 1, style: widget.style);
}

class _SkFlagPainter extends CustomPainter {
  const _SkFlagPainter({this.mono});
  final Color? mono;

  @override
  void paint(Canvas canvas, Size size) {
    final g = size.width * 0.08;
    final w = (size.width - g) / 2, h = (size.height - g) / 2;
    final cols = mono != null
        ? <Color>[mono!, mono!, mono!, mono!]
        : const <Color>[
            Color(0xFFF25022),
            Color(0xFF7FBA00),
            Color(0xFF00A4EF),
            Color(0xFFFFB900),
          ];
    for (var i = 0; i < 4; i++) {
      final dx = (i % 2) * (w + g), dy = (i ~/ 2) * (h + g);
      canvas.drawRect(Rect.fromLTWH(dx, dy, w, h), Paint()..color = cols[i]);
    }
  }

  @override
  bool shouldRepaint(covariant _SkFlagPainter old) => old.mono != mono;
}

Widget _skFlag(double size, {Color? mono}) => CustomPaint(
  size: Size.square(size),
  painter: _SkFlagPainter(mono: mono),
);

class _SkOrbStartPainter extends CustomPainter {
  const _SkOrbStartPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, 0.4),
          colors: <Color>[
            Color(0xFF7FD0FF),
            Color(0xFF1F6FC0),
            Color(0xFF0B3C78),
          ],
          stops: <double>[0, 0.6, 1],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );
    canvas.drawCircle(
      c,
      r - 0.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0x99001B3A),
    );
    final gloss = Rect.fromLTWH(c.dx - r * 0.72, c.dy - r * 0.92, r * 1.44, r);
    canvas.drawOval(
      gloss,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xB3FFFFFF), Color(0x00FFFFFF)],
        ).createShader(gloss),
    );
  }

  @override
  bool shouldRepaint(covariant _SkOrbStartPainter old) => false;
}

BoxDecoration _skBarDeco(BlueSkin s) => switch (s.id) {
  BlueSkinId.win95 || BlueSkinId.win98 => const BoxDecoration(
    color: Color(0xFFC0C0C0),
    border: Border(top: BorderSide(color: Color(0xFFFFFFFF), width: 2)),
  ),
  BlueSkinId.winxp => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        Color(0xFF3F8CF3),
        Color(0xFF2C6BE0),
        Color(0xFF245EDB),
        Color(0xFF2259D6),
        Color(0xFF1C4CBF),
      ],
      stops: <double>[0, 0.1, 0.5, 0.9, 1],
    ),
  ),
  BlueSkinId.vista => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[Color(0xEB223440), Color(0xF20D171F), Color(0xF8060B10)],
      stops: <double>[0, 0.45, 1],
    ),
    border: Border(top: BorderSide(color: Color(0x807AD7E8))),
  ),
  BlueSkinId.win7 => const BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[Color(0xCC3A5068), Color(0xE6182333)],
    ),
    border: Border(top: BorderSide(color: Color(0x80FFFFFF))),
  ),
  BlueSkinId.win10 => const BoxDecoration(
    color: Color(0xF2101010),
    border: Border(top: BorderSide(color: Color(0x26FFFFFF))),
  ),
  BlueSkinId.win11 => BoxDecoration(
    color: _skDk ? const Color(0xF2202020) : const Color(0xF2F3F3F3),
    border: Border(
      top: BorderSide(
        color: _skDk ? const Color(0x1AFFFFFF) : const Color(0x1A000000),
      ),
    ),
  ),
  BlueSkinId.metro => const BoxDecoration(color: Color(0xF0101010)),
  BlueSkinId.terminal => const BoxDecoration(
    color: Color(0xFF000000),
    border: Border(top: BorderSide(color: Color(0x8033FF66))),
  ),
  BlueSkinId.dos => const BoxDecoration(color: Color(0xFF000000)),
  BlueSkinId.gameboy => const BoxDecoration(
    color: Color(0xFF306230),
    border: Border(top: BorderSide(color: Color(0xFF0F380F), width: 3)),
  ),
  _ => const BoxDecoration(),
};

class _SkTaskbar extends StatelessWidget {
  const _SkTaskbar({
    required this.skin,
    required this.selectedIndex,
    required this.onSelected,
    required this.wide,
    required this.sysBot,
  });
  final BlueSkin skin;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool wide;
  final double sysBot;

  void _tap(int i) {
    if (i != selectedIndex) HapticFeedback.selectionClick();
    onSelected(i);
  }

  Widget _press(Widget child, VoidCallback onTap) {
    final g = GestureDetector(behavior: _hOp, onTap: onTap, child: child);
    return _skBouncy ? ElasticPress(child: g) : g;
  }

  Color get _clockInk => switch (skin.id) {
    BlueSkinId.win95 || BlueSkinId.win98 => const Color(0xFF000000),
    BlueSkinId.win11 =>
      _skDk ? const Color(0xFFFFFFFF) : const Color(0xFF1A1A1A),
    BlueSkinId.terminal => const Color(0xFF33FF66),
    BlueSkinId.dos => const Color(0xFFFFFF55),
    _ => const Color(0xFFFFFFFF),
  };

  Widget? _start(BuildContext c) {
    final label = AppTextStyle.caption1.of(c, emphasized: true);
    final h = _skTaskbarH(skin, wide) - 8;
    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        return _press(
          DecoratedBox(
            decoration: const ShapeDecoration(
              color: Color(0xFFC0C0C0),
              shape: SkinBorder(edge: SkinEdge.bevel, role: SkinRole.button),
            ),
            child: SizedBox(
              height: h,
              child: Padding(
                padding: _ehv(6, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 5,
                  children: <Widget>[
                    _skFlag(14),
                    Text(
                      skin.id == BlueSkinId.win95 ? 'Start' : '开始',
                      style: label.copyWith(color: const Color(0xFF000000)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          () => _tap(0),
        );
      case BlueSkinId.winxp:
        return _press(
          DecoratedBox(
            decoration: const ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color(0xFF5DBA4B),
                  Color(0xFF3C9D2C),
                  Color(0xFF2E8B22),
                ],
              ),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(14),
                ),
              ),
              shadows: <BoxShadow>[
                BoxShadow(color: Color(0x66000000), offset: Offset(1, 0)),
              ],
            ),
            child: SizedBox(
              height: _skTaskbarH(skin, wide),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: <Widget>[
                    _skFlag(16),
                    Text(
                      '开始',
                      style: AppTextStyle.subheadline
                          .of(c, emphasized: true)
                          .copyWith(
                            color: const Color(0xFFFFFFFF),
                            fontStyle: FontStyle.italic,
                            shadows: const <Shadow>[
                              Shadow(
                                color: Color(0x80000000),
                                offset: Offset(1, 1),
                                blurRadius: 1,
                              ),
                            ],
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          () => _tap(0),
        );
      case BlueSkinId.vista || BlueSkinId.win7:
        return _press(
          Padding(
            padding: _ehv(6, 0),
            child: SizedBox.square(
              dimension: 38,
              child: CustomPaint(
                painter: const _SkOrbStartPainter(),
                child: Center(child: _skFlag(15)),
              ),
            ),
          ),
          () => _tap(0),
        );
      case BlueSkinId.win10:
        return _press(
          SizedBox(
            width: 44,
            height: _skTaskbarH(skin, wide),
            child: Center(child: _skFlag(16, mono: const Color(0xFFFFFFFF))),
          ),
          () => _tap(0),
        );
      case BlueSkinId.win11:
        return _press(
          SizedBox(
            width: 44,
            height: h,
            child: Center(child: _skFlag(18, mono: skin.primaryFor(_skDk))),
          ),
          () => _tap(0),
        );
      default:
        return null;
    }
  }

  Widget? _tray(BuildContext c) {
    final st = AppTextStyle.caption1
        .of(c, emphasized: true)
        .copyWith(
          color: _clockInk,
          fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
        );
    final clock = _SkClock(style: st);
    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        return Padding(
          padding: const EdgeInsets.only(left: 4),
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: Color(0xFFC0C0C0),
              shape: SkinBorder(
                edge: SkinEdge.bevel,
                role: SkinRole.button,
                pressed: true,
              ),
            ),
            child: SizedBox(
              height: _skTaskbarH(skin, wide) - 8,
              child: Padding(
                padding: _ehv(10, 0),
                child: Center(child: clock),
              ),
            ),
          ),
        );
      case BlueSkinId.winxp:
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[Color(0xFF1290E9), Color(0xFF0E77D9)],
            ),
            border: Border(left: BorderSide(color: Color(0xFF092E8A))),
          ),
          child: SizedBox(
            height: _skTaskbarH(skin, wide),
            child: Padding(
              padding: _ehv(14, 0),
              child: Center(child: clock),
            ),
          ),
        );
      case BlueSkinId.vista ||
          BlueSkinId.win7 ||
          BlueSkinId.win10 ||
          BlueSkinId.win11 ||
          BlueSkinId.terminal:
        return Padding(padding: _ehv(12, 0), child: clock);
      default:
        return null;
    }
  }

  Widget _tab(BuildContext c, int i) {
    final spec = _kDockSpecs[i];
    final sel = i == selectedIndex;
    final stacked = !wide || skin.id == BlueSkinId.metro;
    return Expanded(
      child: _press(
        TweenAnimationBuilder<double>(
          tween: Tween<double>(end: sel ? 1.0 : 0.0),
          duration: skin.ms(200),
          curve: skin.curve,
          builder: (ctx, t, _) => _tabBody(ctx, i, spec, sel, t, stacked),
        ),
        () => _tap(i),
      ),
    );
  }

  Widget _content(
    BuildContext c,
    _DockSpec spec,
    bool sel,
    Color fg,
    bool stacked, {
    Widget? icon,
    String? label,
  }) {
    final glyph =
        icon ??
        GlyphIcon(
          spec.glyph,
          size: stacked ? 18 : 16,
          color: fg,
          fill: sel ? 1 : 0,
        );
    final text = Text(
      label ?? spec.mobileLabel,
      maxLines: 1,
      style: AppTextStyle.caption2.of(c, emphasized: sel).copyWith(color: fg),
    );
    if (stacked) {
      return Column(
        mainAxisAlignment: _mC,
        spacing: 3,
        children: <Widget>[
          glyph,
          FittedBox(fit: BoxFit.scaleDown, child: text),
        ],
      );
    }
    return Row(
      mainAxisAlignment: _mC,
      spacing: 5,
      children: <Widget>[
        glyph,
        Flexible(
          child: FittedBox(fit: BoxFit.scaleDown, child: text),
        ),
      ],
    );
  }

  Widget _tabBody(
    BuildContext c,
    int i,
    _DockSpec spec,
    bool sel,
    double t,
    bool stacked,
  ) {
    final tc = t.clamp(0.0, 1.0);
    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 4),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: sel ? const Color(0xFFE4E4E4) : const Color(0xFFC0C0C0),
              shape: SkinBorder(
                edge: SkinEdge.bevel,
                role: SkinRole.button,
                pressed: sel,
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(3, sel ? 2 : 1, 3, sel ? 0 : 1),
              child: _content(c, spec, sel, const Color(0xFF000000), stacked),
            ),
          ),
        );
      case BlueSkinId.winxp:
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  Color.lerp(
                    const Color(0xFF3C81F3),
                    const Color(0xFF1E52B7),
                    tc,
                  )!,
                  Color.lerp(
                    const Color(0xFF2F6FE6),
                    const Color(0xFF1A48A8),
                    tc,
                  )!,
                ],
              ),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(3),
                side: BorderSide(
                  color: Color.lerp(
                    const Color(0x661941A5),
                    const Color(0xFF0F2F7A),
                    tc,
                  )!,
                ),
              ),
            ),
            child: Padding(
              padding: _ehv(3, 0),
              child: _content(c, spec, sel, const Color(0xFFFFFFFF), stacked),
            ),
          ),
        );
      case BlueSkinId.vista || BlueSkinId.win7:
        final glowCol = skin.id == BlueSkinId.vista
            ? const Color(0xFF5CE1E6)
            : const Color(0xFF7FD0FF);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  const Color(0x59FFFFFF).withValues(alpha: 0.35 * tc),
                  const Color(0x1AFFFFFF).withValues(alpha: 0.1 * tc),
                ],
              ),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(4),
                side: BorderSide(
                  color: const Color(0xFFFFFFFF).withValues(alpha: 0.5 * tc),
                ),
              ),
              shadows: tc > 0.05
                  ? <BoxShadow>[
                      BoxShadow(
                        color: glowCol.withValues(alpha: 0.35 * tc),
                        blurRadius: 10,
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: _ehv(3, 0),
              child: _content(c, spec, sel, const Color(0xFFFFFFFF), stacked),
            ),
          ),
        );
      case BlueSkinId.win10:
        final ac = skin.primaryFor(true);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1),
          child: ColoredBox(
            color: const Color(0xFFFFFFFF).withValues(alpha: 0.1 * tc),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  bottom: 3,
                  child: Padding(
                    padding: _ehv(3, 0),
                    child: _content(
                      c,
                      spec,
                      sel,
                      const Color(
                        0xFFFFFFFF,
                      ).withValues(alpha: 0.72 + 0.28 * tc),
                      stacked,
                    ),
                  ),
                ),
                Positioned(
                  left: 4 * (1 - tc),
                  right: 4 * (1 - tc),
                  bottom: 0,
                  height: 3,
                  child: ColoredBox(color: ac.withValues(alpha: tc)),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.win11:
        final ink = _skDk ? const Color(0xFFFFFFFF) : const Color(0xFF1A1A1A);
        final ac = skin.primaryFor(_skDk);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: (_skDk ? const Color(0xFFFFFFFF) : const Color(0xFF000000))
                  .withValues(alpha: (_skDk ? 0.07 : 0.05) * tc),
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(5),
              ),
            ),
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  bottom: 5,
                  child: _content(
                    c,
                    spec,
                    sel,
                    sel ? ac : ink.withValues(alpha: 0.82),
                    stacked,
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 1,
                  child: Center(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: Color.lerp(ink.withValues(alpha: 0), ac, tc),
                        shape: RoundedSuperellipseBorder(
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      child: SizedBox(width: 6 + 12 * tc, height: 3),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.metro:
        final page =
            skin.surfacesFor(Brightness.dark)?.page ?? const Color(0xFF1E0E3E);
        return _content(
          c,
          spec,
          sel,
          const Color(0xFFFFFFFF),
          true,
          icon: DecoratedBox(
            decoration: ShapeDecoration(
              color: const Color(0xFFFFFFFF).withValues(alpha: tc),
              shape: const RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(Radius.circular(15)),
                side: BorderSide(color: Color(0xFFFFFFFF), width: 1.6),
              ),
            ),
            child: SizedBox.square(
              dimension: 28,
              child: Center(
                child: GlyphIcon(
                  spec.glyph,
                  size: 15,
                  color: Color.lerp(const Color(0xFFFFFFFF), page, tc),
                  fill: sel ? 1 : 0,
                ),
              ),
            ),
          ),
        );
      case BlueSkinId.terminal:
        final fg = Color.lerp(
          const Color(0xFF33FF66),
          const Color(0xFF001A08),
          tc,
        )!;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 5),
          child: ColoredBox(
            color: const Color(0xFF33FF66).withValues(alpha: tc),
            child: _content(
              c,
              spec,
              sel,
              fg,
              stacked,
              label: sel && !stacked
                  ? '>${spec.mobileLabel}_'
                  : spec.mobileLabel,
            ),
          ),
        );
      case BlueSkinId.dos:
        final box = Color.lerp(
          const Color(0xFF00AAAA),
          const Color(0xFFFFFF55),
          tc,
        )!;
        final digit = Text(
          '${i + 1}',
          style: AppTextStyle.caption2
              .of(c, emphasized: true)
              .copyWith(color: const Color(0xFFFFFFFF)),
        );
        final body = ColoredBox(
          color: box,
          child: _content(c, spec, sel, const Color(0xFF000000), stacked),
        );
        if (stacked) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(1, 3, 1, 3),
            child: Column(
              children: <Widget>[
                digit,
                Expanded(child: body),
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
          child: Row(
            spacing: 2,
            children: <Widget>[
              digit,
              Expanded(child: body),
            ],
          ),
        );
      case BlueSkinId.gameboy:
        final fg = Color.lerp(
          const Color(0xFF9BBC0F),
          const Color(0xFF0F380F),
          tc,
        )!;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 5),
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: const Color(0xFF9BBC0F).withValues(alpha: tc),
              shape: SkinBorder(
                edge: SkinEdge.pixel,
                role: SkinRole.button,
                tone: const Color(0xFF0F380F).withValues(alpha: tc),
              ),
            ),
            child: _content(
              c,
              spec,
              sel,
              fg,
              stacked,
              label: sel && !stacked
                  ? '▶${spec.mobileLabel}'
                  : spec.mobileLabel,
            ),
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final h = _skTaskbarH(skin, wide);
    final showStart =
        skin.id != BlueSkinId.win11 &&
        (wide || MediaQuery.sizeOf(context).width >= 520);
    final start = showStart ? _start(context) : null;
    final tray = wide ? _tray(context) : null;
    final tabs = <Widget>[
      for (var i = 0; i < _kDockSpecs.length; i++) _tab(context, i),
    ];
    Widget mid = Row(children: tabs);
    if (skin.id == BlueSkinId.win11) {
      final s11 = wide ? _start(context) : null;
      mid = Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Row(children: <Widget>[?s11, ...tabs]),
        ),
      );
    }
    final pad = switch (skin.id) {
      BlueSkinId.win95 ||
      BlueSkinId.win98 => const EdgeInsets.symmetric(horizontal: 3),
      BlueSkinId.winxp || BlueSkinId.win10 => EdgeInsets.zero,
      _ => const EdgeInsets.symmetric(horizontal: 4),
    };
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: _skBarDeco(skin),
        child: Padding(
          padding: EdgeInsets.only(bottom: sysBot),
          child: SizedBox(
            height: h,
            child: Padding(
              padding: pad,
              child: Row(
                children: <Widget>[
                  ?start,
                  Expanded(child: mid),
                  ?tray,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkFloatDock extends StatelessWidget {
  const _SkFloatDock({
    required this.skin,
    required this.selectedIndex,
    required this.onSelected,
    required this.isDesktop,
  });
  final BlueSkin skin;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool isDesktop;

  ShapeDecoration get _track {
    final s = skin;
    final r = BorderRadius.circular(s.r(24));
    return switch (s.id) {
      BlueSkinId.cyberpunk => ShapeDecoration(
        color: const Color(0xF00B1020),
        shape: SkinBorder(
          edge: SkinEdge.neon,
          role: SkinRole.block,
          tone: s.primary,
        ),
        shadows: <BoxShadow>[
          BoxShadow(color: s.primary.withValues(alpha: 0.18), blurRadius: 20),
        ],
      ),
      BlueSkinId.vaporwave => ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xF0321A58), Color(0xF0251244)],
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: const BorderSide(color: Color(0xB3FF71CE)),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(color: Color(0xCC01CDFE), offset: Offset(4, 4)),
        ],
      ),
      BlueSkinId.classical => ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFF4A3424), Color(0xFF2E2016)],
        ),
        shape: SkinBorder(
          edge: SkinEdge.gilded,
          role: SkinRole.solid,
          radius: r,
          tone: const Color(0xFFC9A461),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x40000000),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.platinum => ShapeDecoration(
        color: const Color(0xFFDDDDDD),
        shape: SkinBorder(
          edge: SkinEdge.platinum,
          role: SkinRole.card,
          radius: r,
        ),
        shadows: const <BoxShadow>[
          BoxShadow(color: Color(0x33000000), offset: Offset(2, 2)),
        ],
      ),
      BlueSkinId.aqua => ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xF0FFFFFF), Color(0xE6DCE7F7)],
        ),
        shape: SkinBorder(
          edge: SkinEdge.gel,
          role: SkinRole.card,
          radius: r,
          tone: const Color(0xFF9EB4D0),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x2E0A3870),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.material => ShapeDecoration(
        color: _skDk ? const Color(0xF22B2930) : const Color(0xF5ECE6F0),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0x29FFFFFF) : const Color(0x1A000000),
          ),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x22000000),
            offset: Offset(0, 4),
            blurRadius: 14,
          ),
        ],
      ),
      BlueSkinId.steampunk => ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xF5332216), Color(0xF51E140C)],
        ),
        shape: SkinBorder(
          edge: SkinEdge.rivet,
          role: SkinRole.card,
          radius: r,
          tone: const Color(0xFFD4953B),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x52000000),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.blueprint => const ShapeDecoration(
        color: Color(0xF2083266),
        shape: SkinBorder(
          edge: SkinEdge.draft,
          role: SkinRole.card,
          tone: Color(0xCCD6EAFF),
        ),
      ),
      BlueSkinId.sakura => ShapeDecoration(
        color: _skDk ? const Color(0xF02B1B24) : const Color(0xF5FFF7FA),
        shape: SkinBorder(
          edge: SkinEdge.petal,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x73FF8EB3) : const Color(0x73E58AA6),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x24D84B78),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.eink => ShapeDecoration(
        color: const Color(0xFFFAF9F5),
        shape: SkinBorder(edge: SkinEdge.mono, role: SkinRole.card, radius: r),
      ),
      BlueSkinId.cinnamoroll => ShapeDecoration(
        color: _skDk ? const Color(0xF01C2C40) : const Color(0xF5FFFFFF),
        shape: SkinBorder(
          edge: SkinEdge.petal,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x738BD3FF) : const Color(0x735DB7F0),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x264AA8EC),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.melody => ShapeDecoration(
        color: _skDk ? const Color(0xF02E1A25) : const Color(0xF5FFF9FB),
        shape: SkinBorder(
          edge: SkinEdge.petal,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x73FF8DB0) : const Color(0x73E85D8A),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x26E85D8A),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.kuromi => ShapeDecoration(
        color: const Color(0xF21D132B),
        shape: SkinBorder(
          edge: SkinEdge.neon,
          role: SkinRole.block,
          tone: const Color(0xFFFF5CA8),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(color: Color(0x33FF5CA8), blurRadius: 18),
        ],
      ),
      BlueSkinId.pompompurin => ShapeDecoration(
        color: _skDk ? const Color(0xF22E2216) : const Color(0xF7FFFDF2),
        shape: SkinBorder(
          edge: SkinEdge.petal,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x80F5B82E) : const Color(0x808C4E27),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x268C4E27),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      BlueSkinId.paladin => ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _skDk
              ? const <Color>[Color(0xF2182B30), Color(0xF5101D21)]
              : const <Color>[Color(0xF7FAF6EC), Color(0xF5EFE7D6)],
        ),
        shape: SkinBorder(
          edge: SkinEdge.gilded,
          role: SkinRole.solid,
          radius: r,
          tone: _skDk ? const Color(0xFFD4AC62) : const Color(0xFF237A6E),
        ),
      ),
      BlueSkinId.rct => ShapeDecoration(
        color: const Color(0xFFD5DAD0),
        shape: SkinBorder(edge: SkinEdge.bevel, role: SkinRole.card, radius: r),
      ),
      BlueSkinId.minecraft => ShapeDecoration(
        color: _skDk ? const Color(0xF52D3136) : const Color(0xF5ECEAE3),
        shape: SkinBorder(
          edge: SkinEdge.pixel,
          role: SkinRole.card,
          tone: _skDk ? const Color(0xFF666E68) : const Color(0xFF3A3A3A),
        ),
      ),
      BlueSkinId.zelda => ShapeDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xF21B2531), Color(0xF5111820)],
        ),
        shape: SkinBorder(
          edge: SkinEdge.gilded,
          role: SkinRole.solid,
          radius: r,
          tone: const Color(0xFFD4AF5A),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(color: Color(0x3338C9FF), blurRadius: 16),
        ],
      ),
      BlueSkinId.pokemon => ShapeDecoration(
        color: _skDk ? const Color(0xF2202636) : const Color(0xF7FFFFFF),
        shape: SkinBorder(
          edge: SkinEdge.gel,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x88FFCB05) : const Color(0x88E03434),
        ),
      ),
      BlueSkinId.animalcrossing => ShapeDecoration(
        color: _skDk ? const Color(0xF2202F2A) : const Color(0xF7FFFDF7),
        shape: SkinBorder(
          edge: SkinEdge.petal,
          role: SkinRole.card,
          radius: r,
          tone: _skDk ? const Color(0x735AD4A1) : const Color(0x732EA374),
        ),
        shadows: const <BoxShadow>[
          BoxShadow(
            color: Color(0x242EA374),
            offset: Offset(0, 6),
            blurRadius: 18,
          ),
        ],
      ),
      _ => ShapeDecoration(
        color: const Color(0xF5FBF9F3),
        shape: SkinBorder(
          edge: SkinEdge.ink,
          role: SkinRole.block,
          radius: r,
          tone: const Color(0x991C1A18),
        ),
      ),
    };
  }

  ShapeDecoration get _pill {
    final s = skin;
    final r = BorderRadius.circular(s.r(19));
    return switch (s.id) {
      BlueSkinId.cyberpunk => ShapeDecoration(
        color: s.primary.withValues(alpha: 0.14),
        shape: SkinBorder(
          edge: SkinEdge.neon,
          role: SkinRole.button,
          tone: s.primary,
        ),
        shadows: <BoxShadow>[
          BoxShadow(color: s.primary.withValues(alpha: 0.35), blurRadius: 12),
        ],
      ),
      BlueSkinId.vaporwave => ShapeDecoration(
        gradient: LinearGradient(colors: s.gradPrimary),
        shape: RoundedSuperellipseBorder(borderRadius: r),
        shadows: const <BoxShadow>[
          BoxShadow(color: Color(0xCC01CDFE), offset: Offset(3, 3)),
        ],
      ),
      BlueSkinId.classical => ShapeDecoration(
        color: const Color(0x2EC9A461),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: const BorderSide(color: Color(0xCCC9A461)),
        ),
      ),
      BlueSkinId.platinum => ShapeDecoration(
        color: const Color(0xFF333399),
        shape: SkinBorder(
          edge: SkinEdge.platinum,
          role: SkinRole.button,
          pressed: true,
          radius: r,
        ),
      ),
      BlueSkinId.aqua => ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: s.gradPrimary,
        ),
        shape: SkinBorder(
          edge: SkinEdge.gel,
          role: SkinRole.solid,
          radius: r,
          tone: const Color(0xFF084FB8),
        ),
      ),
      BlueSkinId.material => ShapeDecoration(
        color: _skDk ? const Color(0xFF4A4458) : const Color(0xFFE8DEF8),
        shape: RoundedSuperellipseBorder(borderRadius: r),
      ),
      BlueSkinId.steampunk => ShapeDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: s.gradPrimary,
        ),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: const BorderSide(color: Color(0xFFF5D89E)),
        ),
      ),
      BlueSkinId.blueprint => const ShapeDecoration(
        color: Color(0x338CC8FF),
        shape: SkinBorder(
          edge: SkinEdge.draft,
          role: SkinRole.button,
          tone: Color(0xFFFFFFFF),
        ),
      ),
      BlueSkinId.sakura => ShapeDecoration(
        color: _skDk ? const Color(0x38FF8EB3) : const Color(0x26D84B78),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0x99FF8EB3) : const Color(0x99D84B78),
          ),
        ),
      ),
      BlueSkinId.eink => ShapeDecoration(
        color: const Color(0xFF141414),
        shape: SkinBorder(edge: SkinEdge.mono, role: SkinRole.solid, radius: r),
      ),
      BlueSkinId.cinnamoroll => ShapeDecoration(
        color: _skDk ? const Color(0x388BD3FF) : const Color(0x2E5DB7F0),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0x998BD3FF) : const Color(0x994AA8EC),
          ),
        ),
      ),
      BlueSkinId.melody => ShapeDecoration(
        color: _skDk ? const Color(0x38FF8DB0) : const Color(0x29E85D8A),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0x99FF8DB0) : const Color(0x99E85D8A),
          ),
        ),
      ),
      BlueSkinId.kuromi => ShapeDecoration(
        color: const Color(0x33FF5CA8),
        shape: SkinBorder(
          edge: SkinEdge.neon,
          role: SkinRole.button,
          tone: const Color(0xFFFF5CA8),
        ),
      ),
      BlueSkinId.pompompurin => ShapeDecoration(
        color: _skDk ? const Color(0x38F5B82E) : const Color(0xFF8C4E27),
        shape: RoundedSuperellipseBorder(borderRadius: r),
      ),
      BlueSkinId.paladin => ShapeDecoration(
        color: _skDk ? const Color(0x3356C9B5) : const Color(0x24237A6E),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0xCCD4AC62) : const Color(0xB3237A6E),
          ),
        ),
      ),
      BlueSkinId.rct => ShapeDecoration(
        color: const Color(0xFFC93426),
        shape: SkinBorder(
          edge: SkinEdge.bevel,
          role: SkinRole.button,
          pressed: true,
          radius: r,
        ),
      ),
      BlueSkinId.minecraft => ShapeDecoration(
        color: const Color(0xFF4F9332),
        shape: SkinBorder(
          edge: SkinEdge.pixel,
          role: SkinRole.button,
          pressed: true,
          tone: const Color(0xFF1D1D1D),
        ),
      ),
      BlueSkinId.zelda => ShapeDecoration(
        color: const Color(0x2E38C9FF),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: const BorderSide(color: Color(0xCC38C9FF)),
        ),
      ),
      BlueSkinId.pokemon => ShapeDecoration(
        gradient: LinearGradient(colors: s.gradPrimary),
        shape: RoundedSuperellipseBorder(borderRadius: r),
      ),
      BlueSkinId.animalcrossing => ShapeDecoration(
        color: _skDk ? const Color(0x385AD4A1) : const Color(0x292EA374),
        shape: RoundedSuperellipseBorder(
          borderRadius: r,
          side: BorderSide(
            color: _skDk ? const Color(0x995AD4A1) : const Color(0x992EA374),
          ),
        ),
      ),
      _ => ShapeDecoration(
        color: const Color(0x14C23B22),
        shape: SkinBorder(
          edge: SkinEdge.ink,
          role: SkinRole.button,
          radius: r,
          tone: const Color(0xB3C23B22),
        ),
      ),
    };
  }

  (Color, Color) get _ink => switch (skin.id) {
    BlueSkinId.cyberpunk => (skin.primary, const Color(0xFF7D8DB8)),
    BlueSkinId.vaporwave => (skin.onPrimary, const Color(0xFFCDA9E6)),
    BlueSkinId.classical => (const Color(0xFFF3D9A0), const Color(0xD9C9B38F)),
    BlueSkinId.platinum => (const Color(0xFFFFFFFF), const Color(0xFF222222)),
    BlueSkinId.aqua => (const Color(0xFFFFFFFF), const Color(0xFF3A485C)),
    BlueSkinId.material =>
      _skDk
          ? (const Color(0xFFE8DEF8), const Color(0xFFCAC4D0))
          : (const Color(0xFF1D192B), const Color(0xFF49454F)),
    BlueSkinId.steampunk => (const Color(0xFF1C1006), const Color(0xFFC8AF8E)),
    BlueSkinId.blueprint => (const Color(0xFFFFFFFF), const Color(0xFF9AC5F0)),
    BlueSkinId.sakura =>
      _skDk
          ? (const Color(0xFFFFB3CC), const Color(0xFFCFA8B6))
          : (const Color(0xFFC23262), const Color(0xFF825668)),
    BlueSkinId.eink => (const Color(0xFFF7F6F2), const Color(0xFF222222)),
    BlueSkinId.cinnamoroll =>
      _skDk
          ? (const Color(0xFF8BD3FF), const Color(0xFFA7C4DF))
          : (const Color(0xFF227AC4), const Color(0xFF587694)),
    BlueSkinId.melody =>
      _skDk
          ? (const Color(0xFFFF9EC0), const Color(0xFFD9A7BA))
          : (const Color(0xFFC93A6B), const Color(0xFF8A546A)),
    BlueSkinId.kuromi => (const Color(0xFFFF7DC0), const Color(0xFFBDA6D9)),
    BlueSkinId.pompompurin =>
      _skDk
          ? (const Color(0xFFF8C74A), const Color(0xFFD4BA8A))
          : (const Color(0xFFFFFBF0), const Color(0xFF7A4E2A)),
    BlueSkinId.paladin =>
      _skDk
          ? (const Color(0xFF56C9B5), const Color(0xFF9EB5B0))
          : (const Color(0xFF1A6358), const Color(0xFF536965)),
    BlueSkinId.rct => (const Color(0xFFFFFFFF), const Color(0xFF253325)),
    BlueSkinId.minecraft => (
      const Color(0xFFFFFFFF),
      _skDk ? const Color(0xFFB3B9B2) : const Color(0xFF333333),
    ),
    BlueSkinId.zelda => (const Color(0xFF5CE1FF), const Color(0xFF9EB4C7)),
    BlueSkinId.pokemon => (
      const Color(0xFFFFFFFF),
      _skDk ? const Color(0xFFAAB6C8) : const Color(0xFF47576A),
    ),
    BlueSkinId.animalcrossing =>
      _skDk
          ? (const Color(0xFF5AD4A1), const Color(0xFFAEC4B9))
          : (const Color(0xFF1F7D56), const Color(0xFF786851)),
    _ => (const Color(0xFFC23B22), const Color(0xFF6B655E)),
  };

  @override
  Widget build(BuildContext context) {
    final s = skin;
    final (selFg, idleFg) = _ink;
    final dockH = isDesktop ? 64.0 : 62.0;
    final body = RepaintBoundary(
      child: DecoratedBox(
        decoration: _track,
        child: SizedBox(
          height: dockH,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: LayoutBuilder(
              builder: (ctx, box) {
                final count = _kDockSpecs.length;
                final slotW = box.maxWidth / count;
                return Stack(
                  children: <Widget>[
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: selectedIndex.toDouble()),
                      duration: s.ms(340),
                      curve: s.curve,
                      builder: (ctx, pos, _) {
                        final dist = (pos - selectedIndex).abs().clamp(
                          0.0,
                          1.0,
                        );
                        final jit = s.motionKind == SkinMotion.glitch
                            ? math.sin(pos * 40) * 4 * dist
                            : 0.0;
                        final left = (pos * slotW + jit).clamp(
                          0.0,
                          math.max(0.0, box.maxWidth - slotW),
                        );
                        return Positioned(
                          left: left.toDouble(),
                          top: 0,
                          bottom: 0,
                          width: slotW,
                          child: DecoratedBox(decoration: _pill),
                        );
                      },
                    ),
                    Row(
                      children: <Widget>[
                        for (var i = 0; i < count; i++)
                          Expanded(
                            child: () {
                              final spec = _kDockSpecs[i];
                              final sel = i == selectedIndex;
                              final fg = sel ? selFg : idleFg;
                              return ElasticPress(
                                child: GestureDetector(
                                  behavior: _hOp,
                                  onTap: () {
                                    if (i != selectedIndex) {
                                      HapticFeedback.selectionClick();
                                    }
                                    onSelected(i);
                                  },
                                  child: SizedBox.expand(
                                    child: Padding(
                                      padding: _ehv(2, 0),
                                      child: Column(
                                        mainAxisAlignment: _mC,
                                        spacing: 3,
                                        children: <Widget>[
                                          AnimatedScale(
                                            scale: sel ? 1.08 : 1.0,
                                            duration: s.ms(220),
                                            curve: s.pop,
                                            child: GlyphIcon(
                                              spec.glyph,
                                              size: isDesktop ? 19.5 : 17.5,
                                              color: fg,
                                              fill: sel ? 1 : 0,
                                            ),
                                          ),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              isDesktop
                                                  ? spec.desktopLabel
                                                  : spec.mobileLabel,
                                              maxLines: 1,
                                              style: AppTextStyle.caption2
                                                  .of(context, emphasized: sel)
                                                  .copyWith(color: fg),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }(),
                          ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
    if (isDesktop) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: body,
        ),
      );
    }
    return body;
  }
}

class _SkinWindow extends StatelessWidget {
  const _SkinWindow({
    required this.skin,
    required this.title,
    required this.wide,
    required this.child,
    this.headless = false,
  });
  final BlueSkin skin;
  final String title;
  final bool wide;
  final Widget child;
  final bool headless;

  String get _caption =>
      title == 'BlueClash' ? 'BlueClash' : 'BlueClash - $title';

  Widget _icon() => Image.asset(
    'assets/images/icon.png',
    width: 16,
    height: 16,
    cacheWidth: 48,
    cacheHeight: 48,
    fit: BoxFit.cover,
    errorBuilder: (ctx, err, stk) => const SizedBox.square(dimension: 16),
  );

  Widget _bar(
    BuildContext c, {
    required double height,
    required Color fg,
    Gradient? gradient,
    bool bold = true,
    List<Shadow>? shadows,
  }) {
    final row = Padding(
      padding: _ehv(8, 0),
      child: Row(
        spacing: 6,
        children: <Widget>[
          _icon(),
          Expanded(
            child: Text(
              _caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyle.caption1
                  .of(c, emphasized: bold)
                  .copyWith(color: fg, shadows: shadows),
            ),
          ),
        ],
      ),
    );
    return SizedBox(
      height: height,
      child: gradient == null
          ? row
          : DecoratedBox(
              decoration: BoxDecoration(gradient: gradient),
              child: row,
            ),
    );
  }

  Widget _buildHeadless(Color page) {
    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        return DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFFC0C0C0),
            shape: SkinBorder(edge: SkinEdge.bevel),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 2, 3, 3),
            child: child,
          ),
        );
      case BlueSkinId.dos:
        return DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFF0000AA),
            shape: SkinBorder(edge: SkinEdge.dos, tone: Color(0xFF55FFFF)),
          ),
          child: Padding(padding: const EdgeInsets.all(9), child: child),
        );
      case BlueSkinId.winxp:
        return ColoredBox(
          color: const Color(0xFF0054E3),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(3, 0, 3, 3),
            child: ColoredBox(color: page, child: child),
          ),
        );
      case BlueSkinId.vista:
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xEB223846),
                Color(0xE60E1C26),
                Color(0xEB1A2E3B),
                Color(0xF0081118),
              ],
              stops: <double>[0, 0.46, 0.52, 1],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: page,
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                  side: BorderSide(color: Color(0x597AD7E8)),
                ),
              ),
              child: ClipRect(child: child),
            ),
          ),
        );
      case BlueSkinId.win7:
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xB3B9D4EE),
                Color(0x8C7FA3C9),
                Color(0xA6C3DAF0),
                Color(0x997A9CC2),
              ],
              stops: <double>[0, 0.45, 0.5, 1],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: page,
                shape: const RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.all(Radius.circular(2)),
                  side: BorderSide(color: Color(0x99506070)),
                ),
              ),
              child: ClipRect(child: child),
            ),
          ),
        );
      case BlueSkinId.win10:
        final ac = skin.primaryFor(_skDk);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: page.withValues(alpha: 0.9),
            border: Border(
              left: BorderSide(color: ac),
              right: BorderSide(color: ac),
              bottom: BorderSide(color: ac),
            ),
          ),
          child: child,
        );
      case BlueSkinId.platinum:
        return DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFFDDDDDD),
            shape: SkinBorder(edge: SkinEdge.platinum),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 4),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: page,
                shape: const SkinBorder(
                  edge: SkinEdge.platinum,
                  role: SkinRole.input,
                ),
              ),
              child: Padding(padding: const EdgeInsets.all(1), child: child),
            ),
          ),
        );
      case BlueSkinId.aqua:
        return ColoredBox(color: page.withValues(alpha: 0.8), child: child);
      default:
        return ColoredBox(color: page.withValues(alpha: 0.76), child: child);
    }
  }

  @override
  Widget build(BuildContext context) {
    final page = _skSurf?.page ?? const Color(0xFFFFFFFF);
    if (headless) {
      return _buildHeadless(page);
    }
    final m = wide ? const EdgeInsets.fromLTRB(14, 8, 14, 10) : EdgeInsets.zero;
    final Widget frame;
    switch (skin.id) {
      case BlueSkinId.win95:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFFC0C0C0),
            shape: SkinBorder(edge: SkinEdge.bevel),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
              spacing: 2,
              children: <Widget>[
                ColoredBox(
                  color: const Color(0xFF000080),
                  child: _bar(context, height: 22, fg: const Color(0xFFFFFFFF)),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        );
      case BlueSkinId.win98:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFFC0C0C0),
            shape: SkinBorder(edge: SkinEdge.bevel),
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
              spacing: 2,
              children: <Widget>[
                _bar(
                  context,
                  height: 22,
                  fg: const Color(0xFFFFFFFF),
                  gradient: const LinearGradient(
                    colors: <Color>[Color(0xFF000080), Color(0xFF1084D0)],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        );
      case BlueSkinId.dos:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFF0000AA),
            shape: SkinBorder(edge: SkinEdge.dos, tone: Color(0xFF55FFFF)),
          ),
          child: Stack(
            children: <Widget>[
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 16, 9, 9),
                  child: child,
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: ColoredBox(
                    color: const Color(0xFF00AAAA),
                    child: Padding(
                      padding: _ehv(8, 1),
                      child: Text(
                        _caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.caption1
                            .of(context, emphasized: true)
                            .copyWith(color: const Color(0xFF000000)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case BlueSkinId.winxp:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFF0054E3),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
              side: BorderSide(color: Color(0xFF0831D9)),
            ),
            shadows: <BoxShadow>[
              BoxShadow(
                color: Color(0x59000000),
                offset: Offset(2, 4),
                blurRadius: 12,
              ),
            ],
          ),
          child: ClipRSuperellipse(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            child: Column(
              children: <Widget>[
                _bar(
                  context,
                  height: 30,
                  fg: const Color(0xFFFFFFFF),
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: <Color>[
                      Color(0xFF3A8DFF),
                      Color(0xFF0058EE),
                      Color(0xFF0053E1),
                      Color(0xFF0058EE),
                    ],
                    stops: <double>[0, 0.2, 0.8, 1],
                  ),
                  shadows: const <Shadow>[
                    Shadow(
                      color: Color(0x80000000),
                      offset: Offset(1, 1),
                      blurRadius: 1,
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(3, 0, 3, 3),
                    child: ColoredBox(color: page, child: child),
                  ),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.vista:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xEB223846),
                Color(0xE60E1C26),
                Color(0xEB1A2E3B),
                Color(0xF0081118),
              ],
              stops: <double>[0, 0.46, 0.52, 1],
            ),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(7)),
              side: BorderSide(color: Color(0x807AD7E8)),
            ),
            shadows: <BoxShadow>[
              BoxShadow(
                color: Color(0x80000000),
                offset: Offset(0, 8),
                blurRadius: 24,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Column(
              children: <Widget>[
                _bar(
                  context,
                  height: 28,
                  fg: const Color(0xFFEBF6FF),
                  bold: false,
                  shadows: const <Shadow>[
                    Shadow(color: Color(0x9928B8A0), blurRadius: 8),
                  ],
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: page,
                      shape: const RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                        side: BorderSide(color: Color(0x597AD7E8)),
                      ),
                    ),
                    child: ClipRect(child: child),
                  ),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.win7:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: <Color>[
                Color(0xB3B9D4EE),
                Color(0x8C7FA3C9),
                Color(0xA6C3DAF0),
                Color(0x997A9CC2),
              ],
              stops: <double>[0, 0.45, 0.5, 1],
            ),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
              side: BorderSide(color: Color(0xB3203040)),
            ),
            shadows: <BoxShadow>[
              BoxShadow(
                color: Color(0x66000000),
                offset: Offset(0, 6),
                blurRadius: 22,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(7, 0, 7, 7),
            child: Column(
              children: <Widget>[
                _bar(
                  context,
                  height: 28,
                  fg: const Color(0xFF0B1A2A),
                  bold: false,
                  shadows: const <Shadow>[
                    Shadow(color: Color(0xE6FFFFFF), blurRadius: 8),
                  ],
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: page,
                      shape: const RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.all(Radius.circular(2)),
                        side: BorderSide(color: Color(0x99506070)),
                      ),
                    ),
                    child: ClipRect(child: child),
                  ),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.win10:
        final ac = skin.primaryFor(_skDk);
        frame = DecoratedBox(
          decoration: ShapeDecoration(
            color: page,
            shape: RoundedSuperellipseBorder(side: BorderSide(color: ac)),
            shadows: wide
                ? const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x4D000000),
                      offset: Offset(0, 6),
                      blurRadius: 20,
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: <Widget>[
              ColoredBox(
                color: ac,
                child: _bar(
                  context,
                  height: 30,
                  fg: const Color(0xFFFFFFFF),
                  bold: false,
                ),
              ),
              Expanded(child: child),
            ],
          ),
        );
      case BlueSkinId.platinum:
        frame = DecoratedBox(
          decoration: const ShapeDecoration(
            color: Color(0xFFDDDDDD),
            shape: SkinBorder(edge: SkinEdge.platinum),
            shadows: <BoxShadow>[
              BoxShadow(color: Color(0x40000000), offset: Offset(2, 2)),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: Column(
              spacing: 2,
              children: <Widget>[
                SizedBox(
                  height: 22,
                  child: Row(
                    spacing: 6,
                    children: <Widget>[
                      const DecoratedBox(
                        decoration: ShapeDecoration(
                          color: Color(0xFFCCCCCC),
                          shape: SkinBorder(
                            edge: SkinEdge.platinum,
                            role: SkinRole.button,
                          ),
                        ),
                        child: SizedBox.square(dimension: 13),
                      ),
                      Expanded(
                        child: Center(
                          child: Text(
                            _caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyle.caption1
                                .of(context, emphasized: true)
                                .copyWith(color: const Color(0xFF111111)),
                          ),
                        ),
                      ),
                      const DecoratedBox(
                        decoration: ShapeDecoration(
                          color: Color(0xFFCCCCCC),
                          shape: SkinBorder(
                            edge: SkinEdge.platinum,
                            role: SkinRole.button,
                          ),
                        ),
                        child: SizedBox.square(dimension: 13),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: page,
                      shape: const SkinBorder(
                        edge: SkinEdge.platinum,
                        role: SkinRole.input,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(1),
                      child: child,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      case BlueSkinId.aqua:
        final topR = wide ? 9.0 : 0.0;
        frame = DecoratedBox(
          decoration: ShapeDecoration(
            color: page,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(topR)),
              side: const BorderSide(color: Color(0xFF9EB4D0)),
            ),
            shadows: wide
                ? const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x380A2540),
                      offset: Offset(0, 8),
                      blurRadius: 24,
                    ),
                  ]
                : null,
          ),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.vertical(top: Radius.circular(topR)),
            child: Column(
              children: <Widget>[
                DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[Color(0xFFF6F8FB), Color(0xFFDCE2EC)],
                    ),
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFB4C0D0)),
                    ),
                  ),
                  child: SizedBox(
                    height: 28,
                    child: Padding(
                      padding: _ehv(10, 0),
                      child: Row(
                        spacing: 6,
                        children: <Widget>[
                          for (final col in const <Color>[
                            Color(0xFFFF5F57),
                            Color(0xFFFEBC2E),
                            Color(0xFF28C840),
                          ])
                            DecoratedBox(
                              decoration: ShapeDecoration(
                                color: col,
                                shape: AppShape.circle,
                              ),
                              child: const SizedBox.square(dimension: 11),
                            ),
                          Expanded(
                            child: Center(
                              child: Text(
                                _caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyle.caption1
                                    .of(context, emphasized: true)
                                    .copyWith(color: const Color(0xFF1E2430)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 45),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        );
      default:
        final r = wide ? 8.0 : 0.0;
        frame = DecoratedBox(
          decoration: ShapeDecoration(
            color: page,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(r),
              side: BorderSide(color: _skSurf?.line ?? const Color(0x14000000)),
            ),
            shadows: wide
                ? <BoxShadow>[
                    BoxShadow(
                      color: Color(_skDk ? 0x66000000 : 0x29000000),
                      offset: const Offset(0, 8),
                      blurRadius: 28,
                    ),
                  ]
                : null,
          ),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular(r),
            child: Column(
              children: <Widget>[
                _bar(
                  context,
                  height: 32,
                  fg: _skSurf?.fg ?? const Color(0xFF1A1A1A),
                  bold: false,
                ),
                Expanded(child: child),
              ],
            ),
          ),
        );
    }
    return Padding(padding: m, child: frame);
  }
}

extension _SkinGalleryExt on _SimpleWorkbenchState {
  Color _skToastBg(BuildContext c, Color def) =>
      _sk.isDefault ? def : _cardBg(c).withValues(alpha: 1);

  void _pickSkin(BlueSkinId id) {
    final ctrl = BlueSkinController.instance;
    if (ctrl.skin.id == id) return;
    HapticFeedback.selectionClick();
    ctrl.select(id);
    unawaited(_FB.savePrefs());
  }

  Widget _skinTile(BuildContext c, BlueSkin s, double w) {
    final sel = s.id == _sk.id;
    final hasReal = BlueSkinController.instance.hasRealAssets(s.id);
    return SizedBox(
      width: w,
      child: ElasticPress(
        child: GestureDetector(
          behavior: _hOp,
          onTap: () => _pickSkin(s.id),
          child: DecoratedBox(
            decoration: _rBox(
              sel ? _cB.withValues(alpha: _isDk(c) ? 0.16 : 0.08) : _blockBg(c),
              18,
              border: sel ? _cB : _skLine(SkinRole.block),
              borderWidth: sel ? 2 : 1,
              role: sel ? null : SkinRole.block,
            ),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                crossAxisAlignment: _caS,
                spacing: 6,
                children: <Widget>[
                  AspectRatio(
                    aspectRatio: 16 / 10,
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(
                        _sk.isDefault ? 12 : _sk.r(12),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: <Widget>[
                          SkinThumb(skin: s, dark: _skDk),
                          if (hasReal)
                            Positioned(
                              left: 4,
                              top: 4,
                              child: DecoratedBox(
                                decoration: _rBox(const Color(0xCC111827), 6),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 1.5,
                                  ),
                                  child: Text(
                                    '原版',
                                    style: AppTextStyle.custom(
                                      c,
                                      size: 9.5,
                                      leading: 12,
                                      weight: FontWeight.w600,
                                    ).copyWith(color: _cWht),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: _ehv(2, 0),
                    child: Row(
                      spacing: 4,
                      children: <Widget>[
                        if (hasSkinEmblemOrAsset(s.id))
                          SkinEmblem(id: s.id, dark: _skDk, size: 15),
                        Expanded(
                          child: Text(
                            s.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sC1(c).copyWith(color: sel ? _cB : _fg(c)),
                          ),
                        ),
                        if (sel)
                          GlyphIcon(AppGlyphs.check, size: 13, color: _cB),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(2, 0, 2, 2),
                    child: Text(
                      s.era,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _sC2(c, b: false).copyWith(color: _mu(c)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _skinGroup(BuildContext c, String title, List<BlueSkin> skins) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: <Widget>[
          _txt(c, title, cap: true, b: true, col: _mu(c)),
          LayoutBuilder(
            builder: (ctx, box) {
              final cols = (box.maxWidth / 168).floor().clamp(2, 6);
              final w = (box.maxWidth - (cols - 1) * 10) / cols;
              return RepaintBoundary(
                child: Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: <Widget>[for (final s in skins) _skinTile(c, s, w)],
                ),
              );
            },
          ),
        ],
      );

  Future<void> _uploadCustomBg() async {
    unawaited(HapticFeedback.selectionClick());
    final res = await _FB.pickAndInstallCustomBg();
    if (!mounted) return;
    if (res.ok) {
      _upd(() {});
      _FB.showBannerMsg(res.msg, kind: 'success');
    } else if (res.msg.isNotEmpty) {
      _FB.showBannerMsg(res.msg, kind: 'error');
    }
  }

  Future<void> _removeCustomBg() async {
    unawaited(HapticFeedback.selectionClick());
    await _FB.clearCustomBg();
    if (!mounted) return;
    _upd(() {});
    _FB.showBannerMsg('已恢复主题默认背景', kind: 'success');
  }

  Widget _customBgBlock(BuildContext c) {
    final ctrl = BlueSkinController.instance;
    final hasBg = ctrl.hasCustomBg;
    final bgPath = ctrl.customBgPath;
    final insetCol = _skBg(c, SurfaceLevel.inset);
    return DecoratedBox(
      decoration: _blockDeco(c, r: 15),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: <Widget>[
            Row(
              spacing: 10,
              children: <Widget>[
                ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(10),
                  child: SizedBox.square(
                    dimension: 40,
                    child: hasBg && bgPath != null
                        ? Image.file(
                            File(bgPath),
                            key: ValueKey<String>(
                              'thumb:$bgPath#${ctrl.customBgRev}',
                            ),
                            fit: BoxFit.cover,
                            cacheWidth: 160,
                            gaplessPlayback: true,
                            filterQuality: FilterQuality.low,
                            errorBuilder: (_, _, _) => DecoratedBox(
                              decoration: _rBox(insetCol, 10),
                              child: Center(
                                child: GlyphIcon(
                                  AppGlyphs.photos,
                                  size: 18,
                                  color: _mu(c),
                                ),
                              ),
                            ),
                          )
                        : DecoratedBox(
                            decoration: _rBox(insetCol, 10),
                            child: Center(
                              child: GlyphIcon(
                                AppGlyphs.photos,
                                size: 18,
                                color: _cB,
                              ),
                            ),
                          ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: _caS,
                    spacing: 2,
                    children: <Widget>[
                      Text('自定义背景图', style: _sC1(c)),
                      Text(
                        hasBg ? '已启用本地图片（可叠加任意皮肤）' : '上传本地图片作为全局背景',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _sC2(c, b: false).copyWith(color: _mu(c)),
                      ),
                    ],
                  ),
                ),
                ElasticPress(
                  child: GestureDetector(
                    behavior: _hOp,
                    onTap: _uploadCustomBg,
                    child: DecoratedBox(
                      decoration: _rBox(
                        _cB.withValues(alpha: _isDk(c) ? 0.24 : 0.14),
                        11,
                        border: _cB.withValues(alpha: 0.45),
                      ),
                      child: Padding(
                        padding: _ehv(10, 7),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 5,
                          children: <Widget>[
                            GlyphIcon(AppGlyphs.upload, size: 14, color: _cB),
                            Text(
                              hasBg ? '更换' : '上传图片',
                              style: _sC2(c).copyWith(color: _cB),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (hasBg)
                  ElasticPress(
                    child: GestureDetector(
                      behavior: _hOp,
                      onTap: _removeCustomBg,
                      child: DecoratedBox(
                        decoration: _rBox(
                          _cR.withValues(alpha: _isDk(c) ? 0.22 : 0.12),
                          11,
                          border: _cR.withValues(alpha: 0.4),
                        ),
                        child: Padding(
                          padding: _ehv(9, 7),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 4,
                            children: <Widget>[
                              GlyphIcon(AppGlyphs.delete, size: 14, color: _cR),
                              Text('清除', style: _sC2(c).copyWith(color: _cR)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            if (hasBg)
              ListenableBuilder(
                listenable: ctrl,
                builder: (sCtx, _) => Column(
                  children: <Widget>[
                    Row(
                      spacing: 8,
                      children: <Widget>[
                        SizedBox(
                          width: 68,
                          child: Text(
                            '背景可见度',
                            style: _sC2(
                              sCtx,
                              b: false,
                            ).copyWith(color: _mu(sCtx)),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: ctrl.customBgOpacity,
                            min: 0.15,
                            max: 0.95,
                            onChanged: ctrl.setCustomBgOpacity,
                            onChangeEnd: (_) => unawaited(_FB.savePrefs()),
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            '${(ctrl.customBgOpacity * 100).round()}%',
                            textAlign: TextAlign.right,
                            style: _sC2(sCtx),
                          ),
                        ),
                      ],
                    ),
                    Row(
                      spacing: 8,
                      children: <Widget>[
                        SizedBox(
                          width: 68,
                          child: Text(
                            '背景模糊度',
                            style: _sC2(
                              sCtx,
                              b: false,
                            ).copyWith(color: _mu(sCtx)),
                          ),
                        ),
                        Expanded(
                          child: Slider(
                            value: ctrl.customBgBlur,
                            min: 0.0,
                            max: 18.0,
                            onChanged: ctrl.setCustomBgBlur,
                            onChangeEnd: (_) => unawaited(_FB.savePrefs()),
                          ),
                        ),
                        SizedBox(
                          width: 38,
                          child: Text(
                            ctrl.customBgBlur.toStringAsFixed(0),
                            textAlign: TextAlign.right,
                            style: _sC2(sCtx),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _importSkinArchive() async {
    unawaited(HapticFeedback.selectionClick());
    final res = await SkinAssetPackManager.pickAndImportArchive(
      fallbackSkin: _sk.id,
    );
    if (!mounted) return;
    if (res.ok) {
      _upd(() {});
      _FB.showBannerMsg(res.msg, kind: 'success');
    } else if (res.msg != '已取消') {
      _FB.showBannerMsg(res.msg, kind: 'error');
    }
  }

  Future<void> _importSkinDirectory() async {
    unawaited(HapticFeedback.selectionClick());
    final res = await SkinAssetPackManager.pickAndImportDirectory(
      fallbackSkin: _sk.id,
    );
    if (!mounted) return;
    if (res.ok) {
      _upd(() {});
      _FB.showBannerMsg(res.msg, kind: 'success');
    } else if (res.msg != '已取消') {
      _FB.showBannerMsg(res.msg, kind: 'error');
    }
  }

  Future<void> _importWindowsWallpapers() async {
    unawaited(HapticFeedback.selectionClick());
    final res = await SkinAssetPackManager.importLocalWindowsWallpapers();
    if (!mounted) return;
    if (res.ok) {
      _upd(() {});
      _FB.showBannerMsg(res.msg, kind: 'success');
    } else {
      _FB.showBannerMsg(res.msg, kind: 'error');
    }
  }

  Future<void> _pickSkinSlot(BlueSkinId id, SkinAssetSlot slot) async {
    unawaited(HapticFeedback.selectionClick());
    final res = await SkinAssetPackManager.pickAndInstallSlot(id, slot);
    if (!mounted) return;
    if (res.ok) {
      _upd(() {});
      _FB.showBannerMsg(res.msg, kind: 'success');
    } else if (res.msg != '已取消') {
      _FB.showBannerMsg(res.msg, kind: 'error');
    }
  }

  Future<void> _clearSkinSlot(BlueSkinId id, SkinAssetSlot slot) async {
    unawaited(HapticFeedback.selectionClick());
    await SkinAssetPackManager.clearSlot(id, slot);
    if (!mounted) return;
    _upd(() {});
    _FB.showBannerMsg('已清除 ${slot.label}', kind: 'info');
  }

  Future<void> _clearCurSkinAssets(BlueSkin skin) async {
    unawaited(HapticFeedback.selectionClick());
    await SkinAssetPackManager.clearSkin(skin.id);
    if (!mounted) return;
    _upd(() {});
    _FB.showBannerMsg('已清除「${skin.name}」的真实资源', kind: 'info');
  }

  Future<void> _clearAllSkinAssets() async {
    unawaited(HapticFeedback.selectionClick());
    await SkinAssetPackManager.clearAll();
    if (!mounted) return;
    _upd(() {});
    _FB.showBannerMsg('已清空所有已挂载皮肤资源包', kind: 'info');
  }

  Future<void> _copyPackGuide() async {
    unawaited(HapticFeedback.selectionClick());
    await Clipboard.setData(
      const ClipboardData(text: SkinAssetPackManager.packStructureGuide),
    );
    if (!mounted) return;
    _FB.showBannerMsg('已复制真实资源包目录结构与导入说明', kind: 'success');
  }

  Widget _assetActionChip(
    BuildContext c, {
    required Glyph icon,
    required String label,
    required VoidCallback onTap,
    Color? tone,
  }) {
    final col = tone ?? _cB;
    return ElasticPress(
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap,
        child: DecoratedBox(
          decoration: _rBox(
            col.withValues(alpha: _isDk(c) ? 0.22 : 0.12),
            11,
            border: col.withValues(alpha: 0.42),
          ),
          child: Padding(
            padding: _ehv(10, 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: <Widget>[
                GlyphIcon(icon, size: 13.5, color: col),
                Text(label, style: _sC2(c).copyWith(color: col)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _realAssetPackBlock(BuildContext c) {
    final ctrl = BlueSkinController.instance;
    final cur = ctrl.skin;
    final mountedSkins = ctrl.mountedSkinCount;
    final totalAssets = ctrl.totalAssetCount;
    final curCount = ctrl.assetCountFor(cur.id);
    const editableSlots = <SkinAssetSlot>[
      SkinAssetSlot.backdrop,
      SkinAssetSlot.emblem,
      SkinAssetSlot.orbIdle,
      SkinAssetSlot.orbRunning,
      SkinAssetSlot.titlebar,
    ];
    return DecoratedBox(
      decoration: _blockDeco(c, r: 15),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: <Widget>[
            Row(
              spacing: 8,
              children: <Widget>[
                GlyphIcon(AppGlyphs.layers, size: 16, color: _cB),
                Expanded(
                  child: Column(
                    crossAxisAlignment: _caS,
                    spacing: 2,
                    children: <Widget>[
                      Text('原版真实资源包（OpenRCT2 模式）', style: _sC1(c)),
                      Text(
                        totalAssets > 0
                            ? '已挂载 $mountedSkins 套皮肤 · $totalAssets 项真实素材，渲染时直接替换自绘'
                            : '直读本地 Minecraft .jar / RCT2 g1.dat / 仙剑1·玉桂狗图包 / Windows 壁纸',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _sC2(c, b: false).copyWith(color: _mu(c)),
                      ),
                    ],
                  ),
                ),
                if (totalAssets > 0)
                  _badge(c, '$totalAssets 项', _cP, dot: true),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                _assetActionChip(
                  c,
                  icon: AppGlyphs.importFile,
                  label: '导入资源包 (.zip/.jar)',
                  onTap: _importSkinArchive,
                ),
                if (_kDesktop)
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.upload,
                    label: '导入游戏目录',
                    onTap: _importSkinDirectory,
                  ),
                if (Platform.isWindows)
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.devices,
                    label: '读取本机 Windows 壁纸',
                    onTap: _importWindowsWallpapers,
                  ),
                _assetActionChip(
                  c,
                  icon: AppGlyphs.copy,
                  label: '复制目录规范',
                  onTap: _copyPackGuide,
                  tone: _mu(c),
                ),
                if (totalAssets > 0)
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.delete,
                    label: '清空全部',
                    onTap: _clearAllSkinAssets,
                    tone: _cR,
                  ),
              ],
            ),
            DecoratedBox(
              decoration: _rBox(
                _skBg(c, SurfaceLevel.inset),
                12,
                border: _skLine(SkinRole.input),
                role: SkinRole.input,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      spacing: 8,
                      children: <Widget>[
                        Flexible(
                          child: Text(
                            '当前皮肤「${cur.name}」槽位（点按替换原版贴图）',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sC2(c).copyWith(color: _mu(c)),
                          ),
                        ),
                        if (curCount > 0)
                          GestureDetector(
                            behavior: _hOp,
                            onTap: () => _clearCurSkinAssets(cur),
                            child: Text(
                              '清空本皮肤 ($curCount)',
                              style: _sC2(c).copyWith(color: _cR),
                            ),
                          ),
                      ],
                    ),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: <Widget>[
                        for (final slot in editableSlots)
                          () {
                            final mountedPath = ctrl.assetPathFor(cur.id, slot);
                            final has = mountedPath != null;
                            final col = has ? _cP : _mu(c);
                            return DecoratedBox(
                              decoration: _rBox(
                                has
                                    ? _cP.withValues(
                                        alpha: _isDk(c) ? 0.2 : 0.12,
                                      )
                                    : _blockBg(c),
                                10,
                                border: has
                                    ? _cP.withValues(alpha: 0.45)
                                    : _skLine(SkinRole.block),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 5,
                                  children: <Widget>[
                                    GestureDetector(
                                      behavior: _hOp,
                                      onTap: () => _pickSkinSlot(cur.id, slot),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 4,
                                        children: <Widget>[
                                          GlyphIcon(
                                            has
                                                ? AppGlyphs.check
                                                : AppGlyphs.photos,
                                            size: 12.5,
                                            color: col,
                                          ),
                                          Text(
                                            slot.label,
                                            style: _sC2(c).copyWith(
                                              color: has ? col : _fg(c),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (has)
                                      GestureDetector(
                                        behavior: _hOp,
                                        onTap: () =>
                                            _clearSkinSlot(cur.id, slot),
                                        child: GlyphIcon(
                                          AppGlyphs.close,
                                          size: 12,
                                          color: _cR,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }(),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skinGalleryCard(BuildContext c) {
    final ctrl = BlueSkinController.instance;
    final cur = ctrl.skin;
    return DecoratedBox(
      decoration: _cardDeco(c),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            Row(
              mainAxisAlignment: _mSB,
              spacing: 8,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: <Widget>[
                    Text('主题风格', style: _sSb(c)),
                    if (hasSkinEmblemOrAsset(cur.id))
                      SkinEmblem(id: cur.id, dark: _skDk, size: 18),
                  ],
                ),
                Flexible(child: _badge(c, cur.name, _cB, dot: true)),
              ],
            ),
            _txt(
              c,
              '${BlueSkins.all.length} 套主题，支持导入原版游戏/系统真实资源包替代矢量自绘，亦支持全局自定义背景图。',
              cap: true,
            ),
            _realAssetPackBlock(c),
            _customBgBlock(c),
            _skinGroup(c, '萌系治愈', <BlueSkin>[
              for (final s in BlueSkins.all)
                if (s.resolvedGroup == SkinGroup.kawaii) s,
            ]),
            _skinGroup(c, '经典游戏', <BlueSkin>[
              for (final s in BlueSkins.all)
                if (s.resolvedGroup == SkinGroup.gaming) s,
            ]),
            _skinGroup(c, 'Windows 经典', <BlueSkin>[
              for (final s in BlueSkins.all)
                if (s.resolvedGroup == SkinGroup.windows) s,
            ]),
            _skinGroup(c, '标志风格', <BlueSkin>[
              for (final s in BlueSkins.all)
                if (s.resolvedGroup == SkinGroup.featured) s,
            ]),
            DecoratedBox(
              decoration: _blockDeco(c, r: 15),
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: _ehv(13, 0),
                  child: Row(
                    spacing: 10,
                    children: <Widget>[
                      GlyphIcon(
                        AppGlyphs.sparkle,
                        size: 16,
                        color: ctrl.ambient ? _cB : _mu(c),
                      ),
                      Expanded(
                        child: Text(
                          cur.ambient ? '动态背景' : '动态背景（当前主题为静态）',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _sC1(c),
                        ),
                      ),
                      _sw(ctrl.ambient, _cB, () {
                        HapticFeedback.selectionClick();
                        ctrl.setAmbient(!ctrl.ambient);
                        unawaited(_FB.savePrefs());
                        _upd(() {});
                      }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onCheckUpdateTap() async {
    unawaited(HapticFeedback.selectionClick());
    final upd = BlueUpdater.instance;
    final found = await upd.checkForUpdates(manual: true);
    if (!mounted) return;
    if (found && upd.latest != null) {
      _FB.showBannerMsg('发现新版本 ${upd.latest!.tag}', kind: 'success');
    } else if (upd.phase == BlueUpdatePhase.upToDate) {
      _FB.showBannerMsg('当前已是最新版本 ${upd.currentVersionLabel}', kind: 'success');
    } else if (upd.errorMessage != null) {
      _FB.showBannerMsg(upd.errorMessage!, kind: 'error');
    }
  }

  Future<void> _onDownloadUpdateTap() async {
    unawaited(HapticFeedback.selectionClick());
    final upd = BlueUpdater.instance;
    final ok = await upd.downloadLatest();
    if (!mounted) return;
    if (ok) {
      _FB.showBannerMsg('更新包已校验完成，点击立即安装', kind: 'success');
    } else if (upd.phase == BlueUpdatePhase.error && upd.errorMessage != null) {
      _FB.showBannerMsg(upd.errorMessage!, kind: 'error');
    }
  }

  Future<void> _onInstallUpdateTap() async {
    unawaited(HapticFeedback.mediumImpact());
    final res = await BlueUpdater.instance.installDownloaded(
      onExit: () => _FB.exitForUpdate(ref),
    );
    if (!mounted) return;
    _FB.showBannerMsg(res.message, kind: res.ok ? 'success' : 'error');
  }

  Widget _updateProgressBar(BuildContext c, double? pct, Color accent) {
    final v = (pct ?? 0.0).clamp(0.0, 1.0);
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 5,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ColoredBox(color: _fg(c).withValues(alpha: _isDk(c) ? 0.14 : 0.08)),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: pct == null ? 0.25 : math.max(v, 0.03),
              child: ColoredBox(color: accent),
            ),
          ],
        ),
      ),
    );
  }

  Widget _updateOverviewBanner(BuildContext c) => RepaintBoundary(
    child: ListenableBuilder(
      listenable: BlueUpdater.instance,
      builder: (ctx, _) {
        final upd = BlueUpdater.instance;
        final info = upd.latest;
        if (!upd.showBanner || info == null) return const SizedBox.shrink();
        final phase = upd.phase;
        final dk = _isDk(ctx);
        final isReady = phase == BlueUpdatePhase.ready;
        final isDl =
            phase == BlueUpdatePhase.downloading ||
            phase == BlueUpdatePhase.staging;
        final isInst = phase == BlueUpdatePhase.installing;
        final accent = isReady ? _cP : _cB;
        final pct = upd.progress;
        final pctTxt = pct != null ? '${(pct * 100).round()}%' : '...';
        final subTxt = switch (phase) {
          BlueUpdatePhase.downloading =>
            upd.totalBytes > 0
                ? '正在下载 ${info.tag} · ${fmtBytes(upd.receivedBytes)} / ${fmtBytes(upd.totalBytes)} ($pctTxt)'
                : '正在下载 ${info.tag} · ${fmtBytes(upd.receivedBytes)}',
          BlueUpdatePhase.staging => '正在校验并准备安装包...',
          BlueUpdatePhase.ready =>
            info.autoInstall
                ? '更新包 SHA-256 校验通过，点击立即安装并重启'
                : '更新包 SHA-256 校验通过，点击打开安装包完成更新',
          BlueUpdatePhase.installing => '正在启动更新程序...',
          _ => info.shortSummary,
        };
        return DecoratedBox(
          decoration: _rBox(
            _cardBg(ctx),
            20,
            role: SkinRole.card,
            border: accent.withValues(alpha: dk ? 0.45 : 0.35),
            borderWidth: 1.15,
            shadows: _e1Shadows(ctx),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 9,
              children: <Widget>[
                Row(
                  spacing: 10,
                  children: <Widget>[
                    DecoratedBox(
                      decoration: _rBox(
                        accent.withValues(alpha: dk ? 0.22 : 0.13),
                        12,
                      ),
                      child: SizedBox.square(
                        dimension: 34,
                        child: Center(
                          child: GlyphIcon(
                            isReady
                                ? AppGlyphs.verified
                                : isDl
                                ? AppGlyphs.arrowDown
                                : AppGlyphs.autoCheckUpdate,
                            size: 17,
                            color: accent,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: _caS,
                        spacing: 2,
                        children: <Widget>[
                          Row(
                            spacing: 6,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  isReady
                                      ? '新版 ${info.tag} 已就绪'
                                      : '发现新版本 ${info.tag}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _sC1(ctx),
                                ),
                              ),
                              _badge(ctx, upd.currentVersionLabel, _cN),
                            ],
                          ),
                          Text(
                            subTxt,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sC2(
                              ctx,
                              b: false,
                            ).copyWith(color: _mu(ctx)),
                          ),
                        ],
                      ),
                    ),
                    if (isDl)
                      _pBtn(
                        ctx,
                        '取消',
                        upd.cancelDownload,
                        active: false,
                        height: 32,
                        padding: _ehv(10, 0),
                      )
                    else if (isReady)
                      _pBtn(
                        ctx,
                        info.autoInstall ? '立即安装' : '打开安装包',
                        () => unawaited(_onInstallUpdateTap()),
                        active: true,
                        activeColor: _cP,
                        height: 32,
                        padding: _ehv(12, 0),
                      )
                    else if (isInst)
                      _badge(ctx, '安装中', _cP)
                    else ...<Widget>[
                      _pBtn(
                        ctx,
                        info.canDownload ? '下载更新' : '前往下载',
                        () => unawaited(_onDownloadUpdateTap()),
                        active: true,
                        activeColor: _cB,
                        height: 32,
                        padding: _ehv(11, 0),
                      ),
                      GestureDetector(
                        behavior: _hOp,
                        onTap: upd.dismissBanner,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: GlyphIcon(
                            AppGlyphs.close,
                            size: 15,
                            color: _mu(ctx),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (isDl) _updateProgressBar(ctx, pct, accent),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _updateSettingsCard(BuildContext c, bool autoCheck) => RepaintBoundary(
    child: ListenableBuilder(
      listenable: BlueUpdater.instance,
      builder: (ctx, _) {
        final upd = BlueUpdater.instance;
        final info = upd.latest;
        final phase = upd.phase;
        final isBusy = upd.isBusy;
        final isDl =
            phase == BlueUpdatePhase.downloading ||
            phase == BlueUpdatePhase.staging;
        final isReady = phase == BlueUpdatePhase.ready;
        final pct = upd.progress;
        final (statusTxt, statusCol) = switch (phase) {
          BlueUpdatePhase.checking => ('检查中', _cB),
          BlueUpdatePhase.upToDate => ('已是最新', _cP),
          BlueUpdatePhase.available => ('新版本 ${info?.tag ?? ''}', _cB),
          BlueUpdatePhase.downloading => (
            pct != null ? '下载 ${(pct * 100).round()}%' : '下载中',
            _cB,
          ),
          BlueUpdatePhase.staging => ('校验准备中', _cW),
          BlueUpdatePhase.ready => ('已就绪', _cP),
          BlueUpdatePhase.installing => ('安装中', _cP),
          BlueUpdatePhase.error => ('检查/更新异常', _cR),
          BlueUpdatePhase.idle => (upd.currentVersionLabel, _cN),
        };
        return DecoratedBox(
          decoration: _cardDeco(ctx),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  spacing: 8,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 7,
                      children: <Widget>[
                        Text('软件更新', style: _sSb(ctx)),
                        _badge(ctx, upd.currentVersionLabel, _cN),
                      ],
                    ),
                    Flexible(
                      child: _badge(ctx, statusTxt, statusCol, dot: true),
                    ),
                  ],
                ),
                if (info != null)
                  DecoratedBox(
                    decoration: _blockDeco(ctx, r: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: _mSB,
                            spacing: 8,
                            children: <Widget>[
                              Flexible(
                                child: Text(
                                  '${info.title}${info.assetSize != null ? ' · ${fmtBytes(info.assetSize!)}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _sC1(ctx),
                                ),
                              ),
                              if (info.assetName != null)
                                _badge(
                                  ctx,
                                  info.autoInstall ? '自动安装' : '便携/手动包',
                                  _cD,
                                ),
                            ],
                          ),
                          for (final line in info.notes.take(4))
                            Text(
                              '• $line',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: _sC2(
                                ctx,
                                b: false,
                              ).copyWith(color: _mu(ctx), height: 1.35),
                            ),
                          if (isDl) ...<Widget>[
                            _updateProgressBar(ctx, pct, _cB),
                            Text(
                              phase == BlueUpdatePhase.staging
                                  ? '正在校验 SHA-256 并解压准备安装...'
                                  : upd.totalBytes > 0
                                  ? '已下载 ${fmtBytes(upd.receivedBytes)} / ${fmtBytes(upd.totalBytes)}'
                                  : '已下载 ${fmtBytes(upd.receivedBytes)}',
                              style: _sC2(
                                ctx,
                                b: false,
                              ).copyWith(color: _mu(ctx)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  )
                else if (phase == BlueUpdatePhase.error &&
                    upd.errorMessage != null)
                  DecoratedBox(
                    decoration: _rBox(
                      _cR.withValues(alpha: _isDk(ctx) ? 0.16 : 0.08),
                      13,
                      border: _cR.withValues(alpha: 0.35),
                    ),
                    child: Padding(
                      padding: _ehv(12, 9),
                      child: Text(
                        upd.errorMessage!,
                        style: _sC2(ctx, b: false).copyWith(color: _cR),
                      ),
                    ),
                  )
                else
                  _txt(
                    ctx,
                    phase == BlueUpdatePhase.upToDate
                        ? '当前已安装最新正式版（GitHub Releases 自动同步）'
                        : '自动读取 GitHub Releases 最新版本，校验 SHA-256 后一键下载安装',
                    cap: true,
                  ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    if (isDl)
                      _pBtn(
                        ctx,
                        '取消下载',
                        upd.cancelDownload,
                        glyph: AppGlyphs.close,
                        active: true,
                        activeColor: _cR,
                        height: 34,
                      )
                    else if (isReady && info != null)
                      _pBtn(
                        ctx,
                        info.autoInstall ? '立即安装并重启' : '打开更新包',
                        () => unawaited(_onInstallUpdateTap()),
                        glyph: AppGlyphs.verified,
                        active: true,
                        activeColor: _cP,
                        height: 34,
                      )
                    else if (info != null)
                      _pBtn(
                        ctx,
                        info.canDownload
                            ? '拉取并下载 ${info.tag}'
                            : '前往 Release 下载',
                        () => unawaited(_onDownloadUpdateTap()),
                        glyph: AppGlyphs.arrowDown,
                        active: true,
                        activeColor: _cB,
                        height: 34,
                      ),
                    if (!isDl)
                      _pBtn(
                        ctx,
                        phase == BlueUpdatePhase.checking ? '检查中...' : '检查更新',
                        isBusy ? null : () => unawaited(_onCheckUpdateTap()),
                        glyph: AppGlyphs.refresh,
                        active: info == null,
                        activeColor: _cB,
                        height: 34,
                      ),
                    _pBtn(
                      ctx,
                      'Release 页面',
                      () => unawaited(upd.openReleasePage()),
                      glyph: AppGlyphs.openExternal,
                      height: 34,
                    ),
                  ],
                ),
                DecoratedBox(
                  decoration: _blockDeco(ctx, r: 15),
                  child: SizedBox(
                    height: 44,
                    child: Padding(
                      padding: _ehv(13, 0),
                      child: Row(
                        spacing: 10,
                        children: <Widget>[
                          GlyphIcon(
                            AppGlyphs.autoCheckUpdate,
                            size: 16,
                            color: autoCheck ? _cB : _mu(ctx),
                          ),
                          Expanded(
                            child: Text(
                              '启动时自动检查更新',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _sC1(ctx),
                            ),
                          ),
                          _sw(autoCheck, _cB, () {
                            HapticFeedback.selectionClick();
                            _FB.updateSysSetting(
                              ref,
                              autoCheckUpdate: !autoCheck,
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Future<void> _openExternalLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      _showBottomToast('无法打开外部链接，请手动复制访问', 'err');
    }
  }

  Widget _aboutSettingsCard(BuildContext c) {
    final dk = _isDk(c);
    final ver = BlueUpdater.instance.currentVersionLabel;
    Widget infoRow(String label, String value, {Color? accent}) => DecoratedBox(
      decoration: _blockDeco(c, r: 14),
      child: Padding(
        padding: _ehv(13, 10),
        child: Row(
          mainAxisAlignment: _mSB,
          spacing: 12,
          children: <Widget>[
            _txt(c, label, cap: true),
            Flexible(
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.right,
                style: _sC1(c).copyWith(color: accent ?? _fg(c)),
              ),
            ),
          ],
        ),
      ),
    );

    Widget linkRow({
      required Glyph glyph,
      required String title,
      required String subtitle,
      required String url,
      Color? accent,
    }) {
      final ac = accent ?? (dk ? _cD : _cB);
      return ElasticPress(
        child: GestureDetector(
          behavior: _hOp,
          onTap: () {
            HapticFeedback.selectionClick();
            unawaited(_openExternalLink(url));
          },
          child: DecoratedBox(
            decoration: _blockDeco(c, r: 14),
            child: Padding(
              padding: _ehv(13, 10),
              child: Row(
                spacing: 10,
                children: <Widget>[
                  DecoratedBox(
                    decoration: _rBox(
                      ac.withValues(alpha: dk ? 0.16 : 0.10),
                      10,
                    ),
                    child: SizedBox.square(
                      dimension: 32,
                      child: Center(
                        child: GlyphIcon(glyph, size: 15.5, color: ac),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: _caS,
                      spacing: 2,
                      children: <Widget>[
                        Text(title, style: _sC1(c)),
                        _txt(c, subtitle, cap: true, maxLines: 1),
                      ],
                    ),
                  ),
                  GestureDetector(
                    behavior: _hOp,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      unawaited(Clipboard.setData(ClipboardData(text: url)));
                      _showBottomToast('已复制链接', 'success');
                    },
                    child: DecoratedBox(
                      decoration: _rBox(
                        _fg(c).withValues(alpha: dk ? 0.08 : 0.05),
                        8,
                      ),
                      child: SizedBox.square(
                        dimension: 28,
                        child: Center(
                          child: GlyphIcon(
                            AppGlyphs.copy,
                            size: 13.5,
                            color: _mu(c),
                          ),
                        ),
                      ),
                    ),
                  ),
                  GlyphIcon(AppGlyphs.openExternal, size: 15, color: _mu(c)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget contributorChip(String name, String role) => DecoratedBox(
      decoration: _blockDeco(c, r: 14),
      child: Padding(
        padding: _ehv(12, 9),
        child: Row(
          spacing: 10,
          children: <Widget>[
            DecoratedBox(
              decoration: _rBox(_cB.withValues(alpha: dk ? 0.18 : 0.10), 10),
              child: SizedBox.square(
                dimension: 30,
                child: Center(
                  child: GlyphIcon(
                    AppGlyphs.account,
                    size: 15,
                    color: dk ? _cD : _cB,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: _caS,
                spacing: 1,
                children: <Widget>[
                  Text(name, style: _sC1(c)),
                  _txt(c, role, cap: true),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return DecoratedBox(
      decoration: _cardDeco(c),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: <Widget>[
            Row(
              spacing: 12,
              children: <Widget>[
                DecoratedBox(
                  decoration: _rBox(_blockBg(c), 14),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Image.asset(
                      'assets/images/icon.png',
                      width: 34,
                      height: 34,
                      cacheWidth: 102,
                      cacheHeight: 102,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: _caS,
                    spacing: 2,
                    children: <Widget>[
                      Row(
                        spacing: 7,
                        children: <Widget>[
                          Text('关于 ${_FB.brandName}', style: _sSb(c)),
                          _badge(c, ver, _cB),
                          _badge(c, 'GPL-3.0', _cN),
                        ],
                      ),
                      _txt(
                        c,
                        '基于 Clash.Meta (mihomo) 内核的跨平台智能分流客户端',
                        cap: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            infoRow('当前版本', ver, accent: dk ? _cD : _cB),
            infoRow('版本日期', _FB.appBuildDate),
            infoRow('开源协议', 'GNU General Public License v3.0'),
            infoRow('代理内核', 'Clash.Meta / mihomo'),
            linkRow(
              glyph: AppGlyphs.code,
              title: 'GitHub 仓库',
              subtitle: _FB.repoUrl,
              url: _FB.repoUrl,
              accent: _cB,
            ),
            linkRow(
              glyph: AppGlyphs.split,
              title: 'Fork 来源 · FlClash',
              subtitle: _FB.upstreamRepoUrl,
              url: _FB.upstreamRepoUrl,
              accent: _cP,
            ),
            linkRow(
              glyph: AppGlyphs.cpu,
              title: '核心引擎 · MetaCubeX / mihomo',
              subtitle: _FB.coreRepoUrl,
              url: _FB.coreRepoUrl,
              accent: _cD,
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('贡献者与致谢', style: _sC1(c)),
            ),
            contributorChip(
              'Bluejiang (@chunlan1995)',
              'BlueClash 独立分支维护 · 智能分流、主题换肤与自动更新',
            ),
            contributorChip(
              'FlClash Contributors',
              '上游开源项目作者与社区贡献者（原始跨平台架构与 Flutter 基础）',
            ),
            contributorChip(
              'MetaCubeX Team',
              'mihomo (Clash.Meta) 代理核心与规则引擎维护团队',
            ),
            contributorChip('June2 · Arue', '上游项目视觉与图标设计致谢'),
          ],
        ),
      ),
    );
  }

  Future<void> _applySplitTunnel(
    SplitTunnelConfig next, {
    bool onEnableTransition = false,
    bool onDisableTransition = false,
    String? toast,
    String toastKind = 'success',
  }) async {
    _upd(() => _stErr = '');
    await ref
        .read(guardianProvider.notifier)
        .applySplitTunnel(
          next,
          onEnableTransition: onEnableTransition,
          onDisableTransition: onDisableTransition,
        );
    if (!mounted) return;
    _upd(() {});
    if (toast != null && toast.isNotEmpty) {
      _showBottomToast(toast, toastKind);
    }
  }

  Future<void> _pasteSplitTunnelFromClipboard() async {
    unawaited(HapticFeedback.selectionClick());
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text?.trim() ?? '';
    if (!mounted) return;
    if (txt.isEmpty) {
      _upd(() => _stErr = '剪贴板为空，请先复制 YAML 配置');
      return;
    }
    _stYamlCtrl.text = txt;
    _upd(() => _stErr = '');
  }

  Future<void> _importSplitTunnelYaml() async {
    unawaited(HapticFeedback.selectionClick());
    final prevEnabled = _FB.splitTunnel.enabled;
    final res = SplitTunnelConfig.parseFromYaml(
      _stYamlCtrl.text,
      base: _FB.splitTunnel,
    );
    if (!res.ok) {
      _upd(() => _stErr = res.msg);
      return;
    }
    _stYamlCtrl.clear();
    _upd(() {
      _stErr = '';
      _stYamlOpen = false;
      _stExpanded = true;
      _stSuggestOverseas =
          res.suggestsOverseas && _FB.fallbackMode != FallbackMode.overseas;
    });
    await _applySplitTunnel(
      res.config,
      onEnableTransition: !prevEnabled,
      toast: res.msg,
    );
  }

  Future<void> _addSplitTunnelCidrs() async {
    final tokens = _stCidrCtrl.text.split(RegExp(r'[\s,;，；\n]+'));
    final added = <String>[];
    final bad = <String>[];
    for (final t in tokens) {
      if (t.trim().isEmpty) continue;
      final norm = SplitTunnelConfig.normalizeCidr(t);
      if (norm != null) {
        added.add(norm);
      } else {
        bad.add(t.trim());
      }
    }
    if (added.isEmpty) {
      _upd(
        () => _stErr = bad.isEmpty
            ? '请输入 CIDR 网段（如 9.0.0.0/8）'
            : '网段格式无效：${bad.first}',
      );
      return;
    }
    _stCidrCtrl.clear();
    final cur = _FB.splitTunnel;
    final next = cur.copyWith(
      excludeCidrs: <String>[...cur.excludeCidrs, ...added],
    );
    await _applySplitTunnel(
      next,
      toast: bad.isEmpty
          ? '已添加 ${added.length} 个排除网段'
          : '已添加 ${added.length} 个网段（忽略无效项：${bad.first}）',
    );
  }

  Future<void> _addSplitTunnelDomains() async {
    final tokens = _stDomainCtrl.text.split(RegExp(r'[\s,;，；\n]+'));
    final added = <String>[];
    final bad = <String>[];
    for (final t in tokens) {
      if (t.trim().isEmpty) continue;
      final norm = SplitTunnelConfig.normalizeDomain(t);
      if (norm != null) {
        added.add(norm);
      } else {
        bad.add(t.trim());
      }
    }
    if (added.isEmpty) {
      _upd(
        () => _stErr = bad.isEmpty
            ? '请输入域名后缀（如 internal.example.com）'
            : '域名格式无效：${bad.first}',
      );
      return;
    }
    _stDomainCtrl.clear();
    final cur = _FB.splitTunnel;
    final next = cur.copyWith(
      directDomains: <String>[...cur.directDomains, ...added],
    );
    await _applySplitTunnel(
      next,
      toast: bad.isEmpty
          ? '已添加 ${added.length} 条内网直连域名'
          : '已添加 ${added.length} 条域名（忽略无效项：${bad.first}）',
    );
  }

  Future<void> _addSplitTunnelDns() async {
    final tokens = _stDnsCtrl.text.split(RegExp(r'[\s,;，；\n]+'));
    final added = <String>[];
    final bad = <String>[];
    for (final t in tokens) {
      if (t.trim().isEmpty) continue;
      final norm = SplitTunnelConfig.normalizeDnsServer(t);
      if (norm != null) {
        added.add(norm);
      } else {
        bad.add(t.trim());
      }
    }
    if (added.isEmpty) {
      _upd(
        () => _stErr = bad.isEmpty
            ? '请输入内网 DNS IP 或地址（如 10.0.0.53）'
            : 'DNS 格式无效：${bad.first}',
      );
      return;
    }
    _stDnsCtrl.clear();
    final cur = _FB.splitTunnel;
    final next = cur.copyWith(
      intranetDns: <String>[...cur.intranetDns, ...added],
    );
    await _applySplitTunnel(
      next,
      toast: bad.isEmpty
          ? '已添加 ${added.length} 个内网 DNS'
          : '已添加 ${added.length} 个 DNS（忽略无效项：${bad.first}）',
    );
  }

  Future<void> _copySplitTunnelYaml() async {
    unawaited(HapticFeedback.selectionClick());
    await Clipboard.setData(
      ClipboardData(text: _FB.splitTunnel.exportYamlSnippet()),
    );
    if (!mounted) return;
    _showBottomToast('已复制当前隧道分离 YAML 摘要', 'success');
  }

  Future<void> _resetSplitTunnel() async {
    unawaited(HapticFeedback.selectionClick());
    final wasOn = _FB.splitTunnel.enabled;
    _upd(() {
      _stSuggestOverseas = false;
      _stErr = '';
    });
    await _applySplitTunnel(
      const SplitTunnelConfig(),
      onDisableTransition: wasOn,
      toast: '已恢复隧道分离默认配置',
      toastKind: 'info',
    );
  }

  Widget _splitTagChip(
    BuildContext c, {
    required String label,
    required Color tone,
    VoidCallback? onRemove,
  }) => DecoratedBox(
    decoration: _rBox(
      tone.withValues(alpha: _isDk(c) ? 0.18 : 0.10),
      9,
      border: tone.withValues(alpha: 0.35),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 5,
        children: <Widget>[
          Text(label, style: _sC2(c).copyWith(color: tone)),
          if (onRemove != null)
            GestureDetector(
              behavior: _hOp,
              onTap: onRemove,
              child: GlyphIcon(AppGlyphs.close, size: 11.5, color: _cR),
            ),
        ],
      ),
    ),
  );

  Widget _splitMiniInputRow(
    BuildContext c, {
    required TextEditingController ctrl,
    required FocusNode focus,
    required String hint,
    required VoidCallback onAdd,
  }) => Row(
    spacing: 8,
    children: <Widget>[
      Expanded(
        child: DecoratedBox(
          decoration: _rBox(
            _skBg(c, SurfaceLevel.inset),
            12,
            border: _skLine(SkinRole.input),
            role: SkinRole.input,
          ),
          child: SizedBox(
            height: 36,
            child: Center(
              child: Padding(
                padding: _ehv(10, 0),
                child: TextField(
                  key: ValueKey<Object>(ctrl),
                  controller: ctrl,
                  focusNode: focus,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                  cursorColor: _cB,
                  style: _sC2(c, b: false).copyWith(color: _fg(c)),
                  decoration: InputDecoration.collapsed(
                    border: const NoInputBorder(),
                    hintText: hint,
                    hintStyle: _sC2(c, b: false).copyWith(color: _mu(c)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      _pBtn(
        c,
        '添加',
        onAdd,
        glyph: AppGlyphs.add,
        active: true,
        activeColor: _cB,
        height: 36,
        padding: _ehv(11, 0),
      ),
    ],
  );

  Future<void> _refreshSplitTargets({bool toast = false}) async {
    if (Platform.isAndroid || Platform.isIOS || _splitTargetsBusy) return;
    _upd(() => _splitTargetsBusy = true);
    try {
      final list = await _FB.discoverDesktopSplitTargets();
      if (!mounted) return;
      _upd(() {
        _splitTargets = list;
        _splitTargetsBusy = false;
      });
      if (toast) {
        _showBottomToast(
          '已扫描本机 ${list.length} 个可隔离代理应用${_FB.lastDetectedIoaRunning ? "（检测到 iOA）" : ""}',
          'success',
        );
      }
    } catch (_) {
      if (mounted) _upd(() => _splitTargetsBusy = false);
    }
  }

  Future<void> _launchSplitApp(
    SplitLaunchTarget target, {
    bool restartIfRunning = false,
  }) async {
    unawaited(HapticFeedback.selectionClick());
    final ntf = ref.read(guardianProvider.notifier);
    if (!Platform.isAndroid && !_FB.splitTunnel.enabled) {
      await _applySplitTunnel(
        _FB.splitTunnel.copyWith(
          enabled: true,
          transportMode: SplitTunnelTransportMode.portOnly,
        ),
        onEnableTransition: true,
      );
    }
    if (target.kind == 'browser') {
      final b = _FB.browserEnvs
          .where((e) => e.id == target.ownerId || e.id == target.id)
          .firstOrNull;
      if (b != null && !b.enabled) {
        await ntf.togBrowserEnv(b.id);
      }
    } else if (target.kind == 'vendor') {
      final v = _FB.vendors.where((e) => e.id == target.ownerId).firstOrNull;
      if (v != null && !v.enabled) {
        await ntf.togVEn(v.id);
      }
    }
    final res = await _FB.launchSplitTarget(
      _gRef,
      target,
      restartIfRunning: restartIfRunning,
    );
    if (!mounted) return;
    if (!res.ok && res.msg.isNotEmpty) {
      _showBottomToast(res.msg, 'error');
    } else if (res.ok && res.msg.isNotEmpty) {
      _showBottomToast(res.msg, 'success');
    }
    await _refreshSplitTargets();
  }

  Future<void> _pickAndAddSplitApp() async {
    unawaited(HapticFeedback.selectionClick());
    final ntf = ref.read(guardianProvider.notifier);
    final res = await _FB.pickAndRegisterSplitApp(_gRef, exitCode: _FB.regCode);
    if (!mounted) return;
    if (!res.ok) {
      if (res.msg.isNotEmpty) _showBottomToast(res.msg, 'error');
      return;
    }
    ntf.syncAppsState();
    _showBottomToast(res.msg, 'success');
    await _refreshSplitTargets();
  }

  Future<void> _copySplitTunnelCliCmd() async {
    unawaited(HapticFeedback.selectionClick());
    final port = _FB.effectiveScopedPort(_gRef);
    final cmd = Platform.isAndroid
        ? '127.0.0.1:$port'
        : _FB.splitTunnel.buildCliEnvCommand(
            port: port,
            isWindows: Platform.isWindows,
          );
    await Clipboard.setData(ClipboardData(text: cmd));
    if (!mounted) return;
    _showBottomToast(
      Platform.isAndroid
          ? '已复制本地代理地址 127.0.0.1:$port'
          : '已复制 AI 终端环境变量 (127.0.0.1:$port · 含内网排除)',
      'success',
    );
  }

  Widget _splitTunnelCard(BuildContext c, WidgetRef tRef, bool run) {
    final gs = tRef.read(guardianProvider);
    final ntf = ref.read(guardianProvider.notifier);
    final st = _FB.splitTunnel;
    final dk = _isDk(c);
    final vpnNeedsRestart = _FB.watchAndroidVpnNeedsRestart(tRef);
    final extraCidrs = st.extraCustomCidrs;
    final aiPkgCount = _FB.androidAiWhitelistPackages().length;
    final aiDomainCount = _FB.activeAiPacDomains().length;
    final mixedPort = _FB.readMixedPort(_gRef);
    final scopedPort = _FB.effectiveScopedPort(_gRef);
    final aiOnly = st.androidAppMode == SplitTunnelAndroidAppMode.aiOnly;
    final androidProxyOnly =
        st.androidAppMode == SplitTunnelAndroidAppMode.proxyOnly;
    final enabledBrowsers = gs.browserEnvs.where((b) => b.enabled).toList();
    final enabledVendors = gs.vendors.where((v) => v.enabled).toList();
    final proxiedApps = gs.appRules.where((w) => w.exit != 'DIRECT').toList();
    final regCodes = _cfgRegs(gs);

    Widget optionPill({
      required String label,
      required bool active,
      required VoidCallback onTap,
      Color? tone,
    }) {
      final col = tone ?? _cB;
      return ElasticPress(
        child: GestureDetector(
          behavior: _hOp,
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: DecoratedBox(
            decoration: _rBox(
              active ? col.withValues(alpha: dk ? 0.24 : 0.14) : _blockBg(c),
              10,
              border: active
                  ? col.withValues(alpha: 0.55)
                  : _skLine(SkinRole.block),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Text(
                label,
                style: _sC2(c).copyWith(color: active ? col : _fg(c)),
              ),
            ),
          ),
        ),
      );
    }

    SplitTunnelConfig passthroughConfigFor(bool enable) => st.copyWith(
      enabled: enable,
      transportMode: (!Platform.isAndroid && enable)
          ? SplitTunnelTransportMode.portOnly
          : st.transportMode,
      androidAppMode:
          (Platform.isAndroid &&
              enable &&
              st.androidAppMode == SplitTunnelAndroidAppMode.excludeDirect)
          ? SplitTunnelAndroidAppMode.aiOnly
          : st.androidAppMode,
    );

    return DecoratedBox(
      decoration: _cardDeco(c),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: <Widget>[
            Row(
              mainAxisAlignment: _mSB,
              spacing: 8,
              children: <Widget>[
                Flexible(
                  child: Wrap(
                    spacing: 7,
                    runSpacing: 5,
                    crossAxisAlignment: _wC,
                    children: <Widget>[
                      GlyphIcon(
                        AppGlyphs.split,
                        size: 17,
                        color: st.enabled ? _cP : _cB,
                      ),
                      Text('专用内网穿透模式', style: _sSb(c)),
                      _badge(
                        c,
                        st.enabled ? '已开启 · 仅白名单穿透' : '未开启',
                        st.enabled ? _cP : _cN,
                        dot: st.enabled,
                      ),
                      if (!Platform.isAndroid && _FB.lastDetectedIoaRunning)
                        _badge(
                          c,
                          _FB.lastDetectedIoaHttpPort > 0
                              ? '已兼容 iOA · 兜底 ${_FB.lastDetectedIoaHttpPort}'
                              : '已兼容 iOA · 零全局干扰',
                          _cW,
                        ),
                      if (_FB.lastSanitizedPoisonCount > 0)
                        _badge(
                          c,
                          '已清理 ${_FB.lastSanitizedPoisonCount} 条误学规则',
                          _cB,
                        ),
                    ],
                  ),
                ),
                _sw(st.enabled, _cP, () {
                  HapticFeedback.selectionClick();
                  final nextOn = !st.enabled;
                  final nextCfg = passthroughConfigFor(nextOn);
                  unawaited(
                    _applySplitTunnel(
                      nextCfg,
                      onEnableTransition: nextOn,
                      onDisableTransition: !nextOn,
                      toast: nextOn
                          ? (Platform.isAndroid && run
                                ? '已开启内网穿透，请点击「重启 VPN」切换生效'
                                : '已开启专用内网穿透：仅下列 3 类白名单走代理，其余完全不代理')
                          : '已关闭专用内网穿透模式',
                      toastKind: nextOn ? 'success' : 'info',
                    ),
                  );
                }),
              ],
            ),
            _txt(
              c,
              Platform.isAndroid
                  ? '只让下面勾选的「工具浏览器」「AI 项目」和「指定软件」走代理，企业内部应用、网银与其余所有流量 100% 不经过代理。'
                  : '系统代理与 TUN 均锁定关闭：只有下面勾选的「工具浏览器」「AI 项目」和「指定软件」经 127.0.0.1:$scopedPort 穿透，iOA / 企业微信 / 内网 / 日常软件 100% 不代理。',
              cap: true,
            ),
            DecoratedBox(
              decoration: _blockDeco(c, r: 15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 9,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      spacing: 8,
                      children: <Widget>[
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: <Widget>[
                              GlyphIcon(
                                AppGlyphs.openExternal,
                                size: 15,
                                color: _cD,
                              ),
                              Flexible(
                                child: Text('1. 工具里的浏览器', style: _sC1(c)),
                              ),
                              _badge(
                                c,
                                '${enabledBrowsers.length}/${gs.browserEnvs.length}',
                                enabledBrowsers.isEmpty ? _cN : _cD,
                              ),
                            ],
                          ),
                        ),
                        _pBtn(
                          c,
                          '管理浏览器',
                          () => _selectTab(4),
                          height: 28,
                          padding: _ehv(9, 0),
                        ),
                      ],
                    ),
                    if (gs.browserEnvs.isEmpty)
                      _txt(c, '尚未配置浏览器环境，可在「浏览器」页签添加。', cap: true)
                    else
                      for (final b in gs.browserEnvs)
                        () {
                          final bTarget = !Platform.isAndroid
                              ? _splitTargets
                                    .where(
                                      (t) =>
                                          t.kind == 'browser' &&
                                          (t.id == b.id || t.ownerId == b.id),
                                    )
                                    .firstOrNull
                              : null;
                          return DecoratedBox(
                            decoration: _rBox(
                              _skBg(c, SurfaceLevel.inset),
                              11,
                              border: b.enabled
                                  ? _cD.withValues(alpha: 0.35)
                                  : null,
                            ),
                            child: Padding(
                              padding: _ehv(10, 7),
                              child: Row(
                                spacing: 8,
                                children: <Widget>[
                                  DecoratedBox(
                                    decoration: _rBox(Color(b.colVal), 8),
                                    child: SizedBox.square(
                                      dimension: 28,
                                      child: Center(
                                        child: Text(
                                          b.badge,
                                          style: _sC2(c).copyWith(color: _cWht),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 1,
                                      children: <Widget>[
                                        Text(
                                          b.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _sC2(c),
                                        ),
                                        if (b.hint.isNotEmpty)
                                          Text(
                                            b.hint,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _sC2(
                                              c,
                                              b: false,
                                            ).copyWith(color: _mu(c)),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (bTarget != null)
                                    _pBtn(
                                      c,
                                      '隔离打开',
                                      () => unawaited(_launchSplitApp(bTarget)),
                                      glyph: AppGlyphs.openExternal,
                                      solid: true,
                                      activeColor: _cD,
                                      height: 28,
                                      padding: _ehv(9, 0),
                                    ),
                                  _exPill(
                                    c,
                                    gs,
                                    b.exit,
                                    _cfgRegs(gs, b.exit),
                                    (rc) => unawaited(
                                      ntf.setBrowserEnvExit(b.id, rc),
                                    ),
                                    active: b.enabled,
                                    activeColor: _cD,
                                  ),
                                  _sw(
                                    b.enabled,
                                    _cD,
                                    () => unawaited(ntf.togBrowserEnv(b.id)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }(),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: _blockDeco(c, r: 15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 9,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      spacing: 8,
                      children: <Widget>[
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: <Widget>[
                              GlyphIcon(AppGlyphs.bolt, size: 15, color: _cB),
                              Flexible(child: Text('2. AI 项目', style: _sC1(c))),
                              _badge(
                                c,
                                '${enabledVendors.length}/${gs.vendors.length}',
                                enabledVendors.isEmpty ? _cN : _cB,
                              ),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            if (!Platform.isAndroid &&
                                st.transportMode !=
                                    SplitTunnelTransportMode.tun)
                              _pBtn(
                                c,
                                'AI 隔离终端',
                                () => unawaited(
                                  _FB.openScopedProxyTerminal(_gRef),
                                ),
                                glyph: AppGlyphs.code,
                                solid: true,
                                activeColor: _cP,
                                height: 28,
                                padding: _ehv(9, 0),
                              ),
                            _pBtn(
                              c,
                              '管理 AI 项目',
                              () => _selectTab(3),
                              height: 28,
                              padding: _ehv(9, 0),
                            ),
                          ],
                        ),
                      ],
                    ),
                    for (final v in gs.vendors)
                      () {
                        final vTargets = !Platform.isAndroid
                            ? _splitTargets
                                  .where(
                                    (t) =>
                                        t.kind == 'vendor' && t.ownerId == v.id,
                                  )
                                  .toList()
                            : const <SplitLaunchTarget>[];
                        return DecoratedBox(
                          decoration: _rBox(
                            _skBg(c, SurfaceLevel.inset),
                            11,
                            border: v.enabled
                                ? _cB.withValues(alpha: 0.35)
                                : null,
                          ),
                          child: Padding(
                            padding: _ehv(10, 7),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 6,
                              children: <Widget>[
                                Row(
                                  spacing: 8,
                                  children: <Widget>[
                                    DecoratedBox(
                                      decoration: _rBox(Color(v.colVal), 8),
                                      child: SizedBox.square(
                                        dimension: 28,
                                        child: Center(
                                          child: Text(
                                            v.badge,
                                            style: _sC2(
                                              c,
                                            ).copyWith(color: _cWht),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: _caS,
                                        spacing: 1,
                                        children: <Widget>[
                                          Text(
                                            v.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _sC2(c),
                                          ),
                                          if (v.customApps.isNotEmpty ||
                                              v.pkgs.isNotEmpty ||
                                              v.procs.isNotEmpty)
                                            Text(
                                              '已绑定 ${v.customApps.length + v.pkgs.length + v.procs.length} 个应用标识',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _sC2(
                                                c,
                                                b: false,
                                              ).copyWith(color: _mu(c)),
                                            ),
                                        ],
                                      ),
                                    ),
                                    _exPill(
                                      c,
                                      gs,
                                      v.defEx,
                                      _cfgRegs(gs, v.defEx),
                                      (rc) => unawaited(ntf.setVEx(v.id, rc)),
                                      active: v.enabled,
                                      activeColor: _cB,
                                    ),
                                    _sw(
                                      v.enabled,
                                      _cB,
                                      () => unawaited(ntf.togVEn(v.id)),
                                    ),
                                  ],
                                ),
                                if (vTargets.isNotEmpty)
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: <Widget>[
                                      for (final vt in vTargets)
                                        _pBtn(
                                          c,
                                          vt.isRunning
                                              ? '重启接入 ${vt.label}'
                                              : '穿透启动 ${vt.label}',
                                          () => unawaited(
                                            _launchSplitApp(
                                              vt,
                                              restartIfRunning: vt.isRunning,
                                            ),
                                          ),
                                          glyph: AppGlyphs.openExternal,
                                          solid: vt.isRunning,
                                          activeColor: vt.isRunning ? _cW : _cP,
                                          height: 26,
                                          padding: _ehv(8, 0),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      }(),
                  ],
                ),
              ),
            ),
            DecoratedBox(
              decoration: _blockDeco(c, r: 15),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 9,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      spacing: 8,
                      children: <Widget>[
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 6,
                            children: <Widget>[
                              GlyphIcon(
                                AppGlyphs.dashboard,
                                size: 15,
                                color: _cP,
                              ),
                              Flexible(child: Text('3. 指定软件', style: _sC1(c))),
                              _badge(
                                c,
                                '${proxiedApps.length} 个',
                                proxiedApps.isEmpty ? _cN : _cP,
                              ),
                            ],
                          ),
                        ),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            if (!Platform.isAndroid)
                              _pBtn(
                                c,
                                '添加软件 (.exe)',
                                () => unawaited(_pickAndAddSplitApp()),
                                glyph: AppGlyphs.add,
                                solid: true,
                                activeColor: _cP,
                                height: 28,
                                padding: _ehv(9, 0),
                              )
                            else
                              _pBtn(
                                c,
                                '添加手机应用',
                                () => _openCountryPicker(
                                  gs,
                                  regCodes.contains(gs.reg)
                                      ? gs.reg
                                      : (regCodes.isNotEmpty
                                            ? regCodes.first
                                            : gs.reg),
                                ),
                                glyph: AppGlyphs.add,
                                solid: true,
                                activeColor: _cP,
                                height: 28,
                                padding: _ehv(9, 0),
                              ),
                            if (!Platform.isAndroid)
                              _pBtn(
                                c,
                                _splitTargetsBusy ? '扫描中' : '扫描',
                                () => unawaited(
                                  _refreshSplitTargets(toast: true),
                                ),
                                glyph: AppGlyphs.refresh,
                                height: 28,
                                padding: _ehv(8, 0),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (proxiedApps.isEmpty)
                      _txt(
                        c,
                        Platform.isAndroid
                            ? '暂未额外指定其他 App；点右上「添加手机应用」挑选即可加入穿透白名单。'
                            : '暂未额外指定其他软件；点右上「添加软件 (.exe)」选定可执行文件即可隔离启动。',
                        cap: true,
                      )
                    else
                      for (final w in proxiedApps)
                        () {
                          final wTarget = !Platform.isAndroid
                              ? _splitTargets
                                    .where(
                                      (t) =>
                                          t.kind == 'app' &&
                                          (t.id == w.id || t.ownerId == w.id),
                                    )
                                    .firstOrNull
                              : null;
                          final title = w.label.isNotEmpty
                              ? w.label
                              : (w.exe.isNotEmpty ? w.exe : w.pkg);
                          final sub = w.exe.isNotEmpty && w.exe != title
                              ? w.exe
                              : (w.pkg.isNotEmpty && w.pkg != title
                                    ? w.pkg
                                    : '');
                          return DecoratedBox(
                            decoration: _rBox(
                              _skBg(c, SurfaceLevel.inset),
                              11,
                              border: _cP.withValues(alpha: 0.30),
                            ),
                            child: Padding(
                              padding: _ehv(10, 7),
                              child: Row(
                                spacing: 8,
                                children: <Widget>[
                                  DecoratedBox(
                                    decoration: _rBox(_cP, 8),
                                    child: SizedBox.square(
                                      dimension: 28,
                                      child: Center(
                                        child: Text(
                                          (title.length >= 2
                                                  ? title.substring(0, 2)
                                                  : title)
                                              .toUpperCase(),
                                          style: _sC2(c).copyWith(color: _cWht),
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 1,
                                      children: <Widget>[
                                        Row(
                                          spacing: 5,
                                          children: <Widget>[
                                            Flexible(
                                              child: Text(
                                                title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: _sC2(c),
                                              ),
                                            ),
                                            if (wTarget?.isRunning == true)
                                              _badge(c, '运行中', _cW),
                                          ],
                                        ),
                                        if (sub.isNotEmpty)
                                          Text(
                                            sub,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: _sC2(
                                              c,
                                              b: false,
                                            ).copyWith(color: _mu(c)),
                                          ),
                                      ],
                                    ),
                                  ),
                                  if (wTarget != null) ...<Widget>[
                                    _pBtn(
                                      c,
                                      wTarget.isRunning ? '重启接入' : '启动',
                                      () => unawaited(
                                        _launchSplitApp(
                                          wTarget,
                                          restartIfRunning: wTarget.isRunning,
                                        ),
                                      ),
                                      glyph: AppGlyphs.openExternal,
                                      solid: wTarget.isRunning,
                                      activeColor: wTarget.isRunning
                                          ? _cW
                                          : _cP,
                                      height: 28,
                                      padding: _ehv(8, 0),
                                    ),
                                    _pBtn(
                                      c,
                                      '脚本',
                                      () => unawaited(
                                        _FB.exportSplitLauncherShortcut(
                                          _gRef,
                                          wTarget,
                                        ),
                                      ),
                                      glyph: AppGlyphs.export,
                                      height: 28,
                                      padding: _ehv(7, 0),
                                    ),
                                  ],
                                  _exPill(
                                    c,
                                    gs,
                                    w.exit,
                                    _cfgRegs(gs, w.exit),
                                    (rc) =>
                                        unawaited(ntf.setAppRuleExit(w.id, rc)),
                                    active: true,
                                    activeColor: _cP,
                                  ),
                                  GestureDetector(
                                    behavior: _hOp,
                                    onTap: () => unawaited(
                                      ntf.removeCountryWhitelistEntry(w.id),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(4),
                                      child: GlyphIcon(
                                        AppGlyphs.close,
                                        size: 13,
                                        color: _cR,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }(),
                  ],
                ),
              ),
            ),
            if (Platform.isAndroid)
              DecoratedBox(
                decoration: _blockDeco(c, r: 14),
                child: Padding(
                  padding: const EdgeInsets.all(11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: <Widget>[
                      Text('手机承载方式', style: _sC2(c).copyWith(color: _mu(c))),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        children: <Widget>[
                          optionPill(
                            label: 'VPN 仅白名单 (推荐 · $aiPkgCount 包)',
                            active: aiOnly,
                            tone: _cP,
                            onTap: () => unawaited(
                              _applySplitTunnel(
                                st.copyWith(
                                  enabled: true,
                                  androidAppMode:
                                      SplitTunnelAndroidAppMode.aiOnly,
                                ),
                                onEnableTransition: !st.enabled,
                                toast: '已切为 VPN 仅白名单（其余 App 完全不进 VPN）',
                              ),
                            ),
                          ),
                          optionPill(
                            label:
                                '无 VPN 纯端口 (127.0.0.1:$mixedPort · 可与公司 VPN 并存)',
                            active: androidProxyOnly,
                            tone: _cB,
                            onTap: () => unawaited(
                              _applySplitTunnel(
                                st.copyWith(
                                  enabled: true,
                                  androidAppMode:
                                      SplitTunnelAndroidAppMode.proxyOnly,
                                ),
                                onEnableTransition: !st.enabled,
                                toast: '已切为无 VPN 纯端口模式（可与公司 VPN 并存）',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (Platform.isAndroid && run && vpnNeedsRestart)
              DecoratedBox(
                decoration: _rBox(
                  _cW.withValues(alpha: dk ? 0.18 : 0.10),
                  13,
                  border: _cW.withValues(alpha: 0.45),
                ),
                child: Padding(
                  padding: _ehv(11, 8),
                  child: Row(
                    spacing: 8,
                    children: <Widget>[
                      GlyphIcon(AppGlyphs.warning, size: 15, color: _cW),
                      Expanded(
                        child: Text(
                          'VPN 白名单或承载方式已更新，重启 VPN 后生效',
                          style: _sC2(c).copyWith(color: _cW),
                        ),
                      ),
                      _pBtn(
                        c,
                        '重启 VPN',
                        () async {
                          await _FB.restartAndroidVpn(_gRef);
                          if (mounted) {
                            _showBottomToast('VPN 已重启并应用最新穿透白名单', 'success');
                          }
                        },
                        active: true,
                        activeColor: _cW,
                        height: 30,
                        padding: _ehv(10, 0),
                      ),
                    ],
                  ),
                ),
              ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                if ((!Platform.isAndroid &&
                        st.transportMode != SplitTunnelTransportMode.tun) ||
                    (Platform.isAndroid && androidProxyOnly))
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.code,
                    label: Platform.isAndroid
                        ? '复制代理地址 (127.0.0.1:$mixedPort)'
                        : '复制 AI 终端命令 ($scopedPort)',
                    onTap: () => unawaited(_copySplitTunnelCliCmd()),
                    tone: _cP,
                  ),
                _assetActionChip(
                  c,
                  icon: _stExpanded
                      ? AppGlyphs.chevronUp
                      : AppGlyphs.chevronDown,
                  label: _stExpanded
                      ? '收起高级设置'
                      : '高级选项（协议栈 · ${extraCidrs.length}网段 · ${st.directDomains.length}域 · ${st.intranetDns.length}DNS）',
                  onTap: () => _upd(() => _stExpanded = !_stExpanded),
                  tone: _mu(c),
                ),
                _assetActionChip(
                  c,
                  icon: AppGlyphs.paste,
                  label: _stYamlOpen ? '收起 YAML' : 'YAML 导入',
                  onTap: () => _upd(() {
                    _stYamlOpen = !_stYamlOpen;
                    _stErr = '';
                  }),
                ),
                if (st.hasCustomData)
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.copy,
                    label: '复制 YAML',
                    onTap: () => unawaited(_copySplitTunnelYaml()),
                    tone: _mu(c),
                  ),
                if (st.hasCustomData || st.enabled)
                  _assetActionChip(
                    c,
                    icon: AppGlyphs.reset,
                    label: '恢复默认',
                    onTap: () => unawaited(_resetSplitTunnel()),
                    tone: _cR,
                  ),
              ],
            ),
            if (_stSuggestOverseas && _FB.fallbackMode != FallbackMode.overseas)
              DecoratedBox(
                decoration: _rBox(
                  _cB.withValues(alpha: dk ? 0.16 : 0.08),
                  13,
                  border: _cB.withValues(alpha: 0.35),
                ),
                child: Padding(
                  padding: _ehv(11, 9),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: <Widget>[
                      Text(
                        '导入的规则含「海外走代理、国内与内网直连」，若希望全局海外代理而非仅白名单软件穿透，可手动切换默认出口为「海外代理」：',
                        style: _sC2(c, b: false).copyWith(color: _fg(c)),
                      ),
                      Row(
                        spacing: 8,
                        children: <Widget>[
                          _pBtn(
                            c,
                            '切为海外代理',
                            () {
                              _upd(() => _stSuggestOverseas = false);
                              unawaited(ntf.setFbMode(FallbackMode.overseas));
                              _showBottomToast('默认出口已切为「海外代理」', 'success');
                            },
                            active: true,
                            activeColor: _cB,
                            height: 30,
                            padding: _ehv(10, 0),
                          ),
                          _pBtn(
                            c,
                            '保持仅白名单穿透',
                            () => _upd(() => _stSuggestOverseas = false),
                            height: 30,
                            padding: _ehv(10, 0),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_stErr.isNotEmpty)
              DecoratedBox(
                decoration: _rBox(
                  _cR.withValues(alpha: dk ? 0.18 : 0.09),
                  12,
                  border: _cR.withValues(alpha: 0.38),
                ),
                child: Padding(
                  padding: _ehv(11, 8),
                  child: Text(
                    _stErr,
                    style: _sC2(c, b: false).copyWith(color: _cR),
                  ),
                ),
              ),
            if (_stYamlOpen)
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(11),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: <Widget>[
                      Text(
                        '粘贴企业/自定义 Clash YAML（自动提取排除网段、内网 DNS 与直连域名；在纯端口内网穿透模式下默认仅锁定隔离端口与已启用项目）：',
                        style: _sC2(c, b: false).copyWith(color: _mu(c)),
                      ),
                      DecoratedBox(
                        decoration: _rBox(
                          _skBg(c, SurfaceLevel.inset),
                          12,
                          border: _skLine(SkinRole.input),
                          role: SkinRole.input,
                        ),
                        child: Padding(
                          padding: _ehv(10, 9),
                          child: TextField(
                            key: ValueKey<Object>(_stYamlCtrl),
                            controller: _stYamlCtrl,
                            focusNode: _stYamlFocus,
                            minLines: 4,
                            maxLines: 8,
                            autocorrect: false,
                            cursorColor: _cB,
                            style: _sC2(c, b: false).copyWith(color: _fg(c)),
                            decoration: InputDecoration.collapsed(
                              border: const NoInputBorder(),
                              hintText:
                                  'tun:\n  stack: "mixed"\n  mtu: 1500\n  route-exclude-address:\n    - "9.0.0.0/8"\ndns:\n  nameserver:\n    - "10.x.x.x"\nrules:\n  - DOMAIN-SUFFIX,internal.example.com,DIRECT',
                              hintStyle: _sC2(
                                c,
                                b: false,
                              ).copyWith(color: _mu(c)),
                            ),
                          ),
                        ),
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _pBtn(
                            c,
                            '从剪贴板粘贴',
                            () => unawaited(_pasteSplitTunnelFromClipboard()),
                            glyph: AppGlyphs.paste,
                            height: 34,
                            padding: _ehv(11, 0),
                          ),
                          _pBtn(
                            c,
                            '识别并导入',
                            () => unawaited(_importSplitTunnelYaml()),
                            glyph: AppGlyphs.check,
                            solid: true,
                            activeColor: _cB,
                            height: 34,
                            padding: _ehv(13, 0),
                          ),
                          _pBtn(
                            c,
                            '取消',
                            () => _upd(() {
                              _stYamlOpen = false;
                              _stErr = '';
                            }),
                            height: 34,
                            padding: _ehv(11, 0),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_stExpanded) ...<Widget>[
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: <Widget>[
                      Text(
                        Platform.isAndroid
                            ? '高级承载模式（Android）'
                            : '高级传输模式（桌面端 · 企业 iOA 保持默认「纯端口隔离」）',
                        style: _sC1(c),
                      ),
                      if (!Platform.isAndroid) ...<Widget>[
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: <Widget>[
                            optionPill(
                              label: '非 TUN · 纯端口隔离 (推荐 · $scopedPort)',
                              active:
                                  st.transportMode ==
                                  SplitTunnelTransportMode.portOnly,
                              tone: _cP,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    enabled: true,
                                    transportMode:
                                        SplitTunnelTransportMode.portOnly,
                                  ),
                                  onEnableTransition: !st.enabled,
                                  toast:
                                      '已切回纯端口隔离 (127.0.0.1:$scopedPort)，系统代理与 TUN 均锁定关闭',
                                ),
                              ),
                            ),
                            optionPill(
                              label: 'PAC 自动代理脚本 (仅 WinINet)',
                              active:
                                  st.transportMode ==
                                  SplitTunnelTransportMode.pac,
                              tone: _cB,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    enabled: true,
                                    transportMode: SplitTunnelTransportMode.pac,
                                  ),
                                  toast: '已切为 PAC 脚本（不推荐于 iOA，CLI 不读取系统 PAC）',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                            optionPill(
                              label: 'TUN 虚拟网卡 (传统)',
                              active:
                                  st.transportMode ==
                                  SplitTunnelTransportMode.tun,
                              tone: _cW,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    enabled: true,
                                    transportMode: SplitTunnelTransportMode.tun,
                                  ),
                                  onEnableTransition: true,
                                  toast: '已切为 TUN 模式（若与 iOA 冲突请切回纯端口隔离）',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (st.transportMode == SplitTunnelTransportMode.pac)
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            crossAxisAlignment: _wC,
                            children: <Widget>[
                              Text(
                                'PAC 范围：',
                                style: _sC2(
                                  c,
                                  b: false,
                                ).copyWith(color: _mu(c)),
                              ),
                              optionPill(
                                label: '仅 AI 域名 ($aiDomainCount 域)',
                                active:
                                    st.pacScope == SplitTunnelPacScope.aiOnly,
                                tone: _cP,
                                onTap: () => unawaited(
                                  _applySplitTunnel(
                                    st.copyWith(
                                      pacScope: SplitTunnelPacScope.aiOnly,
                                    ),
                                    toast: 'PAC 已设为仅 AI 域名走代理',
                                  ),
                                ),
                              ),
                              optionPill(
                                label: '排除内网后走代理',
                                active:
                                    st.pacScope ==
                                    SplitTunnelPacScope.excludeIntranet,
                                tone: _cW,
                                onTap: () => unawaited(
                                  _applySplitTunnel(
                                    st.copyWith(
                                      pacScope:
                                          SplitTunnelPacScope.excludeIntranet,
                                    ),
                                    toast: 'PAC 已设为排除已列出的内网后走代理',
                                    toastKind: 'info',
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ] else
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: <Widget>[
                            optionPill(
                              label: 'VPN 全机路由排除（传统）',
                              active:
                                  st.androidAppMode ==
                                  SplitTunnelAndroidAppMode.excludeDirect,
                              tone: _cW,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    enabled: true,
                                    androidAppMode:
                                        SplitTunnelAndroidAppMode.excludeDirect,
                                  ),
                                  toast: '已切为 VPN 全机路由排除模式',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: _mSB,
                        children: <Widget>[
                          Text('排除路由网段（L3 网卡直出）', style: _sC1(c)),
                          _badge(c, '共 ${st.allExcludedCidrs.length} 段', _cB),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: <Widget>[
                          _splitTagChip(
                            c,
                            label:
                                '内置私网 ${SplitTunnelConfig.defaultExcludeCidrs.length} 段（10/8 · 172.16/12 · 192.168/16 等）',
                            tone: _mu(c),
                          ),
                          for (final cidr in extraCidrs)
                            _splitTagChip(
                              c,
                              label: cidr,
                              tone: _cB,
                              onRemove: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    excludeCidrs: <String>[
                                      for (final x in st.excludeCidrs)
                                        if (x != cidr) x,
                                    ],
                                  ),
                                  toast: '已移除排除网段 $cidr',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                        ],
                      ),
                      _splitMiniInputRow(
                        c,
                        ctrl: _stCidrCtrl,
                        focus: _stCidrFocus,
                        hint: '新增企业网段，如 9.0.0.0/8, 100.12.0.0/22',
                        onAdd: () => unawaited(_addSplitTunnelCidrs()),
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: _mSB,
                        children: <Widget>[
                          Text('内网直连域名后缀（规则置顶 + 绕过代理）', style: _sC1(c)),
                          _badge(c, '${st.directDomains.length} 条', _cP),
                        ],
                      ),
                      if (st.directDomains.isEmpty)
                        _txt(c, '尚未添加自定义直连域名，可手动输入或通过 YAML 导入', cap: true)
                      else
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final d in st.directDomains)
                              _splitTagChip(
                                c,
                                label: d,
                                tone: _cP,
                                onRemove: () => unawaited(
                                  _applySplitTunnel(
                                    st.copyWith(
                                      directDomains: <String>[
                                        for (final x in st.directDomains)
                                          if (x != d) x,
                                      ],
                                    ),
                                    toast: '已移除直连域名 $d',
                                    toastKind: 'info',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      _splitMiniInputRow(
                        c,
                        ctrl: _stDomainCtrl,
                        focus: _stDomainFocus,
                        hint: '新增直连域名，如 oa.example.com（支持逗号分隔）',
                        onAdd: () => unawaited(_addSplitTunnelDomains()),
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 9,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: _mSB,
                        children: <Widget>[
                          Text('内网 DNS（redir-host · 关闭 IPv6）', style: _sC1(c)),
                          _badge(
                            c,
                            st.intranetDns.isEmpty
                                ? '系统默认'
                                : '${st.intranetDns.length} 个',
                            _cD,
                          ),
                        ],
                      ),
                      if (st.intranetDns.isEmpty)
                        _txt(c, '未指定内网 DNS 时使用 system:// + 公共 DNS', cap: true)
                      else
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: <Widget>[
                            for (final ns in st.intranetDns)
                              _splitTagChip(
                                c,
                                label: ns,
                                tone: _cD,
                                onRemove: () => unawaited(
                                  _applySplitTunnel(
                                    st.copyWith(
                                      intranetDns: <String>[
                                        for (final x in st.intranetDns)
                                          if (x != ns) x,
                                      ],
                                    ),
                                    toast: '已移除内网 DNS $ns',
                                    toastKind: 'info',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      _splitMiniInputRow(
                        c,
                        ctrl: _stDnsCtrl,
                        focus: _stDnsFocus,
                        hint: '新增内网 DNS IP，如 10.0.0.53（支持逗号分隔）',
                        onAdd: () => unawaited(_addSplitTunnelDns()),
                      ),
                      Row(
                        spacing: 10,
                        children: <Widget>[
                          Expanded(
                            child: Column(
                              crossAxisAlignment: _caS,
                              spacing: 2,
                              children: <Widget>[
                                Text('离网防断网兜底（推荐）', style: _sC1(c)),
                                Text(
                                  st.dnsFallback
                                      ? '内网域名优先内网 DNS；切 5G 或回家 Wi-Fi 自动回落 system:// 与公共 DNS'
                                      : '严格仅用内网 DNS（离开公司内网前请关闭内网穿透）',
                                  style: _sC2(
                                    c,
                                    b: false,
                                  ).copyWith(color: _mu(c)),
                                ),
                              ],
                            ),
                          ),
                          _sw(st.dnsFallback, _cP, () {
                            HapticFeedback.selectionClick();
                            unawaited(
                              _applySplitTunnel(
                                st.copyWith(dnsFallback: !st.dnsFallback),
                                toast: !st.dnsFallback
                                    ? '已开启离网 DNS 兜底'
                                    : '已切为严格纯内网 DNS 模式',
                                toastKind: 'info',
                              ),
                            );
                          }),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              DecoratedBox(
                decoration: _blockDeco(c, r: 15),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: <Widget>[
                      Text('TUN 协议栈与双端同步默认值', style: _sC1(c)),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        crossAxisAlignment: _wC,
                        children: <Widget>[
                          Text(
                            '协议栈：',
                            style: _sC2(c, b: false).copyWith(color: _mu(c)),
                          ),
                          for (final s in const <String>[
                            'mixed',
                            'system',
                            'gvisor',
                            'mips',
                          ])
                            optionPill(
                              label: s == 'mixed' ? 'mixed (推荐)' : s,
                              active: st.tunStack == s,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(tunStack: s),
                                  toast: 'TUN 协议栈已切为 $s',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 7,
                        runSpacing: 7,
                        crossAxisAlignment: _wC,
                        children: <Widget>[
                          Text(
                            'MTU：',
                            style: _sC2(c, b: false).copyWith(color: _mu(c)),
                          ),
                          for (final m in const <int>[1500, 1400, 9000])
                            optionPill(
                              label: m == 1500 ? '1500 (推荐)' : '$m',
                              active: st.tunMtu == m,
                              onTap: () => unawaited(
                                _applySplitTunnel(
                                  st.copyWith(tunMtu: m),
                                  toast: 'TUN MTU 已设为 $m',
                                  toastKind: 'info',
                                ),
                              ),
                            ),
                        ],
                      ),
                      Row(
                        mainAxisAlignment: _mSB,
                        spacing: 10,
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              'strict-route（严格路由，企业内网建议保持关闭）',
                              style: _sC2(c, b: false).copyWith(color: _fg(c)),
                            ),
                          ),
                          _sw(st.strictRoute, _cB, () {
                            HapticFeedback.selectionClick();
                            unawaited(
                              _applySplitTunnel(
                                st.copyWith(strictRoute: !st.strictRoute),
                              ),
                            );
                          }),
                        ],
                      ),
                      if (_kDesktop)
                        Row(
                          mainAxisAlignment: _mSB,
                          spacing: 10,
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                '启用穿透时自动关闭系统代理（减少内网冲突）',
                                style: _sC2(
                                  c,
                                  b: false,
                                ).copyWith(color: _fg(c)),
                              ),
                            ),
                            _sw(st.autoDisableSystemProxy, _cP, () {
                              HapticFeedback.selectionClick();
                              unawaited(
                                _applySplitTunnel(
                                  st.copyWith(
                                    autoDisableSystemProxy:
                                        !st.autoDisableSystemProxy,
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                      if (!Platform.isAndroid)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          spacing: 7,
                          children: <Widget>[
                            Text(
                              'Android 端默认模式（二维码同步到手机时生效）',
                              style: _sC2(c).copyWith(color: _mu(c)),
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: <Widget>[
                                optionPill(
                                  label: 'VPN 仅白名单 ($aiPkgCount 包)',
                                  active: aiOnly,
                                  tone: _cP,
                                  onTap: () => unawaited(
                                    _applySplitTunnel(
                                      st.copyWith(
                                        androidAppMode:
                                            SplitTunnelAndroidAppMode.aiOnly,
                                      ),
                                      toast: '手机同步默认模式已设为「VPN 仅白名单」',
                                      toastKind: 'info',
                                    ),
                                  ),
                                ),
                                optionPill(
                                  label: '无 VPN 纯端口',
                                  active: androidProxyOnly,
                                  tone: _cB,
                                  onTap: () => unawaited(
                                    _applySplitTunnel(
                                      st.copyWith(
                                        androidAppMode:
                                            SplitTunnelAndroidAppMode.proxyOnly,
                                      ),
                                      toast: '手机同步默认模式已设为「无 VPN 纯端口」',
                                      toastKind: 'info',
                                    ),
                                  ),
                                ),
                                optionPill(
                                  label: 'VPN 全机路由排除',
                                  active:
                                      st.androidAppMode ==
                                      SplitTunnelAndroidAppMode.excludeDirect,
                                  tone: _cW,
                                  onTap: () => unawaited(
                                    _applySplitTunnel(
                                      st.copyWith(
                                        androidAppMode:
                                            SplitTunnelAndroidAppMode
                                                .excludeDirect,
                                      ),
                                      toast: '手机同步默认模式已设为「VPN 全机路由排除」',
                                      toastKind: 'info',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
