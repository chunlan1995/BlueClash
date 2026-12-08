import 'dart:io';

import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/models/clash_config.dart'
    show defaultTunMtu, minTunMtu, privateRouteAddress;
import 'package:yaml/yaml.dart';

enum SplitTunnelAndroidAppMode { excludeDirect, aiOnly }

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
  const SplitTunnelConfig({
    this.enabled = false,
    this.tunStack = 'mixed',
    this.tunMtu = 1500,
    this.strictRoute = false,
    this.excludeCidrs = defaultExcludeCidrs,
    this.directDomains = const <String>[],
    this.intranetDns = const <String>[],
    this.dnsFallback = true,
    this.autoDisableSystemProxy = true,
    this.androidAppMode = SplitTunnelAndroidAppMode.excludeDirect,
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

  static const List<String> _fallbackBootstrapDns = <String>[
    '223.5.5.5',
    '119.29.29.29',
  ];

  static const List<String> _fallbackMainDns = <String>[
    'system://',
    '223.5.5.5',
    '119.29.29.29',
  ];

  static const Set<String> validStacks = <String>{
    'mixed',
    'system',
    'gvisor',
    'mips',
  };

  final bool enabled;
  final String tunStack;
  final int tunMtu;
  final bool strictRoute;
  final List<String> excludeCidrs;
  final List<String> directDomains;
  final List<String> intranetDns;
  final bool dnsFallback;
  final bool autoDisableSystemProxy;
  final SplitTunnelAndroidAppMode androidAppMode;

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
    'enabled': enabled,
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
    final modeName = '${raw['androidAppMode'] ?? ''}'.trim();
    final appMode = modeName == SplitTunnelAndroidAppMode.aiOnly.name
        ? SplitTunnelAndroidAppMode.aiOnly
        : SplitTunnelAndroidAppMode.excludeDirect;
    return SplitTunnelConfig(
      enabled: raw['enabled'] == true,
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

  Map<String, dynamic> buildDnsConfig(Map<String, dynamic>? existing) {
    final dns = existing != null
        ? Map<String, dynamic>.from(existing)
        : <String, dynamic>{};
    final corp = intranetDns;
    final pureCorp = <String>[
      for (final s in corp)
        if (isPureIpOrSystemDns(s)) s,
    ];
    final List<String> defaultNs;
    final List<String> mainNs;
    if (corp.isEmpty) {
      defaultNs = List<String>.from(_fallbackBootstrapDns);
      mainNs = List<String>.from(_fallbackMainDns);
    } else if (dnsFallback) {
      defaultNs = _dedup(<String>[...pureCorp, ..._fallbackBootstrapDns]);
      mainNs = _dedup(<String>[...corp, ..._fallbackMainDns]);
    } else {
      defaultNs = pureCorp.isNotEmpty
          ? _dedup(pureCorp)
          : const <String>['system://'];
      mainNs = _dedup(corp);
    }
    dns
      ..['enable'] = true
      ..['ipv6'] = false
      ..['enhanced-mode'] = 'redir-host'
      ..['use-hosts'] = true
      ..['use-system-hosts'] = true
      ..['default-nameserver'] = defaultNs
      ..['nameserver'] = mainNs;
    if (directDomains.isNotEmpty) {
      final policy = <String, dynamic>{
        if (dns['nameserver-policy'] is Map)
          ...Map<String, dynamic>.from(dns['nameserver-policy'] as Map),
      };
      final policyServers = corp.isNotEmpty
          ? (dnsFallback
                ? _dedup(<String>[...corp, 'system://'])
                : _dedup(corp))
          : const <String>['system://', '223.5.5.5'];
      for (final d in directDomains) {
        policy['+.$d'] = policyServers;
      }
      dns['nameserver-policy'] = policy;
    }
    return dns;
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
  ];

  List<String> bypassDomainEntries() {
    final out = <String>[];
    for (final d in directDomains) {
      out.add('*.$d');
      out.add(d);
    }
    return _dedup(out);
  }

  String summaryText() {
    final parts = <String>[
      'TUN $tunStack',
      'MTU $tunMtu',
      'redir-host',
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
      ..writeln('  enable: true')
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
      'TUN ${next.tunStack} / MTU ${next.tunMtu}',
      '${next.excludeCidrs.length} 个排除网段',
      if (next.directDomains.isNotEmpty) '${next.directDomains.length} 个直连域',
      if (next.intranetDns.isNotEmpty) '${next.intranetDns.length} 个内网 DNS',
    ];
    return (
      ok: true,
      msg: '已导入并启用隧道分离：${msgParts.join('、')}',
      config: next,
      cidrCount: next.excludeCidrs.length,
      domainCount: next.directDomains.length,
      dnsCount: next.intranetDns.length,
      suggestsOverseas: suggestsOverseas,
    );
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
