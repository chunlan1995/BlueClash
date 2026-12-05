import 'dart:math' as math;

import 'package:blue_clash/common/common.dart';
import 'package:blue_clash/custom/blue_skin.dart';
import 'package:blue_clash/custom/blue_skin_paint.dart';
import 'package:blue_clash/custom/blue_skin_window_header.dart';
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
}
