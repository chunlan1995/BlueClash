// ignore_for_file: require_trailing_commas, lines_longer_than_80_chars, unawaited_futures, curly_braces_in_flow_control_structures, invalid_use_of_protected_member
part of 'smart_guardian.dart';

final RegExp _guardianIpv4Rx = RegExp(r'\b(\d{1,3}(?:\.\d{1,3}){3})\b');
final RegExp _guardianPathSepRx = RegExp(r'[/\\]');
final RegExp _guardianTrailBsRx = RegExp(r'[\\*]+$');

bool _sameConnLists(List<ConnSnap> a, List<ConnSnap> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

extension GuardianCoreExt on GuardianNotifier {
  Future<void> moveAppToFallback({
    required String label,
    String browserId = '',
    String companionId = '',
    String exe = '',
    String path = '',
    String pkg = '',
    bool forceDirectBypass = false,
  }) async {
    if (companionId.isNotEmpty) {
      await rmCompanionRule(companionId, pinDirect: true);
      return;
    }
    if (browserId.isNotEmpty) {
      final b = _B.browserEnvs.where((x) => x.id == browserId).firstOrNull;
      if (b != null && b.enabled) {
        await togBrowserEnv(browserId);
        return;
      }
    }
    final enBrowser = _B.findEnabledBrowserEnv(exe, path, pkg);
    if (enBrowser != null && !forceDirectBypass) {
      await togBrowserEnv(enBrowser.id);
      return;
    }
    final cpRec = _B.findActiveCompanionRule(exe, path);
    if (cpRec != null) {
      await rmCompanionRule(cpRec.id, pinDirect: true);
      return;
    }
    final dir = path.isNotEmpty ? _B.safeDir(path) : '';
    final ce = exe.trim();
    final cp = pkg.trim();
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        () {
          final rest = v.customApps
              .where(
                (a) =>
                    !_B.matchVendorAppItem(a, ce, path, cp) &&
                    !_smTg(
                      itemPkg: a.pkg,
                      itemExe: a.exe,
                      itemDir: a.dir,
                      cp: cp,
                      ce: ce,
                      dir: dir,
                    ),
              )
              .toList();
          return rest.length == v.customApps.length
              ? v
              : _copyV(v, customApps: rest);
        }(),
    ];
    final fltRules = _B.appRules
        .where(
          (w) =>
              !_B.matchAppEntry(w, ce, path, cp) &&
              !_smTg(
                itemPkg: w.pkg,
                itemExe: w.exe,
                itemDir: w.dir,
                cp: cp,
                ce: ce,
                dir: dir,
              ),
        )
        .toList();
    final stBIn = _B.matchVendorProcess(ce, path, cp) != null;
    if (stBIn || forceDirectBypass) {
      final id = cp.isNotEmpty
          ? 'pkg:${cp.toLowerCase()}'
          : (ce.isNotEmpty
                ? 'exe:${ce.toLowerCase()}'
                : 'dir:${dir.toLowerCase()}');
      if (id != 'dir:') {
        final dirEnt = (
          id: id,
          label: label,
          exe: ce,
          dir: dir,
          pkg: cp,
          exit: 'DIRECT',
        );
        await _B.saveAppRules(ref, <AppRuleEntry>[
          dirEnt,
          ...fltRules,
        ], onStatusChanged: _emit);
      }
    } else {
      await _B.saveAppRules(ref, fltRules, onStatusChanged: _emit);
    }
    if (_B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchSpecFields(
          rulePkg: cp,
          ruleExe: ce,
          ruleDir: dir,
          proc: c.proc,
          path: c.procPath,
        )) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _emit();
    _log(
      LogCat.core,
      '已移至兜底分类: $label',
      stBIn || forceDirectBypass ? '已设为兜底物理直连并持久化更新记录' : '已从代理配置移除记录，恢复走全局兜底',
      true,
    );
    unawaited(_tf());
  }

  Future<void> setStandaloneAppProxy({
    required String label,
    required String exitCode,
    String exe = '',
    String path = '',
    String pkg = '',
  }) async {
    final dir = path.isNotEmpty ? _B.safeDir(path) : '';
    final ce = exe.trim();
    final cp = pkg.trim();
    if (ce.isEmpty && cp.isEmpty && dir.isEmpty) return;
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        () {
          final rest = v.customApps
              .where(
                (a) => !_smTg(
                  itemPkg: a.pkg,
                  itemExe: a.exe,
                  itemDir: a.dir,
                  cp: cp,
                  ce: ce,
                  dir: dir,
                ),
              )
              .toList();
          return rest.length == v.customApps.length
              ? v
              : _copyV(v, customApps: rest);
        }(),
    ];
    final restRules = _B.appRules
        .where(
          (w) => !_smTg(
            itemPkg: w.pkg,
            itemExe: w.exe,
            itemDir: w.dir,
            cp: cp,
            ce: ce,
            dir: dir,
          ),
        )
        .toList();
    final id = cp.isNotEmpty
        ? 'pkg:${cp.toLowerCase()}'
        : (ce.isNotEmpty
              ? 'exe:${ce.toLowerCase()}'
              : 'dir:${dir.toLowerCase()}');
    final entry = (
      id: id,
      label: label,
      exe: ce,
      dir: dir,
      pkg: cp,
      exit: exitCode,
    );
    await _B.saveAppRules(ref, <AppRuleEntry>[
      entry,
      ...restRules,
    ], onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      final want = _B.exitTargetOf(exitCode);
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchAppEntry(entry, c.proc, c.procPath) &&
            !c.chains.contains(want)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _emit();
    _log(
      LogCat.core,
      '已加入被代理分类: $label → ${_B.regLblOf(exitCode)}',
      '独立主进程代理规则已保存（其拉起的伴生进程也将自动纳管）',
      true,
    );
    if (!Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    unawaited(_tf());
  }

  Future<void> addManualInputToVendor(String rawInput, String vendorId) async {
    final v = rawInput.trim().replaceAll('"', '');
    if (v.isEmpty) return;
    if (Platform.isAndroid &&
        v.contains('.') &&
        !v.contains('/') &&
        !v.contains('\\') &&
        !v.toLowerCase().endsWith('.exe')) {
      await dispatchToVendor(vendorId: vendorId, label: v, pkg: v);
      return;
    }
    final norm = v.replaceAll('/', '\\');
    if (norm.contains('\\')) {
      if (norm.toLowerCase().endsWith('.exe')) {
        final exe = norm.split('\\').last;
        await dispatchToVendor(
          vendorId: vendorId,
          label: exe,
          exe: exe,
          path: norm,
        );
      } else {
        final folder = norm.replaceAll(_guardianTrailBsRx, '');
        final name = '${folder.split('\\').last} (目录)';
        await dispatchToVendor(
          vendorId: vendorId,
          label: name,
          path: '$folder\\__dir__.exe',
        );
      }
      return;
    }
    final exe = v.contains('.') ? v : '$v.exe';
    await dispatchToVendor(vendorId: vendorId, label: exe, exe: exe);
  }

  void setAuto(bool v) {
    _B.autoFo = v;
    unawaited(_B.savePrefs());
    _log(LogCat.core, v ? '已开启超时同段无缝容灾' : '已关闭超时自动容灾', '阈值: ${_B.limitMs}ms');
  }

  void setAutoHeal(bool v) {
    _B.autoHeal = v;
    unawaited(_B.savePrefs());
    _log(
      LogCat.core,
      v ? '已开启 IP 阻断动态补录自愈' : '已暂停 IP 阻断动态补录',
      '自动检测连接超时目标并补充路由',
    );
  }

  void setLimit(int ms) {
    _B.limitMs = ms;
    unawaited(_B.savePrefs());
    _log(LogCat.core, '容灾延迟阈值设为 ${ms}ms', '>= ${ms}ms 触发同IP/同/24/同/16无缝转接');
  }

  void rstTrf() {
    _pr.clear();
    _proxyB = _directB = _upR = _dnR = _vR = _fR = _dR = 0;
    _procsL = const <ProcStat>[];
    _wave = List<WavePt>.filled(28, (
      vBps: 0,
      fBps: 0,
      dBps: 0,
    ), growable: true);
    _log(LogCat.core, '已清零当次累计代理与直连流量', '');
  }

  void clrLog() {
    _logs = const <LogItem>[];
    _emit();
  }

  Future<void> chkNow() => _tp(true);
  void _log(LogCat cat, String title, String detail, [bool hot = false]) {
    _logs = <LogItem>[
      (
        id: _seq++,
        time: DateTime.now(),
        cat: cat,
        title: title,
        detail: detail,
        hot: hot,
      ),
      ..._logs.take(199),
    ];
    _emit();
  }

  bool _pub4(String ip) {
    final a = InternetAddress.tryParse(ip);
    if (a == null ||
        a.type != InternetAddressType.IPv4 ||
        a.rawAddress.length != 4) {
      return false;
    }
    final b0 = a.rawAddress[0];
    final b1 = a.rawAddress[1];
    if (b0 == 0 || b0 == 10 || b0 == 127 || b0 >= 224) return false;
    if (b0 == 192 && b1 == 168) return false;
    if (b0 == 172 && b1 >= 16 && b1 <= 31) return false;
    if (b0 == 100 && b1 >= 64 && b1 <= 127) return false;
    if (b0 == 169 && b1 == 254) return false;
    if (b0 == 198 && (b1 == 18 || b1 == 19)) return false;
    return true;
  }

  Future<void> _lrnDir(VendorSpec v, String procPath) async {
    if (Platform.isAndroid || procPath.trim().isEmpty) return;
    final dir = _B.safeDir(procPath);
    if (dir.isEmpty) return;
    final dLow = dir.toLowerCase();
    if (v.learnedDirs.any((x) => x.toLowerCase() == dLow)) return;
    if (v.customApps.any((a) => a.dir.toLowerCase() == dLow)) return;
    final prbCh = '$dir\\__helper_probe__.exe';
    for (final rx in v.pathRx) {
      if (RegExp(
        rx.replaceFirst('(?i)', ''),
        caseSensitive: false,
      ).hasMatch(prbCh)) {
        return;
      }
    }
    _B.vendors = <VendorSpec>[
      for (final item in _B.vendors)
        if (item.id == v.id)
          _copyV(item, learnedDirs: <String>[dir, ...item.learnedDirs.take(23)])
        else
          item,
    ];
    _log(
      LogCat.core,
      '已自动绑定 ${v.name} 安装目录整包代理',
      '目录: $dir（旗下子进程统一走 ${_B.regLblOf(v.defEx)}）',
      true,
    );
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
  }

  Future<void> _brgTr(
    LiveChildOwner childOwner,
    String host,
    String ip,
    String connId,
  ) async {
    final dom = host.trim().toLowerCase();
    final key = dom.isNotEmpty ? 'd:$dom' : (_pub4(ip) ? 'i:$ip' : '');
    final target = childOwner.ownerKind == 'vendor'
        ? _B.vendors.where((v) => v.id == childOwner.ownerId).firstOrNull
        : _B.vendors.where((v) => v.enabled).firstOrNull;
    if (target == null || !target.enabled) return;
    if (key.isEmpty || !_brgHs.add(key)) return;
    if (_brgHs.length > 256) {
      _brgHs.remove(_brgHs.first);
    }
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == target.id)
          _copyV(
            v,
            subs: dom.isNotEmpty
                ? <SublaneSpec>[
                    (
                      id: 'tr_${DateTime.now().millisecondsSinceEpoch}',
                      name: '伴生桥接 · $dom',
                      domains: <String>[dom],
                      exit: childOwner.exitCode,
                    ),
                    ...v.subs,
                  ]
                : v.subs,
            healed: (dom.isEmpty && _pub4(ip))
                ? <String>[ip, ...v.hIps.where((x) => x != ip).take(47)]
                : v.hIps,
          )
        else
          v,
    ];
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    await _B.closeConn(ref, connId);
    _log(
      LogCat.conn,
      '🧬 伴生壳层动态查漏补缺: ${dom.isNotEmpty ? dom : ip} → ${childOwner.ownerName}',
      '拉起链路: ${childOwner.chain} · 已转入 ${_B.regLblOf(childOwner.exitCode)}',
      true,
    );
  }

  Future<void> _recBlk(
    String ip,
    String proc,
    String path,
    String host,
    String reason,
  ) async {
    if (!_B.autoHeal ||
        (!Platform.isAndroid && _B.splitTunnel.usesDesktopPortOnly) ||
        !_pub4(ip) ||
        _hlSn.contains(ip)) {
      return;
    }
    final ipCc = _B.lookupIpSync(ip);
    if (ipCc == 'CN' || ipCc == 'ANYCAST') {
      return;
    }
    if (_B.findAppRule(proc, path)?.exit == 'DIRECT') return;
    final target = _B.matchV(proc, path, host);
    if (target == null || !target.enabled) return;
    _hlSn.add(ip);
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == target.id)
          _copyV(
            v,
            healed: <String>[ip, ...v.hIps.where((x) => x != ip).take(47)],
          )
        else
          v,
    ];
    _log(
      LogCat.heal,
      '阻断自愈补录 $ip → ${target.name} (${_B.regLblOf(target.defEx)})',
      '$reason${host.isNotEmpty ? " · $host" : ""}',
      true,
    );
    final now = DateTime.now();
    if (_lhSyn == null || now.difference(_lhSyn!).inSeconds >= 6) {
      _lhSyn = now;
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    } else {
      unawaited(_B.savePrefs());
    }
  }

  EndpointMeta _pm(String n) {
    final c = _ec[n],
        wIp = _B.whoamiExitIpOf(n),
        effIp = wIp.isNotEmpty ? wIp : (c?.ip ?? '');
    final (rc, rl) = _B.resolveReg(n, c?.raw ?? '', effIp);
    if (c != null) {
      final a = wIp.isNotEmpty ? InternetAddress.tryParse(wIp) : null;
      final s24 =
          (a != null &&
              a.type == InternetAddressType.IPv4 &&
              a.rawAddress.length == 4)
          ? '${a.rawAddress[0]}.${a.rawAddress[1]}.${a.rawAddress[2]}.0/24'
          : c.s24;
      final s16 =
          (a != null &&
              a.type == InternetAddressType.IPv4 &&
              a.rawAddress.length == 4)
          ? '${a.rawAddress[0]}.${a.rawAddress[1]}.0.0/16'
          : c.s16;
      return (ip: effIp, s24: s24, s16: s16, rc: rc, rl: rl, raw: c.raw);
    }
    return (ip: effIp, s24: null, s16: null, rc: rc, rl: rl, raw: '');
  }

  Future<EndpointMeta> _rm(String n, [bool force = false]) async {
    await _B.ensureGeoIpLoaded();
    final wIp = _B.whoamiExitIpOf(n);
    final pv = _ec[n], now = DateTime.now();
    if (wIp.isNotEmpty) {
      final a = InternetAddress.tryParse(wIp);
      final s24 =
          (a != null &&
              a.type == InternetAddressType.IPv4 &&
              a.rawAddress.length == 4)
          ? '${a.rawAddress[0]}.${a.rawAddress[1]}.${a.rawAddress[2]}.0/24'
          : pv?.s24;
      final s16 =
          (a != null &&
              a.type == InternetAddressType.IPv4 &&
              a.rawAddress.length == 4)
          ? '${a.rawAddress[0]}.${a.rawAddress[1]}.0.0/16'
          : pv?.s16;
      final raw = pv?.raw ?? '';
      final (rc, rl) = _B.resolveReg(n, raw, wIp);
      return _ec[n] = (ip: wIp, s24: s24, s16: s16, rc: rc, rl: rl, raw: raw);
    }
    if (!force &&
        pv != null &&
        pv.ip.isNotEmpty &&
        _B.lookupIpSync(pv.ip).isNotEmpty) {
      final (rc, rl) = _B.resolveReg(n, pv.raw, pv.ip);
      return _ec[n] = (
        ip: pv.ip,
        s24: pv.s24,
        s16: pv.s16,
        rc: rc,
        rl: rl,
        raw: pv.raw,
      );
    }
    if (!force && _er[n] != null && now.isBefore(_er[n]!)) return _pm(n);
    var srv = await _B.queryServer(ref, n);
    if (srv.isEmpty) srv = pv?.raw ?? '';
    if (srv.isEmpty) {
      _er[n] = now.add(const Duration(seconds: 4));
      final (rc0, rl0) = _B.resolveReg(n, '', '');
      return _ec[n] = (ip: '', s24: null, s16: null, rc: rc0, rl: rl0, raw: '');
    }
    var a = InternetAddress.tryParse(srv);
    if (a == null) {
      try {
        final r = await InternetAddress.lookup(
          srv,
        ).timeout(const Duration(milliseconds: 1200));
        if (r.isNotEmpty) {
          a = r.firstWhere(
            (x) => x.type == InternetAddressType.IPv4,
            orElse: () => r.first,
          );
        }
      } catch (_) {}
    }
    String? s24;
    String? s16;
    if (a != null &&
        a.type == InternetAddressType.IPv4 &&
        a.rawAddress.length == 4) {
      final b = a.rawAddress;
      s24 = '${b[0]}.${b[1]}.${b[2]}.0/24';
      s16 = '${b[0]}.${b[1]}.0.0/16';
    } else if (a != null &&
        a.type == InternetAddressType.IPv6 &&
        a.rawAddress.length == 16) {
      final b = a.rawAddress;
      String h(int i) =>
          ((b[i] << 8) | b[i + 1]).toRadixString(16).padLeft(4, '0');
      s24 = '${h(0)}:${h(2)}:${h(4)}:${h(6)}::/64';
      s16 = '${h(0)}:${h(2)}:${h(4)}::/48';
    }
    if (a == null) _er[n] = now.add(const Duration(seconds: 8));
    final ipStr = a?.address ?? '';
    if (ipStr.isNotEmpty) {
      _B.resolvedNodeIpCache[n] = ipStr;
      final cc = _B.lookupIpSync(ipStr);
      if (cc.length == 2 &&
          cc != 'CN' &&
          cc != 'ANYCAST' &&
          srv.trim().isNotEmpty)
        _B.ipGeoCache['srv:${srv.trim().toLowerCase()}'] = cc;
    }
    final (rc, rl) = _B.resolveReg(n, srv, ipStr);
    return _ec[n] = (ip: ipStr, s24: s24, s16: s16, rc: rc, rl: rl, raw: srv);
  }

  Future<Map<String, EndpointMeta>> _resB(
    List<String> ns, [
    bool force = false,
  ]) async {
    final out = <String, EndpointMeta>{};
    for (var i = 0; i < ns.length; i += 4) {
      final ch = ns.skip(i).take(4).toList();
      final rs = await Future.wait(ch.map((n) => _rm(n, force)));
      for (var j = 0; j < ch.length; j++) {
        out[ch[j]] = rs[j];
      }
    }
    return out;
  }

  (MatchTier, String) _tier(EndpointMeta? r, EndpointMeta m, String tr) {
    if (r != null && r.ip.isNotEmpty && m.ip == r.ip) {
      return (MatchTier.sameIp, m.ip);
    }
    if (r != null && r.s24 != null && m.s24 == r.s24) {
      return (MatchTier.s24, m.s24!);
    }
    if (r != null && r.s16 != null && m.s16 == r.s16) {
      return (MatchTier.s16, m.s16!);
    }
    if (m.rc == tr) {
      return (MatchTier.region, m.ip.isNotEmpty ? '${m.rl} ${m.ip}' : m.rl);
    }
    return (MatchTier.global, m.rl);
  }

  Future<void> _bg(List<String> prioNs, List<String> allNs) async {
    if (_br) return;
    _br = true;
    try {
      await _B.ensureGeoIpLoaded();
      final now = DateTime.now();
      bool need(String n) =>
          _B.whoamiExitIpOf(n).isEmpty &&
          (_ec[n]?.ip.isEmpty ?? true) &&
          (_er[n] == null || !now.isBefore(_er[n]!));
      final p = prioNs.where(need).toList(),
          q = <String>[...p, ...allNs.where((n) => !p.contains(n) && need(n))];
      for (var i = 0; i < q.length; i += 16) {
        await _resB(q.skip(i).take(16).toList());
      }
      final unknownIps = <String>{
        for (final n in allNs)
          if (_B.whoamiExitIpOf(n).isEmpty &&
              (_ec[n]?.ip.isNotEmpty ?? false) &&
              _B.lookupIpSync(_ec[n]!.ip).isEmpty)
            _ec[n]!.ip,
      };
      if (unknownIps.isNotEmpty) {
        await _B.scanGeoDatBatch(unknownIps);
        final still = <String>[
          for (final ip in unknownIps)
            if (_B.lookupIpSync(ip).isEmpty) ip,
        ];
        if (still.isNotEmpty) await _B.fetchOnlineGeoBatch(still);
        for (final n in allNs) {
          final c = _ec[n];
          if (c != null && c.ip.isNotEmpty && c.raw.isNotEmpty) {
            final cc = _B.lookupIpSync(c.ip);
            if (cc.length == 2 && cc != 'CN' && cc != 'ANYCAST')
              _B.ipGeoCache['srv:${c.raw.toLowerCase()}'] = cc;
          }
        }
        await _B.savePrefs();
      }
      if (q.isNotEmpty || unknownIps.isNotEmpty) await _rcGs();
    } catch (_) {
    } finally {
      _br = false;
    }
  }

  Future<int> _apReg({
    required String rc,
    required String newNode,
    required bool isGlobalHub,
  }) async {
    if (newNode.isEmpty || _B.isManagedGroup(newNode)) return 0;
    _B.stkNs[rc] = newNode;
    if (isGlobalHub) {
      _B.regCode = rc;
    }
    unawaited(_B.savePrefs());
    final oldNs = <String>{};
    var ndSync = false;
    if (_B.mRegs.contains(rc)) {
      final rRes = await _B.switchGroupProxy(
        ref,
        groupName: _B.regGroup(rc),
        proxyName: newNode,
      );
      if (rRes.prev.isNotEmpty && rRes.prev != newNode) {
        oldNs.add(rRes.prev);
      }
      if (!rRes.ok &&
          (rRes.error == 'group_pending' ||
              rRes.error == 'candidate_missing')) {
        ndSync = true;
      }
    }
    if (isGlobalHub) {
      final hRes = await _B.switchGroupProxy(
        ref,
        groupName: _B.hubGroup,
        proxyName: newNode,
      );
      if (hRes.prev.isNotEmpty && hRes.prev != newNode) {
        oldNs.add(hRes.prev);
      }
      if (!hRes.ok &&
          (hRes.error == 'group_pending' ||
              hRes.error == 'candidate_missing')) {
        ndSync = true;
      }
    }
    if (ndSync && !_B.applyingProfile) {
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    }
    if (oldNs.isEmpty || !_B.isRunning(ref)) return 0;
    var closed = 0;
    try {
      for (final x in await _B.fetchConns(ref)) {
        if (x.chains.any(oldNs.contains)) {
          await _B.closeConn(ref, x.id);
          closed++;
        }
      }
    } catch (_) {}
    return closed;
  }

  bool _tpLive(int gen) => !_disposed && gen == _tpGen;

  bool _cooling(String n) {
    final until = _foCd[n];
    return until != null && until > DateTime.now().millisecondsSinceEpoch;
  }

  void _foCool(String n) {
    final now = DateTime.now().millisecondsSinceEpoch;
    _foCd.removeWhere((_, until) => until <= now);
    _foCd[n] = now + const Duration(minutes: 3).inMilliseconds;
  }

  void _foMark(String rc, String from, String to) {
    final orig = _foOv[rc]?.from ?? from;
    if (orig == to) {
      _foOv.remove(rc);
    } else {
      _foOv[rc] = (from: orig, to: to);
    }
  }

  String? _foPin(String rc, List<String> realNodes) {
    final ov = _foOv[rc];
    if (ov == null) return null;
    if (!realNodes.contains(ov.to)) {
      _foOv.remove(rc);
      return null;
    }
    return ov.to;
  }

  Future<bool> _foRecover(
    List<String> allRNs,
    String rc,
    int gen, {
    required bool isGlobalHub,
  }) async {
    final ov = _foOv[rc];
    if (ov == null) return false;
    if (!allRNs.contains(ov.from)) {
      _foOv.remove(rc);
      return false;
    }
    if (_cooling(ov.from)) return false;
    final lim = _B.limitMs;
    final d = _dc[ov.from] = await _B.testDelayMs(ref, ov.from, timeoutMs: lim);
    if (d <= 0 || d >= lim) {
      _foCool(ov.from);
      return false;
    }
    if (!_tpLive(gen) || _foOv[rc] != ov) return false;
    _foOv.remove(rc);
    _foCd.remove(ov.from);
    final m = await _rm(ov.from);
    _sm[rc] = m;
    if (isGlobalHub) {
      _node = ov.from;
      _meta = m;
      _ms = d;
    }
    await _apReg(rc: rc, newNode: ov.from, isGlobalHub: isGlobalHub);
    return true;
  }

  Future<(String, int, EndpointMeta, MatchTier, String)?> _bestOf(
    List<String> pool,
    EndpointMeta? refM,
    String tr,
    bool lockReg,
  ) async {
    final fresh = pool.where((n) => !_cooling(n)).toList();
    final orderedFresh = _B.prioritizeNodesForIoa(fresh);
    final orderedPool = _B.prioritizeNodesForIoa(pool);
    final batch = (orderedFresh.isNotEmpty ? orderedFresh : orderedPool)
        .take(16)
        .toList();
    if (batch.isEmpty) return null;
    final metas = await _resB(batch);
    batch.sort((a, b) {
      if (_B.lastDetectedIoaRunning) {
        final ua = _B.isUdpOnlyProxyName(a) ? 1 : 0;
        final ub = _B.isUdpOnlyProxyName(b) ? 1 : 0;
        if (ua != ub) return ua.compareTo(ub);
      }
      return _tier(
        refM,
        metas[a]!,
        tr,
      ).$1.index.compareTo(_tier(refM, metas[b]!, tr).$1.index);
    });
    final lim = _B.limitMs;
    final cands = batch.take(12).toList();
    final prb = <(String, int)>[];
    for (var i = 0; i < cands.length; i += 4) {
      final chunk = cands.skip(i).take(4);
      final res = await Future.wait(
        chunk.map(
          (n) async =>
              (n, _dc[n] = await _B.testDelayMs(ref, n, timeoutMs: lim)),
        ),
      );
      prb.addAll(res);
    }
    final ok = <(String, int, EndpointMeta, MatchTier, String)>[];
    for (final (n, ms) in prb) {
      if (ms <= 0 || ms >= lim) {
        _foCool(n);
        continue;
      }
      _foCd.remove(n);
      final m = metas[n]!;
      if (lockReg && m.rc != tr) continue;
      final (t, det) = _tier(refM, m, tr);
      ok.add((n, ms, m, t, det));
    }
    if (ok.isEmpty) return null;
    ok.sort((a, b) {
      if (_B.lastDetectedIoaRunning) {
        final ua = _B.isUdpOnlyProxyName(a.$1) ? 1 : 0;
        final ub = _B.isUdpOnlyProxyName(b.$1) ? 1 : 0;
        if (ua != ub) return ua.compareTo(ub);
      }
      return a.$4.index != b.$4.index
          ? a.$4.index.compareTo(b.$4.index)
          : a.$2.compareTo(b.$2);
    });
    return ok.first;
  }

  Future<void> selReg(String rc) async {
    await _rcGs();
    final bk = _regs.where((b) => b.code == rc).firstOrNull;
    if (bk == null || bk.nodes.isEmpty) return;
    _B.regCode = rc;
    _foOv.remove(rc);
    _tpGen++;
    _busy = true;
    _emit();
    try {
      final run = _B.isRunning(ref);
      final pNs = _B.prefNodesOf(rc, bk.nodes);
      final rawPs = _B.stkNs[rc];
      final ps =
          (rawPs != null &&
              bk.nodes.contains(rawPs) &&
              (pNs.isEmpty || pNs.contains(rawPs)))
          ? rawPs
          : null;
      final lim = _B.limitMs;
      if (!run) {
        final pick = ps ?? (pNs.isNotEmpty ? pNs.first : bk.nodes.first);
        await _apReg(rc: rc, newNode: pick, isGlobalHub: true);
        final m = await _rm(pick);
        _meta = _sm[rc] = m;
        _node = pick;
        _ms = _delayOf(pick);
        await _rcGs();
        return;
      }
      if (ps != null) {
        final sd = _dc[ps] = await _B.testDelayMs(ref, ps, timeoutMs: lim);
        if (sd > 0 && sd < lim) {
          final m = await _rm(ps);
          _meta = _sm[rc] = m;
          await _apReg(rc: rc, newNode: ps, isGlobalHub: true);
          _node = ps;
          _ms = sd;
          await _rcGs();
          return;
        }
      }
      var hit = pNs.isNotEmpty ? await _bestOf(pNs, _sm[rc], rc, true) : null;
      hit ??= await _bestOf(bk.nodes, _sm[rc], rc, false);
      final ch =
          hit?.$1 ?? (ps ?? (pNs.isNotEmpty ? pNs.first : bk.nodes.first));
      _ms = hit?.$2 ?? _delayOf(ch);
      final m = hit?.$3 ?? await _rm(ch);
      _meta = _sm[rc] = m;
      await _apReg(rc: rc, newNode: ch, isGlobalHub: true);
      _node = ch;
      await _rcGs();
    } finally {
      _busy = false;
      _emit();
    }
  }

  Future<void> pickNode(String node) async {
    if (node.isEmpty) return;
    _busy = true;
    _emit();
    try {
      final m = await _rm(node, true);
      final targetRc = m.rc == 'OTHER' && _B.regCode.isNotEmpty
          ? _B.regCode
          : m.rc;
      _sm[targetRc] = m;
      _foOv.remove(targetRc);
      _tpGen++;
      final rst = await _apReg(rc: targetRc, newNode: node, isGlobalHub: true);
      final d = _B.isRunning(ref)
          ? await _B.testDelayMs(ref, node, timeoutMs: _B.limitMs)
          : _delayOf(node);
      if (d != 0) _dc[node] = d;
      _ms = d;
      _node = node;
      _meta = m;
      await _rcGs();
      _log(
        LogCat.core,
        '手动锁定粘滞 IP: ${m.ip.isNotEmpty ? m.ip : node}',
        '${m.rl} · $node · ${d > 0 ? "${d}ms" : "待测"} · 迁移 $rst 条连接',
        true,
      );
    } finally {
      _busy = false;
      _emit();
    }
  }

  Future<void> probReg() async {
    if (_busy || _opts.isEmpty) return;
    _busy = true;
    _emit();
    try {
      final ns = <String>[for (final o in _opts) o.node];
      await _resB(ns, true);
      if (_B.isRunning(ref)) {
        final lim = _B.limitMs;
        for (var i = 0; i < ns.length; i += 4) {
          await Future.wait(
            ns
                .skip(i)
                .take(4)
                .map(
                  (n) async =>
                      _dc[n] = await _B.testDelayMs(ref, n, timeoutMs: lim),
                ),
          );
        }
      }
      if (_node.isNotEmpty && _dc[_node] != null) {
        _ms = _dc[_node]!;
      }
      await _rcGs();
      _log(LogCat.core, '已完成 ${_cRl()} 同区 IP 测速', '共检测 ${ns.length} 个候选 IP');
    } finally {
      _busy = false;
      _emit();
    }
  }

  String _tbOwn(String ownerKind, String ownerId) {
    if (Platform.isAndroid) return '';
    final st = _B.liveRootStats['$ownerKind:$ownerId'];
    if (st == null || st.rootCount == 0) return '';
    if (st.childCount > 0) {
      return '🧵 ${st.totalThreads}线程 · 拉起+${st.childCount}伴生';
    }
    return '🧵 ${st.totalThreads}线程';
  }

  (
    bool proxied,
    String vendorId,
    String browserId,
    String companionId,
    String treeBadge,
    String lineageHint,
    bool dispatched,
    bool fixedDirect,
    String rLbl,
    String pinExit,
  )
  _clsPr(
    String rawExe,
    String path,
    String pkg, [
    String bIdHint = '',
    String cIdHint = '',
  ]) {
    final pin = _B.findAppRule(rawExe, path, pkg);
    if (pin != null) {
      if (pin.exit == 'DIRECT') {
        return (false, '', '', '', '', '', false, true, '兜底 · 固定直连', 'DIRECT');
      }
      return (
        true,
        '',
        '',
        '',
        _tbOwn('app', pin.id),
        '',
        true,
        false,
        '🌍 ${_B.regLblOf(pin.exit)} 白名单',
        pin.exit,
      );
    }
    if (cIdHint.isNotEmpty) {
      final ch = _B.companions
          .where((c) => c.id == cIdHint && c.enabled)
          .firstOrNull;
      if (ch != null) {
        final own = _B.resolveCompanionOwner(ch);
        if (own.$1) {
          return (
            true,
            ch.ownerKind == 'vendor' ? ch.ownerId : '',
            ch.ownerKind == 'browser' ? ch.ownerId : '',
            ch.id,
            '',
            ch.chain,
            true,
            false,
            '🧬 伴生(${ch.rootExe}) → ${_B.regLblOf(own.$3)}',
            '',
          );
        }
      }
    }
    if (bIdHint.isNotEmpty) {
      final bh = _B.browserEnvs
          .where((b) => b.id == bIdHint && b.enabled)
          .firstOrNull;
      if (bh != null) {
        return (
          true,
          '',
          bh.id,
          '',
          _tbOwn('browser', bh.id),
          '',
          true,
          false,
          '🌐 专享浏览器 → ${_B.regLblOf(bh.exit)}',
          '',
        );
      }
    }
    final bEnv = _B.findEnabledBrowserEnv(rawExe, path, pkg);
    if (bEnv != null) {
      return (
        true,
        '',
        bEnv.id,
        '',
        _tbOwn('browser', bEnv.id),
        '',
        true,
        false,
        '🌐 ${bEnv.name} → ${_B.regLblOf(bEnv.exit)}',
        '',
      );
    }
    final disp = _B.findDispatchedVendorApp(rawExe, path, pkg);
    if (disp != null) {
      final v = disp.$1;
      final actEx = _B.effVendorExitCode(v);
      final deg = v.id.startsWith('custom_') && actEx != v.defEx;
      return (
        true,
        v.id,
        '',
        '',
        _tbOwn('vendor', v.id),
        '',
        true,
        false,
        '${v.id.startsWith("custom_") ? "🧩" : "📌"} ${v.name} → ${_B.regLblOf(actEx)}${deg ? " [低优容灾]" : ""}',
        '',
      );
    }
    final vHit = _B.matchVendorProcess(rawExe, path, pkg);
    if (vHit != null) {
      return (
        true,
        vHit.id,
        '',
        '',
        _tbOwn('vendor', vHit.id),
        '',
        false,
        false,
        '${vHit.name} → ${_B.regLblOf(vHit.defEx)}',
        '',
      );
    }
    final cpH = _B.findActiveCompanionRule(rawExe, path);
    if (cpH != null) {
      final own = _B.resolveCompanionOwner(cpH);
      if (own.$1) {
        return (
          true,
          cpH.ownerKind == 'vendor' ? cpH.ownerId : '',
          cpH.ownerKind == 'browser' ? cpH.ownerId : '',
          cpH.id,
          '',
          cpH.chain,
          true,
          false,
          '🧬 伴生(${cpH.rootExe}) → ${_B.regLblOf(own.$3)}',
          '',
        );
      }
    }
    final trHit = _B.findLiveTransientChild(rawExe, path);
    if (trHit != null) {
      return (
        true,
        trHit.ownerKind == 'vendor' ? trHit.ownerId : '',
        trHit.ownerKind == 'browser' ? trHit.ownerId : '',
        '',
        '🧵 ${trHit.threads}线程',
        trHit.chain,
        true,
        false,
        '🧬 动态伴生(${trHit.rootExe}) → ${_B.regLblOf(trHit.exitCode)}',
        '',
      );
    }
    return (
      false,
      '',
      '',
      '',
      '',
      '',
      false,
      false,
      switch (_B.fallbackMode) {
        FallbackMode.direct => '兜底 · 物理直连',
        FallbackMode.overseas => '兜底 · 海外代理(${_cRl()})',
        FallbackMode.proxy => '兜底 · ${_cRl()}',
      },
      '',
    );
  }

  void _sdApp(Map<String, String> pkgMap) {
    for (final b in _B.browserEnvs) {
      if (!b.enabled) continue;
      final k = 'brw:${b.id}';
      if (!_pr.containsKey(k)) {
        final exe = b.procs.isNotEmpty ? b.procs.first : '';
        final pkg = b.pkgs.isNotEmpty ? b.pkgs.first : '';
        _pr[k] = (
          key: k,
          name: b.name,
          rawExe: exe,
          path: b.customDir,
          pkg: pkg,
          upR: 0,
          dnR: 0,
          up: 0,
          dn: 0,
          proxied: true,
          vendorId: '',
          browserId: b.id,
          companionId: '',
          treeBadge: _tbOwn('browser', b.id),
          lineageHint: '',
          dispatched: true,
          fixedDirect: false,
          rLbl: '🌐 专享浏览器 → ${_B.regLblOf(b.exit)}',
          pinExit: '',
          conns: const <ConnSnap>[],
        );
      }
    }
    for (final v in _B.vendors) {
      if (!v.enabled) continue;
      for (final ca in v.customApps) {
        final k = ca.pkg.isNotEmpty
            ? 'pkg:${ca.pkg}'
            : (ca.exe.isNotEmpty
                  ? 'exe:${ca.exe.toLowerCase()}'
                  : 'dir:${ca.dir.toLowerCase()}');
        if (!_pr.containsKey(k)) {
          final lbl = ca.pkg.isNotEmpty
              ? (pkgMap[ca.pkg] ?? ca.label)
              : ca.label;
          _pr[k] = (
            key: k,
            name: lbl,
            rawExe: ca.exe,
            path: ca.dir,
            pkg: ca.pkg,
            upR: 0,
            dnR: 0,
            up: 0,
            dn: 0,
            proxied: true,
            vendorId: v.id,
            browserId: '',
            companionId: '',
            treeBadge: _tbOwn('vendor', v.id),
            lineageHint: '',
            dispatched: true,
            fixedDirect: false,
            rLbl:
                '${v.id.startsWith("custom_") ? "🧩" : "📌"} ${v.name} → ${_B.regLblOf(_B.effVendorExitCode(v))}${v.id.startsWith("custom_") && _B.effVendorExitCode(v) != v.defEx ? " [低优容灾]" : ""}',
            pinExit: '',
            conns: const <ConnSnap>[],
          );
        }
      }
    }
    for (final cp in _B.companions) {
      final own = _B.resolveCompanionOwner(cp);
      if (!own.$1) continue;
      final k = 'cmp:${cp.id}';
      if (!_pr.containsKey(k)) {
        _pr[k] = (
          key: k,
          name: cp.exe.isNotEmpty
              ? cp.exe
              : cp.exePath.split(_guardianPathSepRx).last,
          rawExe: cp.exe,
          path: cp.exePath,
          pkg: '',
          upR: 0,
          dnR: 0,
          up: 0,
          dn: 0,
          proxied: true,
          vendorId: cp.ownerKind == 'vendor' ? cp.ownerId : '',
          browserId: cp.ownerKind == 'browser' ? cp.ownerId : '',
          companionId: cp.id,
          treeBadge: '',
          lineageHint: cp.chain,
          dispatched: true,
          fixedDirect: false,
          rLbl: '🧬 伴生(${cp.rootExe}) → ${_B.regLblOf(own.$3)}',
          pinExit: '',
          conns: const <ConnSnap>[],
        );
      }
    }
    for (final w in _B.appRules) {
      final k = w.pkg.isNotEmpty
          ? 'pkg:${w.pkg}'
          : (w.exe.isNotEmpty
                ? 'exe:${w.exe.toLowerCase()}'
                : 'dir:${w.dir.toLowerCase()}');
      if (!_pr.containsKey(k)) {
        final isDir = w.exit == 'DIRECT';
        _pr[k] = (
          key: k,
          name: w.label,
          rawExe: w.exe,
          path: w.dir,
          pkg: w.pkg,
          upR: 0,
          dnR: 0,
          up: 0,
          dn: 0,
          proxied: !isDir,
          vendorId: '',
          browserId: '',
          companionId: '',
          treeBadge: !isDir ? _tbOwn('app', w.id) : '',
          lineageHint: '',
          dispatched: !isDir,
          fixedDirect: isDir,
          rLbl: isDir ? '兜底 · 固定直连' : '🌍 ${_B.regLblOf(w.exit)} 白名单',
          pinExit: w.exit,
          conns: const <ConnSnap>[],
        );
      }
    }
  }

  void _prnSd() {
    _pr.removeWhere(
      (k, _) =>
          (k.startsWith('brw:') &&
              !_B.browserEnvs.any((b) => b.enabled && 'brw:${b.id}' == k)) ||
          (k.startsWith('cmp:') &&
              !_B.companions.any(
                (c) => 'cmp:${c.id}' == k && _B.resolveCompanionOwner(c).$1,
              )),
    );
  }

  void _rfIdl(Map<String, String> pkgMap) {
    _prnSd();
    final list = <ProcStat>[];
    for (final e in _pr.entries) {
      final v = e.value;
      final cls = _clsPr(v.rawExe, v.path, v.pkg, v.browserId, v.companionId);
      final updated = (
        key: v.key,
        name: v.pkg.isNotEmpty && v.browserId.isEmpty && v.companionId.isEmpty
            ? (pkgMap[v.pkg] ?? v.name)
            : v.name,
        rawExe: v.rawExe,
        path: v.path,
        pkg: v.pkg,
        upR: 0,
        dnR: 0,
        up: v.up,
        dn: v.dn,
        proxied: cls.$1,
        vendorId: cls.$2,
        browserId: cls.$3,
        companionId: cls.$4,
        treeBadge: cls.$5,
        lineageHint: cls.$6,
        dispatched: cls.$7,
        fixedDirect: cls.$8,
        rLbl: cls.$9,
        pinExit: cls.$10,
        conns: const <ConnSnap>[],
      );
      _pr[e.key] = updated;
      list.add(updated);
    }
    list.sort((a, b) {
      if (a.dispatched != b.dispatched &&
          (a.up + a.dn == 0) &&
          (b.up + b.dn == 0)) {
        return a.dispatched ? -1 : 1;
      }
      return (b.up + b.dn).compareTo(a.up + a.dn);
    });
    _procsL = list;
  } // v129_wake_tick
  // v127_nonblocking_tick

  Future<void> _pollBoundWakeup(bool runningNow) async {
    if (_wakeBusy || Platform.isAndroid || Platform.isIOS) return;
    if (!_B.wakeupEnabled || _B.wakeupApps.isEmpty) {
      _wakeSeeded = false;
      _wakeAliveIds.clear();
      _wakeAllGoneAt = null;
      return;
    }
    _wakeBusy = true;
    try {
      final nodes = await _B.scanOsProcessTree();
      if (nodes.isEmpty) return;
      final nowAlive = <String>{};
      for (final w in _B.wakeupApps) {
        if (w.isMobile) continue;
        if (nodes.any((n) => _B.matchWakeupProcess(w, n.exe, n.path))) {
          nowAlive.add(w.id);
        }
      }
      if (!_wakeSeeded) {
        _wakeSeeded = true;
        _wakeAliveIds
          ..clear()
          ..addAll(nowAlive);
        return;
      }
      final newly = nowAlive.difference(_wakeAliveIds);
      _wakeAliveIds
        ..clear()
        ..addAll(nowAlive);
      if (newly.isNotEmpty && !_B.isRunning(gRef)) {
        final hit = _B.wakeupApps.firstWhere((w) => newly.contains(w.id));
        _wokenByApp = true;
        _wakeAllGoneAt = null;
        await _B.triggerWakeupForApp(gRef, hit);
        _log(
          LogCat.core,
          '联动唤醒代理: ${hit.label}',
          _B.wakeupActionMode == 'wake_app_first' ? '唤起界面启动' : '后台静默启动',
          true,
        );
        return;
      }
      if (runningNow && _B.wakeupAutoStop && _wokenByApp) {
        if (nowAlive.isEmpty) {
          _wakeAllGoneAt ??= DateTime.now();
          if (DateTime.now().difference(_wakeAllGoneAt!).inSeconds >= 25) {
            _wokenByApp = false;
            _wakeAllGoneAt = null;
            await _B.setRunning(gRef, false);
            _log(LogCat.core, '联动应用已退出，自动停止代理', '', true);
          }
        } else {
          _wakeAllGoneAt = null;
        }
      }
    } catch (_) {
    } finally {
      _wakeBusy = false;
    }
  }

  Future<void> _tf() async {
    if (_b1) return;
    final appVis = _B.isAppVisible(gRef), runningNow = _B.isRunning(gRef);
    if (!Platform.isAndroid &&
        !Platform.isIOS &&
        _B.wakeupEnabled &&
        _B.wakeupApps.isNotEmpty) {
      final interval = (!appVis && !runningNow) ? 10 : 2;
      if (++_bgWakeTick % interval == 0) {
        unawaited(_pollBoundWakeup(runningNow));
      }
    }
    if (!appVis && !runningNow) return;
    _b1 = true;
    try {
      if (appVis)
        _memMB = (ProcessInfo.currentRss / (1024 * 1024)).round().clamp(
          16,
          4096,
        );
      if (!Platform.isAndroid && !Platform.isIOS && (runningNow || appVis)) {
        final nowScan = DateTime.now(), intMs = runningNow ? 6000 : 12000;
        if (_ltScn == null ||
            nowScan.difference(_ltScn!).inMilliseconds >= intMs)
          unawaited(scanProcessTreeNow(silentIfNoNew: true));
      }
      final cLogs = _B.readLogs(ref);
      if (cLogs.isNotEmpty) {
        final last = cLogs.last;
        final sig = '${last.time}|${last.payload}';
        if (sig != _lg) {
          _lg = sig;
          final low = last.payload.toLowerCase();
          final isBlk =
              low.contains('i/o timeout') ||
              low.contains('connection reset') ||
              low.contains('handshake timeout') ||
              (low.contains('dial') &&
                  (low.contains('timeout') ||
                      low.contains('refused') ||
                      low.contains('unreachable')));
          if (isBlk) {
            final ipMatch = _guardianIpv4Rx.firstMatch(last.payload);
            if (ipMatch != null && low.contains('direct')) {
              unawaited(_recBlk(ipMatch.group(1)!, '', '', '', '检测到直连连接超时'));
            } else if (_B.autoFo && _B.isRunning(ref)) {
              unawaited(_tp(false));
            }
          }
        }
      }
      if (_node.isNotEmpty && (_ec[_node]?.ip.isEmpty ?? true)) {
        unawaited(_rm(_node));
      }
      if (runningNow || _idleTickMod % 3 == 0 || _regs.isEmpty)
        await _rcGs(emitState: false);
      final pkgMap = _B.readPkgNames(ref);
      if (!_B.isRunning(ref)) {
        final wasActive = _runSec > 0 || _upR != 0 || _dnR != 0 || _la != null;
        _cu.clear();
        _stlSn.clear();
        _swSks.clear();
        _la = null;
        _runSec = 0;
        _upR = _dnR = _vR = _fR = _dR = 0;
        _idleTickMod++;
        if (wasActive || _procsL.isEmpty || _idleTickMod % 4 == 1) {
          _sdApp(pkgMap);
          _rfIdl(pkgMap);
          if (appVis || wasActive) _emit();
        }
        return;
      }
      _idleTickMod = 0;
      _runSec++;
      if (_catApps.isEmpty && _runSec % 6 == 2) {
        unawaited(refreshCatalogApps());
      }
      if (_runSec >= 3 &&
          _B.autoWhoamiDaily &&
          !_B.whoamiRunning &&
          _B.lastWhoamiDate != _B.todayStr() &&
          _dailyWhoamiTried != _B.todayStr()) {
        _dailyWhoamiTried = _B.todayStr();
        unawaited(runWhoAmINow(silent: true));
      }
      final now = DateTime.now();
      final dt = _la == null
          ? 1000
          : now.difference(_la!).inMilliseconds.clamp(250, 5000);
      _la = now;
      final conns = await _B.fetchConns(ref);
      final live = <String>{};
      final duM = <String, int>{};
      final ddM = <String, int>{};
      final snapM = <String, List<ConnSnap>>{};
      var gU = 0;
      var gD = 0;
      var vBytes = 0;
      var fBytes = 0;
      var dBytes = 0;
      for (final c in conns) {
        live.add(c.id);
        final pv = _cu[c.id];
        final du = pv == null ? c.up : (c.up >= pv.$1 ? c.up - pv.$1 : 0);
        final dd = pv == null ? c.down : (c.down >= pv.$2 ? c.down - pv.$2 : 0);
        _cu[c.id] = (c.up, c.down);
        final raw = c.proc.trim().replaceAll('\\', '/');
        final rawExe = raw.isNotEmpty ? raw.split('/').last : '';
        final bp = Platform.isAndroid && rawExe.contains(':')
            ? rawExe.split(':').first
            : (Platform.isAndroid ? rawExe : '');
        if (_B.isSelfProcess(rawExe, bp)) {
          continue;
        }
        final pn = raw.isNotEmpty
            ? (pkgMap[bp.isNotEmpty ? bp : raw] ?? rawExe)
            : ((c.uid != null && c.uid! > 0)
                  ? (pkgMap['uid:${c.uid}'] ?? 'App(${c.uid})')
                  : '未知兜底连接');
        final cls = _clsPr(rawExe, c.procPath, bp);
        final isPx = cls.$1;
        final bEnvId = cls.$3;
        final compId = cls.$4;
        final fixedDir = cls.$8;
        final dMt = (bEnvId.isNotEmpty || compId.isNotEmpty)
            ? null
            : _B.findDispatchedVendorApp(rawExe, c.procPath, bp);
        final key = compId.isNotEmpty
            ? 'cmp:$compId'
            : (bEnvId.isNotEmpty
                  ? 'brw:$bEnvId'
                  : (dMt != null
                        ? dMt.$2.id
                        : (bp.isNotEmpty
                              ? 'pkg:$bp'
                              : 'exe:${pn.toLowerCase()}')));
        if (bEnvId.isNotEmpty || compId.isNotEmpty) {
          _pr.remove('exe:${pn.toLowerCase()}');
          if (bp.isNotEmpty) _pr.remove('pkg:$bp');
        }
        final isLoc = c.ip.isNotEmpty && !_pub4(c.ip) && !c.ip.contains(':');
        final isDirCh = c.chains.contains('DIRECT');
        final bEH = bEnvId.isEmpty
            ? null
            : _B.browserEnvs.where((b) => b.id == bEnvId).firstOrNull;
        final cpH = compId.isEmpty
            ? null
            : _B.companions.where((x) => x.id == compId).firstOrNull;
        final trCh = (cpH == null && bEH == null)
            ? _B.findLiveTransientChild(rawExe, c.procPath)
            : null;
        final vAppH = (!isPx || cls.$2.isEmpty)
            ? null
            : _B.vendors.where((v) => v.id == cls.$2).firstOrNull;
        final vDomH = isPx ? vAppH : _B.matchV(rawExe, c.procPath, c.host, bp);
        if (cpH != null) {
          final own = _B.resolveCompanionOwner(cpH);
          if (own.$1 && !isLoc && !_B.applyingProfile) {
            if (!c.chains.contains(own.$4) && _swSks.add(c.id)) {
              if (_swSks.length > 800) {
                _swSks.remove(_swSks.first);
              }
              await _B.closeConn(ref, c.id);
            }
          }
        } else if (trCh != null) {
          if (!isLoc && !_B.applyingProfile) {
            final expGrp = _B.exitTargetOf(
              trCh.exitCode == 'DIRECT' ? 'FOLLOW' : trCh.exitCode,
            );
            if (!c.chains.contains(expGrp)) {
              unawaited(_brgTr(trCh, c.host, c.ip, c.id));
            }
          }
        } else if (bEH != null) {
          if (!isLoc && !_B.applyingProfile) {
            final expGrp = _B.browserUnifiedExit(bEH);
            if (!c.chains.contains(expGrp) && _swSks.add(c.id)) {
              if (_swSks.length > 800) {
                _swSks.remove(_swSks.first);
              }
              await _B.closeConn(ref, c.id);
            }
          }
        } else if (vAppH != null) {
          if (!cls.$7) {
            unawaited(_lrnDir(vAppH, c.procPath));
          }
          if (!isLoc && !_B.applyingProfile) {
            final expGrp = _B.vendorUnifiedExit(vAppH);
            if (!c.chains.contains(expGrp) && _swSks.add(c.id)) {
              if (_swSks.length > 800) {
                _swSks.remove(_swSks.first);
              }
              await _B.closeConn(ref, c.id);
            }
          }
        } else if (isPx &&
            cls.$10.isNotEmpty &&
            !isLoc &&
            !_B.applyingProfile) {
          final expGrp = _B.wlExitTargetOf(cls.$10);
          if (!c.chains.contains(expGrp) && _swSks.add(c.id)) {
            await _B.closeConn(ref, c.id);
          }
        }
        final hasVGrp = c.chains.any(
          (ch) =>
              _B.isManagedGroup(ch) &&
              ch != _B.hubGroup &&
              !_B.isProbeGroup(ch),
        );
        if (isDirCh &&
            !fixedDir &&
            !isLoc &&
            (c.port == '443' || c.port == '8443') &&
            c.up > 0 &&
            c.down == 0 &&
            _pub4(c.ip)) {
          final st0 = _stlSn.putIfAbsent(c.id, () => now);
          if (now.difference(st0).inSeconds >= 4) {
            _stlSn.remove(c.id);
            await _B.closeConn(ref, c.id);
            unawaited(
              _recBlk(c.ip, rawExe, c.procPath, c.host, '连接响应超时 (4s 无下行数据)'),
            );
          }
        } else {
          _stlSn.remove(c.id);
        }
        final delta = du + dd;
        if (c.chains.any(_B.isProbeGroup)) continue;
        if (isDirCh) {
          dBytes += delta;
          _directB += delta;
        } else if (isPx || vDomH != null || hasVGrp) {
          vBytes += delta;
          _proxyB += delta;
        } else {
          fBytes += delta;
          _proxyB += delta;
        }
        final chainExit = isDirCh
            ? 'DIRECT'
            : (c.chains.isNotEmpty ? c.chains.first : _node);
        final dim = fixedDir
            ? '兜底固定直连'
            : (isPx
                  ? cls.$9
                  : (vDomH != null
                        ? '${vDomH.name} · 网页域名分流'
                        : (isDirCh ? '兜底物理直连' : '兜底主干代理')));
        if (!_si.contains(c.id) &&
            c.target.isNotEmpty &&
            (isPx || vDomH != null)) {
          _si.add(c.id);
          if (_si.length > 1000) _si.remove(_si.first);
          _log(LogCat.conn, '$pn → ${c.target}', '$dim · 出口: $chainExit');
        }
        duM[key] = (duM[key] ?? 0) + du;
        ddM[key] = (ddM[key] ?? 0) + dd;
        final cList = snapM[key] ??= <ConnSnap>[];
        if (cList.length < 8 && c.target.isNotEmpty) {
          cList.add((
            id: c.id,
            target: c.target,
            net: c.net.toUpperCase(),
            chain: chainExit,
            dim: dim,
            up: c.up,
            dn: c.down,
          ));
        }
        gU += du;
        gD += dd;
        final old = _pr[key];
        final pth = c.procPath.isNotEmpty ? c.procPath : (old?.path ?? '');
        final rExe = rawExe.isNotEmpty ? rawExe : (old?.rawExe ?? '');
        final rPkg = bp.isNotEmpty ? bp : (old?.pkg ?? '');
        final dispLbl = cpH != null
            ? (cpH.exe.isNotEmpty ? cpH.exe : pn)
            : (bEH != null ? bEH.name : (dMt != null ? dMt.$2.label : pn));
        _pr[key] = (
          key: key,
          name: dispLbl,
          rawExe: rExe,
          path: pth,
          pkg: rPkg,
          upR: 0,
          dnR: 0,
          up: (old?.up ?? 0) + du,
          dn: (old?.dn ?? 0) + dd,
          proxied: cls.$1,
          vendorId: cls.$2,
          browserId: cls.$3,
          companionId: cls.$4,
          treeBadge: cls.$5,
          lineageHint: cls.$6,
          dispatched: cls.$7,
          fixedDirect: cls.$8,
          rLbl: cls.$9,
          pinExit: cls.$10,
          conns: cList,
        );
      }
      _cu.removeWhere((k, _) => !live.contains(k));
      _stlSn.removeWhere((k, _) => !live.contains(k));
      _swSks.removeWhere((k) => !live.contains(k));
      _prnSd();
      _sdApp(pkgMap);
      final k = 1000.0 / dt;
      final list = <ProcStat>[];
      for (final e in _pr.entries) {
        final v = e.value;
        final cls = _clsPr(v.rawExe, v.path, v.pkg, v.browserId, v.companionId);
        final cs = snapM[e.key] ?? const <ConnSnap>[];
        final shBrP =
            !cls.$1 &&
            _B.isSharedBrowserOrShell(v.rawExe) &&
            cs.any((x) => x.chain != 'DIRECT');
        final rLbl = shBrP ? '${cls.$9} (含网页域名代理)' : cls.$9;
        final it = (
          key: e.key,
          name: v.name,
          rawExe: v.rawExe,
          path: v.path,
          pkg: v.pkg,
          upR: ((duM[e.key] ?? 0) * k).round(),
          dnR: ((ddM[e.key] ?? 0) * k).round(),
          up: v.up,
          dn: v.dn,
          proxied: cls.$1,
          vendorId: cls.$2,
          browserId: cls.$3,
          companionId: cls.$4,
          treeBadge: cls.$5,
          lineageHint: cls.$6,
          dispatched: cls.$7,
          fixedDirect: cls.$8,
          rLbl: rLbl,
          pinExit: cls.$10,
          conns: cs,
        );
        _pr[e.key] = it;
        list.add(it);
      }
      list.sort((a, b) {
        final sa = a.upR + a.dnR;
        final sb = b.upR + b.dnR;
        if (sa > 0 || sb > 0) return sb.compareTo(sa);
        if (a.dispatched != b.dispatched &&
            (a.up + a.dn == 0) &&
            (b.up + b.dn == 0)) {
          return a.dispatched ? -1 : 1;
        }
        return (b.up + b.dn).compareTo(a.up + a.dn);
      });
      final prevUpR = _upR;
      final prevDnR = _dnR;
      final prevWaveActive = _wave.any(
        (w) => w.vBps > 0 || w.fBps > 0 || w.dBps > 0,
      );
      var sameProcs = list.length == _procsL.length;
      if (sameProcs) {
        for (var i = 0; i < list.length; i++) {
          final a = list[i], b = _procsL[i];
          if (a.name != b.name ||
              a.up != b.up ||
              a.dn != b.dn ||
              a.rLbl != b.rLbl ||
              !_sameConnLists(a.conns, b.conns)) {
            sameProcs = false;
            break;
          }
        }
      }
      _upR = (gU * k).round();
      _dnR = (gD * k).round();
      _vR = (vBytes * k).round();
      _fR = (fBytes * k).round();
      _dR = (dBytes * k).round();
      if (_wave.length >= 28) _wave.removeAt(0);
      _wave.add((vBps: _vR, fBps: _fR, dBps: _dR));
      _procsL = list;
      final changed =
          _upR > 0 ||
          _dnR > 0 ||
          prevUpR > 0 ||
          prevDnR > 0 ||
          prevWaveActive ||
          !sameProcs;
      if (appVis && changed) _emit();
    } catch (_) {
    } finally {
      _b1 = false;
    }
  }

  Future<void> _pReg(
    List<String> allRNs,
    Map<String, BridgeGroup> gMap,
    String rc, {
    required bool isGlobalHub,
    required bool manual,
    required int gen,
  }) async {
    final bk = _regs.where((b) => b.code == rc).firstOrNull;
    if (bk == null || bk.nodes.isEmpty) return;
    if (await _foRecover(allRNs, rc, gen, isGlobalHub: isGlobalHub)) return;
    final pNs = _B.prefNodesOf(rc, bk.nodes);
    final now0 = DateTime.now();
    final availPref0 = pNs
        .where((n) => _cl[n] == null || !_cl[n]!.isAfter(now0))
        .toList();
    final regG = gMap[_B.regGroup(rc)];
    final pinTo = _foOv[rc]?.to;
    final curNode = (pinTo != null && allRNs.contains(pinTo))
        ? pinTo
        : (regG != null && bk.nodes.contains(regG.now))
        ? regG.now
        : (_B.stkNs[rc] != null && bk.nodes.contains(_B.stkNs[rc])
              ? _B.stkNs[rc]!
              : bk.nodes.first);
    final lim = _B.limitMs;
    if (availPref0.isNotEmpty && !pNs.contains(curNode)) {
      final recHit = await _bestOf(availPref0, _sm[rc], rc, true);
      if (recHit != null) {
        if (!_tpLive(gen)) return;
        final (bestP, bMsP, bmP, _, _) = recHit;
        _foOv.remove(rc);
        _sm[rc] = bmP;
        _dc[bestP] = bMsP;
        if (isGlobalHub) {
          _node = bestP;
          _meta = bmP;
          _ms = bMsP;
        }
        await _apReg(rc: rc, newNode: bestP, isGlobalHub: isGlobalHub);
        return;
      }
      for (final pn in availPref0) {
        _cl[pn] = now0.add(const Duration(seconds: 30));
      }
    }
    final curMeta = await _rm(curNode);
    var d = await _B.testDelayMs(ref, curNode, timeoutMs: lim);
    if (!manual && (d <= 0 || d >= lim)) {
      await Future<void>.delayed(const Duration(milliseconds: 180));
      d = await _B.testDelayMs(ref, curNode, timeoutMs: lim);
    }
    _dc[curNode] = d;
    if (!_tpLive(gen)) return;
    if (isGlobalHub) {
      _ms = d;
      _meta = curMeta;
      _node = curNode;
    }
    if (d > 0 && d < lim) {
      _B.stkNs[rc] = curNode;
      _sm[rc] = curMeta;
      _foCd.remove(curNode);
      return;
    }
    final now = DateTime.now();
    _cl[curNode] = now.add(const Duration(seconds: 30));
    _foCool(curNode);
    final restPref = pNs
        .where((n) => n != curNode && (_cl[n] == null || !_cl[n]!.isAfter(now)))
        .toList();
    (String, int, EndpointMeta, MatchTier, String)? hit;
    if (restPref.isNotEmpty) {
      hit = await _bestOf(restPref, curMeta, rc, true);
    }
    if (hit == null) {
      final others = allRNs.where((n) => n != curNode).toList();
      if (others.isEmpty) return;
      var srp = others
          .where(
            (n) => _pm(n).rc == rc && (_cl[n] == null || !_cl[n]!.isAfter(now)),
          )
          .toList();
      if (srp.isEmpty) {
        srp = others.where((n) => _pm(n).rc == rc).toList();
      }
      final lock = _B.lkReg && srp.isNotEmpty;
      final pool = lock
          ? srp
          : <String>[
              ...srp,
              ...others.where(
                (n) =>
                    !srp.contains(n) &&
                    (_cl[n] == null || !_cl[n]!.isAfter(now)),
              ),
            ];
      hit = await _bestOf(pool, curMeta, rc, lock);
    }
    if (hit == null || !_tpLive(gen)) return;
    final (best, bMs, bm, tier, det) = hit;
    _sm[bm.rc] = bm;
    if (isGlobalHub) {
      _node = best;
      _meta = bm;
      _ms = bMs;
    }
    _foMark(rc, curNode, best);
    final rst = await _apReg(rc: rc, newNode: best, isGlobalHub: isGlobalHub);
    final swAt = DateTime.now();
    _ls = swAt;
    _sws = <SwitchRec>[
      (
        time: swAt,
        reg: rc,
        from: curNode,
        to: best,
        ms: bMs,
        tier: tier,
        det: det,
        rst: rst,
      ),
      ..._sws.take(24),
    ];
  }

  Future<bool> _probeRegionStrict(
    List<String> allRNs,
    Map<String, BridgeGroup> gMap,
    String rc,
    bool manual,
    int gen,
  ) async {
    final hiNodes = _B.prioritizeNodesForIoa(
      _B.orderNodesBySubPref(rc, allRNs.where((n) => _pm(n).rc == rc)),
    );
    if (hiNodes.isEmpty) return false;
    if (await _foRecover(
      allRNs,
      rc,
      gen,
      isGlobalHub: !_B.fbDir && rc == _B.regCode,
    )) {
      return true;
    }
    final pNs = _B.prefNodesOf(rc, hiNodes);
    final now0 = DateTime.now();
    final availPref0 = pNs
        .where((n) => _cl[n] == null || !_cl[n]!.isAfter(now0))
        .toList();
    final lim = _B.limitMs;
    final regG = gMap[_B.regGroup(rc)];
    final pinTo = _foOv[rc]?.to;
    final curNode = (pinTo != null && hiNodes.contains(pinTo))
        ? pinTo
        : (regG != null && hiNodes.contains(regG.now))
        ? regG.now
        : (_B.stkNs[rc] != null && hiNodes.contains(_B.stkNs[rc])
              ? _B.stkNs[rc]!
              : hiNodes.first);
    if (availPref0.isNotEmpty && !pNs.contains(curNode)) {
      final recHit = await _bestOf(availPref0, _sm[rc], rc, true);
      if (recHit != null) {
        if (!_tpLive(gen)) return false;
        final (bestP, bMsP, bmP, _, _) = recHit;
        _foOv.remove(rc);
        _sm[rc] = bmP;
        _dc[bestP] = bMsP;
        await _apReg(
          rc: rc,
          newNode: bestP,
          isGlobalHub: !_B.fbDir && rc == _B.regCode,
        );
        return true;
      }
      for (final pn in availPref0) {
        _cl[pn] = now0.add(const Duration(seconds: 25));
      }
    }
    final curMeta = await _rm(curNode);
    var d = await _B.testDelayMs(ref, curNode, timeoutMs: lim);
    if (!manual && (d <= 0 || d >= lim)) {
      await Future<void>.delayed(const Duration(milliseconds: 150));
      d = await _B.testDelayMs(ref, curNode, timeoutMs: lim);
    }
    _dc[curNode] = d;
    if (!_tpLive(gen)) return false;
    if (d > 0 && d < lim) {
      _B.stkNs[rc] = curNode;
      _sm[rc] = curMeta;
      _foCd.remove(curNode);
      if (regG != null && regG.now != curNode) {
        await _B.switchGroupProxy(
          ref,
          groupName: _B.regGroup(rc),
          proxyName: curNode,
        );
      }
      return true;
    }
    final now = DateTime.now();
    _cl[curNode] = now.add(const Duration(seconds: 25));
    _foCool(curNode);
    final restPref = pNs
        .where((n) => n != curNode && (_cl[n] == null || !_cl[n]!.isAfter(now)))
        .toList();
    var hit = restPref.isNotEmpty
        ? await _bestOf(restPref, curMeta, rc, true)
        : null;
    if (hit == null) {
      final restHi = hiNodes.where((n) => n != curNode).toList();
      if (restHi.isEmpty) return false;
      hit = await _bestOf(restHi, curMeta, rc, true);
    }
    if (hit == null || !_tpLive(gen)) return false;
    final (best, bMs, bm, _, _) = hit;
    _sm[rc] = bm;
    _dc[best] = bMs;
    _foMark(rc, curNode, best);
    await _apReg(
      rc: rc,
      newNode: best,
      isGlobalHub: !_B.fbDir && rc == _B.regCode,
    );
    return true;
  }

  Future<void> _evalCustCatPri(
    VendorSpec v,
    List<String> allRNs,
    Map<String, BridgeGroup> gMap,
    bool manual,
    int gen,
  ) async {
    if (!v.enabled || !v.id.startsWith('custom_') || !_tpLive(gen)) return;
    final hi = v.defEx;
    final lo = (_B.custBakEx[v.id] ?? '').trim();
    final cGrp = _B.custCatGroup(v.id);
    if (!_B.mRegs.contains(hi)) {
      _B.custActiveEx[v.id] = hi;
      await _B.switchGroupProxy(
        ref,
        groupName: cGrp,
        proxyName: _B.exitTargetOf(hi),
      );
      return;
    }
    final prevEx = _B.effVendorExitCode(v);
    final hiOk = await _probeRegionStrict(allRNs, gMap, hi, manual, gen);
    if (!_tpLive(gen)) return;
    if (hiOk) {
      _B.custActiveEx[v.id] = hi;
      final wantG = _B.regGroup(hi);
      final sw = await _B.switchGroupProxy(
        ref,
        groupName: cGrp,
        proxyName: wantG,
      );
      if (prevEx != hi || (sw.ok && sw.prev.isNotEmpty && sw.prev != wantG)) {
        var mig = 0;
        for (final c in await _B.fetchConns(ref)) {
          final hv = _B.matchVendorProcess(c.proc, c.procPath);
          final hc = _B.findActiveCompanionRule(c.proc, c.procPath);
          if ((hv?.id == v.id ||
                  (hc != null &&
                      hc.ownerKind == 'vendor' &&
                      hc.ownerId == v.id)) &&
              !c.chains.contains(wantG)) {
            await _B.closeConn(ref, c.id);
            mig++;
          }
        }
        _log(
          LogCat.failover,
          '🔼 「${v.name}」优先检查高优 ${_B.regLblOf(hi)} 可用 → 已切回高优',
          '高优国家线路已恢复健康 · 已迁移 $mig 条连接回 ${_B.regLblOf(hi)}',
          true,
        );
        await _B.savePrefs();
        _emit();
      }
      return;
    }
    if (lo.isEmpty || !_B.mRegs.contains(lo) || lo == hi) return;
    final loOk = await _probeRegionStrict(allRNs, gMap, lo, manual, gen);
    if (!_tpLive(gen)) return;
    if (!loOk && !allRNs.any((n) => _pm(n).rc == lo)) return;
    _B.custActiveEx[v.id] = lo;
    final loG = _B.regGroup(lo);
    final sw = await _B.switchGroupProxy(ref, groupName: cGrp, proxyName: loG);
    if (prevEx != lo || (sw.ok && sw.prev.isNotEmpty && sw.prev != loG)) {
      var mig = 0;
      for (final c in await _B.fetchConns(ref)) {
        final hv = _B.matchVendorProcess(c.proc, c.procPath);
        final hc = _B.findActiveCompanionRule(c.proc, c.procPath);
        if ((hv?.id == v.id ||
                (hc != null &&
                    hc.ownerKind == 'vendor' &&
                    hc.ownerId == v.id)) &&
            !c.chains.contains(loG)) {
          await _B.closeConn(ref, c.id);
          mig++;
        }
      }
      _log(
        LogCat.failover,
        '⚠️ 「${v.name}」高优 ${_B.regLblOf(hi)} 全部 IP 失效 → 已切换至低优 ${_B.regLblOf(lo)}',
        '已无缝启用低优备选国家（后续每次切换仍优先检查高优 ${_B.regLblOf(hi)}）· 迁移 $mig 条连接',
        true,
      );
      await _B.savePrefs();
      _emit();
    }
  }

  Future<void> _tp(bool manual) async {
    if (!manual && (!_B.isRunning(ref) || !_B.autoFo)) {
      return;
    }
    if (_tpRun != null) {
      if (!manual) return;
      _tpGen++;
      try {
        await _tpRun;
      } catch (_) {}
      if (_disposed) return;
    } else if (!manual &&
        _ls != null &&
        DateTime.now().difference(_ls!).inSeconds < 4) {
      return;
    }
    final gen = ++_tpGen;
    _busy = true;
    _emit();
    late final Future<void> run;
    _tpRun = run = _runTpBody(manual, gen);
    try {
      await run;
    } catch (_) {
    } finally {
      if (identical(_tpRun, run)) {
        _tpRun = null;
        _busy = false;
        _emit();
      }
    }
  }

  Future<void> _runTpBody(bool manual, int gen) async {
    await _rcGs();
    if (!_tpLive(gen)) return;
    final gs = _B.readGroups(ref);
    final (allReal, gMap, _) = _exTp(gs);
    if (allReal.isEmpty) return;
    final chkRs = <String>{};
    if (!_B.fbDir && _B.regCode.isNotEmpty) {
      chkRs.add(_B.regCode);
      await _pReg(
        allReal,
        gMap,
        _B.regCode,
        isGlobalHub: true,
        manual: manual,
        gen: gen,
      );
      if (!_tpLive(gen)) return;
    }
    for (final cv in _B.vendors) {
      if (cv.enabled && cv.id.startsWith('custom_')) {
        final hasBak = (_B.custBakEx[cv.id] ?? '').isNotEmpty;
        final hasApps =
            cv.customApps.isNotEmpty ||
            _B.companions.any(
              (c) => c.ownerKind == 'vendor' && c.ownerId == cv.id,
            );
        if (hasBak || hasApps || manual) {
          await _evalCustCatPri(cv, allReal, gMap, manual, gen);
          if (!_tpLive(gen)) return;
          chkRs.add(_B.effVendorExitCode(cv));
        }
      }
    }
    final mSet = _B.mRegs.toSet();
    final actRs = <String>[];
    void addAct(String code) {
      if (mSet.contains(code) && !actRs.contains(code)) {
        actRs.add(code);
      }
    }

    for (final b in _B.browserEnvs) {
      if (b.enabled) addAct(b.exit);
    }
    for (final v in _B.vendors) {
      if (!v.enabled) continue;
      addAct(_B.effVendorExitCode(v));
      for (final s in v.subs) {
        addAct(s.exit);
      }
    }
    for (final r in _B.appRules) {
      addAct(r.exit);
    }
    final todo = <String>[
      for (final vrc in actRs)
        if (chkRs.add(vrc)) vrc,
    ];
    if (todo.isNotEmpty) {
      var start = 0;
      if (_B.fbDir) {
        final primary = todo.first;
        start = 1;
        await _pReg(
          allReal,
          gMap,
          primary,
          isGlobalHub: true,
          manual: manual,
          gen: gen,
        );
        if (!_tpLive(gen)) return;
        final stNode = _B.stkNs[primary];
        if (stNode != null && _dc[stNode] != null) _ms = _dc[stNode]!;
      }
      for (var i = start; i < todo.length; i += 3) {
        if (!_tpLive(gen)) return;
        await Future.wait(
          todo
              .skip(i)
              .take(3)
              .map(
                (vrc) => _pReg(
                  allReal,
                  gMap,
                  vrc,
                  isGlobalHub: false,
                  manual: false,
                  gen: gen,
                ),
              ),
        );
      }
    }
    if (!_tpLive(gen)) return;
    await _rcGs();
  }
}
