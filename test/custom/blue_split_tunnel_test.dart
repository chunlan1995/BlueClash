import 'dart:io';

import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:blue_clash/enum/enum.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    BlueClashBridge.splitTunnel = const SplitTunnelConfig();
    BlueClashBridge.fallbackMode = FallbackMode.direct;
    BlueClashBridge.ioaProcessScannerOverride = null;
    BlueClashBridge.ioaPortProbeOverride = null;
    BlueClashBridge.lastDetectedIoaRunning = false;
    BlueClashBridge.lastDetectedIoaHttpPort = 0;
    BlueClashBridge.activeIoaFallbackProxyName = '';
    BlueClashBridge.proxyTypeByName.clear();
    BlueClashBridge.udpOnlyProxyNames.clear();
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
    expect(res.config.transportMode, SplitTunnelTransportMode.portOnly);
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
        equals(<String>['10.20.30.1', '10.20.30.2', '119.29.29.29']),
      );
      expect(
        dnsNonTun['default-nameserver'],
        equals(<String>['10.20.30.1', '10.20.30.2', '119.29.29.29']),
      );
      expect(dnsNonTun['nameserver'], isNot(contains('system://')));
      expect(dnsNonTun['nameserver'], isNot(contains('223.5.5.5')));
      final nonTunPolicy =
          dnsNonTun['nameserver-policy'] as Map<String, dynamic>;
      expect(
        nonTunPolicy['+.corp.example.com'],
        equals(<String>['10.20.30.1', '10.20.30.2']),
      );

      final dnsNonTunNoCorp = cfgFallback
          .copyWith(intranetDns: const <String>[])
          .buildDnsConfig(forTun: false);
      expect(
        dnsNonTunNoCorp['nameserver'],
        equals(<String>['system://', '119.29.29.29']),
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
    'non-TUN PAC mode disables TUN, injects bc-scoped listener, and generates valid JS PAC routing',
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
      }, mixedPort: 7890);

      expect((out['tun'] as Map)['enable'], isFalse);
      final listeners = (out['listeners'] as List).cast<Map<String, dynamic>>();
      expect(
        listeners.any(
          (l) =>
              l['name'] == SplitTunnelConfig.scopedListenerName &&
              l['port'] == 7891 &&
              l['type'] == 'mixed',
        ),
        isTrue,
      );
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
assert(FindProxyForURL('', 'svc.internal') === 'DIRECT', 'internal suffix');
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
      expect(iGeoCnIp, greaterThan(iCorpDom));
      expect(iAiDom, greaterThan(iGeoCnIp));
      expect(iGeoNonCn, greaterThan(iAiDom));
    },
  );

  test(
    'round-trips JSON, migrates v1 pac/tun configs to portOnly passthrough, and builds CLI env commands',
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

      final migratedPac = SplitTunnelConfig.fromJson(<String, dynamic>{
        'enabled': true,
        'transportMode': 'pac',
        'pacScope': 'excludeIntranet',
        'tunStack': 'mixed',
      });
      expect(migratedPac.transportMode, SplitTunnelTransportMode.portOnly);
      expect(migratedPac.pacScope, SplitTunnelPacScope.aiOnly);
      expect(migratedPac.androidAppMode, SplitTunnelAndroidAppMode.aiOnly);

      final migratedTun = SplitTunnelConfig.fromJson(<String, dynamic>{
        'schemaVer': 1,
        'enabled': true,
        'transportMode': 'tun',
      });
      expect(migratedTun.transportMode, SplitTunnelTransportMode.portOnly);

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

  test(
    'prunes poisoned IME/VCS/global-CLI companions while preserving IDE runtimes',
    () {
      final prevCompanions = BlueClashBridge.companions;
      final prevCount = BlueClashBridge.lastSanitizedPoisonCount;
      addTearDown(() {
        BlueClashBridge.companions = prevCompanions;
        BlueClashBridge.lastSanitizedPoisonCount = prevCount;
      });

      BlueClashBridge.companions = <CompanionRule>[
        (
          id: 'c1',
          exe: 'QQPYCloud.exe',
          exePath: r'C:\Program Files (x86)\Tencent\QQPinyin\QQPYCloud.exe',
          dir: r'C:\Program Files (x86)\Tencent\QQPinyin',
          ownerKind: 'vendor',
          ownerId: 'aiide',
          rootExe: 'Cursor.exe',
          chain: 'Cursor.exe -> QQPYCloud.exe',
          enabled: true,
        ),
        (
          id: 'c2',
          exe: 'svn.exe',
          exePath: r'C:\Program Files\TortoiseSVN\bin\svn.exe',
          dir: r'C:\Program Files\TortoiseSVN',
          ownerKind: 'vendor',
          ownerId: 'google',
          rootExe: 'language_server.exe',
          chain: 'language_server.exe -> svn.exe',
          enabled: true,
        ),
        (
          id: 'c3',
          exe: 'git.exe',
          exePath: r'C:\Program Files\Git\cmd\git.exe',
          dir: '',
          ownerKind: 'vendor',
          ownerId: 'openai',
          rootExe: 'ChatGPT.exe',
          chain: 'ChatGPT.exe -> git.exe',
          enabled: true,
        ),
        (
          id: 'c4',
          exe: 'node.exe',
          exePath:
              r'C:\Users\alice\.cache\codex-runtimes\codex-primary-runtime\dependencies\node\bin\node.exe',
          dir: '',
          ownerKind: 'vendor',
          ownerId: 'openai',
          rootExe: 'ChatGPT.exe',
          chain: 'ChatGPT.exe -> node.exe',
          enabled: true,
        ),
      ];

      expect(BlueClashBridge.sanitizeLoadedSplitState(), isTrue);
      expect(BlueClashBridge.companions.length, 1);
      expect(BlueClashBridge.companions.first.id, 'c4');
      expect(
        BlueClashBridge.isCorpIoaProcess(
          r'C:\Program Files (x86)\iOA\iOABiz.exe',
        ),
        isTrue,
      );
      expect(BlueClashBridge.isCorpIoaProcess('Cursor.exe'), isFalse);
    },
  );

  test(
    'direct fallback with portOnly places private/CN before process rules and bc-scoped before MATCH',
    () {
      BlueClashBridge.fallbackMode = FallbackMode.direct;
      BlueClashBridge.splitTunnel = const SplitTunnelConfig(
        enabled: true,
        transportMode: SplitTunnelTransportMode.portOnly,
        excludeCidrs: <String>[
          ...SplitTunnelConfig.defaultExcludeCidrs,
          '9.0.0.0/8',
        ],
        directDomains: <String>['woa.com'],
      );

      final rules = BlueClashBridge.simpleRules();
      final iPrivate = rules.indexOf('GEOSITE,private,DIRECT');
      final iCn = rules.indexOf('GEOSITE,cn,DIRECT');
      final iProc = rules.indexWhere(
        (r) => r.startsWith('PROCESS-NAME,Antigravity'),
      );
      final iScoped = rules.indexOf(
        'IN-NAME,${SplitTunnelConfig.scopedListenerName},${BlueClashBridge.hubGroup}',
      );
      final iMatch = rules.lastIndexOf('MATCH,DIRECT');

      expect(iPrivate, greaterThanOrEqualTo(0));
      expect(iCn, greaterThan(iPrivate));
      expect(iProc, greaterThan(iCn));
      expect(iScoped, greaterThan(iProc));
      expect(iMatch, greaterThan(iScoped));
    },
  );

  test(
    'builds isolated browser args, process env, and launcher scripts safely',
    () {
      const cfg = SplitTunnelConfig(
        enabled: true,
        transportMode: SplitTunnelTransportMode.portOnly,
        excludeCidrs: <String>[
          ...SplitTunnelConfig.defaultExcludeCidrs,
          '9.0.0.0/8',
          '30.0.0.0/8',
        ],
        directDomains: <String>['woa.com'],
      );

      final env = cfg.buildScopedProcessEnv(port: 7891);
      expect(env['HTTP_PROXY'], 'http://127.0.0.1:7891');
      expect(env['https_proxy'], 'http://127.0.0.1:7891');
      expect(env['ALL_PROXY'], 'socks5://127.0.0.1:7891');
      expect(env['NO_PROXY'], contains('9.0.0.0/8'));
      expect(env['NO_PROXY'], contains('.woa.com'));
      expect(env['NO_PROXY'], contains('.internal'));

      final chromeArgs = cfg.buildScopedLaunchArgs(
        exeOrId: 'chrome.exe',
        port: 7891,
        isolatedProfileDir: r'C:\Users\alice\AppData\Roaming\isolated\chrome',
      );
      expect(
        chromeArgs,
        contains(
          r'--user-data-dir=C:\Users\alice\AppData\Roaming\isolated\chrome',
        ),
      );
      expect(chromeArgs, contains('--proxy-server=http://127.0.0.1:7891'));
      expect(
        chromeArgs.any(
          (a) =>
              a.startsWith('--proxy-bypass-list=') && a.contains('*.woa.com'),
        ),
        isTrue,
      );

      final fxArgs = cfg.buildScopedLaunchArgs(
        exeOrId: 'firefox.exe',
        port: 7891,
        isolatedProfileDir: '/tmp/fx',
      );
      expect(fxArgs, equals(<String>['-profile', '/tmp/fx', '-no-remote']));
      expect(
        cfg.buildFirefoxIsolatedUserJs(7891),
        contains('user_pref("network.proxy.http_port", 7891);'),
      );

      final winBat = cfg.buildIsolatedLauncherScript(
        isWindows: true,
        isMacOS: false,
        label: 'Antigravity',
        exePath:
            r'C:\Users\alice\AppData\Local\Programs\Antigravity\Antigravity.exe',
        port: 7891,
      );
      expect(winBat, contains('set "HTTP_PROXY=http://127.0.0.1:7891"'));
      expect(winBat, contains('--proxy-server=http://127.0.0.1:7891'));
      expect(
        cfg.buildIsolatedLauncherScript(
          isWindows: true,
          isMacOS: false,
          label: 'Bad',
          exePath: r'\\attacker\share\evil.exe',
          port: 7891,
        ),
        isEmpty,
      );
    },
  );

  test(
    'desktop portOnly passthrough scopes AI domains to bc-scoped and isolates disabled categories',
    () {
      final prevVendors = BlueClashBridge.vendors;
      final prevBrowsers = BlueClashBridge.browserEnvs;
      final prevAppRules = BlueClashBridge.appRules;
      addTearDown(() {
        BlueClashBridge.vendors = prevVendors;
        BlueClashBridge.browserEnvs = prevBrowsers;
        BlueClashBridge.appRules = prevAppRules;
      });

      const def = SplitTunnelConfig();
      expect(def.transportMode, SplitTunnelTransportMode.portOnly);
      expect(def.androidAppMode, SplitTunnelAndroidAppMode.aiOnly);
      expect(def.usesDesktopPortOnly, isFalse);
      expect(const SplitTunnelConfig(enabled: true).toJson()['schemaVer'], 2);

      BlueClashBridge.fallbackMode = FallbackMode.direct;
      BlueClashBridge.splitTunnel = const SplitTunnelConfig(enabled: true);
      expect(BlueClashBridge.splitTunnel.usesDesktopPortOnly, isTrue);

      BlueClashBridge.appRules = const <AppRuleEntry>[
        (
          id: 'exe:mytool.exe',
          label: 'MyTool',
          exe: 'mytool.exe',
          dir: '',
          pkg: '',
          exit: 'US',
        ),
      ];

      final rules = BlueClashBridge.simpleRules();
      expect(
        rules,
        isNot(contains('DOMAIN,github.com,${BlueClashBridge.hubGroup}')),
      );
      expect(
        rules.any((r) => r.startsWith('DOMAIN-SUFFIX,openai.com,')),
        isFalse,
      );
      expect(
        rules.any(
          (r) => r.startsWith(
            'AND,((IN-NAME,${SplitTunnelConfig.scopedListenerName}),(DOMAIN-SUFFIX,openai.com))',
          ),
        ),
        isTrue,
      );
      expect(
        rules.any((r) => r.startsWith('PROCESS-NAME,mytool.exe,')),
        isTrue,
      );
      final iGeoCn = rules.indexOf('GEOIP,CN,DIRECT,no-resolve');
      final iScoped = rules.indexOf(
        'IN-NAME,${SplitTunnelConfig.scopedListenerName},${BlueClashBridge.hubGroup}',
      );
      expect(iGeoCn, greaterThanOrEqualTo(0));
      expect(iScoped, greaterThan(iGeoCn));
      expect(rules.last, 'MATCH,DIRECT');

      BlueClashBridge.vendors = const <VendorSpec>[];
      BlueClashBridge.browserEnvs = const <BrowserEnvSpec>[];
      BlueClashBridge.appRules = const <AppRuleEntry>[];
      final emptyRules = BlueClashBridge.simpleRules();
      expect(emptyRules.any((r) => r.startsWith('PROCESS-NAME,')), isFalse);
      expect(emptyRules.any((r) => r.startsWith('AND,((IN-NAME,')), isFalse);
      expect(emptyRules.last, 'MATCH,DIRECT');
    },
  );

  test(
    'refreshIoaEnvironment detects iOA processes and prioritizes 12639 over alternate local HTTP ports',
    () async {
      BlueClashBridge.ioaProcessScannerOverride = () async =>
          const <OsProcNode>[
            (pid: 1, ppid: 0, threads: 1, exe: 'SmartVPN.exe', path: ''),
          ];
      BlueClashBridge.ioaPortProbeOverride = (port) async =>
          port == 12639 || port == 12769;

      final first = await BlueClashBridge.refreshIoaEnvironment(force: true);
      expect(first.ioaRunning, isTrue);
      expect(first.httpPort, 12639);
      expect(BlueClashBridge.lastDetectedIoaRunning, isTrue);
      expect(BlueClashBridge.lastDetectedIoaHttpPort, 12639);

      BlueClashBridge.ioaPortProbeOverride = (port) async => port == 12679;
      final fallback = await BlueClashBridge.refreshIoaEnvironment(force: true);
      expect(fallback.ioaRunning, isTrue);
      expect(fallback.httpPort, 12679);

      BlueClashBridge.ioaProcessScannerOverride = () async =>
          const <OsProcNode>[
            (pid: 2, ppid: 0, threads: 1, exe: 'Cursor.exe', path: ''),
          ];
      final none = await BlueClashBridge.refreshIoaEnvironment(force: true);
      expect(none.ioaRunning, isFalse);
      expect(none.httpPort, 0);
    },
  );

  test(
    'applyCfg forces top-level ipv6 false safely unless explicitly overridden outside splitTunnel',
    () {
      final outDefault = BlueClashBridge.applyCfg(<String, dynamic>{
        'ipv6': true,
        'proxies': const <Map<String, dynamic>>[],
      });
      expect(outDefault['ipv6'], isFalse);

      final outOmitted = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': const <Map<String, dynamic>>[],
      });
      expect(outOmitted['ipv6'], isFalse);

      final outAllowed = BlueClashBridge.applyCfg(<String, dynamic>{
        'ipv6': true,
        'proxies': const <Map<String, dynamic>>[],
      }, allowIpv6Override: true);
      expect(outAllowed['ipv6'], isTrue);

      BlueClashBridge.splitTunnel = const SplitTunnelConfig(enabled: true);
      final outSplitOverride = BlueClashBridge.applyCfg(<String, dynamic>{
        'ipv6': true,
        'proxies': const <Map<String, dynamic>>[],
      }, allowIpv6Override: true);
      expect(outSplitOverride['ipv6'], isFalse);
    },
  );

  test(
    'applyCfg strips blocked corporate DNS under iOA while keeping normal non-iOA policy untouched',
    () {
      BlueClashBridge.lastDetectedIoaRunning = true;
      final out = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': 'SG-TCP',
            'type': 'vless',
            'server': '1.2.3.4',
            'port': 443,
          },
        ],
        'dns': <String, dynamic>{
          'enable': true,
          'ipv6': true,
          'default-nameserver': <String>['223.5.5.5', '8.8.8.8:53', '1.0.0.1'],
          'nameserver': <String>[
            'tls://223.5.5.5:853',
            'https://doh.pub/dns-query',
          ],
          'fallback': <String>['https://8.8.8.8/dns-query', '119.29.29.29'],
          'proxy-server-nameserver': <String>['1.0.0.1'],
        },
      });
      final dns = out['dns'] as Map<String, dynamic>;
      expect(dns['ipv6'], isFalse);
      expect(
        dns['default-nameserver'],
        equals(<String>['119.29.29.29', '114.114.114.114']),
      );
      expect(dns['nameserver'], equals(<String>['https://doh.pub/dns-query']));
      expect(dns['fallback'], equals(<String>['119.29.29.29']));
      expect(dns['proxy-server-nameserver'], isEmpty);
    },
  );

  test(
    'applyCfg injects deduplicated iOA HTTP fallback and ranks TCP -> iOA -> DIRECT ahead of UDP nodes',
    () {
      BlueClashBridge.lastDetectedIoaRunning = true;
      BlueClashBridge.lastDetectedIoaHttpPort = 12639;

      final mixedOut = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '🇭🇰 HK-HY2',
            'type': 'hysteria2',
            'server': '1.1.1.1',
            'port': 443,
          },
          <String, dynamic>{
            'name': '🇸🇬 SG-VLESS',
            'type': 'vless',
            'server': '2.2.2.2',
            'port': 443,
          },
        ],
      });

      final mixedGroups = (mixedOut['proxy-groups'] as List)
          .cast<Map<String, dynamic>>();
      final mixedHub =
          mixedGroups.firstWhere(
                (g) => g['name'] == BlueClashBridge.hubGroup,
              )['proxies']
              as List<dynamic>;
      expect(
        mixedHub.indexOf('🇸🇬 SG-VLESS'),
        lessThan(mixedHub.indexOf(BlueClashBridge.ioaHttpFallbackName)),
      );
      expect(
        mixedHub.indexOf(BlueClashBridge.ioaHttpFallbackName),
        lessThan(mixedHub.indexOf('DIRECT')),
      );
      expect(
        mixedHub.indexOf('DIRECT'),
        lessThan(mixedHub.indexOf('🇭🇰 HK-HY2')),
      );

      final udpOnlyOut = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': BlueClashBridge.ioaHttpFallbackName,
            'type': 'hysteria2',
            'server': '3.3.3.3',
            'port': 443,
          },
          <String, dynamic>{
            'name': '🇺🇸 US-TUIC',
            'type': 'tuic',
            'server': '4.4.4.4',
            'port': 443,
          },
        ],
      });

      const expectedFbName = '${BlueClashBridge.ioaHttpFallbackName} #2';
      expect(BlueClashBridge.activeIoaFallbackProxyName, expectedFbName);
      final udpProxies = (udpOnlyOut['proxies'] as List)
          .cast<Map<String, dynamic>>();
      final fbEntry = udpProxies.firstWhere((p) => p['name'] == expectedFbName);
      expect(fbEntry['type'], 'http');
      expect(fbEntry['server'], '127.0.0.1');
      expect(fbEntry['port'], 12639);

      final udpGroups = (udpOnlyOut['proxy-groups'] as List)
          .cast<Map<String, dynamic>>();
      final udpHub =
          udpGroups.firstWhere(
                (g) => g['name'] == BlueClashBridge.hubGroup,
              )['proxies']
              as List<dynamic>;
      expect(udpHub.first, expectedFbName);
      expect(
        udpHub.indexOf('DIRECT'),
        lessThan(udpHub.indexOf('🇺🇸 US-TUIC')),
      );

      final probe0 =
          udpGroups.firstWhere(
                (g) => g['name'] == BlueClashBridge.probeGroupAt(0),
              )['proxies']
              as List<dynamic>;
      expect(probe0.first, BlueClashBridge.hubGroup);
      expect(
        probe0.indexOf(expectedFbName),
        lessThan(probe0.indexOf('DIRECT')),
      );

      BlueClashBridge.lastDetectedIoaHttpPort = 0;
      final noHttpOut = BlueClashBridge.applyCfg(<String, dynamic>{
        'proxies': <Map<String, dynamic>>[
          <String, dynamic>{
            'name': '🇯🇵 JP-WG',
            'type': 'wireguard',
            'server': '5.5.5.5',
            'port': 51820,
          },
        ],
      });
      final noHttpGroups = (noHttpOut['proxy-groups'] as List)
          .cast<Map<String, dynamic>>();
      final noHttpHub =
          noHttpGroups.firstWhere(
                (g) => g['name'] == BlueClashBridge.hubGroup,
              )['proxies']
              as List<dynamic>;
      final noHttpProbe =
          noHttpGroups.firstWhere(
                (g) => g['name'] == BlueClashBridge.probeGroupAt(0),
              )['proxies']
              as List<dynamic>;
      expect(noHttpHub.first, 'DIRECT');
      expect(noHttpProbe.first, 'DIRECT');
    },
  );
}
