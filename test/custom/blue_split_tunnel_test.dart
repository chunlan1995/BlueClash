import 'dart:io';

import 'package:blue_clash/custom/blue_split_tunnel.dart';
import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:blue_clash/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    BlueClashBridge.splitTunnel = const SplitTunnelConfig();
    BlueClashBridge.fallbackMode = FallbackMode.direct;
  });

  test('parses standard multi-line Clash split-tunnel YAML accurately', () {
    const yaml = '''
proxy-groups:
  - name: "PROXY"
    type: "select"
    proxies:
      - "NodeA"
      - "DIRECT"
tun:
  enable: true
  stack: "mixed"
  mtu: 1500
  auto-route: true
  strict-route: false
  auto-detect-interface: true
  route-exclude-address:
    - "0.0.0.0/8"
    - "9.0.0.0/8"
    - "10.0.0.0/8"
    - "11.0.0.0/8"
    - "100.12.0.0/22"
dns:
  enable: true
  ipv6: false
  enhanced-mode: "redir-host"
  use-hosts: true
  use-system-hosts: true
  default-nameserver:
    - "10.20.30.1"
    - "10.20.30.2"
  nameserver:
    - "10.20.30.1"
    - "10.20.30.2"
rules:
  - IP-CIDR,9.0.0.0/8,DIRECT,no-resolve
  - IP-CIDR,21.0.0.0/8,DIRECT,no-resolve
  - DOMAIN-SUFFIX,corp.example.com,DIRECT
  - DOMAIN-SUFFIX,cloud.example.net,DIRECT
  - GEOSITE,geolocation-!cn,PROXY
  - GEOSITE,cn,DIRECT
  - MATCH,PROXY
''';

    final res = SplitTunnelConfig.parseFromYaml(yaml);
    expect(res.ok, isTrue);
    expect(res.suggestsOverseas, isTrue);
    expect(res.config.enabled, isTrue);
    expect(res.config.transportMode, SplitTunnelTransportMode.pac);
    expect(res.config.tunStack, 'mixed');
    expect(res.config.resolvedTunStack, TunStack.mixed);
    expect(res.config.tunMtu, 1500);
    expect(res.config.strictRoute, isFalse);
    expect(
      res.config.excludeCidrs,
      containsAll(<String>[
        '9.0.0.0/8',
        '11.0.0.0/8',
        '21.0.0.0/8',
        '100.12.0.0/22',
      ]),
    );
    expect(
      res.config.directDomains,
      equals(<String>['corp.example.com', 'cloud.example.net']),
    );
    expect(
      res.config.intranetDns,
      equals(<String>['10.20.30.1', '10.20.30.2']),
    );
  });

  test('parses single-line flattened YAML copied from chat or wiki', () {
    const flattened =
        'proxy-groups:  - name: "PROXY"    type: "select"  '
        'tun:  enable: true  stack: "mixed"  mtu: 1500  auto-route: true  '
        'strict-route: false  route-exclude-address:    - "9.0.0.0/8"    '
        '- "30.0.0.0/8"    - "100.12.0.0/22"  '
        'dns:  enable: true  ipv6: false  enhanced-mode: "redir-host"  '
        'default-nameserver:    - "10.20.30.1"    - "10.20.30.2"  '
        'nameserver:    - "10.20.30.1"    - "10.20.30.2"  '
        'rules:  - IP-CIDR,11.0.0.0/8,DIRECT,no-resolve  '
        '- DOMAIN-SUFFIX,intranet.example.org,DIRECT  '
        '- GEOSITE,geolocation-!cn,PROXY  - MATCH,PROXY';

    final res = SplitTunnelConfig.parseFromYaml(flattened);
    expect(res.ok, isTrue);
    expect(res.suggestsOverseas, isTrue);
    expect(res.config.tunStack, 'mixed');
    expect(res.config.tunMtu, 1500);
    expect(res.config.strictRoute, isFalse);
    expect(
      res.config.excludeCidrs,
      containsAll(<String>[
        '9.0.0.0/8',
        '11.0.0.0/8',
        '30.0.0.0/8',
        '100.12.0.0/22',
      ]),
    );
    expect(res.config.directDomains, contains('intranet.example.org'));
    expect(
      res.config.intranetDns,
      containsAll(<String>['10.20.30.1', '10.20.30.2']),
    );
  });

  test(
    'builds clean non-looping DNS for TUN and non-TUN without stale subscription fallback',
    () {
      const cfgFallback = SplitTunnelConfig(
        enabled: true,
        directDomains: <String>['corp.example.com'],
        intranetDns: <String>['10.20.30.1', '10.20.30.2'],
        dnsFallback: true,
      );

      final dnsTun = cfgFallback.buildDnsConfig(forTun: true);
      expect(dnsTun['enable'], isTrue);
      expect(dnsTun['ipv6'], isFalse);
      expect(dnsTun['enhanced-mode'], 'redir-host');
      expect(dnsTun['nameserver'], isNot(contains('system://')));
      expect(dnsTun['default-nameserver'], isNot(contains('system://')));
      expect(
        dnsTun['proxy-server-nameserver'],
        containsAll(<String>['10.20.30.1', '10.20.30.2']),
      );
      expect(dnsTun.containsKey('fallback'), isFalse);
      final tunPolicy = dnsTun['nameserver-policy'] as Map<String, dynamic>;
      expect(
        tunPolicy['+.corp.example.com'],
        equals(<String>['10.20.30.1', '10.20.30.2']),
      );

      final dnsNonTun = cfgFallback.buildDnsConfig(forTun: false);
      expect(
        dnsNonTun['nameserver'],
        containsAll(<String>['10.20.30.1', 'system://', '223.5.5.5']),
      );

      final dnsStrict = cfgFallback
          .copyWith(dnsFallback: false)
          .buildDnsConfig(forTun: true);
      expect(
        dnsStrict['nameserver'],
        equals(<String>['10.20.30.1', '10.20.30.2']),
      );
      expect(
        dnsStrict['default-nameserver'],
        equals(<String>['10.20.30.1', '10.20.30.2']),
      );
    },
  );

  test(
    'non-TUN PAC mode disables TUN in applyCfg and generates valid JS PAC routing',
    () {
      BlueClashBridge.splitTunnel = const SplitTunnelConfig(
        enabled: true,
        transportMode: SplitTunnelTransportMode.pac,
        pacScope: SplitTunnelPacScope.aiOnly,
        excludeCidrs: <String>[
          ...SplitTunnelConfig.defaultExcludeCidrs,
          '9.0.0.0/8',
          '100.12.0.0/22',
        ],
        directDomains: <String>['corp.example.com'],
        intranetDns: <String>['10.20.30.1'],
      );

      final out = BlueClashBridge.applyCfg(<String, dynamic>{
        'tun': <String, dynamic>{'enable': true, 'auto-route': true},
        'dns': <String, dynamic>{
          'enable': true,
          'fallback': <String>['https://1.1.1.1/dns-query'],
        },
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'US-1',
            'type': 'ss',
            'server': '1.2.3.4',
            'port': 443,
          },
        ],
      });

      expect((out['tun'] as Map)['enable'], isFalse);
      final dns = out['dns'] as Map<String, dynamic>;
      expect(dns.containsKey('fallback'), isFalse);

      final pacAi = BlueClashBridge.splitTunnel.buildPacScript(
        aiDomains: BlueClashBridge.activeAiPacDomains(),
      );
      expect(pacAi, contains('FindProxyForURL'));
      expect(pacAi, contains('127.0.0.1:%mixed-port%'));
      expect(pacAi, contains('corp.example.com'));
      expect(pacAi, contains('openai.com'));
      expect(pacAi, isNot(contains('dnsResolve')));

      final nodeCheck = Process.runSync('node', <String>[
        '-e',
        '''
function isPlainHostName(h) { return h.indexOf('.') < 0; }
$pacAi
const assert = (cond, msg) => { if (!cond) { console.error(msg); process.exit(1); } };
assert(FindProxyForURL('', 'localhost') === 'DIRECT', 'localhost');
assert(FindProxyForURL('', 'intranet') === 'DIRECT', 'plain host');
assert(FindProxyForURL('', 'oa.corp.example.com') === 'DIRECT', 'corp subdomain');
assert(FindProxyForURL('', '9.134.10.2') === 'DIRECT', 'corp CIDR 9/8');
assert(FindProxyForURL('', '100.12.2.5') === 'DIRECT', 'corp CIDR 100.12/22');
assert(FindProxyForURL('', 'api.openai.com').startsWith('PROXY 127.0.0.1:'), 'openai proxy');
assert(FindProxyForURL('', 'claude.ai').startsWith('PROXY 127.0.0.1:'), 'claude proxy');
assert(FindProxyForURL('', 'www.baidu.com') === 'DIRECT', 'non-ai direct in aiOnly');
''',
      ]);
      expect(nodeCheck.exitCode, 0, reason: '${nodeCheck.stderr}');
    },
  );

  test(
    'TUN mode injects split-tunnel TUN, Sniffer, clean DNS, and prioritized rules',
    () {
      BlueClashBridge.fallbackMode = FallbackMode.overseas;
      BlueClashBridge.splitTunnel = const SplitTunnelConfig(
        enabled: true,
        transportMode: SplitTunnelTransportMode.tun,
        tunStack: 'mixed',
        tunMtu: 1500,
        strictRoute: false,
        excludeCidrs: <String>[
          ...SplitTunnelConfig.defaultExcludeCidrs,
          '9.0.0.0/8',
          '100.12.0.0/22',
        ],
        directDomains: <String>['corp.example.com'],
        intranetDns: <String>['10.20.30.1'],
        dnsFallback: true,
      );

      final out = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'US-1',
            'type': 'ss',
            'server': '1.2.3.4',
            'port': 443,
          },
        ],
      });

      final tun = out['tun'] as Map<String, dynamic>;
      expect(tun['stack'], 'mixed');
      expect(tun['mtu'], 1500);
      expect(tun['strict-route'], isFalse);
      expect(tun['auto-route'], isTrue);
      expect(tun['auto-detect-interface'], isTrue);
      expect(
        tun['route-exclude-address'],
        containsAll(<String>['9.0.0.0/8', '100.12.0.0/22', '10.0.0.0/8']),
      );

      final sniffer = out['sniffer'] as Map<String, dynamic>;
      expect(sniffer['enable'], isTrue);
      expect(sniffer['override-destination'], isTrue);
      expect(sniffer['force-dns-mapping'], isTrue);
      expect(sniffer['parse-pure-ip'], isTrue);

      final dns = out['dns'] as Map<String, dynamic>;
      expect(dns['enhanced-mode'], 'redir-host');
      expect(dns['ipv6'], isFalse);
      expect(dns['nameserver'], isNot(contains('system://')));

      final rules = (out['rules'] as List).cast<String>();
      final iCorpCidr = rules.indexOf('IP-CIDR,9.0.0.0/8,DIRECT,no-resolve');
      final iCorpDom = rules.indexOf('DOMAIN-SUFFIX,corp.example.com,DIRECT');
      final iAiDom = rules.indexWhere((r) => r.contains('openai.com'));
      final iGeoNonCn = rules.indexOf(
        'GEOSITE,geolocation-!cn,${BlueClashBridge.hubGroup}',
      );
      final iGeoCnIp = rules.indexOf('GEOIP,CN,DIRECT,no-resolve');

      expect(iCorpCidr, greaterThanOrEqualTo(0));
      expect(iCorpDom, greaterThan(iCorpCidr));
      expect(iAiDom, greaterThan(iCorpDom));
      expect(iGeoNonCn, greaterThan(iAiDom));
      expect(iGeoCnIp, greaterThan(iGeoNonCn));
    },
  );

  test(
    'round-trips JSON, migrates v3.0.12 to safe non-TUN PAC, and builds CLI env commands',
    () {
      const orig = SplitTunnelConfig(
        enabled: true,
        transportMode: SplitTunnelTransportMode.portOnly,
        pacScope: SplitTunnelPacScope.excludeIntranet,
        tunStack: 'system',
        tunMtu: 1400,
        strictRoute: true,
        excludeCidrs: <String>['10.0.0.0/8', '9.0.0.0/8'],
        directDomains: <String>['corp.example.com'],
        intranetDns: <String>['10.20.30.1'],
        dnsFallback: false,
        autoDisableSystemProxy: false,
        androidAppMode: SplitTunnelAndroidAppMode.proxyOnly,
      );
      final restored = SplitTunnelConfig.fromJson(orig.toJson());
      expect(restored.enabled, orig.enabled);
      expect(restored.transportMode, SplitTunnelTransportMode.portOnly);
      expect(restored.pacScope, SplitTunnelPacScope.excludeIntranet);
      expect(restored.usesDesktopPortOnly, isTrue);
      expect(restored.usesAndroidVpn, isFalse);
      expect(restored.androidAppMode, SplitTunnelAndroidAppMode.proxyOnly);

      final migrated = SplitTunnelConfig.fromJson(<String, dynamic>{
        'enabled': true,
        'tunStack': 'mixed',
      });
      expect(migrated.transportMode, SplitTunnelTransportMode.pac);
      expect(migrated.androidAppMode, SplitTunnelAndroidAppMode.aiOnly);

      final winCmd = orig.buildCliEnvCommand(port: 7890, isWindows: true);
      expect(winCmd, contains(r'$env:HTTPS_PROXY="http://127.0.0.1:7890"'));
      expect(winCmd, contains('9.0.0.0/8'));
      expect(winCmd, contains('.corp.example.com'));

      final posixCmd = orig.buildCliEnvCommand(port: 7890, isWindows: false);
      expect(posixCmd, contains('export HTTP_PROXY="http://127.0.0.1:7890"'));
      expect(posixCmd, contains('NO_PROXY='));

      final pkgs = BlueClashBridge.androidAiWhitelistPackages();
      expect(pkgs, contains('com.openai.chatgpt'));
      expect(pkgs, contains('com.anthropic.claude'));
    },
  );
}
