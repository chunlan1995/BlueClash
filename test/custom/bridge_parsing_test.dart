import 'dart:convert';

import 'package:fl_clash/custom/flclash_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('share link parsing', () {
    test('legacy base64 ss link keeps server and port', () {
      final b64 = base64.encode(utf8.encode('aes-256-gcm:secret@1.2.3.4:8388'));
      final p = FlClashBridge.uriToProxy('ss://$b64#Tokyo');
      expect(p, isNotNull);
      expect(p!['server'], '1.2.3.4');
      expect(p['port'], 8388);
      expect(p['cipher'], 'aes-256-gcm');
      expect(p['password'], 'secret');
      expect(p['name'], 'Tokyo');
    });

    test('SIP002 ss link still parses', () {
      final ui = base64.encode(utf8.encode('chacha20-ietf-poly1305:pw'));
      final p = FlClashBridge.uriToProxy('ss://$ui@example.com:443#HK');
      expect(p, isNotNull);
      expect(p!['server'], 'example.com');
      expect(p['port'], 443);
      expect(p['cipher'], 'chacha20-ietf-poly1305');
    });
  });

  test('qrFits rejects payloads beyond the largest QR version', () {
    expect(FlClashBridge.qrFits('x' * 200), isTrue);
    expect(FlClashBridge.qrFits('x' * 20000), isFalse);
  });
}
