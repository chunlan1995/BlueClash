import 'dart:convert';

import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('share link parsing', () {
    test('legacy base64 ss link keeps server and port', () {
      final b64 = base64.encode(utf8.encode('aes-256-gcm:secret@1.2.3.4:8388'));
      final p = BlueClashBridge.uriToProxy('ss://$b64#Tokyo');
      expect(p, isNotNull);
      expect(p!['server'], '1.2.3.4');
      expect(p['port'], 8388);
      expect(p['cipher'], 'aes-256-gcm');
      expect(p['password'], 'secret');
      expect(p['name'], 'Tokyo');
    });

    test('SIP002 ss link still parses', () {
      final ui = base64.encode(utf8.encode('chacha20-ietf-poly1305:pw'));
      final p = BlueClashBridge.uriToProxy('ss://$ui@example.com:443#HK');
      expect(p, isNotNull);
      expect(p!['server'], 'example.com');
      expect(p['port'], 443);
      expect(p['cipher'], 'chacha20-ietf-poly1305');
    });
  });

  test('qrFits rejects payloads beyond the largest QR version', () {
    expect(BlueClashBridge.qrFits('x' * 200), isTrue);
    expect(BlueClashBridge.qrFits('x' * 20000), isFalse);
  });

  group('applyCfg rule-set and merged subscription sanitization', () {
    tearDown(() {
      BlueClashBridge.mergeAllSubs = true;
      BlueClashBridge.primaryMergedSubId = 0;
      BlueClashBridge.disabledSubIds.clear();
      BlueClashBridge.mergedSubProxies = const <Map<String, dynamic>>[];
      BlueClashBridge.mergedSubProviders =
          const <String, Map<String, dynamic>>{};
    });

    test('strips dangling rule-set references from dns, tun and sub-rules', () {
      final out = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'SG-01',
            'type': 'ss',
            'server': '1.2.3.4',
            'port': 443,
            'cipher': 'aes-256-gcm',
            'password': 'pw',
          },
        ],
        'rule-providers': <String, dynamic>{
          'cn_domain': <String, dynamic>{
            'type': 'http',
            'behavior': 'domain',
            'url': 'https://example.com/cn.yaml',
          },
        },
        'sub-rules': <String, dynamic>{
          'sub1': <String>['RULE-SET,cn_domain,DIRECT'],
        },
        'tun': <String, dynamic>{
          'enable': true,
          'route-address-set': <String>['cn_domain'],
          'route-exclude-address-set': <String>['cn_ip'],
        },
        'dns': <String, dynamic>{
          'enable': true,
          'respect-rules': true,
          'nameserver': <String>[
            'https://1.1.1.1/dns-query#🚀 节点选择&h3=true',
            'https://dns.alidns.com/dns-query#DIRECT',
          ],
          'nameserver-policy': <String, dynamic>{
            'rule-set:cn_domain': <String>['223.5.5.5'],
            'rule-set:private_domain,cn_domain': 'system',
            '+.baidu.com,rule-set:cn_domain': '119.29.29.29',
            'geosite:cn': <String>['223.5.5.5'],
          },
          'proxy-server-nameserver-policy': <String, dynamic>{
            'rule-set:cn_domain': <String>['223.5.5.5'],
          },
          'fake-ip-filter': <String>[
            'rule-set:cn_domain',
            'RULE-SET,cn_domain,real-ip',
            '+.lan',
          ],
        },
      });

      expect(out.containsKey('rule-providers'), isFalse);
      expect(out.containsKey('sub-rules'), isFalse);
      final tun = out['tun'] as Map<String, dynamic>;
      expect(tun.containsKey('route-address-set'), isFalse);
      expect(tun.containsKey('route-exclude-address-set'), isFalse);

      final dns = out['dns'] as Map<String, dynamic>;
      expect(dns['respect-rules'], isFalse);
      expect(dns['nameserver'], <String>[
        'https://1.1.1.1/dns-query#${BlueClashBridge.hubGroup}&h3=true',
        'https://dns.alidns.com/dns-query#DIRECT',
      ]);
      final policy = dns['nameserver-policy'] as Map<String, dynamic>;
      expect(policy.containsKey('rule-set:cn_domain'), isFalse);
      expect(policy.containsKey('rule-set:private_domain,cn_domain'), isFalse);
      expect(policy['+.baidu.com'], '119.29.29.29');
      expect(policy['geosite:cn'], <String>['223.5.5.5']);
      expect(dns.containsKey('proxy-server-nameserver-policy'), isFalse);
      expect(dns['fake-ip-filter'], <String>['+.lan']);
    });

    test(
      'prunes invalid proxy-groups, duplicate group names and orphan dialer-proxy on merged subs',
      () {
        BlueClashBridge.mergeAllSubs = true;
        BlueClashBridge.mergedSubProxies = <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '香港节点',
            'type': 'ss',
            'server': '5.6.7.8',
            'port': 443,
            'cipher': 'aes-256-gcm',
            'password': 'pw',
            'dialer-proxy': 'MissingRelay',
            '_bcSubId': 2,
          },
        ];
        final out = BlueClashBridge.applyCfg(<String, dynamic>{
          'proxies': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': 'HK-01',
              'type': 'ss',
              'server': '1.1.1.1',
              'port': 443,
              'cipher': 'aes-256-gcm',
              'password': 'pw',
            },
          ],
          'proxy-groups': <Map<String, dynamic>>[
            <String, dynamic>{
              'name': '香港节点',
              'type': 'select',
              'proxies': <String>['HK-01'],
            },
            <String, dynamic>{
              'name': 'BrokenGroup',
              'type': 'select',
              'proxies': <String>['NonExistentNode'],
              'use': <String>['NonExistentProvider'],
            },
          ],
          'tunnels': <Map<String, dynamic>>[
            <String, dynamic>{'proxy': 'BrokenGroup'},
          ],
        });

        final groups = out['proxy-groups'] as List<Map<String, dynamic>>;
        final groupNames = groups.map((g) => g['name']).toSet();
        expect(groupNames.contains('香港节点'), isFalse);
        expect(groupNames.contains('BrokenGroup'), isFalse);
        expect(out.containsKey('tunnels'), isFalse);

        final proxies = out['proxies'] as List<Map<String, dynamic>>;
        final mergedNode = proxies.firstWhere((p) => p['name'] == '香港节点');
        expect(mergedNode.containsKey('dialer-proxy'), isFalse);
      },
    );
  });

  group('FallbackMode overseas proxy & About metadata', () {
    test(
      'FallbackMode.overseas keeps CN & private direct and proxies overseas via hubGroup',
      () {
        final prev = BlueClashBridge.fallbackMode;
        addTearDown(() => BlueClashBridge.fallbackMode = prev);

        BlueClashBridge.fallbackMode = FallbackMode.overseas;
        expect(BlueClashBridge.fbDir, isFalse);

        final rules = BlueClashBridge.simpleRules();
        const hub = BlueClashBridge.hubGroup;
        final iPrivate = rules.indexOf('GEOSITE,private,DIRECT');
        final iCnSite = rules.indexOf('GEOSITE,cn,DIRECT');
        final iNonCnSite = rules.indexOf('GEOSITE,geolocation-!cn,$hub');
        final iLanIp = rules.indexOf('GEOIP,lan,DIRECT,no-resolve');
        final iCnIp = rules.indexOf('GEOIP,CN,DIRECT');
        final iMatch = rules.lastIndexOf('MATCH,$hub');

        expect(iPrivate, greaterThanOrEqualTo(0));
        expect(iCnSite, greaterThan(iPrivate));
        expect(iNonCnSite, greaterThan(iCnSite));
        expect(iLanIp, greaterThan(iNonCnSite));
        expect(iCnIp, greaterThan(iLanIp));
        expect(iMatch, equals(rules.length - 1));
      },
    );

    test(
      'parseFallbackMode and nextFallbackMode handle all 3 modes cleanly',
      () {
        expect(
          BlueClashBridge.parseFallbackMode('overseas', true),
          FallbackMode.overseas,
        );
        expect(
          BlueClashBridge.parseFallbackMode('proxy', true),
          FallbackMode.proxy,
        );
        expect(
          BlueClashBridge.parseFallbackMode('direct', false),
          FallbackMode.direct,
        );
        expect(
          BlueClashBridge.parseFallbackMode(null, false),
          FallbackMode.proxy,
        );
        expect(
          BlueClashBridge.parseFallbackMode(null, true),
          FallbackMode.direct,
        );
        expect(
          BlueClashBridge.nextFallbackMode(FallbackMode.direct),
          FallbackMode.overseas,
        );
        expect(
          BlueClashBridge.nextFallbackMode(FallbackMode.overseas),
          FallbackMode.proxy,
        );
        expect(
          BlueClashBridge.nextFallbackMode(FallbackMode.proxy),
          FallbackMode.direct,
        );
      },
    );

    test('About metadata constants carry valid date and GitHub URLs', () {
      expect(
        RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(BlueClashBridge.appBuildDate),
        isTrue,
      );
      expect(
        BlueClashBridge.repoUrl,
        'https://github.com/chunlan1995/BlueClash',
      );
      expect(
        BlueClashBridge.upstreamRepoUrl,
        'https://github.com/chen08209/FlClash',
      );
      expect(
        BlueClashBridge.coreRepoUrl,
        'https://github.com/MetaCubeX/mihomo',
      );
    });
  });
}
