import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:prism_ui/prism_ui.dart';

enum BlueSkinId {
  aurora,
  dos,
  win98,
  winxp,
  win7,
  metro,
  win11,
  glass,
  cyberpunk,
  classical,
  inkwash,
  vaporwave,
  terminal,
  gameboy,
}

enum SkinMotion { spring, smooth, instant, stepped, glitch, drift, slide }

enum SkinRole { card, block, button, solid, input }

enum SkinEdge {
  soft,
  bevel,
  luna,
  aero,
  flat,
  fluent,
  neon,
  gilded,
  ink,
  vapor,
  crt,
  dos,
  pixel,
}

enum SkinWave { smooth, scope, neon, engrave, bars }

class SkinSurfaces {
  const SkinSurfaces({
    required this.page,
    required this.card,
    required this.block,
    required this.inset,
    required this.fg,
    required this.muted,
    required this.line,
    this.primary,
    this.accent,
  });

  final Color page;
  final Color card;
  final Color block;
  final Color inset;
  final Color fg;
  final Color muted;
  final Color line;
  final Color? primary;
  final Color? accent;
}

class _StepCurve extends Curve {
  const _StepCurve(this.steps);
  final int steps;

  @override
  double transformInternal(double t) =>
      t >= 1.0 ? 1.0 : (t * steps).ceilToDouble() / steps;
}

class BlueSkin {
  const BlueSkin({
    required this.id,
    required this.name,
    required this.era,
    required this.windows,
    required this.primary,
    required this.accent,
    required this.success,
    required this.warn,
    required this.danger,
    required this.violet,
    required this.neutral,
    required this.onPrimary,
    required this.gradPrimary,
    required this.gradRun,
    required this.edge,
    required this.preview,
    this.brightness,
    this.light,
    this.dark,
    this.radius = 1.0,
    this.pill = true,
    this.motion = 1.0,
    this.motionKind = SkinMotion.smooth,
    this.wave = SkinWave.smooth,
    this.framed = false,
    this.ambient = false,
    this.glow,
  });

  final BlueSkinId id;
  final String name;
  final String era;
  final bool windows;
  final Brightness? brightness;
  final Color primary;
  final Color accent;
  final Color success;
  final Color warn;
  final Color danger;
  final Color violet;
  final Color neutral;
  final Color onPrimary;
  final List<Color> gradPrimary;
  final List<Color> gradRun;
  final SkinEdge edge;
  final List<Color> preview;
  final SkinSurfaces? light;
  final SkinSurfaces? dark;
  final double radius;
  final bool pill;
  final double motion;
  final SkinMotion motionKind;
  final SkinWave wave;
  final bool framed;
  final bool ambient;
  final Color? glow;

  bool get isDefault => id == BlueSkinId.aurora;
  bool get square => radius == 0;
  bool get fixedBrightness => brightness != null;

  Brightness resolve(Brightness system) => brightness ?? system;

  SkinSurfaces? surfacesFor(Brightness b) =>
      b == Brightness.dark ? (dark ?? light) : (light ?? dark);

  Color primaryFor(bool dk) =>
      surfacesFor(dk ? Brightness.dark : Brightness.light)?.primary ?? primary;

  Color accentFor(bool dk) =>
      surfacesFor(dk ? Brightness.dark : Brightness.light)?.accent ?? accent;

  double r(double base) {
    if (base >= 99) {
      if (square) return 0;
      return pill ? base : math.max(2.0, 12.0 * radius);
    }
    return base * radius;
  }

  Duration ms(int base) => motion <= 0
      ? Duration.zero
      : Duration(milliseconds: (base * motion).round());

  Curve get curve => switch (motionKind) {
    SkinMotion.spring => const Cubic(0.18, 1.25, 0.4, 1.0),
    SkinMotion.smooth => Curves.easeOutCubic,
    SkinMotion.instant => Curves.linear,
    SkinMotion.stepped => const _StepCurve(4),
    SkinMotion.glitch => Curves.easeOutExpo,
    SkinMotion.drift => Curves.easeInOutSine,
    SkinMotion.slide => Curves.easeOutExpo,
  };

  Curve get pop => switch (motionKind) {
    SkinMotion.spring || SkinMotion.smooth => Curves.easeOutBack,
    SkinMotion.stepped => const _StepCurve(3),
    _ => curve,
  };

  ColorScheme schemeFor(ColorScheme base) {
    final b = resolve(base.brightness);
    final s = surfacesFor(b);
    if (s == null) return base;
    final dk = b == Brightness.dark;
    final p = s.primary ?? primary;
    final seeded = ColorScheme.fromSeed(seedColor: p, brightness: b);
    return seeded.copyWith(
      primary: p,
      onPrimary: onPrimary,
      secondary: s.accent ?? accent,
      error: danger,
      surface: dk ? s.page : s.card,
      onSurface: s.fg,
      onSurfaceVariant: s.muted,
      surfaceBright: s.card,
      surfaceDim: s.page,
      surfaceContainerLowest: dk ? s.page : s.card,
      surfaceContainerLow: dk ? s.page : s.card,
      surfaceContainer: dk ? s.card : s.page,
      surfaceContainerHigh: s.block,
      surfaceContainerHighest: s.inset,
      outline: s.line,
      outlineVariant: s.line,
    );
  }

  String? get fontFamily => _font(id).family;
  List<String>? get fontFallback => _font(id).fallback;
}

typedef _Font = ({String? family, List<String>? fallback});

_Font _font(BlueSkinId id) {
  final win = Platform.isWindows,
      mac = Platform.isMacOS || Platform.isIOS,
      lin = Platform.isLinux;
  const none = (family: null, fallback: null);
  switch (id) {
    case BlueSkinId.win98 || BlueSkinId.winxp:
      return win
          ? (family: 'Tahoma', fallback: <String>['Microsoft YaHei', 'SimSun'])
          : none;
    case BlueSkinId.dos || BlueSkinId.terminal || BlueSkinId.gameboy:
      if (win) {
        return (
          family: 'Consolas',
          fallback: <String>['Microsoft YaHei', 'SimHei'],
        );
      }
      if (mac) return (family: 'Menlo', fallback: <String>['PingFang SC']);
      if (lin) {
        return (
          family: 'DejaVu Sans Mono',
          fallback: <String>['Noto Sans Mono CJK SC', 'Noto Sans CJK SC'],
        );
      }
      return (family: 'monospace', fallback: null);
    case BlueSkinId.classical:
      if (win) {
        return (family: 'Georgia', fallback: <String>['SimSun', 'NSimSun']);
      }
      if (mac) {
        return (family: 'Georgia', fallback: <String>['Songti SC', 'STSong']);
      }
      if (lin) {
        return (
          family: 'DejaVu Serif',
          fallback: <String>['Noto Serif CJK SC', 'Source Han Serif SC'],
        );
      }
      return (family: 'serif', fallback: <String>['Noto Serif CJK SC']);
    case BlueSkinId.inkwash:
      if (win) {
        return (family: 'KaiTi', fallback: <String>['STKaiti', 'SimSun']);
      }
      if (mac) {
        return (family: 'Kaiti SC', fallback: <String>['STKaiti', 'Songti SC']);
      }
      if (lin) {
        return (
          family: 'AR PL UKai CN',
          fallback: <String>['Noto Serif CJK SC'],
        );
      }
      return (family: 'serif', fallback: <String>['Noto Serif CJK SC']);
    case BlueSkinId.cyberpunk:
      return win
          ? (family: 'Bahnschrift', fallback: <String>['Microsoft YaHei'])
          : none;
    default:
      return none;
  }
}

abstract final class BlueSkins {
  static const aurora = BlueSkin(
    id: BlueSkinId.aurora,
    name: '晴空',
    era: 'BlueClash 原生',
    windows: false,
    primary: Color(0xFF2563EB),
    accent: Color(0xFF38BDF8),
    success: Color(0xFF10B981),
    warn: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    violet: Color(0xFF8B5CF6),
    neutral: Color(0xFF64748B),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF29B6F6), Color(0xFF2563EB)],
    gradRun: <Color>[Color(0xFF10B981), Color(0xFF059669)],
    edge: SkinEdge.soft,
    preview: <Color>[Color(0xFFEFF5FF), Color(0xFFFFFFFF), Color(0xFF2563EB)],
    motionKind: SkinMotion.spring,
  );

  static const dos = BlueSkin(
    id: BlueSkinId.dos,
    name: 'DOS 指挥官',
    era: '1991 · 字符面板',
    windows: true,
    brightness: Brightness.dark,
    primary: Color(0xFF00AAAA),
    accent: Color(0xFF55FFFF),
    success: Color(0xFF55FF55),
    warn: Color(0xFFFFFF55),
    danger: Color(0xFFFF5555),
    violet: Color(0xFFFF55FF),
    neutral: Color(0xFFAAAAAA),
    onPrimary: Color(0xFF000000),
    gradPrimary: <Color>[Color(0xFF00AAAA), Color(0xFF00AAAA)],
    gradRun: <Color>[Color(0xFF00AA00), Color(0xFF00AA00)],
    edge: SkinEdge.dos,
    preview: <Color>[Color(0xFF0000AA), Color(0xFF0000AA), Color(0xFF00AAAA)],
    dark: SkinSurfaces(
      page: Color(0xFF0000AA),
      card: Color(0xFF0000AA),
      block: Color(0xFF000088),
      inset: Color(0xFF000000),
      fg: Color(0xFFFFFFFF),
      muted: Color(0xFFAAAAAA),
      line: Color(0xFF55FFFF),
    ),
    radius: 0,
    motion: 0,
    motionKind: SkinMotion.instant,
    wave: SkinWave.scope,
    framed: true,
  );

  static const win98 = BlueSkin(
    id: BlueSkinId.win98,
    name: 'Windows 98',
    era: '1998 · 经典立体',
    windows: true,
    brightness: Brightness.light,
    primary: Color(0xFF000080),
    accent: Color(0xFF1084D0),
    success: Color(0xFF008000),
    warn: Color(0xFF9A6A00),
    danger: Color(0xFFC00000),
    violet: Color(0xFF800080),
    neutral: Color(0xFF6B6B6B),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF000080), Color(0xFF1084D0)],
    gradRun: <Color>[Color(0xFF006400), Color(0xFF008000)],
    edge: SkinEdge.bevel,
    preview: <Color>[Color(0xFF008080), Color(0xFFC0C0C0), Color(0xFF000080)],
    light: SkinSurfaces(
      page: Color(0xFFC0C0C0),
      card: Color(0xFFC0C0C0),
      block: Color(0xFFC0C0C0),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF000000),
      muted: Color(0xFF404040),
      line: Color(0xFF808080),
    ),
    radius: 0,
    motion: 0,
    motionKind: SkinMotion.instant,
    wave: SkinWave.scope,
    framed: true,
  );

  static const winxp = BlueSkin(
    id: BlueSkinId.winxp,
    name: 'Windows XP',
    era: '2001 · Luna 蓝',
    windows: true,
    brightness: Brightness.light,
    primary: Color(0xFF316AC5),
    accent: Color(0xFF0058EE),
    success: Color(0xFF3C9D2C),
    warn: Color(0xFFD9860B),
    danger: Color(0xFFE0442B),
    violet: Color(0xFF7B5EA8),
    neutral: Color(0xFF7A7A7A),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF3C8CF7), Color(0xFF0E52D8)],
    gradRun: <Color>[Color(0xFF5BC04A), Color(0xFF2E8B22)],
    edge: SkinEdge.luna,
    preview: <Color>[Color(0xFF5A9BE8), Color(0xFFECE9D8), Color(0xFF0058EE)],
    light: SkinSurfaces(
      page: Color(0xFFECE9D8),
      card: Color(0xFFF7F6EF),
      block: Color(0xFFFFFFFF),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF000000),
      muted: Color(0xFF555555),
      line: Color(0xFF7F9DB9),
    ),
    radius: 0.32,
    pill: false,
    motion: 0.8,
    framed: true,
    ambient: true,
  );

  static const win7 = BlueSkin(
    id: BlueSkinId.win7,
    name: 'Windows 7',
    era: '2009 · Aero 玻璃',
    windows: true,
    brightness: Brightness.light,
    primary: Color(0xFF1E6FD9),
    accent: Color(0xFF3BA0E8),
    success: Color(0xFF2FA84F),
    warn: Color(0xFFD99A12),
    danger: Color(0xFFC42B1C),
    violet: Color(0xFF7952B3),
    neutral: Color(0xFF6B7785),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF6CC0F8), Color(0xFF1E6FD9)],
    gradRun: <Color>[Color(0xFF6BD47E), Color(0xFF239B44)],
    edge: SkinEdge.aero,
    preview: <Color>[Color(0xFF0E4D92), Color(0xD9F2F7FC), Color(0xFF1E6FD9)],
    light: SkinSurfaces(
      page: Color(0xFFF4F7FB),
      card: Color(0xFFFFFFFF),
      block: Color(0xFFF1F5FA),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF1B1B1B),
      muted: Color(0xFF4F5B6A),
      line: Color(0xFFABB8C8),
    ),
    radius: 0.5,
    framed: true,
    ambient: true,
  );

  static const metro = BlueSkin(
    id: BlueSkinId.metro,
    name: 'Windows 8',
    era: '2012 · Metro 磁贴',
    windows: true,
    brightness: Brightness.dark,
    primary: Color(0xFF2D89EF),
    accent: Color(0xFF00ABA9),
    success: Color(0xFF00A300),
    warn: Color(0xFFFFC40D),
    danger: Color(0xFFEE1111),
    violet: Color(0xFFFF0097),
    neutral: Color(0xFF8E85A8),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF2D89EF), Color(0xFF2D89EF)],
    gradRun: <Color>[Color(0xFF00A300), Color(0xFF00A300)],
    edge: SkinEdge.flat,
    preview: <Color>[Color(0xFF1E0E3E), Color(0xFF2D1B57), Color(0xFF00ABA9)],
    dark: SkinSurfaces(
      page: Color(0xFF1E0E3E),
      card: Color(0xFF2B1A52),
      block: Color(0xFF3A2766),
      inset: Color(0xFF140A2A),
      fg: Color(0xFFFFFFFF),
      muted: Color(0xFFC9BEE8),
      line: Color(0x33FFFFFF),
    ),
    radius: 0,
    motion: 1.3,
    motionKind: SkinMotion.slide,
    wave: SkinWave.bars,
  );

  static const win11 = BlueSkin(
    id: BlueSkinId.win11,
    name: 'Windows 11',
    era: '2021 · Fluent 云母',
    windows: true,
    primary: Color(0xFF0067C0),
    accent: Color(0xFF0078D4),
    success: Color(0xFF0F7B0F),
    warn: Color(0xFFC27C00),
    danger: Color(0xFFC42B1C),
    violet: Color(0xFF8764B8),
    neutral: Color(0xFF6E6E6E),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF0067C0), Color(0xFF0067C0)],
    gradRun: <Color>[Color(0xFF0F7B0F), Color(0xFF0F7B0F)],
    edge: SkinEdge.fluent,
    preview: <Color>[Color(0xFFDDE7F5), Color(0xFFFBFBFB), Color(0xFF0067C0)],
    light: SkinSurfaces(
      page: Color(0xFFF3F3F3),
      card: Color(0xFFFBFBFB),
      block: Color(0xFFF6F6F6),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF1A1A1A),
      muted: Color(0xFF5D5D5D),
      line: Color(0x14000000),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF202020),
      card: Color(0xFF2B2B2B),
      block: Color(0xFF323232),
      inset: Color(0xFF1C1C1C),
      fg: Color(0xFFFFFFFF),
      muted: Color(0xFFC5C5C5),
      line: Color(0x17FFFFFF),
      primary: Color(0xFF4CC2FF),
      accent: Color(0xFF60CDFF),
    ),
    radius: 0.42,
    framed: true,
  );

  static const glass = BlueSkin(
    id: BlueSkinId.glass,
    name: '液态玻璃',
    era: '2025 · 通透折射',
    windows: false,
    primary: Color(0xFF3B82F6),
    accent: Color(0xFF8B7CF6),
    success: Color(0xFF22C55E),
    warn: Color(0xFFF59E0B),
    danger: Color(0xFFEF4444),
    violet: Color(0xFFA78BFA),
    neutral: Color(0xFF7C8AA5),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF60A5FA), Color(0xFF8B5CF6)],
    gradRun: <Color>[Color(0xFF34D399), Color(0xFF3B82F6)],
    edge: SkinEdge.soft,
    preview: <Color>[Color(0xFF9CC8F5), Color(0xB8FFFFFF), Color(0xFF8B7CF6)],
    light: SkinSurfaces(
      page: Color(0xFFE6EEFB),
      card: Color(0xB8FFFFFF),
      block: Color(0x99FFFFFF),
      inset: Color(0x80FFFFFF),
      fg: Color(0xFF0F172A),
      muted: Color(0xFF51607A),
      line: Color(0x99FFFFFF),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF0E1222),
      card: Color(0x8C1F2540),
      block: Color(0x80293152),
      inset: Color(0x66101528),
      fg: Color(0xFFF1F5FF),
      muted: Color(0xFFA9B4D0),
      line: Color(0x29FFFFFF),
    ),
    radius: 1.12,
    motionKind: SkinMotion.spring,
    ambient: true,
  );

  static const cyberpunk = BlueSkin(
    id: BlueSkinId.cyberpunk,
    name: '赛博朋克',
    era: '2077 · 霓虹 HUD',
    windows: false,
    brightness: Brightness.dark,
    primary: Color(0xFF00F0FF),
    accent: Color(0xFFFF2A85),
    success: Color(0xFF39FF14),
    warn: Color(0xFFFCEE0A),
    danger: Color(0xFFFF003C),
    violet: Color(0xFFB026FF),
    neutral: Color(0xFF6E7EA8),
    onPrimary: Color(0xFF02141A),
    gradPrimary: <Color>[Color(0xFF00F0FF), Color(0xFF7A5CFF)],
    gradRun: <Color>[Color(0xFF39FF14), Color(0xFF00F0FF)],
    edge: SkinEdge.neon,
    preview: <Color>[Color(0xFF070913), Color(0xFF0D1120), Color(0xFFFF2A85)],
    dark: SkinSurfaces(
      page: Color(0xFF070913),
      card: Color(0xEB0B1020),
      block: Color(0xFF10172E),
      inset: Color(0xFF05070F),
      fg: Color(0xFFE4F9FF),
      muted: Color(0xFF7D8DB8),
      line: Color(0x6600F0FF),
    ),
    radius: 0.32,
    motion: 0.9,
    motionKind: SkinMotion.glitch,
    wave: SkinWave.neon,
    ambient: true,
    glow: Color(0xFF00F0FF),
  );

  static const classical = BlueSkin(
    id: BlueSkinId.classical,
    name: '古典典藏',
    era: '博物馆 · 鎏金羊皮',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF8A6526),
    accent: Color(0xFFB08D57),
    success: Color(0xFF4E7A3A),
    warn: Color(0xFFB7791F),
    danger: Color(0xFF8E2C2C),
    violet: Color(0xFF5B3A6B),
    neutral: Color(0xFF8A7F70),
    onPrimary: Color(0xFFFFF8E7),
    gradPrimary: <Color>[Color(0xFFC9A461), Color(0xFF8A6526)],
    gradRun: <Color>[Color(0xFF7A9A48), Color(0xFF4E6B2A)],
    edge: SkinEdge.gilded,
    preview: <Color>[Color(0xFF2A2018), Color(0xFFF8F2E4), Color(0xFFC9A461)],
    light: SkinSurfaces(
      page: Color(0xFFEFE6D2),
      card: Color(0xFFFBF7EE),
      block: Color(0xFFF4ECDB),
      inset: Color(0xFFFFFCF4),
      fg: Color(0xFF2B2118),
      muted: Color(0xFF75644E),
      line: Color(0xFFC9A461),
    ),
    radius: 0.4,
    motion: 1.45,
    motionKind: SkinMotion.drift,
    wave: SkinWave.engrave,
  );

  static const inkwash = BlueSkin(
    id: BlueSkinId.inkwash,
    name: '水墨丹青',
    era: '东方 · 宣纸朱印',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF262422),
    accent: Color(0xFFC23B22),
    success: Color(0xFF3F6E4F),
    warn: Color(0xFFB0812B),
    danger: Color(0xFFC23B22),
    violet: Color(0xFF5D4A6E),
    neutral: Color(0xFF8C8780),
    onPrimary: Color(0xFFF6F2E8),
    gradPrimary: <Color>[Color(0xFF45413C), Color(0xFF151413)],
    gradRun: <Color>[Color(0xFF55836A), Color(0xFF2F5F44)],
    edge: SkinEdge.ink,
    preview: <Color>[Color(0xFFF2EEE4), Color(0xFFFBF9F3), Color(0xFFC23B22)],
    light: SkinSurfaces(
      page: Color(0xFFF2EEE4),
      card: Color(0xE6FBF9F3),
      block: Color(0xFFF5F1E7),
      inset: Color(0xFFFFFDF8),
      fg: Color(0xFF1C1A18),
      muted: Color(0xFF6B655E),
      line: Color(0x591C1A18),
    ),
    radius: 0.28,
    motion: 1.6,
    motionKind: SkinMotion.drift,
    wave: SkinWave.engrave,
    ambient: true,
  );

  static const vaporwave = BlueSkin(
    id: BlueSkinId.vaporwave,
    name: '蒸汽波',
    era: '1986 · 落日网格',
    windows: false,
    brightness: Brightness.dark,
    primary: Color(0xFFFF71CE),
    accent: Color(0xFF01CDFE),
    success: Color(0xFF05FFA1),
    warn: Color(0xFFFFFB96),
    danger: Color(0xFFFF5470),
    violet: Color(0xFFB967FF),
    neutral: Color(0xFFA48BC4),
    onPrimary: Color(0xFF2A0A3A),
    gradPrimary: <Color>[Color(0xFFFF71CE), Color(0xFFB967FF)],
    gradRun: <Color>[Color(0xFF05FFA1), Color(0xFF01CDFE)],
    edge: SkinEdge.vapor,
    preview: <Color>[Color(0xFF2B0B3F), Color(0xFFFF6AD5), Color(0xFF01CDFE)],
    dark: SkinSurfaces(
      page: Color(0xFF1A0B2E),
      card: Color(0xE0251244),
      block: Color(0xD9321A58),
      inset: Color(0xFF12061F),
      fg: Color(0xFFFFF0FB),
      muted: Color(0xFFCDA9E6),
      line: Color(0x99FF71CE),
    ),
    radius: 0.6,
    motionKind: SkinMotion.smooth,
    wave: SkinWave.neon,
    ambient: true,
    glow: Color(0xFFFF71CE),
  );

  static const terminal = BlueSkin(
    id: BlueSkinId.terminal,
    name: '黑客终端',
    era: 'CRT · 磷光绿',
    windows: false,
    brightness: Brightness.dark,
    primary: Color(0xFF33FF66),
    accent: Color(0xFF2EE6C5),
    success: Color(0xFF33FF66),
    warn: Color(0xFFFFB000),
    danger: Color(0xFFFF4D4D),
    violet: Color(0xFF66FFCC),
    neutral: Color(0xFF2F8A4C),
    onPrimary: Color(0xFF001A08),
    gradPrimary: <Color>[Color(0xFF33FF66), Color(0xFF33FF66)],
    gradRun: <Color>[Color(0xFF33FF66), Color(0xFF33FF66)],
    edge: SkinEdge.crt,
    preview: <Color>[Color(0xFF020A03), Color(0xFF061208), Color(0xFF33FF66)],
    dark: SkinSurfaces(
      page: Color(0xFF020A03),
      card: Color(0xF0051107),
      block: Color(0xFF08180B),
      inset: Color(0xFF000000),
      fg: Color(0xFF7CFF9C),
      muted: Color(0xFF2FAF57),
      line: Color(0x8033FF66),
    ),
    radius: 0,
    motion: 0.7,
    motionKind: SkinMotion.stepped,
    wave: SkinWave.scope,
    ambient: true,
    glow: Color(0xFF33FF66),
  );

  static const gameboy = BlueSkin(
    id: BlueSkinId.gameboy,
    name: '掌机像素',
    era: '1989 · 四阶点阵',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF306230),
    accent: Color(0xFF0F380F),
    success: Color(0xFF306230),
    warn: Color(0xFF0F380F),
    danger: Color(0xFF0F380F),
    violet: Color(0xFF306230),
    neutral: Color(0xFF306230),
    onPrimary: Color(0xFF9BBC0F),
    gradPrimary: <Color>[Color(0xFF306230), Color(0xFF306230)],
    gradRun: <Color>[Color(0xFF0F380F), Color(0xFF0F380F)],
    edge: SkinEdge.pixel,
    preview: <Color>[Color(0xFF9BBC0F), Color(0xFF8BAC0F), Color(0xFF0F380F)],
    light: SkinSurfaces(
      page: Color(0xFF9BBC0F),
      card: Color(0xFF8BAC0F),
      block: Color(0xFF9BBC0F),
      inset: Color(0xFFA9C82A),
      fg: Color(0xFF0F380F),
      muted: Color(0xFF306230),
      line: Color(0xFF0F380F),
    ),
    radius: 0,
    motion: 0.9,
    motionKind: SkinMotion.stepped,
    wave: SkinWave.scope,
  );

  static const List<BlueSkin> all = <BlueSkin>[
    aurora,
    glass,
    cyberpunk,
    classical,
    inkwash,
    vaporwave,
    terminal,
    gameboy,
    dos,
    win98,
    winxp,
    win7,
    metro,
    win11,
  ];

  static BlueSkin of(String? name) {
    for (final s in all) {
      if (s.id.name == name) return s;
    }
    return aurora;
  }
}

class BlueSkinController extends ChangeNotifier {
  BlueSkinController._();
  static final BlueSkinController instance = BlueSkinController._();

  BlueSkin _skin = BlueSkins.aurora;
  bool _ambient = true;
  bool dark = false;

  BlueSkin get skin => _skin;
  bool get ambient => _ambient;

  void restore(String? skinName, bool? ambient) {
    final next = BlueSkins.of(skinName);
    final amb = ambient ?? true;
    if (next.id == _skin.id && amb == _ambient) return;
    _skin = next;
    _ambient = amb;
    notifyListeners();
  }

  void select(BlueSkinId id) {
    if (id == _skin.id) return;
    _skin = BlueSkins.of(id.name);
    notifyListeners();
  }

  void setAmbient(bool v) {
    if (v == _ambient) return;
    _ambient = v;
    notifyListeners();
  }
}
