import 'dart:convert';
import 'dart:io';

import 'package:fl_clash/core/interface.dart';
import 'package:fl_clash/custom/flclash_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Wakeup deep link allowlist (C1)', () {
    final registered = <WakeupAppItem>[
      (
        id: 'app-1',
        label: 'Cursor',
        exe: 'Cursor.exe',
        path: r'C:\Users\alice\AppData\Local\Programs\Cursor\Cursor.exe',
        pkg: '',
        isMobile: false,
      ),
      (
        id: 'mobile-1',
        label: 'MobileApp',
        exe: '',
        path: '/data/app/mobile',
        pkg: 'com.example.mobile',
        isMobile: true,
      ),
    ];

    test('resolves registered app by appId', () {
      final path = FlClashBridge.resolveAllowedWakeupTarget(
        registeredApps: registered,
        appId: 'app-1',
      );
      expect(path, r'C:\Users\alice\AppData\Local\Programs\Cursor\Cursor.exe');
    });

    test('rejects arbitrary unregistered target paths and UNC paths', () {
      expect(
        FlClashBridge.resolveAllowedWakeupTarget(
          registeredApps: registered,
          legacyTarget: r'C:\Windows\System32\calc.exe',
        ),
        isNull,
      );
      expect(
        FlClashBridge.resolveAllowedWakeupTarget(
          registeredApps: registered,
          legacyTarget: r'\\attacker\share\payload.exe',
        ),
        isNull,
      );
      expect(
        FlClashBridge.resolveAllowedWakeupTarget(
          registeredApps: registered,
          appId: 'mobile-1',
        ),
        isNull,
      );
    });

    test('buildWakeupUriForApp emits appId instead of raw target path', () {
      final uri = FlClashBridge.buildWakeupUriForApp(registered.first);
      expect(uri, contains('appId%3Dapp-1'));
      expect(uri, isNot(contains('Cursor.exe')));
    });
  });

  group('Desktop wakeup script escaping (H1)', () {
    test('escapes POSIX shell metacharacters with single quotes', () {
      final script = FlClashBridge.buildDesktopWakeupScript(
        isWindows: false,
        isMacOS: true,
        wakeUri: "flclash://install-config?url=a'b\$(id)",
        appPath: "/Applications/My'App\$(whoami).app",
      );
      expect(script, contains("'flclash://install-config?url=a'\\''b\$(id)'"));
      expect(
        script,
        contains("open -a '/Applications/My'\\''App\$(whoami).app' &"),
      );
    });

    test('strips Windows batch metacharacters and rejects UNC paths', () {
      final script = FlClashBridge.buildDesktopWakeupScript(
        isWindows: true,
        isMacOS: false,
        wakeUri: 'flclash://install-config?url=ok&calc.exe',
        appPath: r'C:\Apps\app"&calc.exe',
      );
      expect(script, isNot(contains('&calc.exe')));
      final uncScript = FlClashBridge.buildDesktopWakeupScript(
        isWindows: true,
        isMacOS: false,
        wakeUri: 'flclash://install-config?url=ok',
        appPath: r'\\evil\share\payload.exe',
      );
      expect(uncScript, isNot(contains('payload.exe')));
    });
  });

  group('QR backup safety (H2)', () {
    test('decodeGzipBounded rejects payloads exceeding maxBytes', () {
      final big = List<int>.filled(4096, 65);
      final gz = gzip.encode(big);
      expect(
        () => FlClashBridge.decodeGzipBounded(gz, maxBytes: 1024),
        throwsFormatException,
      );
      expect(FlClashBridge.decodeGzipBounded(gz, maxBytes: 8192).length, 4096);
    });

    test('isSafeSubscriptionImportUrl allows only public HTTPS URLs', () {
      expect(
        FlClashBridge.isSafeSubscriptionImportUrl(
          'https://sub.example.com/profile.yaml',
        ),
        isTrue,
      );
      expect(
        FlClashBridge.isSafeSubscriptionImportUrl(
          'http://sub.example.com/profile.yaml',
        ),
        isFalse,
      );
      expect(
        FlClashBridge.isSafeSubscriptionImportUrl('https://127.0.0.1/internal'),
        isFalse,
      );
      expect(
        FlClashBridge.isSafeSubscriptionImportUrl('https://192.168.1.1/router'),
        isFalse,
      );
      expect(
        FlClashBridge.isSafeSubscriptionImportUrl('https://localhost/admin'),
        isFalse,
      );
    });

    test(
      'parseQrBackupChunk resets sliceBuf when total slice count changes',
      () {
        final buf = <int, String>{};
        final r1 = FlClashBridge.parseQrBackupChunk(
          'https://bc.qr/s/1-3#abc',
          buf,
        );
        expect(r1.complete, isFalse);
        expect(buf.length, 1);

        final payload = jsonEncode(<String, dynamic>{
          'v': 129,
          'subs': const <Object>[],
          'st': <String, dynamic>{'fbDir': false},
        });
        final b64 = base64UrlEncode(gzip.encode(utf8.encode(payload)));
        final mid = b64.length ~/ 2;
        final r2 = FlClashBridge.parseQrBackupChunk(
          'https://bc.qr/s/1-2#${b64.substring(0, mid)}',
          buf,
        );
        expect(r2.complete, isFalse);
        expect(buf.length, 1);

        final r3 = FlClashBridge.parseQrBackupChunk(
          'https://bc.qr/s/2-2#${b64.substring(mid)}',
          buf,
        );
        expect(r3.complete, isTrue);
        expect(r3.summary, isNotNull);
      },
    );
  });

  group('Core RPC log redaction (H4)', () {
    test('redacts sensitive keys recursively', () {
      final redacted =
          redactCoreArguments(<String, Object?>{
                'secret': 'super-secret',
                'age-secret-key': 'AGE-SECRET-KEY-123',
                'authentication': <String>['user:pass'],
                'nested': <String, Object?>{
                  'overlay': 'yaml-body',
                  'mixed-port': 7890,
                },
              })!
              as Map<Object?, Object?>;
      expect(redacted['secret'], '<redacted>');
      expect(redacted['age-secret-key'], '<redacted>');
      expect(redacted['authentication'], '<redacted>');
      final nested = redacted['nested']! as Map<Object?, Object?>;
      expect(nested['overlay'], '<redacted>');
      expect(nested['mixed-port'], 7890);
    });
  });

  group('safeDir cross-drive denylist (M7)', () {
    test('blocks system directories across any Windows drive letter', () {
      expect(FlClashBridge.safeDir(r'D:\Program Files\foo.exe'), isEmpty);
      expect(FlClashBridge.safeDir(r'E:\Windows\System32\cmd.exe'), isEmpty);
      expect(
        FlClashBridge.safeDir(r'D:\Program Files\MyApp\MyApp.exe'),
        r'D:\Program Files\MyApp',
      );
    });
  });
}
