import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:blue_clash/common/common.dart';
import 'package:blue_clash/custom/blue_skin.dart';
import 'package:blue_clash/custom/blue_skin_paint.dart';
import 'package:blue_clash/custom/blue_skin_window_header.dart';
import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:blue_clash/ui/icons/icons.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

import '../helpers/glyph_finders.dart';
import '../helpers/test_app.dart';

void main() {
  setUpAll(() async {
    loadAppLocalizations(const Locale('en'));
  });

  tearDown(() {
    BlueSkinController.instance.restore(null, null);
    BlueSkinController.instance.setWindowTitle('BlueClash');
  });

  test(
    'every skin resolves unique metadata and readable light/dark contrast',
    () {
      final lightBase = ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
      );
      final darkBase = ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
        brightness: Brightness.dark,
      );
      expect(BlueSkins.all.length, BlueSkinId.values.length);
      expect(BlueSkins.all.length, 34);
      expect(
        BlueSkins.all.where((s) => s.resolvedGroup == SkinGroup.kawaii).length,
        4,
      );
      expect(
        BlueSkins.all.where((s) => s.resolvedGroup == SkinGroup.gaming).length,
        6,
      );
      final ids = <BlueSkinId>{};
      final names = <String>{};
      for (final s in BlueSkins.all) {
        expect(ids.add(s.id), isTrue, reason: 'duplicate id ${s.id}');
        expect(names.add(s.name), isTrue, reason: 'duplicate name ${s.name}');
        for (final base in <ColorScheme>[lightBase, darkBase]) {
          final scheme = s.schemeFor(base);
          if (s.fixedBrightness) expect(scheme.brightness, s.brightness);
          final bgLum = scheme.surface.withValues(alpha: 1).computeLuminance();
          final fgLum = scheme.onSurface.computeLuminance();
          final ratio =
              (math.max(fgLum, bgLum) + 0.05) / (math.min(fgLum, bgLum) + 0.05);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: '${s.id} (${scheme.brightness}) lacks WCAG AA contrast',
          );
        }
        expect(s.r(28), greaterThanOrEqualTo(0));
        expect(s.ms(220).inMilliseconds, greaterThanOrEqualTo(0));
        expect(BlueSkins.of(s.id.name).id, s.id);
      }
      expect(BlueSkins.of('missing').id, BlueSkinId.aurora);
    },
  );

  test('controller restores, selects and tracks window caption', () {
    final c = BlueSkinController.instance;
    c.restore('win95', false);
    expect(c.skin.id, BlueSkinId.win95);
    expect(c.ambient, isFalse);
    expect(c.caption, 'BlueClash');
    c.setWindowTitle('订阅管理');
    expect(c.caption, 'BlueClash - 订阅管理');
    c.setWindowTitle('');
    expect(c.caption, 'BlueClash');
    c.select(BlueSkinId.sakura);
    c.setAmbient(true);
    expect(c.skin.id, BlueSkinId.sakura);
    expect(c.ambient, isTrue);
    c.restore('eink', false);
    expect(c.skin.id, BlueSkinId.eink);
    c.restore(null, null);
    expect(c.skin.id, BlueSkinId.aurora);
  });

  testWidgets('every skin paints its backdrop, thumb, orb and borders', (
    tester,
  ) async {
    for (final s in BlueSkins.all) {
      for (final dark in <bool>[false, true]) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Column(
              children: <Widget>[
                SizedBox(
                  width: 320,
                  height: 200,
                  child: SkinBackdrop(
                    skin: s,
                    dark: dark,
                    page: const Color(0xFF808080),
                    animate: true,
                  ),
                ),
                SizedBox(
                  width: 160,
                  height: 100,
                  child: SkinThumb(skin: s, dark: dark),
                ),
                Row(
                  children: <Widget>[
                    for (final busy in <bool>[false, true])
                      SizedBox.square(
                        dimension: 84,
                        child: CustomPaint(
                          painter: SkinOrbPainter(
                            skin: s,
                            phase: 0.3,
                            morph: busy ? 1 : 0,
                            running: busy,
                            busy: busy,
                          ),
                        ),
                      ),
                    for (final role in SkinRole.values)
                      SizedBox(
                        width: 40,
                        height: 70,
                        child: DecoratedBox(
                          decoration: ShapeDecoration(
                            color: const Color(0xFFFFFFFF),
                            shape: SkinBorder(
                              edge: s.edge,
                              radius: BorderRadius.circular(s.r(20)),
                              role: role,
                              pressed: role == SkinRole.button,
                              tone: s.primary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                SizedBox(width: 100, height: 40, child: SkinScanlines(skin: s)),
              ],
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: '${s.id} dark=$dark');
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'every non-default skin renders outer SkinWindowHeaderBar and dispatches caption actions',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.devicePixelRatio = 1;

      for (final skin in BlueSkins.all.where((s) => !s.isDefault)) {
        for (final width in <double>[380, 900]) {
          tester.view.physicalSize = Size(width, 600);
          final events = <String>[];
          await tester.pumpWidget(
            TestApp(
              child: Align(
                alignment: Alignment.topCenter,
                child: SkinWindowHeaderBar(
                  skin: skin,
                  title: 'BlueClash - 订阅管理',
                  height: 32,
                  isPinned: true,
                  isMaximized: width == 900,
                  onDragStart: () => events.add('drag'),
                  onDoubleTap: () => events.add('doubleTap'),
                  onPin: () => events.add('pin'),
                  onMinimize: () => events.add('minimize'),
                  onMaximize: () => events.add('maximize'),
                  onClose: () => events.add('close'),
                ),
              ),
            ),
          );
          await tester.pump();
          expect(
            tester.takeException(),
            isNull,
            reason: '${skin.id} width=$width',
          );
          final barRect = tester.getRect(find.byType(SkinWindowHeaderBar));
          expect(barRect.width, width);
          expect(barRect.height, 32);

          if (width == 900) {
            await tester.timedDragFrom(
              const Offset(180, 16),
              const Offset(0, 30),
              const Duration(milliseconds: 100),
            );
            await tester.tap(find.byGlyph(AppGlyphs.pin));
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is CaptionIcon && w.glyph == CaptionGlyph.minimize,
              ),
            );
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is CaptionIcon && w.glyph == CaptionGlyph.restore,
              ),
            );
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is CaptionIcon && w.glyph == CaptionGlyph.close,
              ),
            );
            await tester.pump();
            expect(events, <String>[
              'drag',
              'pin',
              'minimize',
              'maximize',
              'close',
            ], reason: '${skin.id} caption actions');
          }
        }

        tester.view.physicalSize = const Size(420, 600);
        await tester.pumpWidget(
          TestApp(
            child: Align(
              alignment: Alignment.topCenter,
              child: SkinWindowHeaderBar(
                skin: skin,
                title: 'BlueClash',
                height: 28,
                isMacOS: true,
                onDragStart: () {},
              ),
            ),
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull, reason: '${skin.id} macOS');
        expect(find.byType(IconButton), findsNothing);
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test('every kawaii and gaming IP skin provides a dedicated SkinEmblem', () {
    final ipSkins = BlueSkins.all.where(
      (s) =>
          s.resolvedGroup == SkinGroup.kawaii ||
          s.resolvedGroup == SkinGroup.gaming,
    );
    expect(ipSkins.length, 10);
    for (final s in ipSkins) {
      expect(hasSkinEmblem(s.id), isTrue, reason: '${s.id} should have emblem');
    }
    expect(hasSkinEmblem(BlueSkinId.aurora), isFalse);
  });

  test(
    'custom background upload validation, install, clamping and cleanup',
    () async {
      final tmpDir = Directory.systemTemp.createTempSync('blueclash_bg_test_');
      addTearDown(() => tmpDir.deleteSync(recursive: true));

      final pngBytes = Uint8List.fromList(<int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x60,
        0x60,
        0x60,
        0xF8,
        0x0F,
        0x00,
        0x01,
        0x04,
        0x01,
        0x00,
        0x5B,
        0x9E,
        0x2E,
        0x0C,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);

      expect(BlueClashBridge.detectImageExtension(pngBytes), 'png');
      expect(
        BlueClashBridge.detectImageExtension(
          Uint8List.fromList(<int>[
            0x00,
            0x01,
            0x02,
            0x03,
            0x04,
            0x05,
            0x06,
            0x07,
            0x08,
            0x09,
            0x0A,
            0x0B,
          ]),
        ),
        isNull,
      );

      final bad = await BlueClashBridge.installCustomBgBytes(
        Uint8List.fromList(<int>[1, 2, 3, 4]),
        homeOverride: tmpDir,
      );
      expect(bad.ok, isFalse);

      final ok = await BlueClashBridge.installCustomBgBytes(
        pngBytes,
        homeOverride: tmpDir,
      );
      expect(ok.ok, isTrue);
      final ctrl = BlueSkinController.instance;
      expect(ctrl.hasCustomBg, isTrue);
      expect(File(ctrl.customBgPath!).existsSync(), isTrue);

      ctrl.setCustomBgOpacity(1.5);
      expect(ctrl.customBgOpacity, 0.95);
      ctrl.setCustomBgOpacity(0.01);
      expect(ctrl.customBgOpacity, 0.15);
      ctrl.setCustomBgBlur(25);
      expect(ctrl.customBgBlur, 18.0);
      ctrl.setCustomBgBlur(-2);
      expect(ctrl.customBgBlur, 0.0);

      await BlueClashBridge.clearCustomBg(homeOverride: tmpDir);
      expect(ctrl.hasCustomBg, isFalse);
      expect(tmpDir.listSync(), isEmpty);
    },
  );

  testWidgets('SkinEmblem and SkinBackdrop custom background render cleanly', (
    tester,
  ) async {
    final tmpDir = Directory.systemTemp.createTempSync('blueclash_bg_w_');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    final imgFile = File('${tmpDir.path}/bg.png')
      ..writeAsBytesSync(<int>[
        0x89,
        0x50,
        0x4E,
        0x47,
        0x0D,
        0x0A,
        0x1A,
        0x0A,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x48,
        0x44,
        0x52,
        0x00,
        0x00,
        0x00,
        0x01,
        0x00,
        0x00,
        0x00,
        0x01,
        0x08,
        0x06,
        0x00,
        0x00,
        0x00,
        0x1F,
        0x15,
        0xC4,
        0x89,
        0x00,
        0x00,
        0x00,
        0x0D,
        0x49,
        0x44,
        0x41,
        0x54,
        0x78,
        0x9C,
        0x63,
        0x60,
        0x60,
        0x60,
        0xF8,
        0x0F,
        0x00,
        0x01,
        0x04,
        0x01,
        0x00,
        0x5B,
        0x9E,
        0x2E,
        0x0C,
        0x00,
        0x00,
        0x00,
        0x00,
        0x49,
        0x45,
        0x4E,
        0x44,
        0xAE,
        0x42,
        0x60,
        0x82,
      ]);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Stack(
          children: <Widget>[
            Positioned.fill(
              child: SkinBackdrop(
                skin: BlueSkins.cinnamoroll,
                dark: false,
                page: const Color(0xFFE8F5FF),
                animate: false,
                customBgPath: imgFile.path,
                customBgOpacity: 0.65,
                customBgBlur: 4.0,
                customBgRev: 1,
              ),
            ),
            Wrap(
              children: <Widget>[
                for (final s in BlueSkins.all.where((x) => hasSkinEmblem(x.id)))
                  SkinEmblem(id: s.id, dark: false, size: 28),
              ],
            ),
          ],
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'SkinBackdrop ambient animation triggers zero widget rebuilds and all SkinThumbs paint cleanly',
    (tester) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(
            children: <Widget>[
              const Positioned.fill(
                child: SkinBackdrop(
                  skin: BlueSkins.cyberpunk,
                  dark: true,
                  page: Color(0xFF0A0D18),
                  animate: true,
                ),
              ),
              SingleChildScrollView(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: <Widget>[
                    for (final s in BlueSkins.all)
                      SizedBox(
                        width: 84,
                        height: 52,
                        child: SkinThumb(skin: s, dark: false),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
      await tester.pump();

      var rebuildCount = 0;
      final prevHook = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (builtOnce) rebuildCount++;
      };
      try {
        for (var i = 0; i < 30; i++) {
          await tester.pump(const Duration(milliseconds: 33));
        }
      } finally {
        debugOnRebuildDirtyWidget = prevHook;
      }

      expect(rebuildCount, 0);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  test(
    'setWindowTitle updates titleListenable without notifying full-tree skin listeners',
    () {
      final ctrl = BlueSkinController.instance;
      ctrl.setWindowTitle('BlueClash');
      var skinNotifies = 0;
      var titleNotifies = 0;
      void onSkin() => skinNotifies++;
      void onTitle() => titleNotifies++;
      ctrl.addListener(onSkin);
      ctrl.titleListenable.addListener(onTitle);
      try {
        ctrl.setWindowTitle('系统设置');
        ctrl.setWindowTitle('订阅管理');
      } finally {
        ctrl.removeListener(onSkin);
        ctrl.titleListenable.removeListener(onTitle);
      }
      expect(skinNotifies, 0);
      expect(titleNotifies, 2);
      expect(ctrl.titleListenable.value, 'BlueClash - 订阅管理');
    },
  );

  testWidgets(
    'SkinOrbPainter driven by listenables animates with zero widget rebuilds',
    (tester) async {
      final phase = ValueNotifier<double>(0.0);
      final morph = ValueNotifier<double>(1.0);
      final repaint = Listenable.merge(<Listenable>[phase, morph]);
      addTearDown(() {
        phase.dispose();
        morph.dispose();
      });

      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox.square(
              dimension: 84,
              child: CustomPaint(
                painter: SkinOrbPainter(
                  skin: BlueSkins.cyberpunk,
                  phaseListenable: phase,
                  morphListenable: morph,
                  running: true,
                  busy: false,
                  repaint: repaint,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      var rebuildCount = 0;
      final prevHook = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (builtOnce) rebuildCount++;
      };
      try {
        for (var i = 1; i <= 30; i++) {
          phase.value = i / 30.0;
          await tester.pump(const Duration(milliseconds: 16));
        }
      } finally {
        debugOnRebuildDirtyWidget = prevHook;
      }

      expect(rebuildCount, 0);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'every skin uses continuous smooth motion curves without stair-stepping',
    () {
      for (final skin in BlueSkins.all) {
        final a = skin.curve.transform(0.11);
        final b = skin.curve.transform(0.19);
        expect(
          a,
          isNot(equals(b)),
          reason: '${skin.id.name} curve should not quantize into stair steps',
        );
        final pa = skin.pop.transform(0.11);
        final pb = skin.pop.transform(0.19);
        expect(
          pa,
          isNot(equals(pb)),
          reason:
              '${skin.id.name} pop curve should not quantize into stair steps',
        );
      }
      expect(BlueSkins.rct.motionKind, SkinMotion.smooth);
    },
  );

  test(
    'cached workbench tab builders never watch providers on outer ref instead of scoped tRef',
    () {
      final outerWatchRx = RegExp(
        r'\b(watch[A-Za-z0-9_]*\(\s*ref\b|ref\.watch\()',
      );
      for (final path in const <String>[
        'lib/custom/simple_workbench_cards.dart',
        'lib/custom/simple_workbench_skin.dart',
      ]) {
        final content = File(path).readAsStringSync();
        expect(
          outerWatchRx.hasMatch(content),
          isFalse,
          reason:
              '$path must watch providers via scoped Consumer tRef so cached tabs update immediately',
        );
      }
    },
  );
}
