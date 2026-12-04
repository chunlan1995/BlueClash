import 'dart:math' as math;

import 'package:fl_clash/custom/blue_skin.dart';
import 'package:fl_clash/custom/blue_skin_paint.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism_ui/prism_ui.dart';

void main() {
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
      expect(BlueSkins.all.length, 24);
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

  test('controller restores, selects and toggles ambient across new skins', () {
    final c = BlueSkinController.instance;
    c.restore('win95', false);
    expect(c.skin.id, BlueSkinId.win95);
    expect(c.ambient, isFalse);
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
}
