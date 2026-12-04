import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('portable backup subscription references', () {
    test('prefers URL key over label and remaps across device IDs', () {
      final exported = BlueClashBridge.buildBackupSubRefs(
        subs: const <({int id, String url, String label})>[
          (id: 101, url: 'https://a.example.com/sub', label: 'Airport A'),
          (id: 102, url: 'https://b.example.com/sub', label: 'Airport B'),
          (id: 103, url: '', label: 'Local YAML'),
          (id: 104, url: '', label: 'Device Only'),
        ],
        fallbackKnown: const <(int, String)>[],
        primaryId: 102,
        disabledIds: const <int>[101, 104],
        countryPref: const <String, int>{'US': 102, 'JP': 103, 'SG': 104},
      );

      expect(exported['p'], 'u:https://b.example.com/sub');
      expect(
        exported['d'],
        equals(<String>['u:https://a.example.com/sub', 'l:Device Only']),
      );
      expect(
        exported['c'],
        equals(<String, String>{
          'US': 'u:https://b.example.com/sub',
          'JP': 'l:Local YAML',
          'SG': 'l:Device Only',
        }),
      );

      final remapped = BlueClashBridge.remapBackupSubRefs(
        subRefs: exported,
        localSubs: const <({int id, String url, String label})>[
          (id: 9001, url: 'https://a.example.com/sub', label: 'Renamed A'),
          (id: 9002, url: 'https://b.example.com/sub', label: 'Airport B'),
          (id: 9003, url: '', label: 'Local YAML'),
        ],
      );

      expect(remapped.primaryId, 9002);
      expect(remapped.disabledIds, equals(<int>{9001}));
      expect(
        remapped.countryPref,
        equals(<String, int>{'US': 9002, 'JP': 9003}),
      );
    });

    test('label key prefers local file subscription over URL subscription', () {
      final remapped = BlueClashBridge.remapBackupSubRefs(
        subRefs: const <String, dynamic>{
          'p': 'l:Shared Name',
          'd': <String>[],
          'c': <String, String>{'HK': 'l:Shared Name'},
        },
        localSubs: const <({int id, String url, String label})>[
          (id: 1, url: 'https://remote.example.com/s', label: 'Shared Name'),
          (id: 2, url: '', label: 'Shared Name'),
        ],
      );

      expect(remapped.primaryId, 2);
      expect(remapped.countryPref, equals(<String, int>{'HK': 2}));
    });
  });
}
