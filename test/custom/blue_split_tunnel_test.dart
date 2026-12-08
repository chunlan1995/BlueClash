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

  test('builds redir-host DNS with off-net fallback and strict modes', () {
    const cfgFallback = SplitTunnelConfig(
      enabled: true,
      directDomains: <String>['corp.example.com'],
      intranetDns: <String>['10.20.30.1', '10.20.30.2'],
      dnsFallback: true,
    );
    final dnsFb = cfgFallback.buildDnsConfig(null);
    expect(dnsFb['enable'], isTrue);
    expect(dnsFb['ipv6'], isFalse);
    expect(dnsFb['enhanced-mode'], 'redir-host');
    expect(dnsFb['use-hosts'], isTrue);
    expect(dnsFb['use-system-hosts'], isTrue);
    expect(
      dnsFb['nameserver'],
      containsAll(<String>['10.20.30.1', 'system://', '223.5.5.5']),
    );
    final policy = dnsFb['nameserver-policy'] as Map<String, dynamic>;
    expect(
      policy['+.corp.example.com'],
      equals(<String>['10.20.30.1', '10.20.30.2', 'system://']),
    );

    final cfgStrict = cfgFallback.copyWith(dnsFallback: false);
    final dnsStrict = cfgStrict.buildDnsConfig(null);
    expect(
      dnsStrict['nameserver'],
      equals(<String>['10.20.30.1', '10.20.30.2']),
    );
    expect(
      dnsStrict['default-nameserver'],
      equals(<String>['10.20.30.1', '10.20.30.2']),
    );
    final strictPolicy = dnsStrict['nameserver-policy'] as Map<String, dynamic>;
    expect(
      strictPolicy['+.corp.example.com'],
      equals(<String>['10.20.30.1', '10.20.30.2']),
    );
  });

  test(
    'BlueClashBridge.applyCfg injects split-tunnel TUN, Sniffer, DNS, and prioritized rules',
    () {
      BlueClashBridge.fallbackMode = FallbackMode.overseas;
      BlueClashBridge.splitTunnel = const SplitTunnelConfig(
        enabled: true,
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
    'round-trips JSON and resolves Android AI whitelist packages cleanly',
    () {
      const orig = SplitTunnelConfig(
        enabled: true,
        tunStack: 'system',
        tunMtu: 1400,
        strictRoute: true,
        excludeCidrs: <String>['10.0.0.0/8', '9.0.0.0/8'],
        directDomains: <String>['corp.example.com'],
        intranetDns: <String>['10.20.30.1'],
        dnsFallback: false,
        autoDisableSystemProxy: false,
        androidAppMode: SplitTunnelAndroidAppMode.aiOnly,
      );
      final restored = SplitTunnelConfig.fromJson(orig.toJson());
      expect(restored.enabled, orig.enabled);
      expect(restored.tunStack, orig.tunStack);
      expect(restored.tunMtu, orig.tunMtu);
      expect(restored.strictRoute, orig.strictRoute);
      expect(restored.excludeCidrs, orig.excludeCidrs);
      expect(restored.directDomains, orig.directDomains);
      expect(restored.intranetDns, orig.intranetDns);
      expect(restored.dnsFallback, orig.dnsFallback);
      expect(restored.autoDisableSystemProxy, orig.autoDisableSystemProxy);
      expect(restored.androidAppMode, SplitTunnelAndroidAppMode.aiOnly);

      expect(SplitTunnelConfig.normalizeCidr('not-a-cidr'), isNull);
      expect(SplitTunnelConfig.normalizeDomain('bad domain'), isNull);
      expect(SplitTunnelConfig.normalizeDnsServer('bad dns'), isNull);

      final pkgs = BlueClashBridge.androidAiWhitelistPackages();
      expect(pkgs, contains('com.openai.chatgpt'));
      expect(pkgs, contains('com.anthropic.claude'));
    },
  );
}
