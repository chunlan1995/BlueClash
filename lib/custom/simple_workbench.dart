// v123_prism_bento
// v125_radio_and_start_fix
// v126_living_ui_and_dock
// v124_global_blacklist
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
// v127_skia_smooth_ui
import 'dart:ui' show FontFeature;

// v128_eight_tab_pure_ui
import 'package:blue_clash/ui/icons/icons.dart';
import 'package:blue_clash/common/common.dart'
    show ShortcutLabels, isModifierKey, isValidHotKey, primaryHotKeyModifiers;
import 'package:blue_clash/enum/enum.dart'
    show HotAction, KeyboardModifier, LogLevel;
import 'package:blue_clash/widgets/widgets.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/icons/glyph.dart';
import 'package:prism_ui/prism_ui.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

import 'blue_skin.dart';
import 'blue_skin_assets.dart';
import 'blue_skin_paint.dart';
import 'blue_updater.dart';
import 'blueclash_bridge.dart';
import 'smart_guardian.dart';
part 'simple_workbench_cards.dart';
part 'simple_workbench_skin.dart';

typedef _FB = BlueClashBridge;
final bool _kDesktop =
    Platform.isWindows || Platform.isLinux || Platform.isMacOS;
List<BoxShadow> _e1Shadows(BuildContext context) =>
    _skShadows(1) ??
    (context.colorScheme.brightness == Brightness.dark
        ? const <BoxShadow>[
            BoxShadow(
              color: Color(0x30000000),
              offset: Offset(0, 3),
              blurRadius: 10,
            ),
          ]
        : const <BoxShadow>[
            BoxShadow(
              color: Color(0x120F172A),
              offset: Offset(0, 3),
              blurRadius: 10,
            ),
          ]);
List<BoxShadow> _e2Shadows(BuildContext context) =>
    _skShadows(2) ??
    (context.colorScheme.brightness == Brightness.dark
        ? const <BoxShadow>[
            BoxShadow(
              color: Color(0x52000000),
              offset: Offset(0, 8),
              blurRadius: 22,
            ),
            BoxShadow(
              color: Color(0x2E000000),
              offset: Offset(0, 2),
              blurRadius: 6,
            ),
          ]
        : const <BoxShadow>[
            BoxShadow(
              color: Color(0x180F172A),
              offset: Offset(0, 8),
              blurRadius: 22,
            ),
            BoxShadow(
              color: Color(0x0D0F172A),
              offset: Offset(0, 2),
              blurRadius: 6,
            ),
          ]);
const _bcIslandGlyph = Glyph([
  GlyphPolyline([
    GlyphVertex(12.2, 3.2, 0.7),
    GlyphVertex(19.0, 14.6, 0.8),
    GlyphVertex(12.2, 14.6, 0.5),
  ], closed: true),
  GlyphPolyline([
    GlyphVertex(9.6, 6.6, 0.6),
    GlyphVertex(9.6, 14.6, 0.5),
    GlyphVertex(4.8, 14.6, 0.7),
  ], closed: true),
  GlyphPolyline([
    GlyphVertex(3.6, 18.2),
    GlyphVertex(8.2, 19.8, 1.8),
    GlyphVertex(15.8, 19.8, 1.8),
    GlyphVertex(20.4, 18.2),
  ], role: GlyphRole.line),
]);
const _hOp = HitTestBehavior.opaque;
const _caS = CrossAxisAlignment.start;
const _caC = CrossAxisAlignment.center;
const _wC = WrapCrossAlignment.center;
const _wSB = WrapAlignment.spaceBetween;
const _mSB = MainAxisAlignment.spaceBetween;
const _mC = MainAxisAlignment.center;
EdgeInsets _ehv(double h, [double v = 0]) =>
    EdgeInsets.symmetric(horizontal: h, vertical: v);
TextStyle _sC2(BuildContext c, {bool b = true}) => AppTextStyle.caption2
    .of(c, emphasized: b)
    .copyWith(
      color: c.colorScheme.onSurface,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
TextStyle _sC1(BuildContext c) => AppTextStyle.caption1
    .of(c, emphasized: true)
    .copyWith(
      color: c.colorScheme.onSurface,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
TextStyle _sSb(BuildContext c) => AppTextStyle.subheadline
    .of(c, emphasized: true)
    .copyWith(
      color: c.colorScheme.onSurface,
      fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
    );
Color get _cB => _sk.primaryFor(_skDk);
Color get _cP => _sk.success;
Color get _cD => _sk.accentFor(_skDk);
Color get _cV => _sk.violet;
Color get _cW => _sk.warn;
Color get _cN => _sk.neutral;
Color get _cR => _sk.danger;
Color get _cWht => _sk.onPrimary;
LinearGradient get _gPri => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: _sk.gradPrimary,
);
LinearGradient get _gRun => LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: _sk.gradRun,
);
bool _isCust(VendorSpec v) => v.id.startsWith('custom_');
String _cleanRegName(String code) {
  if (code == 'DIRECT') return '直连';
  if (code == 'FOLLOW') return '默认出口';
  final raw = _FB.regLblOf(code);
  final cln = raw
      .replaceFirst(RegExp(r'^[^\u4e00-\u9fffA-Za-z0-9]+'), '')
      .trim();
  return cln.isEmpty ? code : cln;
}

List<String> _cfgRegs(GuardianState st, [String cur = '']) {
  final b = st.regs.isNotEmpty
      ? <String>[for (final r in st.regs) r.code]
      : _FB.mRegs;
  final out = <String>[...b];
  for (final k in st.countrySubPref.keys) {
    if (_FB.isValidRegCode(k) && !out.contains(k)) out.add(k);
  }
  for (final w in st.appRules) {
    if (_FB.isValidRegCode(w.exit) && !out.contains(w.exit)) out.add(w.exit);
  }
  for (final e in _FB.countryExtraRoutes.entries) {
    for (final k in <String>[e.key, ...e.value]) {
      if (_FB.isValidRegCode(k) && !out.contains(k)) out.add(k);
    }
  }
  if (_FB.isValidRegCode(cur) && !out.contains(cur)) out.add(cur);
  return out;
}

List<String> _exitOpts(GuardianState st, [String cur = '', String tail = '']) =>
    <String>[..._cfgRegs(st, cur), if (tail.isNotEmpty) tail];

// v129_streamlined_workbench
class _QrMatrixPainter extends CustomPainter {
  const _QrMatrixPainter(this.matrix);
  final List<List<bool>> matrix;

  @override
  void paint(Canvas canvas, Size size) {
    final n = matrix.length;
    if (n <= 0) return;
    const quiet = 2;
    final total = n + quiet * 2;
    final cell = size.width / total;
    final bgPaint = Paint()..color = const Color(0xFFFFFFFF);
    canvas.drawRect(Offset.zero & size, bgPaint);
    final fgPaint = Paint()
      ..color = const Color(0xFF0F172A)
      ..isAntiAlias = false;
    for (var r = 0; r < n; r++) {
      final row = matrix[r];
      for (var c = 0; c < n; c++) {
        if (row[c]) {
          canvas.drawRect(
            Rect.fromLTWH(
              (c + quiet) * cell,
              (r + quiet) * cell,
              cell + 0.35,
              cell + 0.35,
            ),
            fgPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>
      oldDelegate.matrix != matrix;
}

class SimpleModeHost extends ConsumerWidget {
  const SimpleModeHost({super.key, this.originalChild});
  final Widget? originalChild;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    try {
      ref.watch(guardianProvider.select((s) => s.auto));
    } catch (_) {}
    final appVis = _FB.watchAppVisible(ref),
        cs = context.colorScheme,
        mqSize = MediaQuery.sizeOf(context);
    if (mqSize.isEmpty) return ColoredBox(color: SurfaceLevel.page.colorOf(cs));
    return ListenableBuilder(
      listenable: BlueSkinController.instance,
      builder: (ctx, child) =>
          Theme(data: _skinTheme(Theme.of(context)), child: child!),
      child: TickerMode(enabled: appVis, child: const SimpleWorkbenchView()),
    );
  }
}

class _WorkbenchBackdropHost extends StatelessWidget {
  const _WorkbenchBackdropHost();

  @override
  Widget build(BuildContext context) {
    final pageFallback = SurfaceLevel.page.colorOf(context.colorScheme);
    return ListenableBuilder(
      listenable: BlueSkinController.instance,
      builder: (ctx, _) {
        final ctrl = BlueSkinController.instance;
        final skin = ctrl.skin;
        final skinBg = ctrl.assetPathFor(skin.id, SkinAssetSlot.backdrop);
        if (skin.isDefault && !ctrl.hasCustomBg && skinBg == null) {
          return const SizedBox.shrink();
        }
        final pageCol = _skBg(ctx, SurfaceLevel.page);
        return SkinBackdrop(
          skin: skin,
          dark: _skDk,
          page: skin.isDefault ? pageFallback : pageCol,
          animate: ctrl.ambient,
          customBgPath: ctrl.customBgPath,
          customBgOpacity: ctrl.customBgOpacity,
          customBgBlur: ctrl.customBgBlur,
          customBgRev: ctrl.customBgRev,
          skinAssetBgPath: skinBg,
          assetPackRev: ctrl.assetRevFor(skin.id),
        );
      },
    );
  }
}

class _FastTabTransition extends StatefulWidget {
  const _FastTabTransition({
    required this.tabIndex,
    required this.direction,
    required this.duration,
    required this.curve,
    required this.motionKind,
    required this.child,
  });

  final int tabIndex;
  final double direction;
  final Duration duration;
  final Curve curve;
  final SkinMotion motionKind;
  final Widget child;

  @override
  State<_FastTabTransition> createState() => _FastTabTransitionState();
}

class _FastTabTransitionState extends State<_FastTabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: 1.0,
  );
  late Animation<double> _curved = CurvedAnimation(
    parent: _ctrl,
    curve: widget.curve,
  );
  late Animation<Offset> _slide = _buildSlide();
  late Animation<double> _scale = _buildScale();

  Animation<Offset> _buildSlide() {
    final dx = switch (widget.motionKind) {
      SkinMotion.slide => 0.045 * widget.direction,
      SkinMotion.glitch => 0.015 * widget.direction,
      SkinMotion.spring || SkinMotion.smooth => 0.014 * widget.direction,
      _ => 0.0,
    };
    final dy = switch (widget.motionKind) {
      SkinMotion.stepped || SkinMotion.drift => 0.008,
      SkinMotion.spring || SkinMotion.smooth => 0.004,
      _ => 0.0,
    };
    return Tween<Offset>(
      begin: Offset(dx, dy),
      end: Offset.zero,
    ).animate(_curved);
  }

  Animation<double> _buildScale() {
    final start = switch (widget.motionKind) {
      SkinMotion.zoom => 0.975,
      SkinMotion.drift => 0.99,
      _ => 1.0,
    };
    return Tween<double>(begin: start, end: 1.0).animate(_curved);
  }

  @override
  void didUpdateWidget(covariant _FastTabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _ctrl.duration = widget.duration;
    }
    if (oldWidget.curve != widget.curve) {
      _curved = CurvedAnimation(parent: _ctrl, curve: widget.curve);
    }
    if (oldWidget.tabIndex != widget.tabIndex) {
      _slide = _buildSlide();
      _scale = _buildScale();
      if (widget.motionKind == SkinMotion.instant ||
          widget.duration == Duration.zero) {
        _ctrl.value = 1.0;
      } else {
        _ctrl.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.motionKind == SkinMotion.instant ||
        widget.duration == Duration.zero) {
      return widget.child;
    }
    Widget out = SlideTransition(position: _slide, child: widget.child);
    if (widget.motionKind == SkinMotion.zoom ||
        widget.motionKind == SkinMotion.drift) {
      out = ScaleTransition(scale: _scale, child: out);
    }
    return FadeTransition(opacity: _curved, child: out);
  }
}

class _SpinningGlyph extends StatefulWidget {
  const _SpinningGlyph({
    required this.glyph,
    required this.size,
    required this.color,
    required this.spinning,
  });
  final Glyph glyph;
  final double size;
  final Color color;
  final bool spinning;
  double get fill => 0;
  @override
  State<_SpinningGlyph> createState() => _SpinningGlyphState();
}

class _SpinningGlyphState extends State<_SpinningGlyph>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1050),
  );
  @override
  void initState() {
    super.initState();
    if (widget.spinning) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _SpinningGlyph oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.spinning && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.spinning && _ctrl.isAnimating) {
      _ctrl.animateTo(1.0, duration: const Duration(milliseconds: 260)).then((
        _,
      ) {
        if (mounted && !widget.spinning) _ctrl.value = 0.0;
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (ctx, child) =>
          Transform.rotate(angle: _ctrl.value * math.pi * 2.0, child: child),
      child: GlyphIcon(
        widget.glyph,
        size: widget.size,
        color: widget.color,
        fill: widget.fill,
      ),
    );
  }
}

class _LivingPowerOrb extends StatefulWidget {
  const _LivingPowerOrb({
    required this.running,
    required this.busy,
    required this.dark,
    required this.onTap,
  });
  final bool running;
  final bool busy;
  final bool dark;
  final VoidCallback? onTap;
  @override
  State<_LivingPowerOrb> createState() => _LivingPowerOrbState();
}

class _LivingPowerOrbState extends State<_LivingPowerOrb>
    with TickerProviderStateMixin {
  late final AnimationController _orbitCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 8000),
  );
  late final AnimationController _morphCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
    value: widget.running ? 1.0 : 0.0,
  );
  late final Listenable _repaintListenable = Listenable.merge(<Listenable>[
    _orbitCtrl,
    _morphCtrl,
  ]);

  bool get _needsOrbit => widget.running || widget.busy;

  @override
  void initState() {
    super.initState();
    if (_needsOrbit) _orbitCtrl.repeat();
  }

  @override
  void didUpdateWidget(covariant _LivingPowerOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_needsOrbit && !_orbitCtrl.isAnimating) {
      _orbitCtrl.repeat();
    } else if (!_needsOrbit && _orbitCtrl.isAnimating) {
      _orbitCtrl.stop();
    }
    if (oldWidget.running != widget.running) {
      final to = widget.running ? 1.0 : 0.0, d = _sk.ms(480);
      if (d == Duration.zero) {
        _morphCtrl.value = to;
      } else {
        _morphCtrl.animateTo(
          to,
          duration: d,
          curve: _sk.isDefault ? Curves.easeOutBack : _sk.pop,
        );
      }
    }
  }

  @override
  void dispose() {
    _orbitCtrl.dispose();
    _morphCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = BlueSkinController.instance;
    final skin = _sk;
    final orbPath =
        ctrl.assetPathFor(
          skin.id,
          widget.running ? SkinAssetSlot.orbRunning : SkinAssetSlot.orbIdle,
        ) ??
        ctrl.assetPathFor(
          skin.id,
          widget.running ? SkinAssetSlot.orbIdle : SkinAssetSlot.orbRunning,
        );
    final coarse = skin.motion <= 0;
    final custom = SkinOrbPainter.handles(skin.id);
    Widget orbBody;
    if (orbPath != null) {
      final pixelArt = BlueSkinController.isPixelArtSkin(skin.id);
      final ringCol = widget.busy
          ? _cW
          : (widget.running ? _cP : skin.primaryFor(widget.dark));
      final rad = skin.square ? 4.0 : 26.0;
      orbBody = DecoratedBox(
        decoration: ShapeDecoration(
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(rad),
            side: BorderSide(
              color: ringCol.withValues(alpha: widget.running ? 0.92 : 0.55),
              width: widget.running ? 2.5 : 1.5,
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: ClipRSuperellipse(
            borderRadius: BorderRadius.circular((rad - 2.5).clamp(2.0, 24.0)),
            child: SizedBox.square(
              dimension: 79,
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  Image.file(
                    File(orbPath),
                    key: ValueKey<String>(
                      '$orbPath#${ctrl.assetRevFor(ctrl.skin.id)}',
                    ),
                    fit: BoxFit.cover,
                    cacheWidth: 256,
                    gaplessPlayback: true,
                    filterQuality: pixelArt
                        ? FilterQuality.none
                        : FilterQuality.medium,
                    errorBuilder: (_, _, _) => ColoredBox(color: ringCol),
                  ),
                  if (widget.busy)
                    ColoredBox(
                      color: const Color(0x66000000),
                      child: Center(
                        child: RotationTransition(
                          turns: _orbitCtrl,
                          child: GlyphIcon(
                            AppGlyphs.sync,
                            size: 24,
                            color: _cWht,
                          ),
                        ),
                      ),
                    )
                  else
                    Positioned(
                      right: 5,
                      bottom: 5,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color:
                              (widget.running ? _cP : const Color(0xCC111827))
                                  .withValues(alpha: 0.9),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3.5),
                          child: AnimatedBuilder(
                            animation: _morphCtrl,
                            builder: (ctx, _) => GlyphIcon(
                              AppGlyphs.playPause(
                                _morphCtrl.value.clamp(0.0, 1.0),
                              ),
                              size: 13,
                              color: _cWht,
                              fill: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
    } else {
      orbBody = CustomPaint(
        willChange: _needsOrbit,
        painter: custom
            ? SkinOrbPainter(
                skin: skin,
                phaseListenable: _orbitCtrl,
                morphListenable: _morphCtrl,
                stepped: coarse,
                running: widget.running,
                busy: widget.busy,
                repaint: _repaintListenable,
              )
            : _LivingOrbPainter(
                phaseListenable: _orbitCtrl,
                morphListenable: _morphCtrl,
                stepped: coarse,
                running: widget.running,
                busy: widget.busy,
                dark: widget.dark,
                repaint: _repaintListenable,
              ),
        child: SizedBox.square(
          dimension: 84,
          child: Center(
            child: widget.busy
                ? RotationTransition(
                    turns: _orbitCtrl,
                    child: GlyphIcon(
                      AppGlyphs.sync,
                      size: 26,
                      color: custom
                          ? skinOrbInk(
                              skin,
                              running: widget.running,
                              busy: true,
                            )
                          : _cWht,
                    ),
                  )
                : AnimatedBuilder(
                    animation: _morphCtrl,
                    builder: (ctx, _) {
                      final morph = _morphCtrl.value.clamp(0.0, 1.0);
                      final ink = custom
                          ? skinOrbInk(
                              skin,
                              running: widget.running || morph > 0.45,
                              busy: false,
                            )
                          : (widget.running || morph > 0.45)
                          ? _cWht
                          : (widget.dark ? _cD : _cB);
                      return GlyphIcon(
                        AppGlyphs.playPause(morph),
                        size: 26,
                        color: ink,
                        fill: 1,
                      );
                    },
                  ),
          ),
        ),
      );
    }
    return ElasticPress(
      enabled: !widget.busy && widget.onTap != null,
      child: GestureDetector(
        behavior: _hOp,
        onTap: widget.busy || widget.onTap == null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                widget.onTap!();
              },
        child: RepaintBoundary(child: orbBody),
      ),
    );
  }
}

class _LivingOrbPainter extends CustomPainter {
  const _LivingOrbPainter({
    required this.phaseListenable,
    required this.morphListenable,
    required this.stepped,
    required this.running,
    required this.busy,
    required this.dark,
    super.repaint,
  });
  final ValueListenable<double> phaseListenable;
  final ValueListenable<double> morphListenable;
  final bool stepped;
  final bool running;
  final bool busy;
  final bool dark;
  Path _scallopPath(double cx, double cy, double rad, double amp, double rot) {
    final path = Path();
    const steps = 36;
    for (var i = 0; i <= steps; i++) {
      final a = (i / steps) * math.pi * 2.0;
      final r = rad * (1.0 + amp * math.cos(10.0 * (a - rot)));
      final x = cx + r * math.cos(a);
      final y = cy + r * math.sin(a);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final rawPhase = phaseListenable.value;
    final phase = stepped ? (rawPhase * 48.0).floorToDouble() / 48.0 : rawPhase;
    final morph = morphListenable.value.clamp(0.0, 1.0);
    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final maxR = math.min(cx, cy);
    final coreR = maxR * 0.76;
    if (busy) {
      for (var k = 0; k < 2; k++) {
        final wp = (phase * 3.0 + k * 0.5) % 1.0;
        final wr = coreR * (0.94 + wp * 0.30);
        canvas.drawCircle(
          Offset(cx, cy),
          wr,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0 * (1.0 - wp)
            ..color = _cW.withValues(alpha: (1.0 - wp) * 0.42),
        );
      }
    } else if (running || morph > 0.05) {
      for (var k = 0; k < 2; k++) {
        final wp = (phase * 2.0 + k * 0.5) % 1.0;
        final wr = coreR * (0.92 + wp * 0.32);
        final pulsePath = _scallopPath(
          cx,
          cy,
          wr,
          0.045 * morph,
          phase * math.pi * 2.0,
        );
        canvas.drawPath(
          pulsePath,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.8 * (1.0 - wp)
            ..color = _cD.withValues(alpha: (1.0 - wp) * 0.34 * morph),
        );
      }
    } else {
      final idleWave = 0.5 + 0.5 * math.sin(phase * math.pi * 2.0);
      canvas.drawCircle(
        Offset(cx, cy),
        coreR * (1.03 + 0.08 * idleWave),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = (dark ? _cD : _cB).withValues(
            alpha: 0.12 + 0.14 * idleWave,
          ),
      );
    }
    final speedMul = busy ? 3.0 : 1.0;
    final rot = phase * math.pi * 2.0 * speedMul;
    final amp = busy ? 0.055 : (0.018 + 0.046 * morph);
    final bodyPath = _scallopPath(cx, cy, coreR, amp, rot);
    final glowCol = busy ? _cW : (morph > 0.2 ? _cB : (dark ? _cD : _cB));
    final glowAlpha = busy ? 0.38 : (0.10 + 0.30 * morph);
    final haloR = coreR * 1.18;
    canvas.drawCircle(
      Offset(cx, cy + 3.0),
      haloR,
      Paint()
        ..shader =
            RadialGradient(
              colors: <Color>[
                glowCol.withValues(alpha: glowAlpha),
                glowCol.withValues(alpha: 0.0),
              ],
              stops: const <double>[0.55, 1.0],
            ).createShader(
              Rect.fromCircle(center: Offset(cx, cy + 3.0), radius: haloR),
            ),
    );
    final idleSurface = dark
        ? const Color(0xFF1E2638)
        : const Color(0xFFE8EEF7);
    final idleRim = dark ? const Color(0xFF28334A) : const Color(0xFFD8E3F2);
    final gAngle = phase * math.pi * 2.0;
    final gBegin = Alignment(math.cos(gAngle), math.sin(gAngle));
    final gEnd = Alignment(-math.cos(gAngle), -math.sin(gAngle));
    final rect = Rect.fromCircle(center: Offset(cx, cy), radius: coreR * 1.1);
    if (busy) {
      final busyGrad = LinearGradient(
        begin: gBegin,
        end: gEnd,
        colors: const <Color>[
          Color(0xFFFBBF24),
          Color(0xFFF59E0B),
          Color(0xFFD97706),
        ],
      ).createShader(rect);
      canvas.drawPath(bodyPath, Paint()..shader = busyGrad);
    } else {
      final deep = _sk.isDefault
          ? const Color(0xFF1D4ED8)
          : Color.lerp(_cB, _cV, 0.45)!;
      final c1 = Color.lerp(idleSurface, _cD, morph)!;
      final c2 = Color.lerp(idleRim, _cB, morph)!;
      final c3 = Color.lerp(idleSurface, deep, morph)!;
      final runGrad = LinearGradient(
        begin: gBegin,
        end: gEnd,
        colors: <Color>[c1, c2, c3],
      ).createShader(rect);
      canvas.drawPath(bodyPath, Paint()..shader = runGrad);
    }
    canvas.drawPath(
      bodyPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = _cWht.withValues(
          alpha: (busy || morph > 0.35) ? 0.32 : (dark ? 0.12 : 0.65),
        ),
    );
    final arcRect = Rect.fromCircle(
      center: Offset(cx, cy),
      radius: coreR * (busy ? 0.86 : 0.84),
    );
    final arcStart = -phase * math.pi * (busy ? 6.0 : 2.0);
    final arcSweep = busy ? math.pi * 0.72 : math.pi * (0.42 + 0.25 * morph);
    final arcCol = (busy || morph > 0.4)
        ? _cWht.withValues(alpha: busy ? 0.55 : 0.34)
        : (dark ? _cD : _cB).withValues(alpha: 0.36);
    canvas.drawArc(
      arcRect,
      arcStart,
      arcSweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = busy ? 2.2 : 1.7
        ..strokeCap = StrokeCap.round
        ..color = arcCol,
    );
    if (busy) {
      canvas.drawArc(
        arcRect,
        arcStart + math.pi,
        arcSweep * 0.75,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..color = _cWht.withValues(alpha: 0.38),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LivingOrbPainter old) =>
      !identical(old.phaseListenable, phaseListenable) ||
      !identical(old.morphListenable, morphListenable) ||
      old.stepped != stepped ||
      old.running != running ||
      old.busy != busy ||
      old.dark != dark;
}

(String, String) _splitRateParts(double bps) {
  if (bps <= 0.5) return ('0', 'B/s');
  const units = <String>['B/s', 'KB/s', 'MB/s', 'GB/s'];
  var v = bps;
  var idx = 0;
  while (v >= 1024.0 && idx < 3) {
    v /= 1024.0;
    idx++;
  }
  final numStr = idx == 0
      ? v.round().toString()
      : (v >= 100 ? v.toStringAsFixed(1) : v.toStringAsFixed(2));
  return (numStr, units[idx]);
}

class _LiveTrafficCard extends StatefulWidget {
  const _LiveTrafficCard({
    required this.isUpload,
    required this.speedBps,
    required this.totalBytes,
    required this.history,
    required this.revision,
    required this.running,
  });
  final bool isUpload;
  final int speedBps;
  final int totalBytes;
  final List<int> history;
  final int revision;
  final bool running;
  @override
  State<_LiveTrafficCard> createState() => _LiveTrafficCardState();
}

class _LiveTrafficCardState extends State<_LiveTrafficCard>
    with SingleTickerProviderStateMixin {
  static const int _cap = 26;
  late final AnimationController _waveCtrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );
  final List<double> _buf = List<double>.filled(_cap, 0.0, growable: true);
  int _lastRev = -1;
  int _lastPushMs = DateTime.now().millisecondsSinceEpoch;
  double _dispFrom = 0.0;
  double _dispTo = 0.0;

  bool get _hasFlowData => widget.speedBps > 0;

  bool get _shouldAnimate => widget.running && _hasFlowData;

  @override
  void initState() {
    super.initState();
    _seedBuffer();
    _dispFrom = widget.speedBps.toDouble();
    _dispTo = widget.speedBps.toDouble();
    if (_shouldAnimate) _waveCtrl.repeat();
  }

  void _seedBuffer() {
    final src = widget.history;
    if (src.isNotEmpty) {
      final tail = src.length > _cap ? src.sublist(src.length - _cap) : src;
      final pad = _cap - tail.length;
      for (var i = 0; i < pad; i++) {
        _buf[i] = 0.0;
      }
      for (var i = 0; i < tail.length; i++) {
        _buf[pad + i] = tail[i].toDouble();
      }
    } else {
      _buf[_cap - 1] = widget.speedBps.toDouble();
    }
    _lastRev = widget.revision;
    _lastPushMs = DateTime.now().millisecondsSinceEpoch;
  }

  @override
  void didUpdateWidget(covariant _LiveTrafficCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final now = DateTime.now().millisecondsSinceEpoch;
    if (widget.totalBytes == 0 &&
        widget.speedBps == 0 &&
        oldWidget.totalBytes > 0) {
      for (var i = 0; i < _buf.length; i++) {
        _buf[i] = 0.0;
      }
      _dispFrom = 0.0;
      _dispTo = 0.0;
      _lastPushMs = now;
    } else {
      final revChanged = widget.revision != _lastRev && widget.revision > 0;
      final elapsed = now - _lastPushMs;
      if (revChanged ||
          elapsed >= 920 ||
          widget.speedBps != oldWidget.speedBps) {
        if (revChanged && widget.history.length >= 4) {
          _seedBuffer();
        } else if (elapsed >= 450 || widget.speedBps != oldWidget.speedBps) {
          if (_buf.length >= _cap) _buf.removeAt(0);
          _buf.add(widget.speedBps.toDouble());
          _lastPushMs = now;
          _lastRev = widget.revision;
        }
        _dispFrom = _dispTo;
        _dispTo = widget.speedBps.toDouble();
      }
    }
    if (_shouldAnimate && !_waveCtrl.isAnimating) {
      _waveCtrl.repeat();
    } else if (!_shouldAnimate && _waveCtrl.isAnimating) {
      _waveCtrl.stop();
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dk = context.colorScheme.brightness == Brightness.dark;
    final wink = _skWaveInk(widget.isUpload, dk);
    final accent = wink.line;
    final badgeCol = wink.badge ?? accent;
    final rateCol = wink.fg ?? context.colorScheme.onSurface;
    final unitCol = wink.fg != null
        ? wink.fg!.withValues(alpha: 0.82)
        : context.colorScheme.onSurfaceVariant;
    final rateShadow = wink.bg != null
        ? const <Shadow>[Shadow(color: Color(0xD9000000), blurRadius: 3)]
        : null;
    final skin = _sk;
    final ins = _skRetro || skin.edge == SkinEdge.bevel ? 3.0 : 1.0;
    final label = widget.isUpload ? '上传' : '下载';
    final glyph = widget.isUpload ? AppGlyphs.arrowUp : AppGlyphs.arrowDown;
    final hasFlow = widget.running && widget.speedBps > 0;
    return Expanded(
      child: RepaintBoundary(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: _skBg(context, SurfaceLevel.block),
            shape: _skShape(
              22,
              role: SkinRole.block,
              border: hasFlow
                  ? badgeCol.withValues(alpha: dk ? 0.26 : 0.20)
                  : (skin.isDefault
                        ? context.colorScheme.onSurface.withValues(
                            alpha: dk ? 0.065 : 0.045,
                          )
                        : _skLine(SkinRole.block)),
            ),
          ),
          child: SizedBox(
            height: 102,
            child: Stack(
              children: <Widget>[
                Positioned(
                  left: ins,
                  right: ins,
                  bottom: ins,
                  height: 55 - ins * 2,
                  child: ClipRSuperellipse(
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(skin.isDefault ? 21 : skin.r(21)),
                    ),
                    child: RepaintBoundary(
                      child: CustomPaint(
                        willChange: _shouldAnimate,
                        painter: _SmoothWavePainter(
                          samples: _buf,
                          lastPushMs: _lastPushMs,
                          phaseListenable: _waveCtrl,
                          color: accent,
                          running: widget.running,
                          liveSpeed: widget.speedBps.toDouble(),
                          style: skin.wave,
                          bg: wink.bg,
                          grid: wink.grid,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 11, 13, 10),
                  child: Column(
                    mainAxisAlignment: _mSB,
                    crossAxisAlignment: _caS,
                    children: <Widget>[
                      Row(
                        mainAxisAlignment: _mSB,
                        spacing: 6,
                        children: <Widget>[
                          DecoratedBox(
                            decoration: ShapeDecoration(
                              color: badgeCol.withValues(
                                alpha: dk ? 0.16 : 0.12,
                              ),
                              shape: _skShape(99),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.5,
                                vertical: 3,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 3.5,
                                children: <Widget>[
                                  GlyphIcon(glyph, size: 12.5, color: badgeCol),
                                  Text(
                                    label,
                                    style: AppTextStyle.caption2
                                        .of(context, emphasized: true)
                                        .copyWith(color: badgeCol),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Flexible(
                            child: Text(
                              fmtBytes(widget.totalBytes),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.caption2
                                  .of(context)
                                  .copyWith(
                                    color: context.colorScheme.onSurfaceVariant,
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ],
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: _dispFrom, end: _dispTo),
                        duration: const Duration(milliseconds: 360),
                        curve: Curves.easeOutCubic,
                        builder: (ctx, val, _) {
                          final (numTxt, unitTxt) = _splitRateParts(
                            widget.running ? val : 0.0,
                          );
                          return Text.rich(
                            TextSpan(
                              children: <InlineSpan>[
                                TextSpan(
                                  text: numTxt,
                                  style: AppTextStyle.title3
                                      .of(context, emphasized: true)
                                      .copyWith(
                                        color: rateCol,
                                        shadows: rateShadow,
                                        fontFeatures: const <FontFeature>[
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                TextSpan(
                                  text: ' $unitTxt',
                                  style: AppTextStyle.caption1
                                      .of(context, emphasized: true)
                                      .copyWith(
                                        color: unitCol,
                                        shadows: rateShadow,
                                      ),
                                ),
                              ],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmoothWavePainter extends CustomPainter {
  const _SmoothWavePainter({
    required this.samples,
    required this.lastPushMs,
    required this.phaseListenable,
    required this.color,
    required this.running,
    required this.liveSpeed,
    this.style = SkinWave.smooth,
    this.bg,
    this.grid,
  }) : super(repaint: phaseListenable);
  final SkinWave style;
  final Color? bg;
  final Color? grid;
  final List<double> samples;
  final int lastPushMs;
  final ValueListenable<double> phaseListenable;
  final Color color;
  final bool running;
  final double liveSpeed;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w <= 4 || h <= 4 || samples.length < 4) return;
    final phase = phaseListenable.value;
    final subFrac =
        ((DateTime.now().millisecondsSinceEpoch - lastPushMs) / 1000.0).clamp(
          0.0,
          1.0,
        );
    if (bg != null) canvas.drawRect(Offset.zero & size, Paint()..color = bg!);
    if (grid != null) {
      final gp = Paint()
        ..color = grid!
        ..strokeWidth = 1;
      const cell = 11.0;
      final shift = running ? (subFrac * w / (samples.length - 2)) % cell : 0;
      for (var x = w - shift; x > 0; x -= cell) {
        canvas.drawLine(Offset(x, 0), Offset(x, h), gp);
      }
      for (var y = h - 1; y > 0; y -= cell) {
        canvas.drawLine(Offset(0, y), Offset(w, y), gp);
      }
    }
    if (!running) {
      final baseY = h - 4.0;
      canvas.drawLine(
        Offset(0, baseY),
        Offset(w, baseY),
        Paint()
          ..color = color.withValues(alpha: 0.20)
          ..strokeWidth = 1.4,
      );
      return;
    }
    var peak = 8 * 1024.0;
    for (final v in samples) {
      if (v > peak) peak = v;
    }
    final scaleMax = peak * 1.18;
    final n = samples.length;
    final span = (n - 2).toDouble();
    final pts = <Offset>[];
    final rippleAmp = liveSpeed > 0 ? 2.6 : 1.15;
    for (var i = 0; i < n; i++) {
      final x = ((i - subFrac) / span) * w;
      final raw = samples[i].clamp(0.0, scaleMax);
      var norm = raw > 0 ? math.pow(raw / scaleMax, 0.54).toDouble() : 0.0;
      if (raw > 0 && norm < 0.16) norm = 0.16;
      final wave =
          math.sin((x / w) * math.pi * 3.2 - phase * math.pi * 2.0) *
          rippleAmp *
          (raw > 0 ? 1.0 : 0.55);
      final baseLift = raw > 0 ? 0.0 : 3.2;
      final y = (h - 5.0 - baseLift - norm * (h - 14.0) + wave).clamp(
        3.5,
        h - 2.5,
      );
      pts.add(Offset(x, y));
    }
    if (style == SkinWave.bars) {
      _bars(canvas, size, pts);
      return;
    }
    if (style == SkinWave.scope) {
      _scope(canvas, size, pts);
      return;
    }
    if (style == SkinWave.draft) {
      _draft(canvas, size, pts);
      return;
    }
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      final p0 = pts[i - 1];
      final p1 = pts[i];
      final cx = (p0.dx + p1.dx) * 0.5;
      path.cubicTo(cx, p0.dy, cx, p1.dy, p1.dx, p1.dy);
    }
    final fillPath = Path.from(path)
      ..lineTo(pts.last.dx, h + 2)
      ..lineTo(pts.first.dx, h + 2)
      ..close();
    final fillShader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: <Color>[
        color.withValues(alpha: liveSpeed > 0 ? 0.36 : 0.16),
        color.withValues(alpha: liveSpeed > 0 ? 0.10 : 0.04),
        color.withValues(alpha: 0.0),
      ],
      stops: const <double>[0.0, 0.62, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(fillPath, Paint()..shader = fillShader);
    if (style == SkinWave.engrave) {
      _hatch(canvas, size, fillPath, path);
    } else if (style == SkinWave.neon) {
      canvas.drawPath(
        path,
        Paint()
          ..color = color.withValues(alpha: liveSpeed > 0 ? 0.28 : 0.14)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.5,
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: liveSpeed > 0 ? 0.95 : 0.48)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final tipA = pts[pts.length - 2];
    final tipB = pts.last;
    final tipY = tipA.dy + (tipB.dy - tipA.dy) * subFrac;
    final tipCenter = Offset(w - 7.0, tipY.clamp(5.0, h - 5.0));
    final pulse = 0.5 + 0.5 * math.sin(phase * math.pi * 4.0);
    if (liveSpeed > 0) {
      canvas.drawCircle(
        tipCenter,
        5.0 + 3.0 * pulse,
        Paint()..color = color.withValues(alpha: 0.24 * (1.0 - pulse * 0.4)),
      );
      canvas.drawCircle(tipCenter, 3.1, Paint()..color = color);
      canvas.drawCircle(tipCenter, 1.4, Paint()..color = _cWht);
    }
  }

  void _bars(Canvas canvas, Size size, List<Offset> pts) {
    final h = size.height;
    final bw = math.max(2.0, size.width / (pts.length - 2) * 0.62);
    final p = Paint()
      ..color = color.withValues(alpha: liveSpeed > 0 ? 0.88 : 0.45);
    for (final pt in pts) {
      canvas.drawRect(
        Rect.fromLTRB(pt.dx - bw / 2, pt.dy, pt.dx + bw / 2, h),
        p,
      );
    }
  }

  void _scope(Canvas canvas, Size size, List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path
        ..lineTo(pts[i].dx, pts[i - 1].dy)
        ..lineTo(pts[i].dx, pts[i].dy);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color.withValues(alpha: liveSpeed > 0 ? 1 : 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter,
    );
    if (liveSpeed > 0) {
      final tip = pts.last;
      canvas.drawRect(
        Rect.fromCenter(
          center: Offset(size.width - 6, tip.dy.clamp(4.0, size.height - 4)),
          width: 5,
          height: 5,
        ),
        Paint()..color = color,
      );
    }
  }

  void _draft(Canvas canvas, Size size, List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    final stroke = Paint()
      ..color = color.withValues(alpha: liveSpeed > 0 ? 0.95 : 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    canvas.drawPath(path, stroke);
    final tick = Paint()
      ..color = color.withValues(alpha: liveSpeed > 0 ? 0.85 : 0.4)
      ..strokeWidth = 1;
    for (var i = 1; i < pts.length - 1; i += 2) {
      final p = pts[i];
      canvas.drawLine(Offset(p.dx - 2.5, p.dy), Offset(p.dx + 2.5, p.dy), tick);
      canvas.drawLine(Offset(p.dx, p.dy - 2.5), Offset(p.dx, p.dy + 2.5), tick);
    }
  }

  void _hatch(Canvas canvas, Size size, Path fill, Path line) {
    canvas.save();
    canvas.clipPath(fill);
    final hp = Paint()
      ..color = color.withValues(alpha: 0.26)
      ..strokeWidth = 0.8;
    for (var x = -size.height; x < size.width; x += 5) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), hp);
    }
    canvas.restore();
    canvas.drawPath(
      line.shift(const Offset(0, 2.6)),
      Paint()
        ..color = color.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.7,
    );
  }

  @override
  bool shouldRepaint(covariant _SmoothWavePainter old) =>
      old.style != style ||
      old.bg != bg ||
      old.grid != grid ||
      old.running != running ||
      old.liveSpeed != liveSpeed ||
      old.lastPushMs != lastPushMs ||
      !identical(old.phaseListenable, phaseListenable) ||
      old.color != color;
}

class _SlidingModeSwitch extends StatelessWidget {
  const _SlidingModeSwitch({required this.mode, required this.onSelect});
  final FallbackMode mode;
  final ValueChanged<FallbackMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final dk = context.colorScheme.brightness == Brightness.dark;
    final fg = context.colorScheme.onSurface;
    final skin = _sk;
    const segments = <(FallbackMode, Glyph, String)>[
      (FallbackMode.proxy, AppGlyphs.split, '代理分流'),
      (FallbackMode.overseas, AppGlyphs.language, '海外代理'),
      (FallbackMode.direct, AppGlyphs.verified, '全局直连'),
    ];
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: _skBg(context, SurfaceLevel.inset),
        shape: _skShape(
          20,
          role: SkinRole.input,
          border: skin.isDefault
              ? fg.withValues(alpha: dk ? 0.08 : 0.06)
              : _skLine(SkinRole.input),
        ),
      ),
      child: SizedBox(
        height: 50,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: LayoutBuilder(
            builder: (ctx, box) {
              const gap = 4.0;
              final segW = (box.maxWidth - gap * 2) / 3;
              return Stack(
                children: <Widget>[
                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: mode.index.toDouble()),
                    duration: skin.ms(280),
                    curve: skin.isDefault ? Curves.easeOutCubic : skin.curve,
                    builder: (ctx, t, _) {
                      return Positioned(
                        left: t * (segW + gap),
                        top: 0,
                        bottom: 0,
                        width: segW,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            gradient: _gPri,
                            shape: _skShape(16, role: SkinRole.solid),
                            shadows: skin.isDefault
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: _cB.withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : _skSolidShadow(_cB),
                          ),
                        ),
                      );
                    },
                  ),
                  Row(
                    spacing: gap,
                    children: <Widget>[
                      for (final (m, glyph, label) in segments)
                        Expanded(
                          child: GestureDetector(
                            behavior: _hOp,
                            onTap: () {
                              if (mode != m) {
                                HapticFeedback.selectionClick();
                                onSelect(m);
                              }
                            },
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 5,
                                    children: <Widget>[
                                      GlyphIcon(
                                        glyph,
                                        size: 16,
                                        color: mode == m
                                            ? _cWht
                                            : fg.withValues(alpha: 0.78),
                                        fill:
                                            mode == m &&
                                                m == FallbackMode.direct
                                            ? 1
                                            : 0,
                                      ),
                                      Text(
                                        label,
                                        style: AppTextStyle.caption1
                                            .of(context, emphasized: true)
                                            .copyWith(
                                              color: mode == m
                                                  ? _cWht
                                                  : fg.withValues(alpha: 0.82),
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

typedef _DockSpec = ({Glyph glyph, String mobileLabel, String desktopLabel});
const List<_DockSpec> _kDockSpecs = <_DockSpec>[
  (glyph: _bcIslandGlyph, mobileLabel: '概览', desktopLabel: 'BlueClash'),
  (glyph: AppGlyphs.profiles, mobileLabel: '订阅', desktopLabel: '订阅管理'),
  (glyph: AppGlyphs.proxies, mobileLabel: '白名单', desktopLabel: '国家白名单'),
  (glyph: AppGlyphs.sparkle, mobileLabel: 'AI分流', desktopLabel: 'AI 厂商'),
  (glyph: AppGlyphs.language, mobileLabel: '浏览器', desktopLabel: '浏览器'),
  (glyph: AppGlyphs.appsList, mobileLabel: '应用', desktopLabel: '活跃应用'),
  (glyph: AppGlyphs.block, mobileLabel: '黑名单', desktopLabel: '全局黑名单'),
  (glyph: AppGlyphs.settings, mobileLabel: '设置', desktopLabel: '系统设置'),
];

class _AdaptiveGlassDock extends StatelessWidget {
  const _AdaptiveGlassDock({
    required this.selectedIndex,
    required this.onSelected,
    required this.isDesktop,
  });
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool isDesktop;
  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    final dk = cs.brightness == Brightness.dark;
    final dockH = isDesktop ? 64.0 : 62.0;
    final skinCard = _skSurf?.card;
    final trackBg = skinCard != null
        ? Color.alphaBlend(
            skinCard,
            dk ? const Color(0xEC161D2B) : const Color(0xE0F8FAFC),
          )
        : (dk ? const Color(0xF2151C2B) : const Color(0xF7F8FAFC));
    final rimCol = cs.onSurface.withValues(alpha: dk ? 0.13 : 0.09);
    final dockBody = RepaintBoundary(
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: trackBg,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: rimCol, width: 1.0),
          ),
          shadows: _e2Shadows(context),
        ),
        child: SizedBox(
          height: dockH,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 5),
            child: LayoutBuilder(
              builder: (ctx, box) {
                final count = _kDockSpecs.length;
                final slotW = box.maxWidth / count;
                return Stack(
                  children: <Widget>[
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: selectedIndex.toDouble()),
                      duration: const Duration(milliseconds: 340),
                      curve: const Cubic(0.20, 1.10, 0.32, 1.0),
                      builder: (ctx, pos, _) {
                        final dist = (pos - selectedIndex).abs().clamp(
                          0.0,
                          1.0,
                        );
                        final extraW = slotW * 0.22 * dist;
                        final rawLeft = pos * slotW - extraW * 0.5;
                        final pillW = slotW + extraW;
                        final clampedLeft = rawLeft.clamp(
                          0.0,
                          math.max(0.0, box.maxWidth - pillW),
                        );
                        return Positioned(
                          left: clampedLeft.toDouble(),
                          top: 0,
                          bottom: 0,
                          width: pillW,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: dk
                                    ? <Color>[
                                        _cD.withValues(alpha: 0.24),
                                        _cB.withValues(alpha: 0.32),
                                      ]
                                    : <Color>[
                                        _cD.withValues(alpha: 0.16),
                                        _cB.withValues(alpha: 0.20),
                                      ],
                              ),
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(19),
                                side: BorderSide(
                                  color: (dk ? _cD : _cB).withValues(
                                    alpha: dk ? 0.38 : 0.28,
                                  ),
                                  width: 1.0,
                                ),
                              ),
                              shadows: <BoxShadow>[
                                BoxShadow(
                                  color: _cB.withValues(
                                    alpha: dk ? 0.22 : 0.12,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                          ),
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
                              final activeFg = dk ? _cWht : _cB;
                              final idleFg = cs.onSurfaceVariant.withValues(
                                alpha: dk ? 0.82 : 0.78,
                              );
                              final lbl = isDesktop
                                  ? spec.desktopLabel
                                  : spec.mobileLabel;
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
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 2,
                                      ),
                                      child: Column(
                                        mainAxisAlignment: _mC,
                                        spacing: 3,
                                        children: <Widget>[
                                          AnimatedScale(
                                            scale: sel ? 1.10 : 1.0,
                                            duration: const Duration(
                                              milliseconds: 220,
                                            ),
                                            curve: Curves.easeOutBack,
                                            child: AnimatedSlide(
                                              offset: sel
                                                  ? const Offset(0, -0.05)
                                                  : Offset.zero,
                                              duration: const Duration(
                                                milliseconds: 220,
                                              ),
                                              curve: Curves.easeOutCubic,
                                              child: i == 7
                                                  ? ListenableBuilder(
                                                      listenable:
                                                          BlueUpdater.instance,
                                                      builder: (_, _) => Stack(
                                                        clipBehavior: Clip.none,
                                                        children: <Widget>[
                                                          GlyphIcon(
                                                            spec.glyph,
                                                            size: isDesktop
                                                                ? 19.5
                                                                : 17.5,
                                                            color: sel
                                                                ? (dk
                                                                      ? _cD
                                                                      : _cB)
                                                                : idleFg,
                                                            fill: sel ? 1 : 0,
                                                          ),
                                                          if (BlueUpdater
                                                              .instance
                                                              .hasUpdate)
                                                            Positioned(
                                                              right: -3,
                                                              top: -2,
                                                              child: SizedBox.square(
                                                                dimension: 7,
                                                                child: DecoratedBox(
                                                                  decoration: ShapeDecoration(
                                                                    color:
                                                                        BlueUpdater.instance.phase ==
                                                                            BlueUpdatePhase.ready
                                                                        ? _cP
                                                                        : _cR,
                                                                    shape:
                                                                        const CircleBorder(),
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                    )
                                                  : GlyphIcon(
                                                      spec.glyph,
                                                      size: isDesktop
                                                          ? 19.5
                                                          : 17.5,
                                                      color: sel
                                                          ? (dk ? _cD : _cB)
                                                          : idleFg,
                                                      fill: sel ? 1 : 0,
                                                    ),
                                            ),
                                          ),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              lbl,
                                              maxLines: 1,
                                              style: AppTextStyle.caption2
                                                  .of(context, emphasized: sel)
                                                  .copyWith(
                                                    color: sel
                                                        ? activeFg
                                                        : idleFg,
                                                  ),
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
          child: dockBody,
        ),
      );
    }
    return dockBody;
  }
}

class SimpleWorkbenchView extends ConsumerStatefulWidget {
  const SimpleWorkbenchView({super.key});
  @override
  ConsumerState<SimpleWorkbenchView> createState() => _SimpleWorkbenchState();
}

class _SimpleWorkbenchState extends ConsumerState<SimpleWorkbenchView> {
  final _cSearchCtrl = TextEditingController();
  final _cSearchFocus = FocusNode();
  final _bAddCtrl = TextEditingController();
  final _bAddFocus = FocusNode();
  final _aSearchCtrl = TextEditingController();
  final _aSearchFocus = FocusNode();
  final _pkSearchCtrl = TextEditingController();
  final _pkSearchFocus = FocusNode();
  final _subNameCtrl = TextEditingController();
  final _subNameFocus = FocusNode();
  final _subUrlCtrl = TextEditingController();
  final _subUrlFocus = FocusNode();
  final _subAgeCtrl = TextEditingController();
  final _subAgeFocus = FocusNode();
  final _subIntCtrl = TextEditingController();
  final _subIntFocus = FocusNode();
  final _subYamlCtrl = TextEditingController();
  final _subYamlFocus = FocusNode();
  bool _subOpen = false;
  int _subId = 0;
  String _subTab = 'edit';
  bool _subAuto = true;
  String _subExt = 'standard';
  bool _subShowQr = false;
  bool _subSaving = false;
  bool _subConfirmDel = false;
  bool _subYamlDirty = false;
  bool _subYamlTrunc = false;
  String _subErr = '';
  bool _syncingAll = false;
  String _startStage = '';
  bool _rcptVis = false;
  String _rcptKind = 'info';
  String _rcptTitle = '';
  String _rcptDetail = '';
  int _rcptRetryId = 0;
  bool _toastVis = false;
  String _toastMsg = '';
  String _toastKind = 'info';
  Timer? _toastTimer;
  Timer? _toastClearTimer;
  Timer? _autoUpdTimer;
  bool _prevRunForUpd = false;
  final List<Widget?> _tabSlots = List<Widget?>.filled(8, null);
  final List<int> _tabEpochs = List<int>.filled(8, -1);
  int _uiEpoch = 0;
  String _tabCacheSig = '';
  bool _collapseHybrid = false;
  bool _collapseSingleSubs = false;
  final Set<int> _expandedSubIds = <int>{};
  bool _prioAddOpen = false;
  String _prioEditRc = '';
  int _bindPopSubId = 0;
  String _prevSubSig = '';
  Set<int> _prevSubIds = <int>{};
  Ref get _gRef => ref.read(guardianProvider.notifier).gRef;
  int _bTab = 0;
  int _prevTab = 0;
  bool _busy = false;
  bool _cShowAll = false;
  String _cQ = '';
  String _addRouteFor = '';
  final Set<String> _foldedV = <String>{};
  bool _bAddOpen = false;
  String _bIn = '';
  String _newBrowserExit = 'SG';
  String _appTab = 'all';
  String _appQ = '';
  bool _pkOpen = false;
  bool _pkSaving = false;
  String _pkKind = 'country';
  String _pkCountry = 'PH';
  String _pkVendorId = 'google';
  String _pkStatus = 'all';
  bool _pkShowSys = false;
  String _pkQ = '';
  Set<String> _pkSelected = <String>{};
  final _blSearchCtrl = TextEditingController();
  final _blSearchFocus = FocusNode();
  final _blTargetsCtrl = TextEditingController();
  final _blTargetsFocus = FocusNode();
  final _blNoteCtrl = TextEditingController();
  final _blNoteFocus = FocusNode();
  Timer? _blPollTimer;
  bool _blCollapseRules = false;
  bool _blCollapseLive = false;
  String _blFilter = 'all';
  String _blQ = '';
  final Set<String> _blExpandedIds = <String>{};
  bool _blAddOpen = false;
  bool _blMatchSub = true;
  int _blNewUpKbps = 0;
  int _blNewDnKbps = 0;
  String _blAddErr = '';
  bool _impOpen = false,
      _impBusy = false,
      _delSubBusy = false,
      _bakBusy = false,
      _connPaused = false,
      _hkRecHadOld = false;
  String _impErr = '',
      _delSubLbl = '',
      _setSect = 'sys',
      _connQ = '',
      _logQ = '',
      _hkRecTitle = '';
  int _delSubId = 0;
  List<BridgeConn> _liveConns = const <BridgeConn>[];
  HotAction? _hkRecAct;
  Set<KeyboardModifier> _hkRecMods = const <KeyboardModifier>{};
  int? _hkRecKey;
  final _impUrlCtrl = TextEditingController(), _impUrlFocus = FocusNode();
  final _impNameCtrl = TextEditingController(), _impNameFocus = FocusNode();
  final _impAgeCtrl = TextEditingController(), _impAgeFocus = FocusNode();
  final _connSearchCtrl = TextEditingController(),
      _connSearchFocus = FocusNode();
  final _logSearchCtrl = TextEditingController(), _logSearchFocus = FocusNode();
  String _appSortBy = 'traffic';
  bool _appSortAsc = false;
  String _blCountryFilter = 'ALL';
  String _blSortBy = 'traffic';
  bool _blSortAsc = false;
  bool _wizAutoChecked = false, _wizOpen = false, _wizBusy = false;
  String _wizMode = 'url', _wizErr = '', _wizStage = '';
  final _wizUrlCtrl = TextEditingController(), _wizUrlFocus = FocusNode();
  final _wizNameCtrl = TextEditingController(), _wizNameFocus = FocusNode();
  bool _qrOpen = false, _qrBusy = false;
  String _qrMode = 'generate', _qrGran = 'slim', _qrSlimStr = '', _qrErr = '';
  List<String> _qrSlices = const <String>[];
  int _qrSliceIdx = 0, _qrGotSlices = 0, _qrTotSlices = 0;
  final Map<int, String> _qrSliceBuf = <int, String>{};
  QrDecodedSummary? _qrParsed;
  Timer? _qrTimer;
  String _wakeQ = '';
  final _wakeSearchCtrl = TextEditingController(),
      _wakeSearchFocus = FocusNode();
  bool _stExpanded = false,
      _stYamlOpen = false,
      _stSuggestOverseas = false,
      _splitTargetsBusy = false;
  String _stErr = '';
  List<SplitLaunchTarget> _splitTargets = const <SplitLaunchTarget>[];
  final _stYamlCtrl = TextEditingController(), _stYamlFocus = FocusNode();
  final _stCidrCtrl = TextEditingController(), _stCidrFocus = FocusNode();
  final _stDomainCtrl = TextEditingController(), _stDomainFocus = FocusNode();
  final _stDnsCtrl = TextEditingController(), _stDnsFocus = FocusNode();
  void _openFirstSubWizard() {
    _wizUrlCtrl.clear();
    _wizNameCtrl.clear();
    _upd(() {
      _wizMode = 'url';
      _wizErr = '';
      _wizStage = '';
      _wizBusy = false;
      _wizOpen = true;
    });
  }

  Future<void> _openQrModal(String mode) async {
    _qrTimer?.cancel();
    _qrSliceBuf.clear();
    if (mode == 'generate') {
      _upd(() {
        _qrMode = 'generate';
        _qrGran = 'slim';
        _qrSliceIdx = 0;
        _qrErr = '';
        _qrBusy = true;
        _qrOpen = true;
        _qrSlimStr = '';
        _qrSlices = const <String>[];
      });
      final bundle = await _FB.buildQrBackupBundle(_gRef);
      if (!mounted || !_qrOpen) return;
      final slimFits = _FB.qrFits(bundle.slimPayload);
      _upd(() {
        _qrSlimStr = bundle.slimPayload;
        _qrSlices = bundle.slices;
        _qrSliceIdx = 0;
        _qrBusy = false;
        if (!slimFits && bundle.slices.isNotEmpty) _qrGran = 'sliced';
      });
      if (!slimFits) {
        _showBottomToast('配置较大，单张二维码放不下，已切换为分片轮播', 'info');
      }
      _qrTimer?.cancel();
      _qrTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
        if (!mounted ||
            !_qrOpen ||
            _qrMode != 'generate' ||
            _qrGran != 'sliced' ||
            _qrSlices.length <= 1) {
          return;
        }
        _upd(() => _qrSliceIdx = (_qrSliceIdx + 1) % _qrSlices.length);
      });
    } else {
      _upd(() {
        _qrMode = 'scan';
        _qrParsed = null;
        _qrGotSlices = 0;
        _qrTotSlices = 0;
        _qrErr = '';
        _qrBusy = false;
        _qrOpen = true;
      });
    }
  }

  void _closeQrModal() {
    _qrTimer?.cancel();
    _upd(() => _qrOpen = false);
  }

  void _onExternalQrPayload(String payload) {
    if (!mounted || payload.isEmpty) return;
    _qrTimer?.cancel();
    _qrSliceBuf.clear();
    final res = _FB.parseQrBackupChunk(payload, _qrSliceBuf);
    _upd(() {
      _qrMode = 'scan';
      _qrOpen = true;
      _qrParsed = res.summary;
      _qrGotSlices = res.gotSlices;
      _qrTotSlices = res.totalSlices;
      _qrErr = res.error;
    });
  }

  void _openImportModal() {
    _impUrlCtrl.clear();
    _impNameCtrl.clear();
    _impAgeCtrl.clear();
    _upd(() {
      _impErr = '';
      _impBusy = false;
      _impOpen = true;
    });
  }

  void _askDeleteSub(int id, String lbl) {
    HapticFeedback.lightImpact();
    _upd(() {
      _delSubId = id;
      _delSubLbl = lbl;
      _delSubBusy = false;
    });
  }

  Future<void> _refreshConnsSnapshot() async {
    final ls = await _FB.fetchConns(_gRef);
    if (!mounted) return;
    final sorted = List<BridgeConn>.from(ls)
      ..sort((a, b) => (b.up + b.down).compareTo(a.up + a.down));
    _upd(() => _liveConns = sorted);
  }

  Set<KeyboardModifier> _heldHkModifiers({PhysicalKeyboardKey? except}) {
    final pressed = HardwareKeyboard.instance.physicalKeysPressed;
    return <KeyboardModifier>{
      for (final m in KeyboardModifier.values)
        if (m.physicalKeys.any(pressed.contains) &&
            !m.physicalKeys.contains(except))
          m,
    };
  }

  bool _onHkKeyEvent(KeyEvent event) {
    if (_hkRecAct == null) return false;
    final pk = event.physicalKey;
    if (isModifierKey(pk)) {
      if (event is KeyDownEvent || (event is KeyUpEvent && _hkRecKey == null))
        _upd(() {
          _hkRecKey = null;
          _hkRecMods = _heldHkModifiers();
        });
      return true;
    }
    if (event is KeyUpEvent) return true;
    final mods = _heldHkModifiers(except: pk);
    if (pk == PhysicalKeyboardKey.escape && mods.isEmpty) {
      _closeHkRecorder();
      return true;
    }
    _upd(() {
      _hkRecMods = mods;
      _hkRecKey = pk.usbHidUsage;
    });
    return true;
  }

  void _openHkRecorder(
    HotAction act,
    String title,
    Set<KeyboardModifier> initMods,
    int? initKey,
  ) {
    HardwareKeyboard.instance.removeHandler(_onHkKeyEvent);
    HardwareKeyboard.instance.addHandler(_onHkKeyEvent);
    _FB.setHotKeyRecMode(ref, true);
    _upd(() {
      _hkRecAct = act;
      _hkRecTitle = title;
      _hkRecMods = Set<KeyboardModifier>.from(initMods);
      _hkRecKey = initKey;
      _hkRecHadOld = initKey != null;
    });
  }

  void _closeHkRecorder() {
    HardwareKeyboard.instance.removeHandler(_onHkKeyEvent);
    _FB.setHotKeyRecMode(ref, false);
    if (mounted)
      _upd(() {
        _hkRecAct = null;
        _hkRecKey = null;
        _hkRecMods = const <KeyboardModifier>{};
      });
  }

  @override
  void initState() {
    super.initState();
    BlueSkinController.instance.setWindowTitle(_kTabTitles[_bTab]);
    _FB.onBottomToast = _showBottomToast;
    _FB.onExternalQrBackup = _onExternalQrPayload;
    if (_FB.pendingExternalQr.isNotEmpty) {
      final p = _FB.pendingExternalQr;
      _FB.pendingExternalQr = '';
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _onExternalQrPayload(p),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (!Platform.isAndroid && !Platform.isIOS) {
          unawaited(_refreshSplitTargets());
        }
        _autoUpdTimer?.cancel();
        _autoUpdTimer = Timer(const Duration(seconds: 3), () {
          if (!mounted) return;
          unawaited(
            BlueUpdater.instance.maybeAutoCheck(
              enabled: _FB.isAutoCheckUpdate(ref),
            ),
          );
        });
        _blPollTimer = Timer.periodic(const Duration(milliseconds: 1600), (_) {
          if (!mounted) return;
          if (_bTab == 6 && !_blAddOpen) {
            unawaited(
              _FB.refreshLiveHostsAndBlStats(_gRef).then((_) {
                if (mounted && _bTab == 6) _upd(() {});
              }),
            );
          } else if (_bTab == 7 &&
              _setSect == 'conns' &&
              !_connPaused &&
              _hkRecAct == null) {
            unawaited(_refreshConnsSnapshot());
          }
        });
      }
    });
  }

  void _upd(VoidCallback fn) {
    if (mounted) {
      setState(() {
        _uiEpoch++;
        fn();
      });
    }
  }

  void _showBottomToast(String msg, [String kind = 'info']) {
    final cln = msg
        .replaceFirst(RegExp(r'^[^\u4e00-\u9fffA-Za-z0-9「]+'), '')
        .trim();
    if (cln.isEmpty || !mounted) return;
    _toastTimer?.cancel();
    _toastClearTimer?.cancel();
    setState(() {
      _toastMsg = cln;
      _toastKind = kind;
      _toastVis = true;
    });
    _toastTimer = Timer(const Duration(milliseconds: 2800), () {
      if (!mounted) return;
      setState(() => _toastVis = false);
      _toastClearTimer?.cancel();
      _toastClearTimer = Timer(const Duration(milliseconds: 240), () {
        if (mounted && !_toastVis) setState(() => _toastMsg = '');
      });
    });
  }

  @override
  void dispose() {
    if (_FB.onBottomToast == _showBottomToast) {
      _FB.onBottomToast = null;
    }
    if (_FB.onExternalQrBackup == _onExternalQrPayload) {
      _FB.onExternalQrBackup = null;
    }
    _qrTimer?.cancel();
    _toastTimer?.cancel();
    _toastClearTimer?.cancel();
    _autoUpdTimer?.cancel();
    _blPollTimer?.cancel();
    HardwareKeyboard.instance.removeHandler(_onHkKeyEvent);
    _cSearchCtrl.dispose();
    _bAddCtrl.dispose();
    _aSearchCtrl.dispose();
    _pkSearchCtrl.dispose();
    _subNameCtrl.dispose();
    _subUrlCtrl.dispose();
    _subAgeCtrl.dispose();
    _subIntCtrl.dispose();
    _subYamlCtrl.dispose();
    _blSearchCtrl.dispose();
    _blTargetsCtrl.dispose();
    _blNoteCtrl.dispose();
    _impUrlCtrl.dispose();
    _impNameCtrl.dispose();
    _impAgeCtrl.dispose();
    _connSearchCtrl.dispose();
    _logSearchCtrl.dispose();
    _wizUrlCtrl.dispose();
    _wizNameCtrl.dispose();
    _wakeSearchCtrl.dispose();
    _stYamlCtrl.dispose();
    _stCidrCtrl.dispose();
    _stDomainCtrl.dispose();
    _stDnsCtrl.dispose();
    _cSearchFocus.dispose();
    _bAddFocus.dispose();
    _aSearchFocus.dispose();
    _pkSearchFocus.dispose();
    _subNameFocus.dispose();
    _subUrlFocus.dispose();
    _subAgeFocus.dispose();
    _subIntFocus.dispose();
    _subYamlFocus.dispose();
    _blSearchFocus.dispose();
    _blTargetsFocus.dispose();
    _blNoteFocus.dispose();
    _impUrlFocus.dispose();
    _impNameFocus.dispose();
    _impAgeFocus.dispose();
    _connSearchFocus.dispose();
    _logSearchFocus.dispose();
    _wizUrlFocus.dispose();
    _wizNameFocus.dispose();
    _wakeSearchFocus.dispose();
    _stYamlFocus.dispose();
    _stCidrFocus.dispose();
    _stDomainFocus.dispose();
    _stDnsFocus.dispose();
    super.dispose();
  }

  void _setRcpt(String kind, String title, String detail, [int retryId = 0]) {
    if (retryId > 0 || kind == 'error') {
      _upd(() {
        _rcptVis = true;
        _rcptKind = kind;
        _rcptTitle = title;
        _rcptDetail = detail;
        _rcptRetryId = retryId;
      });
    } else {
      _upd(() => _rcptVis = false);
      _showBottomToast(title, kind);
    }
  }

  Future<void> _toggleRun(bool run) async {
    if (_busy) return;
    if (run) {
      setState(() {
        _busy = true;
        _startStage = '停止中...';
      });
      try {
        await ref
            .read(guardianProvider.notifier)
            .togRun(true)
            .timeout(const Duration(seconds: 6), onTimeout: () {});
        if (mounted && _FB.isRunning(_gRef)) {
          _showBottomToast('停止超时，代理仍在运行，请稍后重试', 'warn');
        } else {
          _showBottomToast('代理已停止', 'info');
        }
      } finally {
        if (mounted) {
          setState(() {
            _busy = false;
            _startStage = '';
          });
        }
      }
      return;
    }
    if (!_FB.hasStartableNodes) {
      _busy = true;
      try {
        await _FB.refreshAllSubDiskStats(_gRef);
        await _FB.syncProfileNodesFromDisk(_gRef, force: true);
      } finally {
        _busy = false;
      }
      if (!mounted) return;
    }
    if (!_FB.hasStartableNodes) {
      _showBottomToast('请先导入或启用订阅', 'warn');
      _selectTab(1);
      return;
    }
    setState(() {
      _busy = true;
      _startStage = '启动核心...';
    });
    try {
      await ref
          .read(guardianProvider.notifier)
          .togRun(false)
          .timeout(const Duration(seconds: 8));
      if (mounted) {
        _upd(() => _rcptVis = false);
        _showBottomToast(
          _FB.cfgProxyNodes.isNotEmpty
              ? '已启动代理 · ${_FB.cfgProxyNodes.length} 节点就绪'
              : '已启动代理 · 正在同步订阅组件节点',
          'success',
        );
        Future<void>.delayed(const Duration(milliseconds: 550), () {
          if (mounted && _FB.isRunning(_gRef)) {
            unawaited(ref.read(guardianProvider.notifier).chkNow());
          }
        });
      }
    } catch (e) {
      _setRcpt('error', '启动异常', '$e');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _startStage = '';
        });
      }
    }
  }

  Future<void> _openSubModal(SubRichItem s, [String tab = 'edit']) async {
    _subNameCtrl.text = s.label;
    _subUrlCtrl.text = s.url;
    _subAgeCtrl.text = s.ageKey;
    _subIntCtrl.text = s.autoUpdateMin > 0 ? '${s.autoUpdateMin}' : '180';
    _subYamlCtrl.text = '正在读取配置...';
    _upd(() {
      _subId = s.id;
      _subTab = tab;
      _subAuto = s.autoUpdate;
      _subExt = s.extendKind;
      _subShowQr = false;
      _subSaving = false;
      _subConfirmDel = false;
      _subYamlDirty = false;
      _subYamlTrunc = false;
      _subErr = '';
      _subOpen = true;
    });
    final y = await _FB.readSubYaml(s.id);
    if (mounted && _subOpen && _subId == s.id) {
      final trunc = y.length > 120000;
      _subYamlCtrl.text = trunc ? y.substring(0, 120000) : y;
      _upd(() {
        _subYamlTrunc = trunc;
        _subYamlDirty = false;
      });
    }
  }

  Future<void> _doSyncOne(int id) async {
    _showBottomToast('正在同步订阅...', 'info');
    final ntf = ref.read(guardianProvider.notifier);
    final gRef = ntf.gRef;
    final r = await _FB.syncOneSubWithReport(gRef, id);
    await ntf.syncAndApplyNow(force: false);
    if (_FB.isRunning(gRef)) {
      unawaited(ntf.chkNow());
    }
    if (mounted) {
      _setRcpt(r.ok ? 'success' : 'warn', r.title, r.detail, r.retryId);
    }
  }

  Future<void> _doSyncAll() async {
    if (_syncingAll) return;
    _upd(() => _syncingAll = true);
    _showBottomToast('正在更新全部订阅...', 'info');
    final ntf = ref.read(guardianProvider.notifier);
    final gRef = ntf.gRef;
    try {
      final r = await _FB.syncAllSubsWithReport(gRef);
      await ntf.syncAndApplyNow(force: false);
      if (_FB.isRunning(gRef)) {
        unawaited(ntf.chkNow());
      }
      if (mounted) {
        _setRcpt(r.ok ? 'success' : 'warn', r.title, r.detail, r.retryId);
      }
    } finally {
      if (mounted) _upd(() => _syncingAll = false);
    }
  }

  Future<void> _doSaveSub(SubRichItem s, bool syncNow) async {
    if (_subSaving) return;
    final nm = _subNameCtrl.text.trim();
    final u = _subUrlCtrl.text.trim();
    if (nm.isEmpty) {
      _upd(() => _subErr = '名称不能为空');
      return;
    }
    if (s.typeKind == 'url') {
      final low = u.toLowerCase();
      if (u.isEmpty ||
          (!low.startsWith('http://') && !low.startsWith('https://'))) {
        _upd(() => _subErr = '请输入有效 http(s) 地址');
        return;
      }
      if (_subAuto && (int.tryParse(_subIntCtrl.text.trim()) ?? 0) <= 0) {
        _upd(() => _subErr = '间隔需大于 0 分钟');
        return;
      }
    }
    _upd(() {
      _subSaving = true;
      _subErr = '';
    });
    try {
      final iv = int.tryParse(_subIntCtrl.text.trim()) ?? 180;
      final r = await _FB.saveSubEdit(
        _gRef,
        id: s.id,
        label: nm,
        url: u,
        ageKey: _subAgeCtrl.text,
        autoUpdate: _subAuto,
        autoMin: iv,
        extendKind: _subExt,
        yamlContent: _subYamlDirty && !_subYamlTrunc ? _subYamlCtrl.text : null,
        syncNow: syncNow,
      );
      if (!r.ok && _subYamlDirty && r.retryId == 0) {
        if (mounted) _upd(() => _subErr = r.detail);
        return;
      }
      if (!mounted) return;
      final ntf = ref.read(guardianProvider.notifier);
      await ntf.syncAndApplyNow(force: false);
      if (_FB.isRunning(ntf.gRef)) {
        unawaited(ntf.chkNow());
      }
      if (mounted) {
        _upd(() => _subOpen = false);
        _setRcpt(r.ok ? 'success' : 'warn', r.title, r.detail, r.retryId);
      }
    } finally {
      if (mounted) _upd(() => _subSaving = false);
    }
  }

  bool _isDk(BuildContext c) => c.colorScheme.brightness == Brightness.dark;
  Color _fg(BuildContext c) => c.colorScheme.onSurface;
  Color _mu(BuildContext c) => c.colorScheme.onSurfaceVariant;
  Color _cardBg(BuildContext c) => _skBg(c, SurfaceLevel.card);
  Color _blockBg(BuildContext c) => _skBg(c, SurfaceLevel.block);
  Color _subBg(BuildContext c) => _skBg(c, SurfaceLevel.inset);
  ShapeDecoration _rBox(
    Color bg,
    double r, {
    Color? border,
    double borderWidth = 1.0,
    Gradient? gradient,
    List<BoxShadow>? shadows,
    SkinRole? role,
    bool pressed = false,
    bool keepRound = false,
  }) => ShapeDecoration(
    color: gradient == null ? bg : null,
    gradient: gradient,
    shape: _skShape(
      r,
      border: border,
      borderWidth: borderWidth,
      role: role,
      pressed: pressed,
      keepRound: keepRound,
    ),
    shadows: shadows,
  );
  ShapeDecoration _cardDeco(BuildContext c, {Color? border}) {
    final dk = _isDk(c);
    return _rBox(
      _cardBg(c),
      28,
      border:
          border ??
          (_sk.isDefault
              ? _fg(c).withValues(alpha: dk ? 0.08 : 0.055)
              : _skLine(SkinRole.card)),
      shadows: _e1Shadows(c),
      role: SkinRole.card,
    );
  }

  ShapeDecoration _blockDeco(BuildContext c, {Color? border, double r = 20}) {
    final dk = _isDk(c);
    return _rBox(
      _blockBg(c),
      r,
      border:
          border ??
          (_sk.isDefault
              ? _fg(c).withValues(alpha: dk ? 0.065 : 0.045)
              : _skLine(SkinRole.block)),
      role: SkinRole.block,
    );
  }

  Widget _txt(
    BuildContext c,
    String s, {
    bool b = false,
    bool cap = false,
    Color? col,
    int maxLines = 0,
  }) {
    final tStyle =
        (cap
                ? AppTextStyle.caption1.of(c, emphasized: b)
                : AppTextStyle.subheadline.of(c, emphasized: b))
            .copyWith(
              fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
            );
    final clr = col ?? (cap && !b ? _mu(c) : _fg(c));
    if (maxLines <= 0) {
      return Text(s, softWrap: true, style: tStyle.copyWith(color: clr));
    }
    return Text(
      s,
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      style: tStyle.copyWith(color: clr),
    );
  }

  Widget _badge(
    BuildContext c,
    String text,
    Color accent, {
    bool dot = false,
    Glyph? glyph,
  }) {
    final dk = _isDk(c);
    return DecoratedBox(
      decoration: _rBox(
        accent.withValues(alpha: dk ? 0.16 : 0.10),
        99,
        border: accent.withValues(alpha: dk ? 0.28 : 0.20),
      ),
      child: SizedBox(
        height: 25,
        child: Padding(
          padding: _ehv(10, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 5,
            children: <Widget>[
              if (dot)
                DecoratedBox(
                  decoration: _rBox(accent, 99),
                  child: const SizedBox.square(dimension: 6),
                ),
              if (glyph != null) GlyphIcon(glyph, size: 12.5, color: accent),
              Flexible(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _sC1(c).copyWith(color: accent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _isoTag(BuildContext c, String code, {bool selected = false}) {
    final dk = _isDk(c);
    final bg = selected
        ? _cWht.withValues(alpha: 0.22)
        : (dk ? _cD.withValues(alpha: 0.16) : _cB.withValues(alpha: 0.10));
    final fg = selected ? _cWht : (dk ? _cD : _cB);
    return DecoratedBox(
      decoration: _rBox(bg, 6),
      child: SizedBox(
        height: 18,
        child: Padding(
          padding: _ehv(5.5, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                code.toUpperCase(),
                style: _sC2(c).copyWith(color: fg, letterSpacing: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _frontRadio(BuildContext c, bool selected, VoidCallback? onTap) {
    final dk = _isDk(c);
    return ElasticPress(
      enabled: onTap != null,
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: selected ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          builder: (ctx, t, _) {
            final tc = t.clamp(0.0, 1.0);
            return DecoratedBox(
              decoration: _rBox(
                Color.lerp(_subBg(c), _cB, tc)!,
                99,
                keepRound: true,
                gradient: tc > 0.5 ? _gPri : null,
                border: tc > 0.7
                    ? null
                    : _fg(c).withValues(
                        alpha: (dk ? 0.36 : 0.28) * (1.0 - tc * 0.7),
                      ),
                borderWidth: 1.8,
                shadows: tc > 0.2
                    ? <BoxShadow>[
                        BoxShadow(
                          color: _cB.withValues(alpha: 0.30 * tc),
                          blurRadius: 8 * tc,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: SizedBox.square(
                dimension: 24,
                child: tc > 0.05
                    ? Center(
                        child: Transform.scale(
                          scale: t.clamp(0.0, 1.18),
                          child: DecoratedBox(
                            decoration: _rBox(_cWht, 99, keepRound: true),
                            child: const SizedBox.square(dimension: 9.5),
                          ),
                        ),
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _frontCheck(BuildContext c, bool checked, VoidCallback? onTap) {
    final dk = _isDk(c);
    return ElasticPress(
      enabled: onTap != null,
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: checked ? 1.0 : 0.0),
          duration: const Duration(milliseconds: 210),
          curve: Curves.easeOutBack,
          builder: (ctx, t, _) {
            final tc = t.clamp(0.0, 1.0);
            return DecoratedBox(
              decoration: _rBox(
                Color.lerp(_subBg(c), _cB, tc)!,
                8,
                gradient: tc > 0.5 ? _gPri : null,
                border: tc > 0.7
                    ? null
                    : _fg(c).withValues(
                        alpha: (dk ? 0.34 : 0.26) * (1.0 - tc * 0.7),
                      ),
                borderWidth: 1.8,
                shadows: tc > 0.2
                    ? <BoxShadow>[
                        BoxShadow(
                          color: _cB.withValues(alpha: 0.28 * tc),
                          blurRadius: 8 * tc,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: SizedBox.square(
                dimension: 24,
                child: tc > 0.05
                    ? Center(
                        child: Transform.scale(
                          scale: t.clamp(0.0, 1.16),
                          child: GlyphIcon(
                            AppGlyphs.check,
                            size: 14.5,
                            color: _cWht,
                          ),
                        ),
                      )
                    : null,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _pBtn(
    BuildContext c,
    String label,
    VoidCallback? onTap, {
    Glyph? glyph,
    bool active = false,
    Color? activeColor,
    bool solid = false,
    double height = 36,
    double? width,
    double radius = 14,
    EdgeInsets? padding,
  }) {
    final dk = _isDk(c);
    final ac = activeColor ?? _cB;
    final grad = onTap == null
        ? null
        : (solid ? (ac == _cP ? _gRun : (ac == _cB ? _gPri : null)) : null);
    final bg = solid
        ? (onTap == null ? ac.withValues(alpha: 0.45) : ac)
        : (active ? ac.withValues(alpha: dk ? 0.18 : 0.11) : _blockBg(c));
    final fg = solid
        ? _cWht
        : (active ? ac : _fg(c).withValues(alpha: onTap == null ? 0.35 : 0.90));
    final bdr = solid
        ? null
        : (active
              ? ac.withValues(alpha: 0.42)
              : (_sk.isDefault
                    ? _fg(c).withValues(alpha: dk ? 0.08 : 0.06)
                    : _skLine(SkinRole.button)));
    final plainGrad = !solid && !active ? _skBtnGrad() : null;
    final isSpin =
        glyph != null &&
        onTap == null &&
        (glyph == AppGlyphs.sync || glyph == AppGlyphs.refresh);
    final inner = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: _mC,
      spacing: 5,
      children: <Widget>[
        if (glyph != null)
          isSpin
              ? _SpinningGlyph(
                  glyph: glyph,
                  size: 15,
                  color: fg,
                  spinning: true,
                )
              : GlyphIcon(glyph, size: 15, color: fg),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.ellipsis,
            style: _sC1(c).copyWith(color: fg),
          ),
        ),
      ],
    );
    final box = DecoratedBox(
      decoration: _rBox(
        bg,
        radius,
        border: bdr,
        gradient: grad ?? plainGrad,
        role: solid ? SkinRole.solid : SkinRole.button,
        pressed: active && !solid,
        shadows: (solid && onTap != null) ? _skSolidShadow(ac) : null,
      ),
      child: SizedBox(
        width: width,
        height: height,
        child: Padding(
          padding: padding ?? _ehv(width != null ? 4 : 13, 0),
          child: width != null ? Center(child: inner) : inner,
        ),
      ),
    );
    return ElasticPress(
      enabled: onTap != null,
      child: GestureDetector(behavior: _hOp, onTap: onTap, child: box),
    );
  }

  Widget _iconBtn(
    BuildContext c,
    Glyph glyph,
    VoidCallback? onTap, {
    bool active = false,
    Color? activeColor,
    double size = 34,
  }) {
    final dk = _isDk(c);
    final ac = activeColor ?? _cB;
    final fg = active
        ? ac
        : _fg(c).withValues(alpha: onTap == null ? 0.35 : 0.85);
    final isChevron =
        glyph == AppGlyphs.chevronUp || glyph == AppGlyphs.chevronDown;
    final isSpin =
        (glyph == AppGlyphs.sync || glyph == AppGlyphs.refresh) &&
        (onTap == null || active);
    Widget iconChild;
    if (isChevron) {
      iconChild = AnimatedRotation(
        turns: glyph == AppGlyphs.chevronUp ? 0.5 : 0.0,
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOutCubic,
        child: GlyphIcon(AppGlyphs.chevronDown, size: 16, color: fg),
      );
    } else if (isSpin && onTap == null) {
      iconChild = _SpinningGlyph(
        glyph: glyph,
        size: 16,
        color: ac,
        spinning: true,
      );
    } else {
      iconChild = GlyphIcon(glyph, size: 16, color: fg);
    }
    return ElasticPress(
      enabled: onTap != null,
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap,
        child: DecoratedBox(
          decoration: _rBox(
            active ? ac.withValues(alpha: dk ? 0.18 : 0.10) : _blockBg(c),
            12,
            border: active
                ? ac.withValues(alpha: 0.36)
                : (_sk.isDefault
                      ? _fg(c).withValues(alpha: dk ? 0.08 : 0.06)
                      : _skLine(SkinRole.button)),
            gradient: active ? null : _skBtnGrad(),
            role: SkinRole.button,
            pressed: active,
          ),
          child: SizedBox.square(
            dimension: size,
            child: Center(child: iconChild),
          ),
        ),
      ),
    );
  }

  Widget _bentoActionTile(
    BuildContext c, {
    required Glyph glyph,
    required String label,
    required VoidCallback? onTap,
    bool active = false,
    bool solid = false,
    Color? activeColor,
    bool stacked = false,
    double height = 52,
    BorderRadius? customRadius,
  }) {
    final dk = _isDk(c);
    final ac = activeColor ?? _cB;
    final isWorking =
        onTap == null &&
        (glyph == AppGlyphs.bolt ||
            glyph == AppGlyphs.sync ||
            glyph == AppGlyphs.locate);
    final grad = onTap == null
        ? null
        : (solid ? (ac == _cP ? _gRun : (ac == _cB ? _gPri : null)) : null);
    final bg = solid
        ? (onTap == null ? ac.withValues(alpha: 0.45) : ac)
        : ((active || isWorking)
              ? ac.withValues(alpha: dk ? 0.18 : 0.11)
              : _blockBg(c));
    final fg = solid
        ? _cWht
        : ((active || isWorking)
              ? ac
              : _fg(c).withValues(alpha: onTap == null ? 0.40 : 0.88));
    final bdr = solid
        ? null
        : ((active || isWorking)
              ? ac.withValues(alpha: 0.40)
              : (_sk.isDefault
                    ? _fg(c).withValues(alpha: dk ? 0.075 : 0.055)
                    : _skLine(SkinRole.button)));
    final shape = _skShape(
      20,
      br: customRadius,
      border: bdr,
      role: solid ? SkinRole.solid : SkinRole.button,
      pressed: (active || isWorking) && !solid,
    );
    final plainGrad = !solid && !active && !isWorking ? _skBtnGrad() : null;
    final iconColor = (!solid && !active && !isWorking && ac != _cB) ? ac : fg;
    final Widget glyphWidget = isWorking
        ? _SpinningGlyph(
            glyph: AppGlyphs.sync,
            size: stacked ? 18.5 : 16.5,
            color: ac,
            spinning: true,
          )
        : GlyphIcon(
            glyph,
            size: stacked ? 19 : 17,
            color: iconColor,
            fill: (solid || active) ? 1 : 0,
          );
    return ElasticPress(
      enabled: onTap != null,
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap == null
            ? null
            : () {
                HapticFeedback.selectionClick();
                onTap();
              },
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: (grad ?? plainGrad) == null ? bg : null,
            gradient: grad ?? plainGrad,
            shape: shape,
            shadows: (solid && onTap != null) ? _skSolidShadow(ac) : null,
          ),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: _ehv(8, 4),
              child: stacked
                  ? Column(
                      mainAxisAlignment: _mC,
                      spacing: 4,
                      children: <Widget>[
                        glyphWidget,
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            label,
                            maxLines: 1,
                            style: AppTextStyle.caption2
                                .of(c, emphasized: true)
                                .copyWith(color: fg),
                          ),
                        ),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: _mC,
                      spacing: 6,
                      children: <Widget>[
                        glyphWidget,
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sC1(c).copyWith(color: fg),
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

  Widget _countryPickerTile(
    BuildContext c, {
    required String code,
    required String metaText,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final dk = _isDk(c);
    return ElasticPress(
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap,
        child: DecoratedBox(
          decoration: _rBox(
            selected ? _cB : _blockBg(c),
            18,
            gradient: selected ? _gPri : _skBtnGrad(),
            border: selected
                ? null
                : (_sk.isDefault
                      ? _fg(c).withValues(alpha: dk ? 0.08 : 0.06)
                      : _skLine(SkinRole.button)),
            role: selected ? SkinRole.solid : SkinRole.button,
            shadows: selected
                ? (_sk.isDefault
                      ? <BoxShadow>[
                          BoxShadow(
                            color: _cB.withValues(alpha: 0.24),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : _skSolidShadow(_cB))
                : null,
          ),
          child: SizedBox(
            height: 54,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Column(
                mainAxisAlignment: _mSB,
                crossAxisAlignment: _caS,
                children: <Widget>[
                  Row(
                    mainAxisAlignment: _mSB,
                    children: <Widget>[
                      _isoTag(c, code, selected: selected),
                      if (selected)
                        GlyphIcon(AppGlyphs.check, size: 13.5, color: _cWht)
                      else if (metaText.isNotEmpty)
                        Text(
                          metaText,
                          maxLines: 1,
                          style: _sC2(c, b: false).copyWith(color: _mu(c)),
                        ),
                    ],
                  ),
                  Text(
                    _cleanRegName(code),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _sC1(c).copyWith(color: selected ? _cWht : _fg(c)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sw(bool value, Color activeColor, VoidCallback onTap) =>
      GestureDetector(
        behavior: _hOp,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 44,
          height: 26,
          padding: const EdgeInsets.all(3),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          decoration: _rBox(
            value
                ? activeColor
                : const Color(0xFF94A3B8).withValues(alpha: 0.35),
            99,
          ),
          child: DecoratedBox(
            decoration: _rBox(_cWht, 99),
            child: const SizedBox.square(dimension: 20),
          ),
        ),
      );
  Widget _inp(
    BuildContext c,
    TextEditingController tc,
    FocusNode fn,
    String lbl,
    String val,
    ValueChanged<String> onChanged,
  ) {
    final baseSty = AppTextStyle.subheadline.of(c);
    return DecoratedBox(
      decoration: _rBox(
        _sk.isDefault ? _blockBg(c) : _subBg(c),
        14,
        border: _sk.isDefault
            ? _fg(c).withValues(alpha: _isDk(c) ? 0.10 : 0.07)
            : _skLine(SkinRole.input),
        role: SkinRole.input,
      ),
      child: SizedBox(
        height: 42,
        child: Padding(
          padding: _ehv(13, 0),
          child: Row(
            spacing: 8,
            children: <Widget>[
              Expanded(
                key: ValueKey<Object>(tc),
                child: TextField(
                  controller: tc,
                  focusNode: fn,
                  autocorrect: false,
                  cursorColor: _cB,
                  style: baseSty.copyWith(color: _fg(c)),
                  onChanged: onChanged,
                  decoration: InputDecoration.collapsed(
                    border: const NoInputBorder(),
                    hintText: lbl,
                    hintStyle: baseSty.copyWith(color: _mu(c)),
                  ),
                ),
              ),
              if (val.isNotEmpty)
                GestureDetector(
                  behavior: _hOp,
                  onTap: () {
                    tc.clear();
                    onChanged('');
                  },
                  child: Padding(
                    padding: _ehv(4, 4),
                    child: GlyphIcon(AppGlyphs.close, size: 15, color: _mu(c)),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _menuRegLbl(GuardianState st, String code) {
    if (code == 'FOLLOW') return '默认出口';
    if (code == 'DIRECT') return '直连';
    final h = st.regs.where((r) => r.code == code).firstOrNull;
    if (h != null) {
      return '${code.toUpperCase()} · ${_cleanRegName(code)} (${h.nodes.length}${h.bestMs > 0 ? " · ${h.bestMs}ms" : ""})';
    }
    return '${code.toUpperCase()} · ${_cleanRegName(code)}';
  }

  Widget _exPill(
    BuildContext c,
    GuardianState st,
    String currentCode,
    List<String> codes,
    ValueChanged<String> onPick, {
    bool active = false,
    Color? activeColor,
  }) => PopupAnchor(
    targetBuilder: (open) => _pBtn(
      c,
      currentCode == 'DIRECT'
          ? '直连'
          : '${currentCode.toUpperCase()} · ${_cleanRegName(currentCode)}',
      open,
      glyph: AppGlyphs.caretDown,
      active: active,
      activeColor: activeColor,
      height: 36,
    ),
    popupBuilder: (_) => PopupMenu(
      items: <PopupMenuItem>[
        for (final code in codes)
          PopupMenuItem(
            glyph: code == currentCode ? AppGlyphs.check : null,
            label: _menuRegLbl(st, code),
            onPressed: () => onPick(code),
          ),
      ],
    ),
  );
  void _tapBrandIcon() {
    HapticFeedback.selectionClick();
    if (_bTab != 0) _selectTab(0);
  }

  List<VendorSpec> _aiVendors(GuardianState st) =>
      st.vendors.where((v) => !_isCust(v)).toList();
  ({String kind, String ownerId, String label}) _appStatus(
    GuardianState st,
    CatalogApp a,
  ) {
    for (final w in st.appRules) {
      if (_FB.matchSpecFields(
            rulePkg: w.pkg,
            ruleExe: w.exe,
            ruleDir: w.dir,
            proc: a.exe,
            path: a.path,
            pkg: a.pkg,
          ) ||
          (a.pkg.isNotEmpty && w.pkg.toLowerCase() == a.pkg.toLowerCase()) ||
          (a.exe.isNotEmpty && w.exe.toLowerCase() == a.exe.toLowerCase()) ||
          (a.dir.isNotEmpty &&
              w.dir.isNotEmpty &&
              w.dir.toLowerCase() == a.dir.toLowerCase())) {
        if (w.exit == 'DIRECT') {
          return (kind: 'direct', ownerId: 'DIRECT', label: '直连');
        }
        return (
          kind: 'country',
          ownerId: w.exit,
          label: '${w.exit} · ${_cleanRegName(w.exit)}',
        );
      }
    }
    final b = _FB.findEnabledBrowserEnv(a.exe, a.path, a.pkg);
    if (b != null) {
      return (
        kind: 'browser',
        ownerId: b.id,
        label: '${b.name} → ${_cleanRegName(b.exit)}',
      );
    }
    for (final v in _aiVendors(st)) {
      for (final ca in v.customApps) {
        if ((a.pkg.isNotEmpty && ca.pkg.toLowerCase() == a.pkg.toLowerCase()) ||
            (a.exe.isNotEmpty && ca.exe.toLowerCase() == a.exe.toLowerCase()) ||
            (a.dir.isNotEmpty &&
                ca.dir.isNotEmpty &&
                a.dir.toLowerCase() == ca.dir.toLowerCase())) {
          return (
            kind: 'vendor_manual',
            ownerId: v.id,
            label: '${v.name} → ${_cleanRegName(v.defEx)}',
          );
        }
      }
    }
    final vb = _FB.matchVendorProcess(a.exe, a.path, a.pkg);
    if (vb != null && !_isCust(vb)) {
      return (
        kind: 'vendor_builtin',
        ownerId: vb.id,
        label: '${vb.name} → ${_cleanRegName(vb.defEx)}',
      );
    }
    return (kind: 'none', ownerId: '', label: '');
  }

  bool _isInPickerTarget(GuardianState st, CatalogApp a) {
    final s = _appStatus(st, a);
    if (_pkKind == 'country') {
      return s.kind == 'country' && s.ownerId == _pkCountry;
    }
    return (s.kind == 'vendor_manual' || s.kind == 'vendor_builtin') &&
        s.ownerId == _pkVendorId;
  }

  void _openCountryPicker(GuardianState st, String rc) {
    final regs = _cfgRegs(st);
    final code = rc.isNotEmpty ? rc : (regs.isNotEmpty ? regs.first : 'PH');
    final pre = <String>{
      for (final a in st.catalogApps)
        if (_appStatus(st, a).kind == 'country' &&
            _appStatus(st, a).ownerId == code)
          a.id,
    };
    _pkSearchCtrl.clear();
    _upd(() {
      _pkKind = 'country';
      _pkCountry = code;
      _pkStatus = 'all';
      _pkQ = '';
      _pkSelected = pre;
      _pkOpen = true;
    });
    if (st.catalogApps.isEmpty) {
      unawaited(
        ref.read(guardianProvider.notifier).refreshCatalogApps().then((_) {
          if (!mounted || !_pkOpen) return;
          final s2 = ref.read(guardianProvider);
          _upd(() {
            _pkSelected = <String>{
              for (final a in s2.catalogApps)
                if (_appStatus(s2, a).kind == 'country' &&
                    _appStatus(s2, a).ownerId == _pkCountry)
                  a.id,
            };
          });
        }),
      );
    }
  }

  void _openVendorPicker(GuardianState st, String vendorId) {
    final pre = <String>{
      for (final a in st.catalogApps)
        if ((_appStatus(st, a).kind == 'vendor_manual' ||
                _appStatus(st, a).kind == 'vendor_builtin') &&
            _appStatus(st, a).ownerId == vendorId)
          a.id,
    };
    _pkSearchCtrl.clear();
    _upd(() {
      _pkKind = 'vendor';
      _pkVendorId = vendorId;
      _pkStatus = 'all';
      _pkQ = '';
      _pkSelected = pre;
      _pkOpen = true;
    });
    if (st.catalogApps.isEmpty) {
      unawaited(
        ref.read(guardianProvider.notifier).refreshCatalogApps().then((_) {
          if (!mounted || !_pkOpen) return;
          final s2 = ref.read(guardianProvider);
          _upd(() {
            _pkSelected = <String>{
              for (final a in s2.catalogApps)
                if ((_appStatus(s2, a).kind == 'vendor_manual' ||
                        _appStatus(s2, a).kind == 'vendor_builtin') &&
                    _appStatus(s2, a).ownerId == _pkVendorId)
                  a.id,
            };
          });
        }),
      );
    }
  }

  List<String> _companionsForApp(
    GuardianState st, {
    String ruleId = '',
    String vendorId = '',
    String exe = '',
  }) {
    final out = <String>[];
    final exLow = exe.trim().toLowerCase();
    for (final cp in st.companions) {
      if (!cp.enabled) continue;
      if (ruleId.isNotEmpty && cp.ownerKind == 'app' && cp.ownerId == ruleId) {
        final nm = cp.exe.isNotEmpty
            ? cp.exe
            : cp.exePath.split(RegExp(r'[/\\]')).last;
        if (nm.isNotEmpty && !out.contains(nm)) out.add(nm);
      } else if (vendorId.isNotEmpty &&
          cp.ownerKind == 'vendor' &&
          cp.ownerId == vendorId) {
        if (exLow.isEmpty || cp.rootExe.toLowerCase() == exLow) {
          final nm = cp.exe.isNotEmpty
              ? cp.exe
              : cp.exePath.split(RegExp(r'[/\\]')).last;
          if (nm.isNotEmpty && !out.contains(nm)) out.add(nm);
        }
      }
    }
    if (exLow.isNotEmpty) {
      for (final e in _FB.liveTransientChildren.entries) {
        if (e.value.rootExe.toLowerCase() == exLow) {
          final nm = e.key.split('|').first.split(RegExp(r'[/\\]')).last;
          if (nm.isNotEmpty && !out.contains(nm)) out.add(nm);
        }
      }
    }
    return out;
  }

  int _liveDownBpsFor(
    GuardianState st, {
    String pkg = '',
    String exe = '',
    String dir = '',
  }) {
    var sum = 0;
    for (final p in st.procs) {
      if ((pkg.isNotEmpty && p.pkg.toLowerCase() == pkg.toLowerCase()) ||
          (exe.isNotEmpty && p.rawExe.toLowerCase() == exe.toLowerCase()) ||
          (dir.isNotEmpty &&
              p.path.toLowerCase().startsWith(dir.toLowerCase()))) {
        sum += p.dnR;
      }
    }
    return sum;
  }

  static const List<String> _kTabTitles = <String>[
    'BlueClash',
    '订阅管理',
    '国家白名单',
    'AI 厂商',
    '浏览器环境',
    '活跃应用',
    '全局黑名单',
    '系统设置',
  ];

  void _selectTab(int index) {
    if (index == _bTab) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (mounted) {
      setState(() {
        _prevTab = _bTab;
        _bTab = index;
        if (_addRouteFor.isNotEmpty || _bindPopSubId != 0) {
          _addRouteFor = '';
          _bindPopSubId = 0;
          _uiEpoch++;
        }
      });
    }
    if (index >= 0 && index < _kTabTitles.length) {
      BlueSkinController.instance.setWindowTitle(_kTabTitles[index]);
    }
    if (index == 6) {
      unawaited(
        _FB.refreshLiveHostsAndBlStats(_gRef).then((_) {
          if (mounted) _upd(() {});
        }),
      );
    }
  }

  Widget _hdr(
    BuildContext c,
    GuardianState st,
    bool run,
    bool tunOn,
    bool isDesktop,
    String pageTitle,
  ) {
    final dk = _isDk(c);
    Widget? trailing;
    if (_bTab == 0) {
      final ptOn = _FB.splitTunnel.enabled;
      final modeLbl = ptOn
          ? '内网穿透 · 仅白名单'
          : switch (st.fbMode) {
              FallbackMode.direct => '全局直连',
              FallbackMode.overseas => '海外代理 · ${st.reg}',
              FallbackMode.proxy => '代理分流 · ${st.reg}',
            };
      final modeCol = !run
          ? _cN
          : ptOn
          ? _cP
          : switch (st.fbMode) {
              FallbackMode.direct => _cD,
              FallbackMode.overseas => _cB,
              FallbackMode.proxy => _cP,
            };
      trailing = ElasticPress(
        child: GestureDetector(
          behavior: _hOp,
          onTap: () {
            HapticFeedback.selectionClick();
            if (ptOn) {
              _upd(() {
                _prevTab = _bTab;
                _bTab = 7;
                _setSect = 'sys';
              });
            } else {
              unawaited(ref.read(guardianProvider.notifier).cycleFbMode());
            }
          },
          child: DecoratedBox(
            decoration: _rBox(
              modeCol.withValues(alpha: dk ? 0.15 : 0.10),
              99,
              border: modeCol.withValues(alpha: dk ? 0.30 : 0.22),
            ),
            child: SizedBox(
              height: 32,
              child: Padding(
                padding: _ehv(11, 0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: <Widget>[
                    DecoratedBox(
                      decoration: _rBox(modeCol, 99),
                      child: const SizedBox.square(dimension: 6.5),
                    ),
                    Text(
                      '${!ptOn && tunOn ? "TUN · " : ""}$modeLbl',
                      style: _sC2(c).copyWith(color: modeCol),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } else if (_bTab == 1) {
      trailing = _pBtn(
        c,
        '新增订阅',
        _openImportModal,
        glyph: AppGlyphs.add,
        solid: true,
        activeColor: _cB,
        height: 36,
        padding: _ehv(14, 0),
      );
    } else if (_bTab == 2) {
      trailing = _pBtn(
        c,
        '分配应用',
        () => _openCountryPicker(st, st.reg),
        glyph: AppGlyphs.appsList,
        solid: true,
        activeColor: _cB,
        height: 35,
        padding: _ehv(13, 0),
      );
    } else if (_bTab == 3) {
      final aiV = _aiVendors(st);
      final enV = aiV.where((v) => v.enabled).length;
      trailing = _badge(c, '已启用 $enV/${aiV.length}', _cB, dot: true);
    } else if (_bTab == 4) {
      final enB = st.browserEnvs.where((b) => b.enabled).length;
      trailing = _badge(c, '已锁定 $enB 项', _cD, dot: enB > 0);
    } else if (_bTab == 5) {
      trailing = _badge(
        c,
        '活跃 ${st.procs.length}',
        st.procs.isNotEmpty ? _cP : _cN,
        dot: st.procs.isNotEmpty,
      );
    } else if (_bTab == 6) {
      trailing = _pBtn(
        c,
        '新增规则',
        _openBlAddModal,
        glyph: AppGlyphs.add,
        solid: true,
        activeColor: _cB,
        height: 36,
        padding: _ehv(14, 0),
      );
    } else if (_bTab == 7) {
      trailing = _pBtn(
        c,
        '备份码',
        () => unawaited(_openQrModal('generate')),
        glyph: AppGlyphs.qrCode,
        solid: true,
        activeColor: _cB,
        height: 36,
        padding: _ehv(14, 0),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 980),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          isDesktop ? 18 : 14,
          10,
          isDesktop ? 18 : 14,
          6,
        ),
        child: Row(
          mainAxisAlignment: _mSB,
          spacing: 8,
          children: <Widget>[
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: <Widget>[
                  ElasticPress(
                    child: GestureDetector(
                      behavior: _hOp,
                      onTap: _tapBrandIcon,
                      child: ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(
                          _sk.isDefault ? 12 : _sk.r(12),
                        ),
                        child: Image.asset(
                          'assets/images/icon.png',
                          width: 36,
                          height: 36,
                          cacheWidth: 108,
                          cacheHeight: 108,
                          fit: BoxFit.cover,
                          errorBuilder: (ctx, err, stk) => DecoratedBox(
                            decoration: _rBox(_cB, 12, gradient: _gPri),
                            child: SizedBox.square(
                              dimension: 36,
                              child: Center(
                                child: Text(
                                  'BC',
                                  style: _sC1(c).copyWith(color: _cWht),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (pageTitle == 'BlueClash')
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 7,
                        children: <Widget>[
                          if (hasSkinEmblemOrAsset(_sk.id))
                            SkinEmblem(id: _sk.id, dark: _skDk, size: 22),
                          Flexible(
                            child: Text(
                              'BlueClash',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyle.title2.of(
                                c,
                                emphasized: true,
                              ),
                            ),
                          ),
                          _badge(c, 'v${_FB.appVersion}', _cB),
                        ],
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        pageTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyle.title2.of(c, emphasized: true),
                      ),
                    ),
                  if (st.whoamiRun)
                    _badge(
                      c,
                      '校准 ${st.whoamiDone}/${st.whoamiTotal}',
                      _cD,
                      dot: true,
                    ),
                ],
              ),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _bottomToastOverlay(BuildContext c) {
    final dk = _isDk(c);
    final (accent, glyph) = switch (_toastKind) {
      'success' => (_cP, AppGlyphs.check),
      'warn' => (_cW, AppGlyphs.warning),
      'error' => (_cR, AppGlyphs.close),
      _ => (_cD, AppGlyphs.bolt),
    };
    return IgnorePointer(
      ignoring: true,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: _toastVis ? 1.0 : 0.0,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          offset: _toastVis ? Offset.zero : const Offset(0, 0.22),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: DecoratedBox(
                decoration: _rBox(
                  _skToastBg(
                    c,
                    dk ? const Color(0xF5181F2E) : const Color(0xFAFFFFFF),
                  ),
                  20,
                  role: SkinRole.card,
                  border: accent.withValues(alpha: dk ? 0.42 : 0.34),
                  borderWidth: 1.1,
                  shadows: _e2Shadows(c),
                ),
                child: Padding(
                  padding: _ehv(13, 10),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: _rBox(
                          accent.withValues(alpha: dk ? 0.22 : 0.14),
                          10,
                        ),
                        child: SizedBox.square(
                          dimension: 26,
                          child: Center(
                            child: GlyphIcon(glyph, size: 14.5, color: accent),
                          ),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          _toastMsg,
                          softWrap: true,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: _sC1(c).copyWith(color: _fg(c), height: 1.32),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildScopedTabBody(
    int tabIndex,
    bool run,
    bool isDesktop,
    bool isCompact,
    List<SubRichItem> richSubs,
  ) {
    return Consumer(
      builder: (tCtx, tRef, _) {
        switch (tabIndex) {
          case 1:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.mergeSubs,
                  s.mergedSubCnt,
                  s.totalSubCnt,
                  s.disabledSubs,
                  s.subNodeCnts,
                  s.countrySubPref,
                  s.syncing,
                  s.busy,
                  s.autoWhoami,
                  s.whoamiRun,
                  s.whoamiDone,
                  s.whoamiTotal,
                  s.whoamiCnt,
                  s.whoamiAt,
                  s.regs,
                ),
              ),
            );
            return _buildSubsPage(
              tCtx,
              tRef.read(guardianProvider),
              richSubs,
              run,
              isDesktop,
            );
          case 2:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.regs,
                  s.reg,
                  s.regLbl,
                  s.fbDir,
                  s.fbMode,
                  s.countrySubPref,
                  s.opts,
                  s.busy,
                  s.syncing,
                  s.auto,
                  s.lock,
                  s.lim,
                  s.ipOpen,
                ),
              ),
            );
            return _buildCountryPage(
              tCtx,
              tRef.read(guardianProvider),
              richSubs,
              isDesktop,
            );
          case 3:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.vendors,
                  s.companions,
                  s.expV,
                  s.regs,
                  s.reg,
                  s.fbDir,
                  s.fbMode,
                  s.drawers,
                ),
              ),
            );
            return _buildAiVendorsPage(
              tCtx,
              tRef.read(guardianProvider),
              isDesktop,
            );
          case 4:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.browserEnvs,
                  s.companions,
                  s.regs,
                  s.reg,
                  s.fbDir,
                  s.fbMode,
                ),
              ),
            );
            return _buildBrowsersPage(
              tCtx,
              tRef.read(guardianProvider),
              isDesktop,
              isCompact,
            );
          case 5:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.procs,
                  s.appRules,
                  s.apps,
                  s.catalogApps,
                  s.companions,
                  s.browserEnvs,
                  s.vendors,
                  s.expA,
                  s.regs,
                  s.reg,
                  s.fbDir,
                  s.fbMode,
                  s.autoHeal,
                  s.autoCompanion,
                  s.liveRoots,
                  s.liveChildren,
                  s.liveThreads,
                ),
              ),
            );
            return _buildActiveAppsPage(
              tCtx,
              tRef.read(guardianProvider),
              isCompact,
            );
          case 6:
            tRef.watch(
              guardianProvider.select((s) => (s.fbDir, s.fbMode, s.reg)),
            );
            return _buildBlacklistPage(
              tCtx,
              tRef.read(guardianProvider),
              isDesktop,
            );
          case 7:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  _setSect == 'wakeup' ? s.catalogApps.length : 0,
                  s.vendors,
                  s.browserEnvs,
                  s.appRules,
                  s.fbMode,
                  s.reg,
                  s.regs,
                ),
              ),
            );
            return _buildSettingsPage(
              tCtx,
              tRef,
              tRef.read(guardianProvider),
              run,
              isDesktop,
            );
          default:
            tRef.watch(
              guardianProvider.select(
                (s) => (
                  s.fbDir,
                  s.fbMode,
                  s.reg,
                  s.regLbl,
                  s.node,
                  s.ms,
                  s.meta,
                  s.regs,
                  s.busy,
                  s.syncing,
                  s.mergeSubs,
                  s.disabledSubs,
                  s.subNodeCnts,
                  s.countrySubPref,
                  s.vendors,
                  s.browserEnvs,
                  s.appRules,
                ),
              ),
            );
            final sysPx = _FB.watchSystemProxy(tRef);
            final tunOn = _FB.watchTunEnabled(tRef);
            return _buildOverviewPage(
              tCtx,
              tRef.read(guardianProvider),
              richSubs,
              run,
              sysPx,
              tunOn,
              isDesktop,
            );
        }
      },
    );
  }

  void _syncAutoUpdateOnConnect(bool run) {
    if (run && !_prevRunForUpd) {
      _prevRunForUpd = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_prevRunForUpd) return;
        _autoUpdTimer?.cancel();
        _autoUpdTimer = Timer(const Duration(seconds: 3), () {
          if (!mounted) return;
          unawaited(
            BlueUpdater.instance.maybeAutoCheck(
              enabled: _FB.isAutoCheckUpdate(ref),
              onProxyConnected: true,
            ),
          );
        });
      });
    } else if (!run && _prevRunForUpd) {
      _prevRunForUpd = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.colorScheme;
    try {
      final run = _FB.watchRunning(ref);
      final kbOpen = MediaQuery.viewInsetsOf(context).bottom > 80;
      final richSubs = _FB.watchRichProfiles(ref);
      final curSubSig = <String>[
        for (final x in richSubs) '${x.id}:${x.label}',
      ].join('|');
      final curIds = <int>{for (final x in richSubs) x.id};
      if (_prevSubSig.isNotEmpty && _prevSubSig != curSubSig) {
        final addedIds = curIds.difference(_prevSubIds);
        _prevSubSig = curSubSig;
        _prevSubIds = curIds;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          unawaited(
            ref.read(guardianProvider.notifier).syncAndApplyNow().then((_) {
              if (!mounted) return;
              if (addedIds.isNotEmpty) {
                final added = richSubs
                    .where((x) => addedIds.contains(x.id))
                    .firstOrNull;
                if (added != null) {
                  _prevTab = _bTab;
                  _bTab = 1;
                  BlueSkinController.instance.setWindowTitle(_kTabTitles[1]);
                  _showBottomToast('已导入「${added.label}」', 'success');
                }
              } else {
                _upd(() {});
              }
            }),
          );
        });
      } else if (_prevSubSig.isEmpty) {
        _prevSubSig = curSubSig;
        _prevSubIds = curIds;
      }
      final bootReady = _FB.watchBootReady(ref);
      if (bootReady && !_wizAutoChecked) {
        _wizAutoChecked = true;
        if (!_FB.firstSubWizardDone && richSubs.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !_FB.firstSubWizardDone && !_FB.hasAnyProfile(ref)) {
              _openFirstSubWizard();
            }
          });
        }
      }
      _syncAutoUpdateOnConnect(run);
      const titles = _kTabTitles;
      return Surface(
        color: SurfaceLevel.page.colorOf(cs),
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: cs.onSurface,
            decoration: TextDecoration.none,
          ),
          child: Builder(
            builder: (sCtx) {
              final skin = _sk;
              final sysBot = MediaQuery.paddingOf(sCtx).bottom;
              final wideDock = MediaQuery.sizeOf(sCtx).width - 24 >= 760;
              final bar = _skHasTaskbar(skin);
              final barTotal = _skTaskbarH(skin, wideDock) + sysBot;
              final dockTotal = bar ? barTotal : 64.0 + 10.0 + sysBot;
              final tipBottom = kbOpen ? 16.0 : dockTotal + 12.0;
              final mainBottom = bar && !kbOpen ? barTotal : 0.0;
              final scrollBottom = bar ? 28.0 : tipBottom + 28;
              final dockShown =
                  !kbOpen &&
                  !_pkOpen &&
                  !_subOpen &&
                  !_blAddOpen &&
                  !_impOpen &&
                  !_wizOpen &&
                  !_qrOpen &&
                  _delSubId == 0 &&
                  _hkRecAct == null;
              final pageCol = _skBg(sCtx, SurfaceLevel.page);
              return Stack(
                children: <Widget>[
                  const Positioned.fill(child: _WorkbenchBackdropHost()),
                  RepaintBoundary(
                    child: SafeArea(
                      bottom: false,
                      child: Stack(
                        children: <Widget>[
                          KeyedSubtree(
                            key: const ValueKey<String>('wb_main'),
                            child: Padding(
                              padding: EdgeInsets.only(bottom: mainBottom),
                              child: LayoutBuilder(
                                builder: (ctx, box) {
                                  final isDesktop = box.maxWidth >= 820;
                                  final isCompact = box.maxWidth < 720;
                                  final cacheSig =
                                      '${skin.id.name}:$_skDk:${BlueSkinController.instance.hasCustomBg}:${BlueSkinController.instance.assetRevFor(skin.id)}:${_FB.splitTunnelRev}:$isDesktop:$isCompact:${scrollBottom.round()}:$run:$curSubSig:$_busy:$_startStage:$_syncingAll';
                                  if (cacheSig != _tabCacheSig) {
                                    _tabCacheSig = cacheSig;
                                    _tabSlots.fillRange(
                                      0,
                                      _tabSlots.length,
                                      null,
                                    );
                                    _tabEpochs.fillRange(
                                      0,
                                      _tabEpochs.length,
                                      -1,
                                    );
                                  }
                                  if (_tabSlots[_bTab] == null ||
                                      _tabEpochs[_bTab] != _uiEpoch) {
                                    final tabIndex = _bTab;
                                    _tabEpochs[tabIndex] = _uiEpoch;
                                    _tabSlots[tabIndex] = RepaintBoundary(
                                      key: ValueKey<int>(tabIndex),
                                      child: SingleChildScrollView(
                                        keyboardDismissBehavior:
                                            ScrollViewKeyboardDismissBehavior
                                                .onDrag,
                                        padding: EdgeInsets.fromLTRB(
                                          isDesktop ? 18 : 14,
                                          6,
                                          isDesktop ? 18 : 14,
                                          scrollBottom,
                                        ),
                                        child: _buildScopedTabBody(
                                          tabIndex,
                                          run,
                                          isDesktop,
                                          isCompact,
                                          richSubs,
                                        ),
                                      ),
                                    );
                                  }
                                  final dirSign = _bTab >= _prevTab
                                      ? 1.0
                                      : -1.0;
                                  final column = Column(
                                    children: <Widget>[
                                      RepaintBoundary(
                                        child: Center(
                                          child: Consumer(
                                            builder: (hCtx, hRef, _) {
                                              hRef.watch(
                                                guardianProvider.select(
                                                  (s) => (
                                                    s.fbDir,
                                                    s.fbMode,
                                                    s.reg,
                                                  ),
                                                ),
                                              );
                                              final hTun = _FB.watchTunEnabled(
                                                hRef,
                                              );
                                              return _hdr(
                                                hCtx,
                                                hRef.read(guardianProvider),
                                                run,
                                                hTun,
                                                isDesktop,
                                                titles[_bTab],
                                              );
                                            },
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Align(
                                          alignment: Alignment.topCenter,
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 980,
                                            ),
                                            child: _FastTabTransition(
                                              tabIndex: _bTab,
                                              direction: dirSign,
                                              duration: skin.ms(180),
                                              curve: skin.isDefault
                                                  ? Curves.easeOutCubic
                                                  : skin.curve,
                                              motionKind: skin.isDefault
                                                  ? SkinMotion.smooth
                                                  : skin.motionKind,
                                              child: RepaintBoundary(
                                                child: IndexedStack(
                                                  index: _bTab,
                                                  children: <Widget>[
                                                    for (
                                                      var i = 0;
                                                      i < _tabSlots.length;
                                                      i++
                                                    )
                                                      _tabSlots[i] == null
                                                          ? const SizedBox.shrink()
                                                          : TickerMode(
                                                              enabled:
                                                                  i == _bTab,
                                                              child:
                                                                  _tabSlots[i]!,
                                                            ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                  if (!skin.framed) return column;
                                  return _SkinWindow(
                                    skin: skin,
                                    title: titles[_bTab],
                                    wide: isDesktop,
                                    headless: _kDesktop,
                                    child: column,
                                  );
                                },
                              ),
                            ),
                          ),
                          if (dockShown && bar)
                            Positioned(
                              key: const ValueKey<String>('wb_dock'),
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: RepaintBoundary(
                                child: _SkTaskbar(
                                  skin: skin,
                                  selectedIndex: _bTab,
                                  onSelected: _selectTab,
                                  wide: wideDock,
                                  sysBot: sysBot,
                                ),
                              ),
                            )
                          else if (dockShown)
                            Positioned(
                              key: const ValueKey<String>('wb_dock'),
                              left: 12,
                              right: 12,
                              bottom: 10,
                              child: SafeArea(
                                top: false,
                                child: RepaintBoundary(
                                  child: LayoutBuilder(
                                    builder: (dCtx, dBox) =>
                                        skin.isDefault ||
                                            skin.id == BlueSkinId.glass
                                        ? _AdaptiveGlassDock(
                                            selectedIndex: _bTab,
                                            onSelected: _selectTab,
                                            isDesktop: dBox.maxWidth >= 760,
                                          )
                                        : _SkFloatDock(
                                            skin: skin,
                                            selectedIndex: _bTab,
                                            onSelected: _selectTab,
                                            isDesktop: dBox.maxWidth >= 760,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          if (!skin.isDefault)
                            Positioned.fill(child: SkinScanlines(skin: skin)),
                          if (_pkOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_picker'),
                              child: Consumer(
                                builder: (mCtx, mRef, _) =>
                                    _buildBatchPickerModal(
                                      mCtx,
                                      mRef.watch(guardianProvider),
                                    ),
                              ),
                            ),
                          if (_subOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_sub_modal'),
                              child: Consumer(
                                builder: (mCtx, mRef, _) => _buildSubEditModal(
                                  mCtx,
                                  mRef.watch(guardianProvider),
                                  richSubs,
                                  run,
                                ),
                              ),
                            ),
                          if (_blAddOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_bl_modal'),
                              child: _buildBlAddModal(sCtx),
                            ),
                          if (_impOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_imp_modal'),
                              child: _buildSubImportModal(sCtx),
                            ),
                          if (_delSubId > 0)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_delsub_modal'),
                              child: _buildSubDelConfirmModal(sCtx),
                            ),
                          if (_hkRecAct != null)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_hk_modal'),
                              child: _buildHkRecorderModal(sCtx),
                            ),
                          if (_wizOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_wiz_modal'),
                              child: _buildFirstSubWizardModal(sCtx),
                            ),
                          if (_qrOpen)
                            Positioned.fill(
                              key: const ValueKey<String>('wb_qr_modal'),
                              child: _buildQrBackupModal(sCtx),
                            ),
                          if (_rcptVis)
                            Positioned(
                              left: 14,
                              right: 14,
                              bottom: tipBottom,
                              child: SafeArea(
                                top: false,
                                child: Center(
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 460,
                                    ),
                                    child: _rcptBanner(sCtx, richSubs),
                                  ),
                                ),
                              ),
                            )
                          else if (_toastMsg.isNotEmpty)
                            Positioned(
                              left: 14,
                              right: 14,
                              bottom: tipBottom,
                              child: SafeArea(
                                top: false,
                                child: _bottomToastOverlay(sCtx),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: SkinVeil(color: pageCol, token: skin.id),
                  ),
                ],
              );
            },
          ),
        ),
      );
    } catch (err) {
      return Surface(
        color: SurfaceLevel.page.colorOf(cs),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: <Widget>[
                  Text(
                    'BlueClash 异常: $err',
                    style: AppTextStyle.subheadline.of(
                      context,
                      emphasized: true,
                    ),
                  ),
                  FilledButton(
                    onPressed: () => _upd(() {}),
                    child: const Text('重新加载'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
  }
}
