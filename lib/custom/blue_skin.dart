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
  win95,
  vista,
  win10,
  platinum,
  aqua,
  material,
  steampunk,
  blueprint,
  sakura,
  eink,
  cinnamoroll,
  melody,
  kuromi,
  pompompurin,
  paladin,
  rct,
  minecraft,
  zelda,
  pokemon,
  animalcrossing,
}

enum SkinGroup { featured, windows, kawaii, gaming }

enum SkinMotion { spring, smooth, instant, stepped, glitch, drift, slide, zoom }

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
  platinum,
  gel,
  sheen,
  rivet,
  draft,
  mono,
  petal,
}

enum SkinWave { smooth, scope, neon, engrave, bars, draft }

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
    this.group,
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
  final SkinGroup? group;

  SkinGroup get resolvedGroup =>
      group ?? (windows ? SkinGroup.windows : SkinGroup.featured);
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
    SkinMotion.stepped => Curves.easeOutQuart,
    SkinMotion.glitch => Curves.easeOutExpo,
    SkinMotion.drift => Curves.easeInOutSine,
    SkinMotion.slide => Curves.easeOutExpo,
    SkinMotion.zoom => Curves.easeOutQuart,
  };

  Curve get pop => switch (motionKind) {
    SkinMotion.spring || SkinMotion.smooth => Curves.easeOutBack,
    SkinMotion.stepped => Curves.easeOutCubic,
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
    case BlueSkinId.win95 ||
        BlueSkinId.win98 ||
        BlueSkinId.winxp ||
        BlueSkinId.rct:
      return win
          ? (family: 'Tahoma', fallback: <String>['Microsoft YaHei', 'SimSun'])
          : none;
    case BlueSkinId.dos ||
        BlueSkinId.terminal ||
        BlueSkinId.gameboy ||
        BlueSkinId.blueprint ||
        BlueSkinId.minecraft:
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
    case BlueSkinId.classical ||
        BlueSkinId.steampunk ||
        BlueSkinId.eink ||
        BlueSkinId.zelda:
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
    case BlueSkinId.inkwash || BlueSkinId.sakura || BlueSkinId.paladin:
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

  static const win95 = BlueSkin(
    id: BlueSkinId.win95,
    name: 'Windows 95',
    era: '1995 · 启航青桌面',
    windows: true,
    brightness: Brightness.light,
    primary: Color(0xFF000080),
    accent: Color(0xFF008080),
    success: Color(0xFF008000),
    warn: Color(0xFF808000),
    danger: Color(0xFFA80000),
    violet: Color(0xFF800080),
    neutral: Color(0xFF606060),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF000080), Color(0xFF000080)],
    gradRun: <Color>[Color(0xFF008080), Color(0xFF008080)],
    edge: SkinEdge.bevel,
    preview: <Color>[Color(0xFF008080), Color(0xFFC0C0C0), Color(0xFF000080)],
    light: SkinSurfaces(
      page: Color(0xFFC0C0C0),
      card: Color(0xFFC0C0C0),
      block: Color(0xFFB8B8B8),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF000000),
      muted: Color(0xFF3A3A3A),
      line: Color(0xFF808080),
    ),
    radius: 0,
    motion: 0,
    motionKind: SkinMotion.instant,
    wave: SkinWave.scope,
    framed: true,
  );

  static const vista = BlueSkin(
    id: BlueSkinId.vista,
    name: 'Windows Vista',
    era: '2007 · 黑曜极光',
    windows: true,
    brightness: Brightness.dark,
    primary: Color(0xFF28B8A0),
    accent: Color(0xFF5CE1E6),
    success: Color(0xFF3ED67E),
    warn: Color(0xFFF5B841),
    danger: Color(0xFFE05246),
    violet: Color(0xFF8B7BF6),
    neutral: Color(0xFF7D95A6),
    onPrimary: Color(0xFF041A18),
    gradPrimary: <Color>[Color(0xFF5CE1E6), Color(0xFF16857A)],
    gradRun: <Color>[Color(0xFF5BF096), Color(0xFF1A9E6C)],
    edge: SkinEdge.sheen,
    preview: <Color>[Color(0xFF071A1E), Color(0xFF13262E), Color(0xFF28B8A0)],
    dark: SkinSurfaces(
      page: Color(0xFF0A141A),
      card: Color(0xEB111F28),
      block: Color(0xE6182A36),
      inset: Color(0xFF070F14),
      fg: Color(0xFFEBF6FF),
      muted: Color(0xFF93B0C2),
      line: Color(0x667AD7E8),
    ),
    radius: 0.45,
    framed: true,
    ambient: true,
    glow: Color(0xFF28B8A0),
  );

  static const win10 = BlueSkin(
    id: BlueSkinId.win10,
    name: 'Windows 10',
    era: '2015 · 锐利扁平',
    windows: true,
    primary: Color(0xFF0078D7),
    accent: Color(0xFF0099BC),
    success: Color(0xFF107C10),
    warn: Color(0xFFD88400),
    danger: Color(0xFFE81123),
    violet: Color(0xFF744DA9),
    neutral: Color(0xFF666666),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF0078D7), Color(0xFF0063B1)],
    gradRun: <Color>[Color(0xFF10893E), Color(0xFF107C10)],
    edge: SkinEdge.flat,
    preview: <Color>[Color(0xFF004E8C), Color(0xFF1F1F1F), Color(0xFF0078D7)],
    light: SkinSurfaces(
      page: Color(0xFFEDEDED),
      card: Color(0xFFFFFFFF),
      block: Color(0xFFF5F5F5),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF111111),
      muted: Color(0xFF5C5C5C),
      line: Color(0x26000000),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF121212),
      card: Color(0xFF1F1F1F),
      block: Color(0xFF292929),
      inset: Color(0xFF0A0A0A),
      fg: Color(0xFFFFFFFF),
      muted: Color(0xFFB8B8B8),
      line: Color(0x2EFFFFFF),
      primary: Color(0xFF3AA0F3),
      accent: Color(0xFF4CC2FF),
    ),
    radius: 0,
    pill: false,
    motion: 0.75,
    motionKind: SkinMotion.zoom,
    wave: SkinWave.bars,
    framed: true,
  );

  static const platinum = BlueSkin(
    id: BlueSkinId.platinum,
    name: 'Mac OS 9',
    era: '1999 · 白金横纹',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF333399),
    accent: Color(0xFF6666CC),
    success: Color(0xFF1E7A34),
    warn: Color(0xFFA86800),
    danger: Color(0xFFB81D1D),
    violet: Color(0xFF663399),
    neutral: Color(0xFF666666),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF6666CC), Color(0xFF333399)],
    gradRun: <Color>[Color(0xFF339944), Color(0xFF1E7A34)],
    edge: SkinEdge.platinum,
    preview: <Color>[Color(0xFF6688BB), Color(0xFFDDDDDD), Color(0xFF333399)],
    light: SkinSurfaces(
      page: Color(0xFFDDDDDD),
      card: Color(0xFFEEEEEE),
      block: Color(0xFFE2E2E2),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF111111),
      muted: Color(0xFF4F4F4F),
      line: Color(0xFF262626),
    ),
    radius: 0.14,
    pill: false,
    motion: 0.55,
    motionKind: SkinMotion.smooth,
    wave: SkinWave.scope,
    framed: true,
  );

  static const aqua = BlueSkin(
    id: BlueSkinId.aqua,
    name: 'Mac OS X Aqua',
    era: '2001 · 水滴凝露',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF0A6CFF),
    accent: Color(0xFF38A8FF),
    success: Color(0xFF28C840),
    warn: Color(0xFFE59900),
    danger: Color(0xFFFF5F57),
    violet: Color(0xFF6E56CF),
    neutral: Color(0xFF6C7686),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF6CC0FF), Color(0xFF0A6CFF)],
    gradRun: <Color>[Color(0xFF6CE878), Color(0xFF1FA637)],
    edge: SkinEdge.gel,
    preview: <Color>[Color(0xFF2A7EE8), Color(0xFFF6F7FA), Color(0xFF0A6CFF)],
    light: SkinSurfaces(
      page: Color(0xFFECEFF5),
      card: Color(0xFFFFFFFF),
      block: Color(0xFFF4F6FA),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF141820),
      muted: Color(0xFF556070),
      line: Color(0xFF9EB4D0),
    ),
    radius: 0.85,
    motionKind: SkinMotion.spring,
    framed: true,
    ambient: true,
    glow: Color(0xFF38A8FF),
  );

  static const material = BlueSkin(
    id: BlueSkinId.material,
    name: 'Material You',
    era: '2024 · 动态莫奈',
    windows: false,
    primary: Color(0xFF6750A4),
    accent: Color(0xFF7D5260),
    success: Color(0xFF2E7D32),
    warn: Color(0xFFCE7E00),
    danger: Color(0xFFB3261E),
    violet: Color(0xFF7F67BE),
    neutral: Color(0xFF625B71),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF8B72CE), Color(0xFF6750A4)],
    gradRun: <Color>[Color(0xFF4CAF50), Color(0xFF2E7D32)],
    edge: SkinEdge.soft,
    preview: <Color>[Color(0xFFEADDFF), Color(0xFFFEF7FF), Color(0xFF6750A4)],
    light: SkinSurfaces(
      page: Color(0xFFF7F2FA),
      card: Color(0xFFFFFFFF),
      block: Color(0xFFECE6F0),
      inset: Color(0xFFF3EDF7),
      fg: Color(0xFF1D1B20),
      muted: Color(0xFF49454F),
      line: Color(0x2949454F),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF141218),
      card: Color(0xFF211F26),
      block: Color(0xFF2B2930),
      inset: Color(0xFF1D1B20),
      fg: Color(0xFFE6E0E9),
      muted: Color(0xFFCAC4D0),
      line: Color(0x33CAC4D0),
      primary: Color(0xFFD0BCFF),
      accent: Color(0xFFEFB8C8),
    ),
    radius: 1.22,
    motionKind: SkinMotion.spring,
  );

  static const steampunk = BlueSkin(
    id: BlueSkinId.steampunk,
    name: '蒸汽朋克',
    era: '1889 · 黄铜齿轮',
    windows: false,
    brightness: Brightness.dark,
    primary: Color(0xFFD4953B),
    accent: Color(0xFFE07A3F),
    success: Color(0xFF6BA353),
    warn: Color(0xFFE8A838),
    danger: Color(0xFFC94A38),
    violet: Color(0xFF9C6B8E),
    neutral: Color(0xFF9E8872),
    onPrimary: Color(0xFF1C1208),
    gradPrimary: <Color>[Color(0xFFE8B45A), Color(0xFFB36B24)],
    gradRun: <Color>[Color(0xFF88BD64), Color(0xFF4F8238)],
    edge: SkinEdge.rivet,
    preview: <Color>[Color(0xFF1A120C), Color(0xFF291D14), Color(0xFFD4953B)],
    dark: SkinSurfaces(
      page: Color(0xFF18100B),
      card: Color(0xF2251A12),
      block: Color(0xFF302218),
      inset: Color(0xFF120C08),
      fg: Color(0xFFF5E3C3),
      muted: Color(0xFFB89E7E),
      line: Color(0xB3C88A36),
    ),
    radius: 0.35,
    motion: 1.2,
    motionKind: SkinMotion.drift,
    wave: SkinWave.engrave,
    ambient: true,
    glow: Color(0xFFD4953B),
  );

  static const blueprint = BlueSkin(
    id: BlueSkinId.blueprint,
    name: '工程蓝图',
    era: '1952 · 制图坐标',
    windows: false,
    brightness: Brightness.dark,
    primary: Color(0xFF8CC8FF),
    accent: Color(0xFFFFFFFF),
    success: Color(0xFF72F2B8),
    warn: Color(0xFFFFE066),
    danger: Color(0xFFFF7A7A),
    violet: Color(0xFFB8B8FF),
    neutral: Color(0xFF85B2E0),
    onPrimary: Color(0xFF072B59),
    gradPrimary: <Color>[Color(0xFFB8DCFF), Color(0xFF6BB2FF)],
    gradRun: <Color>[Color(0xFF72F2B8), Color(0xFF45C990)],
    edge: SkinEdge.draft,
    preview: <Color>[Color(0xFF0A3D7A), Color(0xFF0E4B94), Color(0xFFFFFFFF)],
    dark: SkinSurfaces(
      page: Color(0xFF0A3D7A),
      card: Color(0xF00E4B91),
      block: Color(0xE61356A3),
      inset: Color(0xFF072D5C),
      fg: Color(0xFFF4F9FF),
      muted: Color(0xFFA6CCF5),
      line: Color(0x99CBE4FF),
    ),
    radius: 0,
    pill: false,
    motion: 0.65,
    motionKind: SkinMotion.zoom,
    wave: SkinWave.draft,
  );

  static const sakura = BlueSkin(
    id: BlueSkinId.sakura,
    name: '落樱和风',
    era: '春日 · 绯樱漫舞',
    windows: false,
    primary: Color(0xFFD84B78),
    accent: Color(0xFFF0789C),
    success: Color(0xFF3E8E63),
    warn: Color(0xFFD68928),
    danger: Color(0xFFD63855),
    violet: Color(0xFF9C5BB5),
    neutral: Color(0xFF8F6E7A),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFFF486A8), Color(0xFFD84B78)],
    gradRun: <Color>[Color(0xFF5BB381), Color(0xFF388A5C)],
    edge: SkinEdge.petal,
    preview: <Color>[Color(0xFFFFE4EC), Color(0xFFFFFFFF), Color(0xFFD84B78)],
    light: SkinSurfaces(
      page: Color(0xFFFFF2F6),
      card: Color(0xF2FFFFFF),
      block: Color(0xFFFCE6EE),
      inset: Color(0xFFFFFAFC),
      fg: Color(0xFF361824),
      muted: Color(0xFF825668),
      line: Color(0x66E58AA6),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF1A1015),
      card: Color(0xEB261820),
      block: Color(0xE633202B),
      inset: Color(0xFF120B0E),
      fg: Color(0xFFFFEBF2),
      muted: Color(0xFFCFA8B6),
      line: Color(0x59FF8EB3),
      primary: Color(0xFFFF8EB3),
      accent: Color(0xFFFFB3CC),
    ),
    radius: 1.05,
    motion: 1.25,
    motionKind: SkinMotion.drift,
    ambient: true,
    glow: Color(0xFFF0789C),
  );

  static const eink = BlueSkin(
    id: BlueSkinId.eink,
    name: '墨水屏',
    era: '电子纸 · 纯粹黑白',
    windows: false,
    brightness: Brightness.light,
    primary: Color(0xFF141414),
    accent: Color(0xFF2E2E2E),
    success: Color(0xFF1F1F1F),
    warn: Color(0xFF3B3B3B),
    danger: Color(0xFF111111),
    violet: Color(0xFF292929),
    neutral: Color(0xFF595959),
    onPrimary: Color(0xFFF7F6F2),
    gradPrimary: <Color>[Color(0xFF1A1A1A), Color(0xFF1A1A1A)],
    gradRun: <Color>[Color(0xFF141414), Color(0xFF141414)],
    edge: SkinEdge.mono,
    preview: <Color>[Color(0xFFF4F3EE), Color(0xFFFAF9F5), Color(0xFF141414)],
    light: SkinSurfaces(
      page: Color(0xFFF2F0EA),
      card: Color(0xFFFAF9F5),
      block: Color(0xFFE8E6DF),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF111111),
      muted: Color(0xFF52514E),
      line: Color(0xFF1A1A1A),
    ),
    radius: 0.18,
    pill: false,
    motion: 0,
    motionKind: SkinMotion.instant,
    wave: SkinWave.engrave,
  );

  static const cinnamoroll = BlueSkin(
    id: BlueSkinId.cinnamoroll,
    name: '玉桂狗',
    era: '云朵咖啡厅 · 2001',
    windows: false,
    group: SkinGroup.kawaii,
    primary: Color(0xFF4AA8EC),
    accent: Color(0xFFFFA6C1),
    success: Color(0xFF42B883),
    warn: Color(0xFFE09F5A),
    danger: Color(0xFFE6607A),
    violet: Color(0xFF9B8CF2),
    neutral: Color(0xFF6B859E),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF8BD3FF), Color(0xFF4AA8EC)],
    gradRun: <Color>[Color(0xFF6ED5A8), Color(0xFF39A87B)],
    edge: SkinEdge.petal,
    preview: <Color>[Color(0xFFEAF6FF), Color(0xFFFFFFFF), Color(0xFF5DB7F0)],
    light: SkinSurfaces(
      page: Color(0xFFE8F5FF),
      card: Color(0xFAFFFFFF),
      block: Color(0xF0F1F9FF),
      inset: Color(0xFFE2F1FC),
      fg: Color(0xFF1F3852),
      muted: Color(0xFF587694),
      line: Color(0x475DB7F0),
      primary: Color(0xFF3A96DF),
      accent: Color(0xFFF08AA8),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF131F2E),
      card: Color(0xF01C2C40),
      block: Color(0xEB233750),
      inset: Color(0xFF101A27),
      fg: Color(0xFFF0F8FF),
      muted: Color(0xFFA7C4DF),
      line: Color(0x478BD3FF),
      primary: Color(0xFF7EC8FF),
      accent: Color(0xFFFFB2C9),
    ),
    radius: 1.25,
    motion: 1.05,
    motionKind: SkinMotion.spring,
    ambient: true,
    glow: Color(0xFF7EC8FF),
  );

  static const melody = BlueSkin(
    id: BlueSkinId.melody,
    name: '美乐蒂',
    era: '草莓头巾 · 1975',
    windows: false,
    group: SkinGroup.kawaii,
    primary: Color(0xFFE85D8A),
    accent: Color(0xFFFFB3C6),
    success: Color(0xFF5BB87A),
    warn: Color(0xFFF0A646),
    danger: Color(0xFFD63B60),
    violet: Color(0xFFC07AE8),
    neutral: Color(0xFF8C6B78),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFFFF9BB8), Color(0xFFE85D8A)],
    gradRun: <Color>[Color(0xFF7CD494), Color(0xFF47A668)],
    edge: SkinEdge.petal,
    preview: <Color>[Color(0xFFFFEAF1), Color(0xFFFFF8FA), Color(0xFFE85D8A)],
    light: SkinSurfaces(
      page: Color(0xFFFFEBF2),
      card: Color(0xFAFFFBFD),
      block: Color(0xF2FFF0F6),
      inset: Color(0xFFFCE2EC),
      fg: Color(0xFF4A1F31),
      muted: Color(0xFF8A546A),
      line: Color(0x4DE85D8A),
      primary: Color(0xFFD94B7A),
      accent: Color(0xFFFF96B4),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF21121A),
      card: Color(0xF02E1A25),
      block: Color(0xEB3B2230),
      inset: Color(0xFF1A0E14),
      fg: Color(0xFFFFF1F6),
      muted: Color(0xFFD9A7BA),
      line: Color(0x4DFF96B4),
      primary: Color(0xFFFF8DB0),
      accent: Color(0xFFFFC1D4),
    ),
    radius: 1.25,
    motion: 1.08,
    motionKind: SkinMotion.drift,
    ambient: true,
    glow: Color(0xFFFF8DB0),
  );

  static const kuromi = BlueSkin(
    id: BlueSkinId.kuromi,
    name: '库洛米',
    era: '暗夜甜酷 · 2005',
    windows: false,
    group: SkinGroup.kawaii,
    brightness: Brightness.dark,
    primary: Color(0xFFB46BFF),
    accent: Color(0xFFFF5CA8),
    success: Color(0xFF4EE0A0),
    warn: Color(0xFFFFC24D),
    danger: Color(0xFFFF4D7E),
    violet: Color(0xFFC68BFF),
    neutral: Color(0xFF9C88B5),
    onPrimary: Color(0xFF170E24),
    gradPrimary: <Color>[Color(0xFFC68BFF), Color(0xFFFF5CA8)],
    gradRun: <Color>[Color(0xFF4EE0A0), Color(0xFFB46BFF)],
    edge: SkinEdge.neon,
    preview: <Color>[Color(0xFF181122), Color(0xFF271B36), Color(0xFFFF5CA8)],
    dark: SkinSurfaces(
      page: Color(0xFF160F21),
      card: Color(0xF0241933),
      block: Color(0xEB2F2042),
      inset: Color(0xFF110B1A),
      fg: Color(0xFFF6EEFF),
      muted: Color(0xFFBDA6D9),
      line: Color(0x66C68BFF),
    ),
    radius: 0.9,
    motion: 0.9,
    motionKind: SkinMotion.spring,
    wave: SkinWave.neon,
    ambient: true,
    glow: Color(0xFFFF5CA8),
  );

  static const pompompurin = BlueSkin(
    id: BlueSkinId.pompompurin,
    name: '布丁狗',
    era: '焦糖布丁 · 1996',
    windows: false,
    group: SkinGroup.kawaii,
    primary: Color(0xFF8C4E27),
    accent: Color(0xFFF5B82E),
    success: Color(0xFF4BA666),
    warn: Color(0xFFE0921B),
    danger: Color(0xFFD6513C),
    violet: Color(0xFFA878C9),
    neutral: Color(0xFF8C7354),
    onPrimary: Color(0xFFFFFBF0),
    gradPrimary: <Color>[Color(0xFFF8CB4E), Color(0xFF8C4E27)],
    gradRun: <Color>[Color(0xFF6BC482), Color(0xFF3E9457)],
    edge: SkinEdge.petal,
    preview: <Color>[Color(0xFFFFF5D1), Color(0xFF7A4424), Color(0xFFF5B82E)],
    light: SkinSurfaces(
      page: Color(0xFFFFF6D6),
      card: Color(0xFAFFFDF5),
      block: Color(0xF2FFF1C2),
      inset: Color(0xFFFAEAAC),
      fg: Color(0xFF4A2A14),
      muted: Color(0xFF87603E),
      line: Color(0x528C4E27),
      primary: Color(0xFF8C4E27),
      accent: Color(0xFFE59F1C),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF21180F),
      card: Color(0xF02E2216),
      block: Color(0xEB3B2C1D),
      inset: Color(0xFF19110A),
      fg: Color(0xFFFFF5DB),
      muted: Color(0xFFD4BA8A),
      line: Color(0x52F5B82E),
      primary: Color(0xFFF8C74A),
      accent: Color(0xFFD68D4A),
    ),
    radius: 1.2,
    motion: 1.05,
    motionKind: SkinMotion.spring,
    ambient: true,
    glow: Color(0xFFF5B82E),
  );

  static const paladin = BlueSkin(
    id: BlueSkinId.paladin,
    name: '仙剑奇侠传 1',
    era: 'DOS / 98 柔情 · 1995',
    windows: false,
    group: SkinGroup.gaming,
    primary: Color(0xFF237A6E),
    accent: Color(0xFFC49245),
    success: Color(0xFF2D8A68),
    warn: Color(0xFFC88B32),
    danger: Color(0xFFB8382B),
    violet: Color(0xFF6F5CA8),
    neutral: Color(0xFF697875),
    onPrimary: Color(0xFFF7F3E8),
    gradPrimary: <Color>[Color(0xFF3DA393), Color(0xFF1D665C)],
    gradRun: <Color>[Color(0xFF4BB8A2), Color(0xFF237A6E)],
    edge: SkinEdge.gilded,
    preview: <Color>[Color(0xFF152429), Color(0xFF237A6E), Color(0xFFD4AC62)],
    light: SkinSurfaces(
      page: Color(0xFFF2ECE0),
      card: Color(0xF8FBF8F0),
      block: Color(0xECE8DFCE),
      inset: Color(0xFFE2D8C4),
      fg: Color(0xFF1A2927),
      muted: Color(0xFF536965),
      line: Color(0x66237A6E),
      primary: Color(0xFF1E7065),
      accent: Color(0xFFB88438),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF101B1F),
      card: Color(0xF017272C),
      block: Color(0xEB1E3339),
      inset: Color(0xFF0C1417),
      fg: Color(0xFFECE6D8),
      muted: Color(0xFF9EB5B0),
      line: Color(0x66D4AC62),
      primary: Color(0xFF56C9B5),
      accent: Color(0xFFE0B86A),
    ),
    radius: 0.45,
    pill: false,
    motion: 1.12,
    motionKind: SkinMotion.drift,
    wave: SkinWave.engrave,
    ambient: true,
    glow: Color(0xFF56C9B5),
  );

  static const rct = BlueSkin(
    id: BlueSkinId.rct,
    name: '过山车大亨 2',
    era: '经典乐园 · 2002',
    windows: false,
    group: SkinGroup.gaming,
    brightness: Brightness.light,
    primary: Color(0xFFC93426),
    accent: Color(0xFF2F7D32),
    success: Color(0xFF2E7D32),
    warn: Color(0xFFD99500),
    danger: Color(0xFFC62828),
    violet: Color(0xFF6B4FA0),
    neutral: Color(0xFF5F6B5D),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFFE54937), Color(0xFFB3281C)],
    gradRun: <Color>[Color(0xFF4CAF50), Color(0xFF2E7D32)],
    edge: SkinEdge.bevel,
    preview: <Color>[Color(0xFF4E8C46), Color(0xFFD6DBD0), Color(0xFFD93829)],
    light: SkinSurfaces(
      page: Color(0xFF588F4E),
      card: Color(0xFFD5DAD0),
      block: Color(0xFFC4CBC0),
      inset: Color(0xFFF6F7F2),
      fg: Color(0xFF182118),
      muted: Color(0xFF425242),
      line: Color(0xFF5F6E5D),
    ),
    radius: 0.06,
    pill: false,
    motion: 0.9,
    motionKind: SkinMotion.smooth,
    wave: SkinWave.bars,
    ambient: true,
  );

  static const minecraft = BlueSkin(
    id: BlueSkinId.minecraft,
    name: 'Minecraft',
    era: '像素沙盒 · 2009',
    windows: false,
    group: SkinGroup.gaming,
    primary: Color(0xFF4F9332),
    accent: Color(0xFF2CC8B8),
    success: Color(0xFF4E9A32),
    warn: Color(0xFFD99A1E),
    danger: Color(0xFFD43832),
    violet: Color(0xFF8C52D6),
    neutral: Color(0xFF6E6E6E),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF6AB547), Color(0xFF427D28)],
    gradRun: <Color>[Color(0xFF45E0D0), Color(0xFF22A699)],
    edge: SkinEdge.pixel,
    preview: <Color>[Color(0xFF5D9B3A), Color(0xFF866043), Color(0xFF3FE0D0)],
    light: SkinSurfaces(
      page: Color(0xFF86C4EE),
      card: Color(0xFFF0EFEA),
      block: Color(0xFFDFDDD5),
      inset: Color(0xFFFFFFFF),
      fg: Color(0xFF1D1D1D),
      muted: Color(0xFF545454),
      line: Color(0xFF3A3A3A),
      primary: Color(0xFF4B8E2F),
      accent: Color(0xFF1BA395),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF1E2226),
      card: Color(0xF22D3136),
      block: Color(0xEB3A3F45),
      inset: Color(0xFF171A1D),
      fg: Color(0xFFF2F4F0),
      muted: Color(0xFFB3B9B2),
      line: Color(0xFF666E68),
      primary: Color(0xFF70C24B),
      accent: Color(0xFF45E0D0),
    ),
    radius: 0,
    pill: false,
    motion: 0.9,
    motionKind: SkinMotion.smooth,
    wave: SkinWave.bars,
    ambient: true,
    glow: Color(0xFF45E0D0),
  );

  static const zelda = BlueSkin(
    id: BlueSkinId.zelda,
    name: '海拉鲁圣殿',
    era: '希卡石板 · 2017',
    windows: false,
    group: SkinGroup.gaming,
    brightness: Brightness.dark,
    primary: Color(0xFF38C9FF),
    accent: Color(0xFFD4AF5A),
    success: Color(0xFF4AD9A8),
    warn: Color(0xFFFF9A3C),
    danger: Color(0xFFFF5252),
    violet: Color(0xFF8B84FF),
    neutral: Color(0xFF7F93A6),
    onPrimary: Color(0xFF0A141E),
    gradPrimary: <Color>[Color(0xFF5CE1FF), Color(0xFF1D96D6)],
    gradRun: <Color>[Color(0xFF5CE1FF), Color(0xFFD4AF5A)],
    edge: SkinEdge.gilded,
    preview: <Color>[Color(0xFF131921), Color(0xFF38C9FF), Color(0xFFD4AF5A)],
    dark: SkinSurfaces(
      page: Color(0xFF121820),
      card: Color(0xF01A222D),
      block: Color(0xEB222D3B),
      inset: Color(0xFF0E1319),
      fg: Color(0xFFEDF5FA),
      muted: Color(0xFF9EB4C7),
      line: Color(0x66D4AF5A),
    ),
    radius: 0.55,
    pill: false,
    motion: 1.0,
    motionKind: SkinMotion.drift,
    wave: SkinWave.neon,
    ambient: true,
    glow: Color(0xFF38C9FF),
  );

  static const pokemon = BlueSkin(
    id: BlueSkinId.pokemon,
    name: '口袋冒险',
    era: '掌机图鉴 · 1996',
    windows: false,
    group: SkinGroup.gaming,
    primary: Color(0xFFE03434),
    accent: Color(0xFF2A75BB),
    success: Color(0xFF30A868),
    warn: Color(0xFFE5A800),
    danger: Color(0xFFD92B2B),
    violet: Color(0xFF7B5AC8),
    neutral: Color(0xFF5C6B7A),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFFFF554D), Color(0xFFCC2424)],
    gradRun: <Color>[Color(0xFF42C47C), Color(0xFF249456)],
    edge: SkinEdge.gel,
    preview: <Color>[Color(0xFFE03434), Color(0xFFF7F9FC), Color(0xFFFFCB05)],
    light: SkinSurfaces(
      page: Color(0xFFF0F4FA),
      card: Color(0xFAFFFFFF),
      block: Color(0xF2EDF2F9),
      inset: Color(0xFFE3EAF5),
      fg: Color(0xFF1B2430),
      muted: Color(0xFF556578),
      line: Color(0x472A75BB),
      primary: Color(0xFFD62E2E),
      accent: Color(0xFF2669A8),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF161A24),
      card: Color(0xF0202636),
      block: Color(0xEB2A3245),
      inset: Color(0xFF11141C),
      fg: Color(0xFFF4F7FC),
      muted: Color(0xFFAAB6C8),
      line: Color(0x52FFCB05),
      primary: Color(0xFFFF5E57),
      accent: Color(0xFFFFCB05),
    ),
    radius: 1.0,
    motion: 0.9,
    motionKind: SkinMotion.spring,
    ambient: true,
    glow: Color(0xFFFFCB05),
  );

  static const animalcrossing = BlueSkin(
    id: BlueSkinId.animalcrossing,
    name: '无人岛物语',
    era: '狸克手帐 · 2020',
    windows: false,
    group: SkinGroup.gaming,
    primary: Color(0xFF2EA374),
    accent: Color(0xFFC88A55),
    success: Color(0xFF2EA374),
    warn: Color(0xFFE5A436),
    danger: Color(0xFFE06358),
    violet: Color(0xFF8C7AE6),
    neutral: Color(0xFF7A7364),
    onPrimary: Color(0xFFFFFFFF),
    gradPrimary: <Color>[Color(0xFF54C998), Color(0xFF289669)],
    gradRun: <Color>[Color(0xFF58C7D6), Color(0xFF2EA374)],
    edge: SkinEdge.petal,
    preview: <Color>[Color(0xFFFDF6E4), Color(0xFF36B37E), Color(0xFFC88A55)],
    light: SkinSurfaces(
      page: Color(0xFFF9F2DE),
      card: Color(0xFAFFFDF7),
      block: Color(0xF2F5EBD0),
      inset: Color(0xFFEDE0BF),
      fg: Color(0xFF3D3122),
      muted: Color(0xFF786851),
      line: Color(0x4D2EA374),
      primary: Color(0xFF248F64),
      accent: Color(0xFFB87842),
    ),
    dark: SkinSurfaces(
      page: Color(0xFF17221E),
      card: Color(0xF0202F2A),
      block: Color(0xEB293D36),
      inset: Color(0xFF121B18),
      fg: Color(0xFFF5F3EA),
      muted: Color(0xFFAEC4B9),
      line: Color(0x4D54C998),
      primary: Color(0xFF5AD4A1),
      accent: Color(0xFFE5AA70),
    ),
    radius: 1.3,
    motion: 1.08,
    motionKind: SkinMotion.spring,
    ambient: true,
    glow: Color(0xFF5AD4A1),
  );

  static const List<BlueSkin> all = <BlueSkin>[
    aurora,
    glass,
    material,
    sakura,
    platinum,
    aqua,
    cyberpunk,
    classical,
    inkwash,
    steampunk,
    blueprint,
    vaporwave,
    terminal,
    gameboy,
    eink,
    dos,
    win95,
    win98,
    winxp,
    vista,
    win7,
    metro,
    win10,
    win11,
    cinnamoroll,
    melody,
    kuromi,
    pompompurin,
    paladin,
    rct,
    minecraft,
    zelda,
    pokemon,
    animalcrossing,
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
  String _windowTitle = 'BlueClash';
  final ValueNotifier<String> titleListenable = ValueNotifier<String>(
    'BlueClash',
  );
  String? _customBgPath;
  double _customBgOpacity = 0.55;
  double _customBgBlur = 0.0;
  int _customBgRev = 0;
  final Map<BlueSkinId, Map<SkinAssetSlot, String>> _skinAssets =
      <BlueSkinId, Map<SkinAssetSlot, String>>{};
  final Map<BlueSkinId, int> _skinAssetRevs = <BlueSkinId, int>{};
  int _assetPackRev = 0;
  bool dark = false;

  BlueSkin get skin => _skin;
  bool get ambient => _ambient;
  String get windowTitle => _windowTitle;
  String? get customBgPath => _customBgPath;
  double get customBgOpacity => _customBgOpacity;
  double get customBgBlur => _customBgBlur;
  int get customBgRev => _customBgRev;
  int get assetPackRev => _assetPackRev;
  int assetRevFor(BlueSkinId id) => _skinAssetRevs[id] ?? 0;
  bool get hasCustomBg =>
      _customBgPath != null && _customBgPath!.trim().isNotEmpty;
  String get caption =>
      _windowTitle == 'BlueClash' ? 'BlueClash' : 'BlueClash - $_windowTitle';

  static bool isPixelArtSkin(BlueSkinId id) => switch (id) {
    BlueSkinId.rct ||
    BlueSkinId.minecraft ||
    BlueSkinId.win95 ||
    BlueSkinId.win98 ||
    BlueSkinId.dos ||
    BlueSkinId.gameboy => true,
    _ => false,
  };

  String? assetPathFor(BlueSkinId id, SkinAssetSlot slot) {
    final p = _skinAssets[id]?[slot];
    return (p != null && p.trim().isNotEmpty) ? p : null;
  }

  bool hasRealAssets(BlueSkinId id) => (_skinAssets[id]?.isNotEmpty ?? false);

  int assetCountFor(BlueSkinId id) => _skinAssets[id]?.length ?? 0;

  int get mountedSkinCount => _skinAssets.length;

  int get totalAssetCount {
    var n = 0;
    for (final m in _skinAssets.values) {
      n += m.length;
    }
    return n;
  }

  void _bumpSkinAssetRev(BlueSkinId id) {
    _skinAssetRevs[id] = (_skinAssetRevs[id] ?? 0) + 1;
  }

  void replaceSkinAssets(Map<BlueSkinId, Map<SkinAssetSlot, String>> next) {
    final filtered = <BlueSkinId, Map<SkinAssetSlot, String>>{
      for (final e in next.entries)
        if (e.value.isNotEmpty) e.key: Map<SkinAssetSlot, String>.from(e.value),
    };
    final keys = <BlueSkinId>{..._skinAssets.keys, ...filtered.keys};
    var anyChanged = false;
    for (final id in keys) {
      final prev = _skinAssets[id];
      final cur = filtered[id];
      var same = prev?.length == cur?.length;
      if (same && prev != null && cur != null) {
        for (final e in prev.entries) {
          if (cur[e.key] != e.value) {
            same = false;
            break;
          }
        }
      }
      if (!same) {
        _bumpSkinAssetRev(id);
        anyChanged = true;
      }
    }
    if (!anyChanged) return;
    _skinAssets
      ..clear()
      ..addAll(filtered);
    _assetPackRev++;
    notifyListeners();
  }

  void setSkinAsset(BlueSkinId id, SkinAssetSlot slot, String? path) {
    final clean = (path != null && path.trim().isNotEmpty) ? path.trim() : null;
    if (clean == null) {
      final m = _skinAssets[id];
      if (m == null || !m.containsKey(slot)) return;
      m.remove(slot);
      if (m.isEmpty) _skinAssets.remove(id);
    } else {
      final m = _skinAssets[id] ??= <SkinAssetSlot, String>{};
      if (m[slot] == clean) return;
      m[slot] = clean;
    }
    _bumpSkinAssetRev(id);
    _assetPackRev++;
    notifyListeners();
  }

  void clearSkinAssets(BlueSkinId id) {
    if (_skinAssets.remove(id) == null) return;
    _bumpSkinAssetRev(id);
    _assetPackRev++;
    notifyListeners();
  }

  void clearAllSkinAssets() {
    if (_skinAssets.isEmpty) return;
    for (final id in _skinAssets.keys) {
      _bumpSkinAssetRev(id);
    }
    _skinAssets.clear();
    _assetPackRev++;
    notifyListeners();
  }

  static double _clampOpacity(double v) => v.clamp(0.15, 0.95).toDouble();
  static double _clampBlur(double v) => v.clamp(0.0, 18.0).toDouble();

  void restore(
    String? skinName,
    bool? ambient, {
    String? customBgPath,
    double? customBgOpacity,
    double? customBgBlur,
  }) {
    final next = BlueSkins.of(skinName);
    final amb = ambient ?? true;
    final cleanPath = (customBgPath != null && customBgPath.trim().isNotEmpty)
        ? customBgPath.trim()
        : null;
    final op = _clampOpacity(customBgOpacity ?? 0.55);
    final bl = _clampBlur(customBgBlur ?? 0.0);
    if (next.id == _skin.id &&
        amb == _ambient &&
        cleanPath == _customBgPath &&
        op == _customBgOpacity &&
        bl == _customBgBlur) {
      return;
    }
    _skin = next;
    _ambient = amb;
    if (cleanPath != _customBgPath) {
      _customBgPath = cleanPath;
      _customBgRev++;
    }
    _customBgOpacity = op;
    _customBgBlur = bl;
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

  void setCustomBg(String? path, {double? opacity, double? blur}) {
    final clean = (path != null && path.trim().isNotEmpty) ? path.trim() : null;
    final op = opacity != null ? _clampOpacity(opacity) : _customBgOpacity;
    final bl = blur != null ? _clampBlur(blur) : _customBgBlur;
    _customBgPath = clean;
    _customBgOpacity = op;
    _customBgBlur = bl;
    _customBgRev++;
    notifyListeners();
  }

  void setCustomBgOpacity(double v) {
    final next = _clampOpacity(v);
    if ((next - _customBgOpacity).abs() < 0.001) return;
    _customBgOpacity = next;
    notifyListeners();
  }

  void setCustomBgBlur(double v) {
    final next = _clampBlur(v);
    if ((next - _customBgBlur).abs() < 0.05) return;
    _customBgBlur = next;
    notifyListeners();
  }

  void clearCustomBg() {
    if (_customBgPath == null) return;
    _customBgPath = null;
    _customBgRev++;
    notifyListeners();
  }

  void setWindowTitle(String title) {
    final next = title.isEmpty ? 'BlueClash' : title;
    if (next == _windowTitle) return;
    _windowTitle = next;
    titleListenable.value = caption;
  }
}

enum SkinAssetSlot {
  backdrop('backdrop', '背景图'),
  emblem('emblem', '标志 / 角色'),
  orbIdle('orb_idle', '待机按钮'),
  orbRunning('orb_running', '运行按钮'),
  titlebar('titlebar', '标题栏贴图'),
  thumb('thumb', '预览封面');

  const SkinAssetSlot(this.fileStem, this.label);
  final String fileStem;
  final String label;
}
