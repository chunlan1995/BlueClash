import 'dart:convert';
import 'dart:io';

import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/models/clash_config.dart'
    show defaultTunMtu, minTunMtu, privateRouteAddress;
import 'package:yaml/yaml.dart';

enum SplitTunnelTransportMode { pac, portOnly, tun }

enum SplitTunnelPacScope { aiOnly, excludeIntranet }

enum SplitTunnelAndroidAppMode { proxyOnly, aiOnly, excludeDirect }

typedef SplitTunnelYamlImportResult = ({
  bool ok,
  String msg,
  SplitTunnelConfig config,
  int cidrCount,
  int domainCount,
  int dnsCount,
  bool suggestsOverseas,
});

class SplitTunnelConfig {
  static const int _schemaVersion = 2;

  const SplitTunnelConfig({
    this.enabled = false,
    this.transportMode = SplitTunnelTransportMode.portOnly,
    this.pacScope = SplitTunnelPacScope.aiOnly,
    this.tunStack = 'mixed',
    this.tunMtu = 1500,
    this.strictRoute = false,
    this.excludeCidrs = defaultExcludeCidrs,
    this.directDomains = const <String>[],
    this.intranetDns = const <String>[],
    this.dnsFallback = true,
    this.autoDisableSystemProxy = true,
    this.androidAppMode = SplitTunnelAndroidAppMode.aiOnly,
  });

  static const List<String> defaultExcludeCidrs = <String>[
    '0.0.0.0/8',
    '10.0.0.0/8',
    '100.64.0.0/10',
    '127.0.0.0/8',
    '169.254.0.0/16',
    '172.16.0.0/12',
    '192.168.0.0/16',
    '224.0.0.0/4',
    '255.255.255.255/32',
  ];

  static const Set<String> _nonDestinationRuleCidrs = <String>{
    '0.0.0.0/8',
    '127.0.0.0/8',
    '224.0.0.0/4',
    '255.255.255.255/32',
    'fc00::/7',
    'fe80::/10',
    'ff00::/8',
  };

  static const List<String> _fallbackPublicDns = <String>[
    '119.29.29.29',
    '114.114.114.114',
  ];

  static const Set<String> validStacks = <String>{
    'mixed',
    'system',
    'gvisor',
    'mips',
  };

  final bool enabled;
  final SplitTunnelTransportMode transportMode;
  final SplitTunnelPacScope pacScope;
  final String tunStack;
  final int tunMtu;
  final bool strictRoute;
  final List<String> excludeCidrs;
  final List<String> directDomains;
  final List<String> intranetDns;
  final bool dnsFallback;
  final bool autoDisableSystemProxy;
  final SplitTunnelAndroidAppMode androidAppMode;

  bool get usesDesktopTun =>
      enabled && transportMode == SplitTunnelTransportMode.tun;

  bool get usesDesktopPac =>
      enabled && transportMode == SplitTunnelTransportMode.pac;

  bool get usesDesktopPortOnly =>
      enabled && transportMode == SplitTunnelTransportMode.portOnly;

  bool get usesAndroidVpn =>
      !enabled || androidAppMode != SplitTunnelAndroidAppMode.proxyOnly;

  TunStack get resolvedTunStack => switch (tunStack.toLowerCase()) {
    'system' => TunStack.system,
    'gvisor' => TunStack.gvisor,
    'mips' => TunStack.mips,
    _ => TunStack.mixed,
  };

  List<String> get allExcludedCidrs =>
      _dedup(<String>[...excludeCidrs, ...privateRouteAddress]);

  List<String> get extraCustomCidrs {
    final baseSet = defaultExcludeCidrs.toSet();
    return <String>[
      for (final c in excludeCidrs)
        if (!baseSet.contains(c)) c,
    ];
  }

  bool get hasCustomData =>
      extraCustomCidrs.isNotEmpty ||
      directDomains.isNotEmpty ||
      intranetDns.isNotEmpty;

  SplitTunnelConfig copyWith({
    bool? enabled,
    SplitTunnelTransportMode? transportMode,
    SplitTunnelPacScope? pacScope,
    String? tunStack,
    int? tunMtu,
    bool? strictRoute,
    List<String>? excludeCidrs,
    List<String>? directDomains,
    List<String>? intranetDns,
    bool? dnsFallback,
    bool? autoDisableSystemProxy,
    SplitTunnelAndroidAppMode? androidAppMode,
  }) => SplitTunnelConfig(
    enabled: enabled ?? this.enabled,
    transportMode: transportMode ?? this.transportMode,
    pacScope: pacScope ?? this.pacScope,
    tunStack: _normalizeStack(tunStack ?? this.tunStack),
    tunMtu: (tunMtu ?? this.tunMtu).clamp(minTunMtu, defaultTunMtu),
    strictRoute: strictRoute ?? this.strictRoute,
    excludeCidrs: excludeCidrs != null
        ? _dedup(excludeCidrs.map(normalizeCidr).whereType<String>())
        : this.excludeCidrs,
    directDomains: directDomains != null
        ? _dedup(directDomains.map(normalizeDomain).whereType<String>())
        : this.directDomains,
    intranetDns: intranetDns != null
        ? _dedup(intranetDns.map(normalizeDnsServer).whereType<String>())
        : this.intranetDns,
    dnsFallback: dnsFallback ?? this.dnsFallback,
    autoDisableSystemProxy:
        autoDisableSystemProxy ?? this.autoDisableSystemProxy,
    androidAppMode: androidAppMode ?? this.androidAppMode,
  );

  Map<String, dynamic> toJson() => <String, dynamic>{
    'schemaVer': _schemaVersion,
    'enabled': enabled,
    'transportMode': transportMode.name,
    'pacScope': pacScope.name,
    'tunStack': tunStack,
    'tunMtu': tunMtu,
    'strictRoute': strictRoute,
    'excludeCidrs': excludeCidrs,
    'directDomains': directDomains,
    'intranetDns': intranetDns,
    'dnsFallback': dnsFallback,
    'autoDisableSystemProxy': autoDisableSystemProxy,
    'androidAppMode': androidAppMode.name,
  };

  factory SplitTunnelConfig.fromJson(Object? raw) {
    if (raw is! Map) return const SplitTunnelConfig();
    final schemaVer = raw['schemaVer'] is num
        ? (raw['schemaVer'] as num).toInt()
        : 1;
    final rawCidrs = raw['excludeCidrs'];
    final parsedCidrs = rawCidrs is List
        ? _dedup(rawCidrs.map((e) => normalizeCidr('$e')).whereType<String>())
        : defaultExcludeCidrs;
    final rawDomains = raw['directDomains'];
    final parsedDomains = rawDomains is List
        ? _dedup(
            rawDomains.map((e) => normalizeDomain('$e')).whereType<String>(),
          )
        : const <String>[];
    final rawDns = raw['intranetDns'];
    final parsedDns = rawDns is List
        ? _dedup(
            rawDns.map((e) => normalizeDnsServer('$e')).whereType<String>(),
          )
        : const <String>[];
    final tmName = '${raw['transportMode'] ?? ''}'.trim();
    final transport = schemaVer < _schemaVersion
        ? SplitTunnelTransportMode.portOnly
        : switch (tmName) {
            'pac' => SplitTunnelTransportMode.pac,
            'tun' => SplitTunnelTransportMode.tun,
            _ => SplitTunnelTransportMode.portOnly,
          };
    final psName = '${raw['pacScope'] ?? ''}'.trim();
    final scope =
        schemaVer >= _schemaVersion &&
            psName == SplitTunnelPacScope.excludeIntranet.name
        ? SplitTunnelPacScope.excludeIntranet
        : SplitTunnelPacScope.aiOnly;
    final modeName = '${raw['androidAppMode'] ?? ''}'.trim();
    final appMode = switch (modeName) {
      'proxyOnly' => SplitTunnelAndroidAppMode.proxyOnly,
      'excludeDirect' => SplitTunnelAndroidAppMode.excludeDirect,
      _ => SplitTunnelAndroidAppMode.aiOnly,
    };
    return SplitTunnelConfig(
      enabled: raw['enabled'] == true,
      transportMode: transport,
      pacScope: scope,
      tunStack: _normalizeStack('${raw['tunStack'] ?? 'mixed'}'),
      tunMtu: (raw['tunMtu'] is num ? (raw['tunMtu'] as num).toInt() : 1500)
          .clamp(minTunMtu, defaultTunMtu),
      strictRoute: raw['strictRoute'] == true,
      excludeCidrs: parsedCidrs.isEmpty ? defaultExcludeCidrs : parsedCidrs,
      directDomains: parsedDomains,
      intranetDns: parsedDns,
      dnsFallback: raw['dnsFallback'] != false,
      autoDisableSystemProxy: raw['autoDisableSystemProxy'] != false,
      androidAppMode: appMode,
    );
  }

  Map<String, dynamic> buildTunPatch(Map<String, dynamic>? existing) {
    final base = existing != null
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    base
      ..remove('route-address-set')
      ..remove('route-exclude-address-set')
      ..['stack'] = tunStack
      ..['mtu'] = tunMtu
      ..['auto-route'] = true
      ..['strict-route'] = strictRoute
      ..['auto-detect-interface'] = true
      ..['route-exclude-address'] = allExcludedCidrs;
    return base;
  }

  Map<String, dynamic> buildSnifferConfig() => <String, dynamic>{
    'enable': true,
    'override-destination': true,
    'force-dns-mapping': true,
    'parse-pure-ip': true,
    'sniff': <String, dynamic>{
      'HTTP': <String, dynamic>{
        'ports': <dynamic>[80, '8080-8880'],
        'override-destination': true,
      },
      'TLS': <String, dynamic>{
        'ports': <int>[443, 8443],
      },
      'QUIC': <String, dynamic>{
        'ports': <int>[443, 8443],
      },
    },
  };

  static const List<String> _builtinIntranetSuffixes = <String>[
    'local',
    'internal',
    'corp',
    'lan',
    'intranet',
    'home.arpa',
  ];

  static const String scopedListenerName = 'bc-scoped';

  static int scopedProxyPortOf(int mixedPort) {
    if (mixedPort <= 0 || mixedPort > 65535) return 7891;
    return mixedPort == 65535 ? 65534 : mixedPort + 1;
  }

  static List<Map<String, dynamic>> buildScopedListeners(int mixedPort) =>
      <Map<String, dynamic>>[
        <String, dynamic>{
          'name': scopedListenerName,
          'type': 'mixed',
          'listen': '127.0.0.1',
          'port': scopedProxyPortOf(mixedPort),
        },
      ];

  Map<String, dynamic> buildDnsConfig({required bool forTun}) {
    final corp = intranetDns;
    final pureCorp = <String>[
      for (final s in corp)
        if (isPureIpOrSystemDns(s)) s,
    ];
    final List<String> defaultNs;
    final List<String> mainNs;
    if (!forTun) {
      if (corp.isEmpty) {
        defaultNs = dnsFallback
            ? const <String>['system://', '119.29.29.29']
            : const <String>['system://'];
        mainNs = List<String>.from(defaultNs);
      } else if (dnsFallback) {
        defaultNs = _dedup(<String>[...pureCorp, '119.29.29.29']);
        mainNs = _dedup(<String>[...corp, '119.29.29.29']);
      } else {
        defaultNs = pureCorp.isNotEmpty
            ? _dedup(pureCorp)
            : const <String>['119.29.29.29'];
        mainNs = _dedup(corp);
      }
    } else if (corp.isEmpty) {
      defaultNs = List<String>.from(_fallbackPublicDns);
      mainNs = List<String>.from(defaultNs);
    } else if (dnsFallback) {
      defaultNs = _dedup(<String>[...pureCorp, ..._fallbackPublicDns]);
      mainNs = _dedup(<String>[...corp, ..._fallbackPublicDns]);
    } else {
      defaultNs = pureCorp.isNotEmpty
          ? _dedup(pureCorp)
          : const <String>['119.29.29.29'];
      mainNs = _dedup(corp);
    }
    final dns = <String, dynamic>{
      'enable': true,
      'ipv6': false,
      'enhanced-mode': 'redir-host',
      'use-hosts': true,
      'use-system-hosts': true,
      'default-nameserver': defaultNs,
      'proxy-server-nameserver': defaultNs,
      'nameserver': mainNs,
    };
    if (directDomains.isNotEmpty) {
      final policyServers = corp.isNotEmpty
          ? _dedup(corp)
          : (forTun
                ? const <String>['119.29.29.29']
                : const <String>['system://', '119.29.29.29']);
      dns['nameserver-policy'] = <String, dynamic>{
        for (final d in directDomains) '+.$d': policyServers,
      };
    }
    return dns;
  }

  String buildPacScript({required Iterable<String> aiDomains}) {
    final directDoms = _dedup(<String>[
      ...directDomains.map(normalizeDomain).whereType<String>(),
      ..._builtinIntranetSuffixes,
    ]);
    final aiDoms = _dedup(<String>[
      for (final raw in aiDomains)
        if (normalizeDomain(raw) case final d? when !directDoms.contains(d)) d,
    ]);
    final ipv4Cidrs = <(int, int)>[];
    for (final c in allExcludedCidrs) {
      final parsed = _parseIpv4CidrInts(c);
      if (parsed != null) ipv4Cidrs.add(parsed);
    }
    final cidrJson = jsonEncode(<List<int>>[
      for (final (net, mask) in ipv4Cidrs) <int>[net, mask],
    ]);
    final directJson = jsonEncode(directDoms);
    final aiJson = jsonEncode(aiDoms);
    const proxyRet =
        'PROXY 127.0.0.1:%mixed-port%; SOCKS5 127.0.0.1:%mixed-port%; DIRECT';
    final b = StringBuffer()
      ..writeln('var _DIRECT_DOMAINS = $directJson;')
      ..writeln('var _EXCLUDED_CIDRS = $cidrJson;');
    if (pacScope == SplitTunnelPacScope.aiOnly) {
      b.writeln('var _AI_DOMAINS = $aiJson;');
    }
    b
      ..writeln('function _ipToInt(ip) {')
      ..writeln("  var p = ip.split('.');")
      ..writeln('  if (p.length !== 4) return -1;')
      ..writeln(
        '  var a = parseInt(p[0], 10), b = parseInt(p[1], 10), c = parseInt(p[2], 10), d = parseInt(p[3], 10);',
      )
      ..writeln(
        '  if (isNaN(a) || isNaN(b) || isNaN(c) || isNaN(d) || a < 0 || a > 255 || b < 0 || b > 255 || c < 0 || c > 255 || d < 0 || d > 255) return -1;',
      )
      ..writeln(
        '  return ((((a << 24) >>> 0) | ((b << 16) >>> 0) | ((c << 8) >>> 0) | (d >>> 0)) >>> 0);',
      )
      ..writeln('}')
      ..writeln('function _matchDomain(h, list) {')
      ..writeln('  for (var i = 0; i < list.length; i++) {')
      ..writeln('    var d = list[i];')
      ..writeln(
        "    if (h === d || (h.length > d.length && h.slice(-d.length - 1) === '.' + d)) return true;",
      )
      ..writeln('  }')
      ..writeln('  return false;')
      ..writeln('}')
      ..writeln('function FindProxyForURL(url, host) {')
      ..writeln("  var h = (host || '').toLowerCase();")
      ..writeln(
        "  if (!h || isPlainHostName(h) || h === 'localhost' || h === '::1') return 'DIRECT';",
      )
      ..writeln("  if (_matchDomain(h, _DIRECT_DOMAINS)) return 'DIRECT';")
      ..writeln(r'  if (/^\d{1,3}(\.\d{1,3}){3}$/.test(h)) {')
      ..writeln('    var ip = _ipToInt(h);')
      ..writeln('    if (ip >= 0) {')
      ..writeln('      for (var i = 0; i < _EXCLUDED_CIDRS.length; i++) {')
      ..writeln(
        "        if (((ip & _EXCLUDED_CIDRS[i][1]) >>> 0) === _EXCLUDED_CIDRS[i][0]) return 'DIRECT';",
      )
      ..writeln('      }')
      ..writeln('    }')
      ..writeln('  }');
    if (pacScope == SplitTunnelPacScope.aiOnly) {
      b
        ..writeln("  if (_matchDomain(h, _AI_DOMAINS)) return '$proxyRet';")
        ..writeln("  return 'DIRECT';");
    } else {
      b.writeln("  return '$proxyRet';");
    }
    b.writeln('}');
    return b.toString();
  }

  String buildNoProxyList() {
    final items = <String>[
      'localhost',
      '127.0.0.1',
      '::1',
      for (final c in excludeCidrs)
        if (!_nonDestinationRuleCidrs.contains(c)) c,
      for (final d in directDomains) '.$d',
      for (final s in _builtinIntranetSuffixes) '.$s',
    ];
    return _dedup(items).join(',');
  }

  String buildChromiumBypassList() {
    final items = <String>[
      'localhost',
      '127.*',
      '::1',
      '<local>',
      for (final s in _builtinIntranetSuffixes) '*.$s',
      for (final c in excludeCidrs)
        if (!_nonDestinationRuleCidrs.contains(c)) c,
      for (final d in directDomains) ...<String>['*.$d', d],
    ];
    return _dedup(items).join(';');
  }

  Map<String, String> buildScopedProcessEnv({required int port}) {
    final httpUrl = 'http://127.0.0.1:$port';
    final socksUrl = 'socks5://127.0.0.1:$port';
    final noProxy = buildNoProxyList();
    return <String, String>{
      'HTTP_PROXY': httpUrl,
      'HTTPS_PROXY': httpUrl,
      'ALL_PROXY': socksUrl,
      'NO_PROXY': noProxy,
      'http_proxy': httpUrl,
      'https_proxy': httpUrl,
      'all_proxy': socksUrl,
      'no_proxy': noProxy,
    };
  }

  static bool isFirefoxLikeApp(String exeOrId) {
    final low = exeOrId.trim().toLowerCase();
    return low == 'firefox' ||
        low.contains('firefox') ||
        low.contains('zen') ||
        low.contains('waterfox') ||
        low.contains('librewolf') ||
        low.contains('floorp');
  }

  static bool isChromiumLikeApp(String exeOrId) {
    if (isFirefoxLikeApp(exeOrId)) return false;
    final low = exeOrId.trim().toLowerCase();
    return const <String>[
      'chrome',
      'msedge',
      'edge',
      'brave',
      'vivaldi',
      'opera',
      'arc',
      'chromium',
      'sunbrowser',
      'adspower',
      'bitbrowser',
      'morelogin',
      'hubstudio',
      'ixbrowser',
      'antigravity',
      'cursor',
      'windsurf',
      'trae',
      'kiro',
      'qoder',
      'chatgpt',
      'claude',
      'perplexity',
      'cherrystudio',
      'cherry studio',
      'chatbox',
    ].any(low.contains);
  }

  List<String> buildScopedLaunchArgs({
    required String exeOrId,
    required int port,
    String? isolatedProfileDir,
  }) {
    if (isFirefoxLikeApp(exeOrId)) {
      if (isolatedProfileDir == null || isolatedProfileDir.trim().isEmpty) {
        return const <String>[];
      }
      return <String>['-profile', isolatedProfileDir.trim(), '-no-remote'];
    }
    if (!isChromiumLikeApp(exeOrId)) {
      return const <String>[];
    }
    return <String>[
      if (isolatedProfileDir != null && isolatedProfileDir.trim().isNotEmpty)
        '--user-data-dir=${isolatedProfileDir.trim()}',
      '--proxy-server=http://127.0.0.1:$port',
      '--proxy-bypass-list=${buildChromiumBypassList()}',
    ];
  }

  String buildFirefoxIsolatedUserJs(int port) {
    final noProxy = buildNoProxyList().replaceAll('"', '');
    return <String>[
      'user_pref("network.proxy.type", 1);',
      'user_pref("network.proxy.http", "127.0.0.1");',
      'user_pref("network.proxy.http_port", $port);',
      'user_pref("network.proxy.ssl", "127.0.0.1");',
      'user_pref("network.proxy.ssl_port", $port);',
      'user_pref("network.proxy.socks", "127.0.0.1");',
      'user_pref("network.proxy.socks_port", $port);',
      'user_pref("network.proxy.socks_version", 5);',
      'user_pref("network.proxy.socks_remote_dns", true);',
      'user_pref("network.proxy.share_proxy_settings", false);',
      'user_pref("network.proxy.no_proxies_on", "$noProxy");',
    ].join('\n');
  }

  String buildCliEnvCommand({required int port, required bool isWindows}) {
    final httpUrl = 'http://127.0.0.1:$port';
    final socksUrl = 'socks5://127.0.0.1:$port';
    final noProxy = buildNoProxyList();
    if (isWindows) {
      return '\$env:HTTP_PROXY="$httpUrl"; '
          '\$env:HTTPS_PROXY="$httpUrl"; '
          '\$env:ALL_PROXY="$socksUrl"; '
          '\$env:NO_PROXY="$noProxy"';
    }
    return 'export HTTP_PROXY="$httpUrl" '
        'HTTPS_PROXY="$httpUrl" '
        'ALL_PROXY="$socksUrl" '
        'NO_PROXY="$noProxy"';
  }

  String buildPowerShellPromptCommand({required int port}) {
    final envSet = buildCliEnvCommand(port: port, isWindows: true);
    return '$envSet; Write-Host "BlueClash 隔离代理终端已就绪 -> 127.0.0.1:$port (内网自动直连)" -ForegroundColor Cyan';
  }

  static String _sanitizeCmdToken(String raw) =>
      raw.replaceAll(RegExp(r'[\r\n\x00"&|<>^%!`]'), '');

  static String _quotePosix(String raw) =>
      "'${raw.replaceAll(RegExp(r'[\r\n\x00]'), '').replaceAll("'", "'\\''")}'";

  String buildIsolatedLauncherScript({
    required bool isWindows,
    required bool isMacOS,
    required String label,
    required String exePath,
    required int port,
    String? isolatedProfileDir,
    String? wakeUri,
  }) {
    final trimmedExe = exePath.trim();
    if (trimmedExe.isEmpty ||
        trimmedExe.startsWith(r'\\') ||
        trimmedExe.startsWith('//') ||
        RegExp(r'[\r\n\x00]').hasMatch(trimmedExe)) {
      return '';
    }
    final args = buildScopedLaunchArgs(
      exeOrId: trimmedExe,
      port: port,
      isolatedProfileDir: isolatedProfileDir,
    );
    final httpUrl = 'http://127.0.0.1:$port';
    final socksUrl = 'socks5://127.0.0.1:$port';
    final noProxy = buildNoProxyList();
    if (isWindows) {
      final safeExe = _sanitizeCmdToken(trimmedExe);
      final safeArgs = args.map((a) => '"${_sanitizeCmdToken(a)}"').join(' ');
      final safeWake = wakeUri == null ? '' : _sanitizeCmdToken(wakeUri.trim());
      final lines = <String>[
        '@echo off',
        'chcp 65001 >nul',
        'setlocal',
        'set "HTTP_PROXY=$httpUrl"',
        'set "HTTPS_PROXY=$httpUrl"',
        'set "ALL_PROXY=$socksUrl"',
        'set "NO_PROXY=${_sanitizeCmdToken(noProxy)}"',
        'set "http_proxy=$httpUrl"',
        'set "https_proxy=$httpUrl"',
        'set "all_proxy=$socksUrl"',
        'set "no_proxy=${_sanitizeCmdToken(noProxy)}"',
        if (safeWake.isNotEmpty) ...<String>[
          'powershell -NoProfile -Command "if (-not (Test-NetConnection -ComputerName 127.0.0.1 -Port $port -WarningAction SilentlyContinue).TcpTestSucceeded) { exit 1 }" >nul 2>&1 || (start "" "$safeWake" & timeout /t 2 /nobreak >nul)',
        ],
        'start "" "$safeExe"${safeArgs.isEmpty ? '' : ' $safeArgs'}',
      ];
      return lines.join('\r\n');
    }
    final isAppBundle = isMacOS && trimmedExe.endsWith('.app');
    final launchLine = isAppBundle
        ? 'open -na ${_quotePosix(trimmedExe)}${args.isEmpty ? '' : ' --args ${args.map(_quotePosix).join(' ')}'}'
        : '${_quotePosix(trimmedExe)}${args.isEmpty ? '' : ' ${args.map(_quotePosix).join(' ')}'} >/dev/null 2>&1 &';
    final lines = <String>[
      '#!/bin/sh',
      'export HTTP_PROXY="$httpUrl" HTTPS_PROXY="$httpUrl" ALL_PROXY="$socksUrl" NO_PROXY=${_quotePosix(noProxy)}',
      'export http_proxy="$httpUrl" https_proxy="$httpUrl" all_proxy="$socksUrl" no_proxy=${_quotePosix(noProxy)}',
      if (wakeUri != null && wakeUri.trim().isNotEmpty)
        '${isMacOS ? 'open' : 'xdg-open'} ${_quotePosix(wakeUri.trim())} >/dev/null 2>&1 || true',
      launchLine,
    ];
    return lines.join('\n');
  }

  List<String> directCidrRules() {
    final out = <String>[];
    for (final c in excludeCidrs) {
      if (_nonDestinationRuleCidrs.contains(c)) continue;
      final isV6 = c.contains(':');
      out.add('${isV6 ? 'IP-CIDR6' : 'IP-CIDR'},$c,DIRECT,no-resolve');
    }
    return out;
  }

  List<String> directDomainRules() => <String>[
    for (final d in directDomains) 'DOMAIN-SUFFIX,$d,DIRECT',
    for (final s in _builtinIntranetSuffixes) 'DOMAIN-SUFFIX,$s,DIRECT',
  ];

  List<String> bypassDomainEntries() {
    final out = <String>[];
    for (final d in directDomains) {
      out.add('*.$d');
      out.add(d);
    }
    return _dedup(out);
  }

  String summaryText({required bool isAndroid, int port = 7890}) {
    final modeTag = isAndroid
        ? switch (androidAppMode) {
            SplitTunnelAndroidAppMode.proxyOnly =>
              '内网穿透 · 无 VPN 纯端口 (127.0.0.1:$port)',
            SplitTunnelAndroidAppMode.aiOnly => '内网穿透 · 仅白名单应用走 VPN',
            SplitTunnelAndroidAppMode.excludeDirect =>
              'VPN 路由排除 ($tunStack · MTU $tunMtu)',
          }
        : switch (transportMode) {
            SplitTunnelTransportMode.pac =>
              pacScope == SplitTunnelPacScope.aiOnly
                  ? '兼容 PAC · 仅 AI 域名走代理'
                  : '兼容 PAC · 排除内网',
            SplitTunnelTransportMode.portOnly =>
              '内网穿透 · 仅白名单走隔离口 (${scopedProxyPortOf(port)})，其余全不代理',
            SplitTunnelTransportMode.tun => 'TUN $tunStack · MTU $tunMtu',
          };
    final parts = <String>[
      modeTag,
      '排除 ${allExcludedCidrs.length} 网段',
      if (directDomains.isNotEmpty) '${directDomains.length} 直连域',
      if (intranetDns.isNotEmpty)
        '${intranetDns.length} 内网DNS${dnsFallback ? '（离网兜底）' : '（严格）'}',
    ];
    return parts.join(' · ');
  }

  String exportYamlSnippet() {
    final b = StringBuffer()
      ..writeln('tun:')
      ..writeln('  enable: ${transportMode == SplitTunnelTransportMode.tun}')
      ..writeln('  stack: "$tunStack"')
      ..writeln('  mtu: $tunMtu')
      ..writeln('  auto-route: true')
      ..writeln('  strict-route: $strictRoute')
      ..writeln('  auto-detect-interface: true')
      ..writeln('  route-exclude-address:');
    for (final c in excludeCidrs) {
      b.writeln('    - "$c"');
    }
    b
      ..writeln('dns:')
      ..writeln('  enable: true')
      ..writeln('  ipv6: false')
      ..writeln('  enhanced-mode: "redir-host"')
      ..writeln('  use-hosts: true')
      ..writeln('  use-system-hosts: true');
    if (intranetDns.isNotEmpty) {
      b.writeln('  nameserver:');
      for (final ns in intranetDns) {
        b.writeln('    - "$ns"');
      }
    }
    if (directDomains.isNotEmpty || extraCustomCidrs.isNotEmpty) {
      b.writeln('rules:');
      for (final r in directCidrRules()) {
        b.writeln('  - $r');
      }
      for (final r in directDomainRules()) {
        b.writeln('  - $r');
      }
    }
    return b.toString().trimRight();
  }

  static SplitTunnelYamlImportResult parseFromYaml(
    String rawText, {
    SplitTunnelConfig base = const SplitTunnelConfig(),
  }) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) {
      return (
        ok: false,
        msg: '请先粘贴包含 tun / dns / rules 的 YAML 配置',
        config: base,
        cidrCount: 0,
        domainCount: 0,
        dnsCount: 0,
        suggestsOverseas: false,
      );
    }

    String stack = base.tunStack;
    int mtu = base.tunMtu;
    bool strictRoute = base.strictRoute;
    final cidrs = <String>[];
    final domains = <String>[];
    final dnsList = <String>[];
    var parsedAnyField = false;
    var suggestsOverseas = false;

    void consumeRule(String rawRule) {
      final clean = rawRule.trim().replaceAll(RegExp(r'''^["']|["']$'''), '');
      if (clean.isEmpty) return;
      final parts = clean.split(',').map((e) => e.trim()).toList();
      if (parts.length < 2) return;
      final kind = parts[0].toUpperCase();
      final target = parts.length >= 3 ? parts[2].toUpperCase() : '';
      if ((kind == 'IP-CIDR' || kind == 'IP-CIDR6') && target == 'DIRECT') {
        final norm = normalizeCidr(parts[1]);
        if (norm != null) {
          cidrs.add(norm);
          parsedAnyField = true;
        }
      } else if ((kind == 'DOMAIN-SUFFIX' || kind == 'DOMAIN') &&
          target == 'DIRECT') {
        final norm = normalizeDomain(parts[1]);
        if (norm != null) {
          domains.add(norm);
          parsedAnyField = true;
        }
      } else if (kind == 'GEOSITE' &&
          parts[1].toLowerCase() == 'geolocation-!cn' &&
          target != 'DIRECT' &&
          target != 'REJECT' &&
          target != 'REJECT-DROP') {
        suggestsOverseas = true;
      }
    }

    bool parsedStructured = false;
    try {
      final doc = loadYaml(trimmed);
      if (doc is Map) {
        final tun = doc['tun'];
        if (tun is Map) {
          if (tun['stack'] != null) {
            stack = _normalizeStack('${tun['stack']}');
            parsedAnyField = true;
          }
          if (tun['mtu'] is num) {
            mtu = (tun['mtu'] as num).toInt().clamp(minTunMtu, defaultTunMtu);
            parsedAnyField = true;
          }
          if (tun['strict-route'] is bool) {
            strictRoute = tun['strict-route'] == true;
            parsedAnyField = true;
          }
          final excl = tun['route-exclude-address'];
          if (excl is List) {
            for (final item in excl) {
              final norm = normalizeCidr('$item');
              if (norm != null) {
                cidrs.add(norm);
                parsedAnyField = true;
              }
            }
          }
        }
        final dns = doc['dns'];
        if (dns is Map) {
          for (final key in const <String>[
            'nameserver',
            'default-nameserver',
          ]) {
            final list = dns[key];
            if (list is List) {
              for (final item in list) {
                final norm = normalizeDnsServer('$item');
                if (norm != null) {
                  dnsList.add(norm);
                  parsedAnyField = true;
                }
              }
            }
          }
        }
        final rules = doc['rules'];
        if (rules is List) {
          for (final r in rules) {
            consumeRule('$r');
          }
        }
        parsedStructured = parsedAnyField;
      }
    } catch (_) {}

    if (!parsedStructured) {
      final stackMatch = RegExp(
        r'\bstack\s*:\s*["'
        "'"
        r']?(mixed|system|gvisor|mips)\b',
        caseSensitive: false,
      ).firstMatch(trimmed);
      if (stackMatch != null) {
        stack = _normalizeStack(stackMatch.group(1)!);
        parsedAnyField = true;
      }
      final mtuMatch = RegExp(
        r'\bmtu\s*:\s*(\d{3,5})\b',
        caseSensitive: false,
      ).firstMatch(trimmed);
      if (mtuMatch != null) {
        final v = int.tryParse(mtuMatch.group(1)!);
        if (v != null) {
          mtu = v.clamp(minTunMtu, defaultTunMtu);
          parsedAnyField = true;
        }
      }
      final strictMatch = RegExp(
        r'\bstrict-route\s*:\s*(true|false)\b',
        caseSensitive: false,
      ).firstMatch(trimmed);
      if (strictMatch != null) {
        strictRoute = strictMatch.group(1)!.toLowerCase() == 'true';
        parsedAnyField = true;
      }

      for (final m in RegExp(
        r'''-\s*["']?((?:IP-CIDR6?|DOMAIN-SUFFIX|DOMAIN|GEOSITE)\s*,[^\s"']+)["']?''',
        caseSensitive: false,
      ).allMatches(trimmed)) {
        consumeRule(m.group(1)!);
      }

      final routeBlock = _extractInlineSection(
        trimmed,
        'route-exclude-address',
        const <String>[
          'dns:',
          'sniffer:',
          'rules:',
          'proxy-groups:',
          'proxies:',
        ],
      );
      if (routeBlock.isNotEmpty) {
        for (final m in RegExp(
          r'\b(\d{1,3}(?:\.\d{1,3}){3}/\d{1,2}|[0-9a-fA-F:]+/\d{1,3})\b',
        ).allMatches(routeBlock)) {
          final norm = normalizeCidr(m.group(1)!);
          if (norm != null) {
            cidrs.add(norm);
            parsedAnyField = true;
          }
        }
      }

      final dnsBlock = _extractInlineSection(trimmed, 'dns', const <String>[
        'sniffer:',
        'rules:',
        'proxy-groups:',
        'proxies:',
        'tun:',
      ]);
      if (dnsBlock.isNotEmpty) {
        for (final m in RegExp(
          r'''-\s*["']?((?:(?:https?|tls|quic|udp|tcp|system|dhcp)://)?[A-Za-z0-9._:\[\]-]+(?::\d+)?)["']?''',
          caseSensitive: false,
        ).allMatches(dnsBlock)) {
          final norm = normalizeDnsServer(m.group(1)!);
          if (norm != null &&
              (isPureIpOrSystemDns(norm) || norm.contains('://'))) {
            dnsList.add(norm);
            parsedAnyField = true;
          }
        }
      }
    }

    if (!parsedAnyField) {
      return (
        ok: false,
        msg: '未识别到有效的 tun / dns / 直连规则，请确认粘贴内容格式',
        config: base,
        cidrCount: 0,
        domainCount: 0,
        dnsCount: 0,
        suggestsOverseas: false,
      );
    }

    final mergedCidrs = _dedup(<String>[...defaultExcludeCidrs, ...cidrs]);
    final mergedDomains = _dedup(domains);
    final mergedDns = _dedup(dnsList);
    final next = base.copyWith(
      enabled: true,
      tunStack: stack,
      tunMtu: mtu,
      strictRoute: strictRoute,
      excludeCidrs: mergedCidrs,
      directDomains: mergedDomains.isNotEmpty
          ? mergedDomains
          : base.directDomains,
      intranetDns: mergedDns.isNotEmpty ? mergedDns : base.intranetDns,
    );
    final msgParts = <String>[
      '${next.excludeCidrs.length} 个排除网段',
      if (next.directDomains.isNotEmpty) '${next.directDomains.length} 个直连域',
      if (next.intranetDns.isNotEmpty) '${next.intranetDns.length} 个内网 DNS',
    ];
    return (
      ok: true,
      msg: '已导入并启用内网穿透：${msgParts.join('、')}',
      config: next,
      cidrCount: next.excludeCidrs.length,
      domainCount: next.directDomains.length,
      dnsCount: next.intranetDns.length,
      suggestsOverseas: suggestsOverseas,
    );
  }

  static (int, int)? _parseIpv4CidrInts(String cidr) {
    final slash = cidr.indexOf('/');
    if (slash <= 0 || slash == cidr.length - 1) return null;
    final ip = InternetAddress.tryParse(cidr.substring(0, slash));
    final prefix = int.tryParse(cidr.substring(slash + 1));
    if (ip == null ||
        ip.type != InternetAddressType.IPv4 ||
        prefix == null ||
        prefix < 0 ||
        prefix > 32) {
      return null;
    }
    final b = ip.rawAddress;
    final addr =
        ((b[0] << 24) | (b[1] << 16) | (b[2] << 8) | b[3]) & 0xFFFFFFFF;
    final mask = prefix == 0 ? 0 : ((0xFFFFFFFF << (32 - prefix)) & 0xFFFFFFFF);
    return (addr & mask, mask);
  }

  static String _extractInlineSection(
    String source,
    String key,
    List<String> stopKeys,
  ) {
    final startMatch = RegExp(
      r'(?:^|\s)' + RegExp.escape(key) + r'\s*:',
      caseSensitive: false,
    ).firstMatch(source);
    if (startMatch == null) return '';
    final start = startMatch.end;
    var end = source.length;
    final lower = source.toLowerCase();
    for (final stop in stopKeys) {
      final idx = lower.indexOf(stop.toLowerCase(), start);
      if (idx >= 0 && idx < end) end = idx;
    }
    return source.substring(start, end);
  }

  static String _normalizeStack(String raw) {
    final s = raw.trim().toLowerCase();
    return validStacks.contains(s) ? s : 'mixed';
  }

  static String? normalizeCidr(String raw) {
    final clean = raw.trim().replaceAll(RegExp(r'''^["']|["']$'''), '');
    final slash = clean.indexOf('/');
    if (slash <= 0 || slash == clean.length - 1) return null;
    final host = clean.substring(0, slash).trim();
    final prefix = int.tryParse(clean.substring(slash + 1).trim());
    if (prefix == null) return null;
    final ip = InternetAddress.tryParse(host);
    if (ip == null) return null;
    final maxPrefix = ip.type == InternetAddressType.IPv6 ? 128 : 32;
    if (prefix < 0 || prefix > maxPrefix) return null;
    return '${ip.address}/$prefix';
  }

  static String? normalizeDomain(String raw) {
    var s = raw
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'''^["']|["']$'''), '')
        .replaceFirst(RegExp(r'^\+\.'), '')
        .replaceFirst(RegExp(r'^\*\.'), '')
        .replaceFirst(RegExp(r'^\.'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
    if (s.isEmpty ||
        !s.contains('.') ||
        s.contains(',') ||
        s.contains(' ') ||
        s.contains('/')) {
      return null;
    }
    if (!RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)+$').hasMatch(s)) return null;
    return s;
  }

  static String? normalizeDnsServer(String raw) {
    final s = raw.trim().replaceAll(RegExp(r'''^["']|["']$'''), '');
    if (s.isEmpty || s.contains(',') || s.contains(' ')) return null;
    final lower = s.toLowerCase();
    if (lower == 'system' || lower == 'system://') return 'system://';
    if (lower.startsWith('dhcp://') ||
        lower.startsWith('udp://') ||
        lower.startsWith('tcp://') ||
        lower.startsWith('tls://') ||
        lower.startsWith('https://') ||
        lower.startsWith('quic://')) {
      return s;
    }
    final ip = InternetAddress.tryParse(s);
    if (ip != null) return ip.address;
    final colon = s.lastIndexOf(':');
    if (colon > 0 && colon < s.length - 1) {
      final host = s.substring(0, colon).replaceAll(RegExp(r'^\[|\]$'), '');
      final port = int.tryParse(s.substring(colon + 1));
      if (port != null &&
          port > 0 &&
          port <= 65535 &&
          InternetAddress.tryParse(host) != null) {
        return s;
      }
    }
    return null;
  }

  static bool isPureIpOrSystemDns(String server) {
    final s = server.trim().toLowerCase();
    if (s == 'system://' || s == 'system') return true;
    var host = s;
    final schemeIdx = host.indexOf('://');
    if (schemeIdx >= 0) {
      host = host.substring(schemeIdx + 3);
    }
    final slashIdx = host.indexOf('/');
    if (slashIdx >= 0) host = host.substring(0, slashIdx);
    final hashIdx = host.indexOf('#');
    if (hashIdx >= 0) host = host.substring(0, hashIdx);
    if (host.startsWith('[')) {
      final close = host.indexOf(']');
      if (close > 0) host = host.substring(1, close);
    } else {
      final colon = host.indexOf(':');
      if (colon > 0 && host.indexOf(':', colon + 1) < 0) {
        host = host.substring(0, colon);
      }
    }
    return InternetAddress.tryParse(host) != null;
  }

  static List<String> _dedup(Iterable<String> items) {
    final seen = <String>{};
    return <String>[
      for (final x in items)
        if (x.isNotEmpty && seen.add(x)) x,
    ];
  }
}
