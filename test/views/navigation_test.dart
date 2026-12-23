import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/views/navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('no navigation view carries a global key of its own', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      Builder(
        builder: (value) {
          context = value;
          return const SizedBox();
        },
      ),
    );

    final items = navigation.getItems(openLogs: true, hasProxies: true);

    for (final item in items) {
      expect(item.builder(context).key, isNot(isA<GlobalKey>()));
    }
  });

  test('keeps a single dashboard entry for the unified workbench host', () {
    for (final capturing in [false, true]) {
      final items = navigation.getItems(
        openLogs: true,
        hasProxies: true,
        capturing: capturing,
      );
      expect(items.map((item) => item.label), [PageLabel.dashboard]);
    }
  });
}
