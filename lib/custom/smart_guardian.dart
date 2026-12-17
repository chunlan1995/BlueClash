// ignore_for_file: require_trailing_commas, lines_longer_than_80_chars, unawaited_futures, curly_braces_in_flow_control_structures, invalid_use_of_protected_member
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'blueclash_bridge.dart';
part 'smart_guardian_core.dart';

typedef _B = BlueClashBridge;

enum MatchTier {
  sameIp('同IP线路'),
  s24('同/24网段'),
  s16('同/16网段'),
  region('同国家/区域'),
  global('全局低延迟');

  const MatchTier(this.label);
  final String label;
}

enum LogCat {
  heal('阻断自愈'),
  failover('无缝转接'),
  conn('整包命中'),
  core('系统核心');

  const LogCat(this.label);
  final String label;
}

typedef EndpointMeta = ({
  String ip,
  String? s24,
  String? s16,
  String rc,
  String rl,
  String raw,
});
typedef RegionBucket = ({
  String code,
  String label,
  List<String> nodes,
  int bestMs,
});
typedef RegionIpOpt = ({
  String node,
  String ip,
  String raw,
  String? s24,
  int ms,
  bool sel,
  bool sticky,
});
typedef ConnSnap = ({
  String id,
  String target,
  String net,
  String chain,
  String dim,
  int up,
  int dn,
});
typedef ProcStat = ({
  String key,
  String name,
  String rawExe,
  String path,
  String pkg,
  int upR,
  int dnR,
  int up,
  int dn,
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
  List<ConnSnap> conns,
});
typedef WavePt = ({int vBps, int fBps, int dBps});
typedef LogItem = ({
  int id,
  DateTime time,
  LogCat cat,
  String title,
  String detail,
  bool hot,
});
typedef SwitchRec = ({
  DateTime time,
  String reg,
  String from,
  String to,
  int ms,
  MatchTier tier,
  String det,
  int rst,
});
typedef GuardianState = ({
  bool fbDir,
  FallbackMode fbMode,
  bool auto,
  bool lock,
  bool autoHeal,
  bool autoCompanion,
  bool ipOpen,
  bool syncing,
  int lim,
  bool busy,
  bool mergeSubs,
  int mergedSubCnt,
  int totalSubCnt,
  Set<int> disabledSubs,
  Map<int, int> subNodeCnts,
  Map<String, int> countrySubPref,
  bool autoWhoami,
  bool whoamiRun,
  int whoamiDone,
  int whoamiTotal,
  int whoamiCnt,
  String whoamiAt,
  int runSec,
  int memMB,
  int liveRoots,
  int liveChildren,
  int liveThreads,
  String node,
  String reg,
  String regLbl,
  int ms,
  EndpointMeta? meta,
  List<RegionBucket> regs,
  List<RegionIpOpt> opts,
  List<CompanionRule> companions,
  List<BrowserEnvSpec> browserEnvs,
  List<VendorSpec> vendors,
  List<AppRuleEntry> appRules,
  List<InstalledApp> apps,
  List<CatalogApp> catalogApps,
  Map<String, bool> drawers,
  Set<String> expV,
  Set<String> expA,
  int pxB,
  int drB,
  int upR,
  int dnR,
  int vRate,
  int fRate,
  int dRate,
  List<WavePt> wave,
  List<ProcStat> procs,
  List<SwitchRec> sws,
  List<LogItem> logs,
});
String fmtBytes(int b) {
  if (b <= 0) return '0 B';
  const u = <String>['B', 'KB', 'MB', 'GB', 'TB'];
  var v = b.toDouble();
  var i = 0;
  while (v >= 1024 && i < 4) {
    v /= 1024;
    i++;
  }
  return '${v.toStringAsFixed(i == 0 ? 0 : (v >= 100 ? 1 : 2))} ${u[i]}';
}

String fmtRate(int bps) => '${fmtBytes(bps)}/s';
String fmtTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}';
String fmtDur(int sec) {
  final h = (sec ~/ 3600).toString().padLeft(2, '0');
  final m = ((sec % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (sec % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}

final simpleModeProvider = NotifierProvider<SimpleModeNotifier, bool>(
  SimpleModeNotifier.new,
);

class SimpleModeNotifier extends Notifier<bool> {
  @override
  bool build() => _B.simpleTakeover;
  void setMode(bool v) => state = v;
}

final guardianProvider = NotifierProvider<GuardianNotifier, GuardianState>(
  GuardianNotifier.new,
);

class GuardianNotifier extends Notifier<GuardianState> {
  Timer? _t1;
  Timer? _t2;
  DateTime? _la;
  DateTime? _ls;
  DateTime? _lhSyn;
  DateTime? _ltScn;
  bool _b1 = false;
  Future<void>? _tpRun;
  int _tpGen = 0;
  final Map<String, ({String from, String to})> _foOv =
      <String, ({String from, String to})>{};
  final Map<String, int> _foCd = <String, int>{};
  bool _bTree = false;
  bool _br = false;
  bool _rcng = false;
  bool _busy = false;
  int _seq = 1;
  int _ms = 0;
  int _runSec = 0;
  int _memMB = 42;
  int _liveRoots = 0;
  int _liveChildren = 0;
  int _liveThreads = 0;
  int _proxyB = 0;
  int _directB = 0;
  int _upR = 0;
  int _dnR = 0;
  int _vR = 0;
  int _fR = 0;
  int _dR = 0;
  String _lg = '';
  String _node = '';
  EndpointMeta? _meta;
  List<RegionBucket> _regs = const <RegionBucket>[];
  List<RegionIpOpt> _opts = const <RegionIpOpt>[];
  List<InstalledApp> _apps = const <InstalledApp>[];
  List<ProcStat> _procsL = const <ProcStat>[];
  List<SwitchRec> _sws = const <SwitchRec>[];
  List<LogItem> _logs = const <LogItem>[];
  List<WavePt> _wave = List<WavePt>.filled(28, (
    vBps: 0,
    fBps: 0,
    dBps: 0,
  ), growable: true);
  final Map<String, EndpointMeta> _ec = <String, EndpointMeta>{};
  final Map<String, EndpointMeta> _sm = <String, EndpointMeta>{};
  final Map<String, DateTime> _er = <String, DateTime>{};
  final Map<String, DateTime> _cl = <String, DateTime>{};
  final Map<String, DateTime> _stlSn = <String, DateTime>{};
  final Map<String, int> _dc = <String, int>{};
  final Map<String, (int, int)> _cu = <String, (int, int)>{};
  final Map<int, (String exe, int tick)> _pBrth =
      <int, (String exe, int tick)>{};
  int _scGen = 0;
  final Set<String> _si = <String>{};
  final Set<String> _swSks = <String>{};
  final Set<String> _hlSn = <String>{};
  final Set<String> _brgHs = <String>{};
  final Map<String, ProcStat> _pr = <String, ProcStat>{};
  String _cRl() =>
      _regs.where((r) => r.code == _B.regCode).firstOrNull?.label ??
      _B.regLblOf(_B.regCode);
  // v129_wakeup_guardian
  // v128_pure_guardian
  final Set<String> _wakeAliveIds = <String>{};
  bool _wakeSeeded = false;
  bool _wokenByApp = false;
  DateTime? _wakeAllGoneAt;
  int _bgWakeTick = 0;
  bool _wakeBusy = false;
  // v127_zero_loop_guardian
  DateTime? _lastAutoGrpSyncAt;
  int _idleTickMod = 0;
  String _dailyWhoamiTried = '';
  String _warnedIoaUdpSig = '';
  GuardianState _snap() {
    final totS = _B.knownSubs.length;
    final enS = _B.mergeAllSubs
        ? _B.knownSubs.where((s) => !_B.disabledSubIds.contains(s.$1)).length
        : (totS > 0 ? 1 : 0);
    return (
      fbDir: _B.fbDir,
      fbMode: _B.fallbackMode,
      auto: _B.autoFo,
      lock: _B.lkReg,
      autoHeal: _B.autoHeal,
      autoCompanion: _B.autoCompanion,
      ipOpen: _B.ipOpen,
      syncing: _B.applyingProfile,
      lim: _B.limitMs,
      busy: _busy,
      mergeSubs: _B.mergeAllSubs,
      mergedSubCnt: enS == 0 && totS > 0 ? 1 : enS,
      totalSubCnt: totS,
      disabledSubs: Set<int>.unmodifiable(_B.disabledSubIds),
      subNodeCnts: Map<int, int>.unmodifiable(_B.subNodeCounts),
      countrySubPref: Map<String, int>.unmodifiable(_B.countrySubPref),
      autoWhoami: _B.autoWhoamiDaily,
      whoamiRun: _B.whoamiRunning,
      whoamiDone: _B.whoamiDone,
      whoamiTotal: _B.whoamiTotal,
      whoamiCnt: _B.nodeExitCache.length,
      whoamiAt: _B.lastWhoamiAt,
      runSec: _runSec,
      memMB: _memMB,
      liveRoots: _liveRoots,
      liveChildren: _liveChildren,
      liveThreads: _liveThreads,
      node: _node,
      reg: _B.regCode,
      regLbl: _cRl(),
      ms: _ms,
      meta: _meta,
      regs: _regs,
      opts: _opts,
      companions: _B.companions,
      browserEnvs: _B.browserEnvs,
      vendors: _B.vendors,
      appRules: _B.appRules,
      apps: _apps,
      catalogApps: _catApps.isNotEmpty ? _catApps : _B.cachedCatalogApps,
      drawers: Map<String, bool>.unmodifiable(_B.drawers),
      expV: Set<String>.unmodifiable(_B.expV),
      expA: Set<String>.unmodifiable(_B.expA),
      pxB: _proxyB,
      drB: _directB,
      upR: _upR,
      dnR: _dnR,
      vRate: _vR,
      fRate: _fR,
      dRate: _dR,
      wave: List<WavePt>.unmodifiable(_wave),
      procs: _procsL,
      sws: _sws,
      logs: _logs,
    );
  }

  BrowserEnvSpec _copyB(BrowserEnvSpec b, {bool? en, String? exitCode}) => (
    id: b.id,
    badge: b.badge,
    colVal: b.colVal,
    name: b.name,
    hint: b.hint,
    enabled: en ?? b.enabled,
    exit: exitCode ?? b.exit,
    custom: b.custom,
    procs: b.procs,
    procRx: b.procRx,
    pkgs: b.pkgs,
    pathRx: b.pathRx,
    customDir: b.customDir,
  );
  VendorSpec _copyV(
    VendorSpec v, {
    String? name,
    String? badge,
    bool? en,
    String? defExit,
    List<String>? learnedDirs,
    List<VendorAppItem>? customApps,
    List<String>? healed,
    List<SublaneSpec>? subs,
  }) => (
    id: v.id,
    badge: badge ?? v.badge,
    colVal: v.colVal,
    name: name ?? v.name,
    enabled: en ?? v.enabled,
    defEx: defExit ?? v.defEx,
    procs: v.procs,
    procRx: v.procRx,
    pkgs: v.pkgs,
    pathRx: v.pathRx,
    learnedDirs: learnedDirs ?? v.learnedDirs,
    customApps: customApps ?? v.customApps,
    cidrs: v.cidrs,
    hIps: healed ?? v.hIps,
    subs: subs ?? v.subs,
  );
  bool _disposed = false;
  Timer? _emitCoalesceTimer;
  Timer? _bootDeferTimer;

  void _emit() {
    if (_disposed) return;
    _emitCoalesceTimer?.cancel();
    _emitCoalesceTimer = null;
    state = _snap();
  }

  void _emitCoalesced() {
    if (_disposed || _emitCoalesceTimer != null) return;
    _emitCoalesceTimer = Timer(const Duration(milliseconds: 32), () {
      _emitCoalesceTimer = null;
      if (!_disposed) state = _snap();
    });
  }

  @override
  GuardianState build() {
    _disposed = false;
    ref.onDispose(() {
      _disposed = true;
      _t1?.cancel();
      _t2?.cancel();
      _emitCoalesceTimer?.cancel();
      _bootDeferTimer?.cancel();
    });
    Future<void>.microtask(_boot);
    return _snap();
  }

  Future<void> _boot() async {
    await _B.ensureLoaded();
    if (_disposed) return;
    while (!_disposed && !_B.isBootReady(ref)) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (_disposed) return;
    await _B.applyInitialV129DefaultsIfNeeded(ref);
    if (_disposed) return;
    ref.read(simpleModeProvider.notifier).setMode(_B.simpleTakeover);
    for (final v in _B.vendors) {
      _hlSn.addAll(v.hIps);
    }
    await _B.syncProfileNodesFromDisk(ref);
    if (_disposed) return;
    await _rcGs();
    if (_disposed) return;
    _t1?.cancel();
    _t2?.cancel();
    _t1 = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_disposed) unawaited(_tf());
    });
    _t2 = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_disposed) unawaited(_tp(false));
    });
    final enCnt = _B.vendors.where((v) => v.enabled).length,
        bCnt = _B.browserEnvs.where((b) => b.enabled).length,
        cCnt = _B.companions.where((c) => c.enabled).length;
    _log(
      LogCat.core,
      '${_B.brandName} v${_B.appVersion} 已就绪',
      '主进程线程与伴生进程树守护已开启 · $enCnt 大厂商 · $bCnt 专享浏览器 · 已保存 $cCnt 项伴生白名单',
      true,
    );
    unawaited(_B.refreshAllSubDiskStats(ref).then((_) => _emitCoalesced()));
    if (Platform.isAndroid) {
      unawaited(
        _B.loadApps(ref).then((v) {
          if (_disposed) return;
          _apps = v;
          _emitCoalesced();
        }),
      );
    } else {
      _bootDeferTimer?.cancel();
      _bootDeferTimer = Timer(const Duration(seconds: 2), () {
        if (!_disposed) unawaited(scanProcessTreeNow(silentIfNoNew: true));
      });
    }
    unawaited(_tf());
  }

  (
    String ownerKind,
    String ownerId,
    String ownerName,
    String exitCode,
    String targetGroup,
  )?
  _mRoot(OsProcNode n) {
    if (_B.isSelfProcess(n.exe) ||
        _B.isOsTreeStopBoundary(n.exe) ||
        _B.isOsNoiseProcess(n.exe)) {
      return null;
    }
    final pin = _B.findAppRule(n.exe, n.path);
    if (pin != null) {
      if (pin.exit == 'DIRECT') return null;
      return ('app', pin.id, pin.label, pin.exit, _B.exitTargetOf(pin.exit));
    }
    final bHit = _B.findEnabledBrowserEnv(n.exe, n.path);
    if (bHit != null) {
      return (
        'browser',
        bHit.id,
        bHit.name,
        bHit.exit,
        _B.browserUnifiedExit(bHit),
      );
    }
    final vHit = _B.matchVendorProcess(n.exe, n.path);
    if (vHit != null) {
      return (
        'vendor',
        vHit.id,
        vHit.name,
        vHit.defEx,
        _B.vendorUnifiedExit(vHit),
      );
    }
    if (!_B.isSharedCliRuntime(n.exe) && !_B.isSharedBrowserOrShell(n.exe)) {
      final cpAnchor = _B.findActiveCompanionRule(n.exe, n.path);
      if (cpAnchor != null) {
        final own = _B.resolveCompanionOwner(cpAnchor);
        if (own.$1) {
          return (cpAnchor.ownerKind, cpAnchor.ownerId, own.$2, own.$3, own.$4);
        }
      }
    }
    return null;
  }

  Future<void> scanProcessTreeNow({bool silentIfNoNew = false}) async {
    if (Platform.isAndroid || Platform.isIOS || _bTree) return;
    _bTree = true;
    _ltScn = DateTime.now();
    try {
      final nodes = await _B.scanOsProcessTree();
      if (nodes.isEmpty) return;
      _scGen++;
      final pidMap = <int, OsProcNode>{for (final n in nodes) n.pid: n};
      final curPids = pidMap.keys.toSet();
      _pBrth.removeWhere((pid, _) => !curPids.contains(pid));
      for (final n in nodes) {
        final oldBirth = _pBrth[n.pid];
        if (oldBirth == null || oldBirth.$1 != n.exe) {
          _pBrth[n.pid] = (n.exe, _scGen);
        }
      }
      final rtOwns =
          <
            int,
            (
              OsProcNode rootNode,
              String ownerKind,
              String ownerId,
              String ownerName,
              String exitCode,
              String targetGroup,
            )
          >{};
      for (final n in nodes) {
        final own = _mRoot(n);
        if (own != null) {
          rtOwns[n.pid] = (n, own.$1, own.$2, own.$3, own.$4, own.$5);
        }
      }
      final stByOk =
          <String, (Set<int> roots, Set<int> children, int threads)>{};
      for (final entry in rtOwns.entries) {
        final ok = '${entry.value.$2}:${entry.value.$3}';
        final st = stByOk.putIfAbsent(ok, () => (<int>{}, <int>{}, 0));
        st.$1.add(entry.key);
        stByOk[ok] = (st.$1, st.$2, st.$3 + entry.value.$1.threads);
      }
      final newTr = <String, LiveChildOwner>{};
      final newCps = <CompanionRule>[];
      final exIds = <String>{for (final c in _B.companions) c.id};
      for (final n in nodes) {
        if (rtOwns.containsKey(n.pid)) continue;
        if (_B.isSelfProcess(n.exe) ||
            _B.isOsTreeStopBoundary(n.exe) ||
            _B.isOsNoiseProcess(n.exe)) {
          continue;
        }
        if (_B.findAppRule(n.exe, n.path)?.exit == 'DIRECT') {
          continue;
        }
        final visited = <int>{n.pid};
        final chNms = <String>[n.exe];
        var curPid = n.ppid;
        var pvCPid = n.pid;
        (
          OsProcNode rootNode,
          String ownerKind,
          String ownerId,
          String ownerName,
          String exitCode,
          String targetGroup,
        )?
        hitRoot;
        for (var depth = 0; depth < 16 && curPid > 4; depth++) {
          if (!visited.add(curPid)) break;
          final pNd = pidMap[curPid];
          if (pNd == null) break;
          final cBr = _pBrth[pvCPid]?.$2 ?? _scGen;
          final pBr = _pBrth[curPid]?.$2 ?? 0;
          if (pBr > cBr) break;
          if (_B.isOsTreeStopBoundary(pNd.exe)) break;
          chNms.add(pNd.exe);
          final rOwn = rtOwns[curPid];
          if (rOwn != null) {
            hitRoot = rOwn;
            break;
          }
          pvCPid = curPid;
          curPid = pNd.ppid;
        }
        if (hitRoot == null) continue;
        if (hitRoot.$2 != 'browser' &&
            _B.isStandardDesktopBrowserInstall(n.exe, n.path)) {
          continue;
        }
        final ok = '${hitRoot.$2}:${hitRoot.$3}';
        final st = stByOk.putIfAbsent(ok, () => (<int>{}, <int>{}, 0));
        st.$2.add(n.pid);
        stByOk[ok] = (st.$1, st.$2, st.$3 + n.threads);
        final ordCh = chNms.reversed.toList();
        final cmpCh = ordCh.length <= 4
            ? ordCh.join(' → ')
            : '${ordCh.first} → ${ordCh[1]} → … → ${ordCh.last}';
        final cMt = (
          ownerKind: hitRoot.$2,
          ownerId: hitRoot.$3,
          ownerName: hitRoot.$4,
          exitCode: hitRoot.$5,
          rootExe: hitRoot.$1.exe,
          chain: cmpCh,
          threads: n.threads,
        );
        final ptNorm = n.path.trim().replaceAll('/', '\\').toLowerCase();
        if (ptNorm.isNotEmpty) {
          newTr['path:$ptNorm'] = cMt;
        }
        newTr['exe:${n.exe.toLowerCase()}'] = cMt;
        if (!_B.autoCompanion) continue;
        if (_B.isTransientShellOrWebView(n.exe, n.path) ||
            _B.isNonProxyCompanionCandidate(n.exe, n.path)) {
          continue;
        }
        if (_B.findAnyCompanionRecord(n.exe, n.path) != null) {
          continue;
        }
        if (hitRoot.$2 == 'vendor') {
          final directV = _B.matchVendorProcess(n.exe, n.path);
          if (directV?.id == hitRoot.$3) continue;
        } else if (hitRoot.$2 == 'browser') {
          final directB = _B.findEnabledBrowserEnv(n.exe, n.path);
          if (directB?.id == hitRoot.$3) continue;
        }
        final compId = ptNorm.isNotEmpty
            ? 'cpath:$ptNorm'
            : 'cexe:${n.exe.toLowerCase()}';
        if (!exIds.add(compId)) continue;
        final dir =
            (!_B.isSharedBrowserOrShell(n.exe) &&
                !_B.isSharedCliRuntime(n.exe) &&
                n.path.isNotEmpty)
            ? _B.safeDir(n.path)
            : '';
        newCps.add((
          id: compId,
          exe: n.exe,
          exePath: n.path.trim(),
          dir: dir,
          ownerKind: hitRoot.$2,
          ownerId: hitRoot.$3,
          rootExe: hitRoot.$1.exe,
          chain: cmpCh,
          enabled: true,
        ));
      }
      _B.liveRootStats
        ..clear()
        ..addEntries(
          stByOk.entries.map(
            (e) => MapEntry<String, LiveTreeStat>(e.key, (
              rootCount: e.value.$1.length,
              childCount: e.value.$2.length,
              totalThreads: e.value.$3,
            )),
          ),
        );
      _B.liveTransientChildren
        ..clear()
        ..addAll(newTr);
      var sumRoots = 0;
      var sumChildren = 0;
      var sumThreads = 0;
      for (final v in stByOk.values) {
        sumRoots += v.$1.length;
        sumChildren += v.$2.length;
        sumThreads += v.$3;
      }
      _liveRoots = sumRoots;
      _liveChildren = sumChildren;
      _liveThreads = sumThreads;
      if (newCps.isNotEmpty) {
        _B.companions = <CompanionRule>[...newCps, ..._B.companions];
        _emit();
        await _B.requestApplyProfile(ref, onStatusChanged: _emit);
        var migrated = 0;
        if (_B.isRunning(ref)) {
          final conns = await _B.fetchConns(ref);
          for (final cp in newCps) {
            final own = _B.resolveCompanionOwner(cp);
            if (!own.$1) continue;
            for (final c in conns) {
              if (_B.matchCompanionRule(cp, c.proc, c.procPath) &&
                  !c.chains.contains(own.$4)) {
                await _B.closeConn(ref, c.id);
                migrated++;
              }
            }
          }
        }
        final names = newCps.map((x) => x.exe).take(4).join('、');
        final first = newCps.first;
        final firstOwn = _B.resolveCompanionOwner(first);
        _log(
          LogCat.core,
          '🧬 伴生白名单自动新增 ${newCps.length} 项: $names → ${firstOwn.$2}',
          '拉起关系: ${first.chain} · 已持久化保存至白名单（后续直接走 ${_B.regLblOf(firstOwn.$3)}）· 迁移 $migrated 条连接',
          true,
        );
      } else if (!silentIfNoNew) {
        _emit();
        _log(
          LogCat.core,
          '已完成 PC 进程树与拉起关系扫描',
          '活跃主进程 $_liveRoots 个 · 动态伴生子进程 $_liveChildren 个 · 覆盖线程 $_liveThreads 条 · 无漏网新增项',
        );
      }
    } catch (_) {
    } finally {
      _bTree = false;
    }
  }

  void setAutoCompanion(bool enable) {
    _B.autoCompanion = enable;
    _emit();
    unawaited(_B.savePrefs());
    _log(
      LogCat.core,
      enable ? '已开启主进程伴生树动态检测与自动白名单' : '已暂停新伴生进程自动入库（已保存白名单继续生效）',
      enable ? '首次发现主进程拉起的伴生程序将自动加入代理白名单并持久化' : '仍可随时点击「立即扫描」手动查漏补缺',
      true,
    );
    if (enable && !Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
  }

  Future<void> rmCompanionRule(String compId, {bool pinDirect = false}) async {
    final target = _B.companions.where((c) => c.id == compId).firstOrNull;
    if (target == null) return;
    _B.companions = _B.companions.where((c) => c.id != compId).toList();
    _pr.remove('cmp:$compId');
    if (pinDirect) {
      final id = target.exePath.isNotEmpty
          ? 'dir:${target.exePath.toLowerCase()}'
          : 'exe:${target.exe.toLowerCase()}';
      final pinExe = _B.isSharedCliRuntime(target.exe) ? '' : target.exe;
      final pinDir = target.dir.isNotEmpty ? target.dir : target.exePath;
      if (pinExe.isNotEmpty || pinDir.isNotEmpty) {
        final directRule = (
          id: id,
          label: target.exe,
          exe: pinExe,
          dir: pinDir,
          pkg: '',
          exit: 'DIRECT',
        );
        _B.appRules = <AppRuleEntry>[
          directRule,
          ..._B.appRules.where((w) => w.id != id),
        ];
      }
    }
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchCompanionRule(target, c.proc, c.procPath)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _log(
      LogCat.core,
      pinDirect ? '已移出伴生白名单并锁定直连: ${target.exe}' : '已移除伴生白名单记录: ${target.exe}',
      pinDirect ? '后续进程树扫描将跳过该程序，保持物理直连' : '若主进程再次拉起且自动检测开启，将按拉起关系重新补录',
      true,
    );
    unawaited(_tf());
  }

  Future<void> clearOwnerCompanions(String ownerKind, String ownerId) async {
    final before = _B.companions.length;
    _B.companions = _B.companions
        .where((c) => !(c.ownerKind == ownerKind && c.ownerId == ownerId))
        .toList();
    if (_B.companions.length == before) return;
    _pr.removeWhere((k, _) => k.startsWith('cmp:'));
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _log(
      LogCat.core,
      '已清空该项下的伴生进程白名单 (${before - _B.companions.length} 项)',
      '后续可通过主进程拉起关系重新自动查漏补缺',
      true,
    );
  }

  int _delayOf(String node) {
    final local = _dc[node];
    if (local != null && local != 0) return local;
    final shared = _B.readSharedDelay(ref, node);
    if (shared != null && shared != 0) return shared;
    return 0;
  }

  (List<String> realNodes, Map<String, BridgeGroup> groupMap, String hubLeaf)
  _exTp(List<BridgeGroup> gs) {
    final gMap = <String, BridgeGroup>{for (final g in gs) g.name: g};
    final gNames = gMap.keys.toSet();
    final rawCands = <String>[];
    final seen = <String>{};
    void colFr(BridgeGroup? g) {
      if (g == null) return;
      for (final n in g.all) {
        if (n.isEmpty ||
            _B.builtInOutbounds.contains(n.toUpperCase()) ||
            _B.isManagedGroup(n) ||
            _B.isIoaFallbackProxyName(n) ||
            gNames.contains(n)) {
          continue;
        }
        if (seen.add(n)) rawCands.add(n);
      }
    }

    colFr(gMap[_B.hubGroup]);
    colFr(gMap['GLOBAL']);
    for (final g in gs) {
      if (!_B.isManagedGroup(g.name)) colFr(g);
    }
    final filtered = rawCands.where((n) => !_B.isInfoNode(n)).toList();
    final realNodes = filtered.isNotEmpty ? filtered : rawCands;
    final realSet = realNodes.toSet();
    final selMap = _B.readSelectedMap(ref);
    final hubG = gMap[_B.hubGroup];
    final asgHub = _B.liveAssigned[_B.hubGroup];
    var leaf = '';
    if (asgHub != null && realSet.contains(asgHub)) {
      leaf = asgHub;
    } else if (selMap[_B.hubGroup] != null &&
        realSet.contains(selMap[_B.hubGroup])) {
      leaf = selMap[_B.hubGroup]!;
    } else if (_B.stkNs[_B.regCode] != null &&
        realSet.contains(_B.stkNs[_B.regCode])) {
      leaf = _B.stkNs[_B.regCode]!;
    } else if (hubG != null && realSet.contains(hubG.now)) {
      leaf = hubG.now;
    } else if (realNodes.isNotEmpty) {
      leaf = _B.prioritizeNodesForIoa(realNodes).first;
    }
    return (realNodes, gMap, leaf);
  }

  Future<void> _rcGs({bool emitState = true}) async {
    await _B.syncProfileNodesFromDisk(ref);
    _B.syncProxyTypesFromGroups(ref);
    for (final (nm, sv) in _B.cfgProxyNodes) {
      final prev = _ec[nm],
          wIp = _B.whoamiExitIpOf(nm),
          effStr = wIp.isNotEmpty
              ? wIp
              : ((prev?.ip.isNotEmpty ?? false) ? prev!.ip : ''),
          a = InternetAddress.tryParse(effStr.isNotEmpty ? effStr : sv),
          ip = effStr.isNotEmpty ? effStr : (a?.address ?? ''),
          raw = (prev?.raw.isNotEmpty ?? false) ? prev!.raw : sv,
          s24 =
              (a != null &&
                  a.type == InternetAddressType.IPv4 &&
                  a.rawAddress.length == 4)
              ? '${a.rawAddress[0]}.${a.rawAddress[1]}.${a.rawAddress[2]}.0/24'
              : prev?.s24,
          s16 =
              (a != null &&
                  a.type == InternetAddressType.IPv4 &&
                  a.rawAddress.length == 4)
              ? '${a.rawAddress[0]}.${a.rawAddress[1]}.0.0/16'
              : prev?.s16;
      if (ip.isNotEmpty) _B.resolvedNodeIpCache[nm] = ip;
      final (rc, rl) = _B.resolveReg(nm, raw, ip);
      _ec[nm] = (ip: ip, s24: s24, s16: s16, rc: rc, rl: rl, raw: raw);
    }
    final nowAuto = DateTime.now(),
        canAutoApply =
            _lastAutoGrpSyncAt == null ||
            nowAuto.difference(_lastAutoGrpSyncAt!).inSeconds >= 45;
    final gs = _B.readGroups(ref);
    if (gs.isNotEmpty &&
        _B.simpleTakeover &&
        !_B.applyingProfile &&
        canAutoApply &&
        (!gs.any((g) => g.name == _B.hubGroup) ||
            !gs.any((g) => g.name == _B.probeGroup))) {
      _lastAutoGrpSyncAt = nowAuto;
      unawaited(_B.requestApplyProfile(ref, onStatusChanged: _emit));
      return;
    }
    var (realNodes, gMap, hubLeaf) = gs.isNotEmpty
        ? _exTp(gs)
        : (const <String>[], <String, BridgeGroup>{}, '');
    if (_B.cfgProxyNodes.isNotEmpty) {
      final rSet = realNodes.toSet(), gSet = gMap.keys.toSet();
      realNodes = <String>[
        ...realNodes,
        for (final p in _B.cfgProxyNodes)
          if (!gSet.contains(p.$1) && rSet.add(p.$1)) p.$1,
      ];
      if (hubLeaf.isEmpty && realNodes.isNotEmpty) {
        final ordered = _B.prioritizeNodesForIoa(realNodes);
        hubLeaf =
            (_B.stkNs[_B.regCode] != null &&
                ordered.contains(_B.stkNs[_B.regCode]))
            ? _B.stkNs[_B.regCode]!
            : ordered.first;
      }
    }
    if (realNodes.isEmpty) {
      _regs = const <RegionBucket>[];
      _opts = const <RegionIpOpt>[];
      _node = '';
      _meta = null;
      if (emitState) _emit();
      return;
    }
    final by = <String, List<String>>{};
    final lb = <String, String>{};
    for (final n in realNodes) {
      final m = _pm(n);
      (by[m.rc] ??= <String>[]).add(n);
      lb[m.rc] = m.rl;
    }
    if (by.isNotEmpty) {
      _B.cfgRegs.addAll(by.keys);
      if (gs.isNotEmpty &&
          _B.simpleTakeover &&
          !_B.applyingProfile &&
          canAutoApply &&
          gMap.containsKey(_B.hubGroup) &&
          by.keys.any((c) => !gMap.containsKey(_B.regGroup(c)))) {
        _lastAutoGrpSyncAt = nowAuto;
        unawaited(_B.requestApplyProfile(ref, onStatusChanged: _emit));
      }
    }
    for (final rcKey in by.keys.toList()) {
      by[rcKey] = _B.prioritizeNodesForIoa(
        _B.orderNodesBySubPref(rcKey, by[rcKey]!),
      );
    }
    final ord = <String, int>{
      for (var i = 0; i < _B.rDefs.length; i++) _B.rDefs[i].$1: i,
    };
    final cs = by.keys.toList()
      ..sort(
        (a, b) => a == 'OTHER'
            ? 1
            : (b == 'OTHER' ? -1 : (ord[a] ?? 99).compareTo(ord[b] ?? 99)),
      );
    _regs = <RegionBucket>[
      for (final c in cs)
        () {
          final rNs = by[c]!;
          final st = _B.stkNs[c];
          final stMs = st != null ? _delayOf(st) : 0;
          final bMs = stMs > 0
              ? stMs
              : rNs
                    .map(_delayOf)
                    .where((d) => d > 0)
                    .fold<int>(0, (p, x) => p == 0 || x < p ? x : p);
          return (code: c, label: lb[c] ?? c, nodes: rNs, bestMs: bMs);
        }(),
    ];
    if (_B.regCode.isEmpty ||
        (!by.containsKey(_B.regCode) && _regs.isNotEmpty)) {
      final lm = hubLeaf.isNotEmpty ? _pm(hubLeaf) : null;
      _B.regCode = (lm != null && by.containsKey(lm.rc))
          ? lm.rc
          : _regs.first.code;
    }
    final curRegNs = by[_B.regCode] ?? const <String>[];
    final nowRc = DateTime.now();
    final prefHubNs = _B.prefNodesOf(_B.regCode, curRegNs);
    final availPrefHub = prefHubNs
        .where((n) => _cl[n] == null || !_cl[n]!.isAfter(nowRc))
        .toList();
    var targetHub = hubLeaf;
    if (curRegNs.isNotEmpty && !curRegNs.contains(targetHub)) {
      final regStk = _B.stkNs[_B.regCode];
      targetHub = (regStk != null && curRegNs.contains(regStk))
          ? regStk
          : curRegNs.first;
    }
    if (availPrefHub.isNotEmpty && !prefHubNs.contains(targetHub)) {
      final regStk = _B.stkNs[_B.regCode];
      targetHub = (regStk != null && availPrefHub.contains(regStk))
          ? regStk
          : availPrefHub.first;
    }
    final hubPin = _foPin(_B.regCode, realNodes);
    if (_B.lastDetectedIoaRunning &&
        hubPin == null &&
        targetHub.isNotEmpty &&
        _B.isUdpOnlyProxyName(targetHub)) {
      final tcpHubCand = curRegNs
          .where((n) => !_B.isUdpOnlyProxyName(n))
          .firstOrNull;
      if (tcpHubCand != null) {
        targetHub = tcpHubCand;
      }
    }
    if (hubPin != null) {
      targetHub = hubPin;
    } else if (targetHub.isNotEmpty) {
      final tm = _pm(targetHub);
      if (by.containsKey(tm.rc)) {
        _B.stkNs[tm.rc] = targetHub;
      }
    }
    _node = targetHub;
    _meta = targetHub.isNotEmpty ? _pm(targetHub) : null;
    final dCached = targetHub.isNotEmpty ? _delayOf(targetHub) : 0;
    if (dCached != 0) _ms = dCached;
    final stk = _B.stkNs[_B.regCode];
    _opts = <RegionIpOpt>[
      for (final n in curRegNs)
        () {
          final m = _pm(n);
          return (
            node: n,
            ip: m.ip,
            raw: m.raw,
            s24: m.s24,
            ms: _delayOf(n),
            sel: n == targetHub,
            sticky: n == stk,
          );
        }(),
    ];
    if (emitState) _emit();
    final allRealAreUdp =
        _B.lastDetectedIoaRunning &&
        realNodes.isNotEmpty &&
        realNodes.every(_B.isUdpOnlyProxyName);
    if (_B.lastDetectedIoaRunning) {
      final udpCount = realNodes.where(_B.isUdpOnlyProxyName).length;
      final tcpCount = realNodes.length - udpCount;
      final fbName = _B.activeIoaFallbackProxyName;
      final sig = '$udpCount|$tcpCount|$fbName';
      if (udpCount > 0 && _warnedIoaUdpSig != sig) {
        _warnedIoaUdpSig = sig;
        if (tcpCount == 0) {
          final fbLabel = fbName.isNotEmpty
              ? '$fbName (127.0.0.1:${_B.lastDetectedIoaHttpPort})'
              : 'DIRECT';
          _log(
            LogCat.failover,
            '⚠️ 检测到企业 iOA 运行且当前仅存在 UDP 节点（Hysteria2/TUIC/WireGuard），已自动回落至 $fbLabel',
            'iOA 环境禁止外部 UDP 出站，纯 UDP 节点会超时；建议切换至 443 端口 TCP 协议节点（VLESS/Trojan/VMess/SS）',
            true,
          );
        } else {
          _log(
            LogCat.failover,
            'ℹ️ 检测到企业 iOA 运行，已自动优先选用 TCP 节点（跳过 $udpCount 个纯 UDP 节点）',
            'iOA 环境禁止外部 UDP，故障切换与探测将优先使用 TCP 节点',
            true,
          );
        }
      }
    }
    if (_B.simpleTakeover &&
        !_rcng &&
        !_B.applyingProfile &&
        gMap.containsKey(_B.hubGroup)) {
      _rcng = true;
      try {
        final hubG = gMap[_B.hubGroup]!;
        final curHubAsg = _B.liveAssigned[_B.hubGroup] ?? hubG.now;
        final wantHubTarget = (allRealAreUdp && hubPin == null)
            ? ((_B.activeIoaFallbackProxyName.isNotEmpty &&
                      hubG.all.contains(_B.activeIoaFallbackProxyName))
                  ? _B.activeIoaFallbackProxyName
                  : 'DIRECT')
            : targetHub;
        if (wantHubTarget.isNotEmpty && curHubAsg != wantHubTarget) {
          await _B.switchGroupProxy(
            ref,
            groupName: _B.hubGroup,
            proxyName: wantHubTarget,
          );
        }
        for (final rc in _B.mRegs) {
          final regG = gMap[_B.regGroup(rc)];
          if (regG == null) continue;
          final rNodes = by[rc] ?? const <String>[];
          final pin = _foPin(rc, realNodes);
          final regAllUdp =
              _B.lastDetectedIoaRunning &&
              rNodes.isNotEmpty &&
              rNodes.every(_B.isUdpOnlyProxyName);
          if (rNodes.isNotEmpty && !(regAllUdp && pin == null)) {
            final prefR = _B.prefNodesOf(rc, rNodes);
            final availPrefR = prefR
                .where((n) => _cl[n] == null || !_cl[n]!.isAfter(nowRc))
                .toList();
            final saved = _B.stkNs[rc];
            var want = (saved != null && rNodes.contains(saved))
                ? saved
                : (rNodes.contains(regG.now) ? regG.now : rNodes.first);
            if (availPrefR.isNotEmpty && !prefR.contains(want)) {
              want = (saved != null && availPrefR.contains(saved))
                  ? saved
                  : availPrefR.first;
            }
            if (_B.lastDetectedIoaRunning &&
                pin == null &&
                _B.isUdpOnlyProxyName(want)) {
              final tcpRegCand = rNodes
                  .where((n) => !_B.isUdpOnlyProxyName(n))
                  .firstOrNull;
              if (tcpRegCand != null) {
                want = tcpRegCand;
              }
            }
            if (pin != null) {
              want = pin;
            } else {
              _B.stkNs[rc] = want;
            }
            final curRegAsg = _B.liveAssigned[regG.name] ?? regG.now;
            if (curRegAsg != want) {
              await _B.switchGroupProxy(
                ref,
                groupName: regG.name,
                proxyName: want,
              );
            }
          } else {
            final fbTarget = pin ?? _B.hubGroup;
            if ((_B.liveAssigned[regG.name] ?? regG.now) != fbTarget) {
              await _B.switchGroupProxy(
                ref,
                groupName: regG.name,
                proxyName: fbTarget,
              );
            }
          }
        }
        for (final cv in _B.vendors) {
          if (!cv.id.startsWith('custom_')) continue;
          final cg = gMap[_B.custCatGroup(cv.id)];
          if (cg == null) continue;
          final hi = cv.defEx;
          final lo = (_B.custBakEx[cv.id] ?? '').trim();
          final hiHas = !_B.mRegs.contains(hi) || (by[hi]?.isNotEmpty ?? false);
          if (!hiHas &&
              lo.isNotEmpty &&
              _B.mRegs.contains(lo) &&
              (by[lo]?.isNotEmpty ?? false)) {
            _B.custActiveEx[cv.id] = lo;
          }
          final wantG = _B.custTargetRegGroup(cv);
          if ((_B.liveAssigned[cg.name] ?? cg.now) != wantG) {
            await _B.switchGroupProxy(
              ref,
              groupName: cg.name,
              proxyName: wantG,
            );
          }
        }
      } finally {
        _rcng = false;
      }
    }
    unawaited(_bg(curRegNs, realNodes));
  }

  Future<void> runWhoAmINow({bool silent = false}) async {
    if (_B.whoamiRunning) return;
    if (!_B.isRunning(ref)) {
      if (silent) return;
      _log(
        LogCat.core,
        '🌐 WhoAmI 正在启动代理内核以检测各节点实际出口...',
        '检测通过独立探针通道并发执行，不阻断日常使用',
        true,
      );
      await _B.setRunning(ref, true);
      for (var i = 0; i < 16 && !_B.isRunning(ref); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      if (!_B.isRunning(ref)) return;
      await Future<void>.delayed(const Duration(milliseconds: 450));
    }
    await _rcGs();
    var gs = _B.readGroups(ref);
    if (gs.isEmpty || !gs.any((g) => g.name == _B.probeGroup)) {
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
      await Future<void>.delayed(const Duration(milliseconds: 350));
      gs = _B.readGroups(ref);
    }
    var (allNodes, _, _) = _exTp(gs);
    if (allNodes.isEmpty && _B.cfgProxyNodes.isNotEmpty) {
      allNodes = <String>[for (final p in _B.cfgProxyNodes) p.$1];
    }
    if (allNodes.isEmpty) {
      if (!silent) _log(LogCat.core, '尚未发现可用代理节点，请先导入订阅配置', '', true);
      return;
    }
    final udpNodes = _B.lastDetectedIoaRunning
        ? allNodes.where(_B.isUdpOnlyProxyName).length
        : 0;
    if (!silent) {
      _log(
        LogCat.core,
        '🌐 开始 WhoAmI 实际出口 IP 静默检测（共 ${allNodes.length} 个候选节点）',
        udpNodes > 0
            ? '检测到企业 iOA 运行：已自动跳过 $udpNodes 个纯 UDP 节点（Hysteria2/TUIC/WireGuard）；建议切换至 443 端口 TCP 节点'
            : '使用独立并发探针通道访问 WhoAmI，按真实出口归类国家并固化至实际配置',
        true,
      );
    }
    final cnt = await _B.runWhoAmIAllNodes(
      ref,
      candidates: allNodes,
      onProgress: _emit,
    );
    _ec.clear();
    await _rcGs();
    final sumParts = <String>[
      for (final r in _regs.take(6)) '${r.label}${r.nodes.length}',
    ];
    final distTxt = sumParts.isNotEmpty
        ? '当前国家分布: ${sumParts.join(" · ")} · '
        : '';
    final ioaHint = udpNodes > 0 ? ' · 已跳过 $udpNodes 个 iOA 禁用的纯 UDP 节点' : '';
    _log(
      LogCat.core,
      silent
          ? '🌅 每日首启自动 WhoAmI 出口更新完成（识别 $cnt 个可用节点）'
          : '✅ WhoAmI 实际出口更新完成（识别并固化 $cnt 个可用节点$ioaHint）',
      '${distTxt}已保存至实际配置，直到下次点击 WhoAmI 或每日首启时再更新',
      true,
    );
  }

  void setAutoWhoami(bool v) {
    _B.autoWhoamiDaily = v;
    _emit();
    unawaited(_B.savePrefs());
    _log(
      LogCat.core,
      v
          ? '已开启「每天首次打开 APP 自动 WhoAmI 更新实际出口」'
          : '已关闭每日自动 WhoAmI（仅在手动点击 WhoAmI 按钮时更新）',
      v ? '每天首次打开并运行连接时将在后台静默更新各节点真实出口国家，不打扰正常使用' : '已固化的节点真实出口国家将继续永久保留在配置中',
      true,
    );
    if (v &&
        _B.isRunning(ref) &&
        _B.lastWhoamiDate != _B.todayStr() &&
        !_B.whoamiRunning) {
      _dailyWhoamiTried = _B.todayStr();
      unawaited(runWhoAmINow(silent: true));
    }
  }

  Future<void> selectHybridMode(List<int> allIds) async {
    if (allIds.isNotEmpty &&
        allIds.every((id) => _B.disabledSubIds.contains(id))) {
      _B.disabledSubIds.clear();
    }
    _B.mergeAllSubs = true;
    if (allIds.isNotEmpty) {
      final cur = _B.currentSubId(ref);
      final keepCur =
          cur != null &&
          allIds.contains(cur) &&
          !_B.disabledSubIds.contains(cur);
      final target = keepCur
          ? cur
          : allIds.firstWhere(
              (id) => !_B.disabledSubIds.contains(id),
              orElse: () => allIds.first,
            );
      _B.disabledSubIds.remove(target);
      if (!keepCur) {
        _B.setCurrentSubId(ref, target);
      }
    }
    _emit();
    await _B.syncProfileNodesFromDisk(ref, force: true);
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _ec.clear();
    await _rcGs();
    _log(LogCat.core, '已单选启用「混用订阅」模式', '仅合并混用池内已勾选订阅的节点，单独订阅已自动取消单选', true);
  }

  Future<void> selectSingleSub(int subId) async {
    _B.mergeAllSubs = false;
    _B.setCurrentSubId(ref, subId);
    _emit();
    await _B.syncProfileNodesFromDisk(ref, force: true);
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _ec.clear();
    await _rcGs();
    _log(LogCat.core, '已单选启用单个订阅', '仅加载当前单选订阅内的节点，不混入其他订阅', true);
  }

  Future<bool> togSubPoolMember(int subId, List<int> allIds) async {
    if (_B.disabledSubIds.contains(subId)) {
      _B.disabledSubIds.remove(subId);
    } else {
      final activeCnt = allIds
          .where((id) => !_B.disabledSubIds.contains(id))
          .length;
      if (activeCnt <= 1) return false;
      _B.disabledSubIds.add(subId);
    }
    if (_B.mergeAllSubs && allIds.isNotEmpty) {
      final cur = _B.currentSubId(ref);
      if (cur == null ||
          !allIds.contains(cur) ||
          _B.disabledSubIds.contains(cur)) {
        final firstEn = allIds.firstWhere(
          (id) => !_B.disabledSubIds.contains(id),
          orElse: () => allIds.first,
        );
        _B.setCurrentSubId(ref, firstEn);
      }
    }
    _emit();
    if (_B.mergeAllSubs) {
      await _B.syncProfileNodesFromDisk(ref, force: true);
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
      _ec.clear();
      await _rcGs();
    } else {
      await _B.savePrefs();
    }
    return true;
  }

  Future<void> checkAllSubsInPool() async {
    if (_B.disabledSubIds.isEmpty) return;
    _B.disabledSubIds.clear();
    _emit();
    if (_B.mergeAllSubs) {
      await _B.syncProfileNodesFromDisk(ref, force: true);
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
      _ec.clear();
      await _rcGs();
    } else {
      await _B.savePrefs();
    }
  }

  Future<void> setMergeAllSubs(bool v) async {
    if (v) {
      await selectHybridMode(<int>[for (final s in _B.knownSubs) s.$1]);
    } else {
      final firstId = _B.knownSubs.isNotEmpty ? _B.knownSubs.first.$1 : 0;
      await selectSingleSub(firstId);
    }
  }

  Future<void> togSubInMerge(int subId, List<int> allIds) async {
    await togSubPoolMember(subId, allIds);
  }

  Future<void> refreshAllSubsNow() async {
    _log(LogCat.core, '🔄 正在后台同步刷新全部订阅地址...', '刷新完成后将自动合并最新节点', true);
    final n = await _B.refreshAllSubscriptions(ref);
    _ec.clear();
    await _rcGs();
    _log(
      LogCat.core,
      '✅ 已刷新并合并 $n 个远程订阅地址',
      '当前合并池共 ${_B.cfgProxyNodes.length} 个可用候选节点',
      true,
    );
  }

  List<CatalogApp> _catApps = const <CatalogApp>[];
  Future<void> refreshCatalogApps() async {
    final res = await _B.scanAllInstalledApps(ref);
    final seenIds = <String>{for (final x in res) x.id};
    final merged = <CatalogApp>[...res];
    for (final p in _procsL) {
      if (p.rawExe.isNotEmpty) {
        final k = 'exe:${p.rawExe.toLowerCase()}';
        if (seenIds.add(k))
          merged.add((
            id: k,
            label: p.name,
            ident: p.rawExe,
            pkg: p.pkg,
            exe: p.rawExe,
            path: p.path,
            dir: '',
            isMobile: false,
            system: false,
          ));
      }
    }
    _catApps = merged;
    if (Platform.isAndroid) {
      _apps = await _B.loadApps(ref);
    }
    _emit();
  }

  Future<void> addCountryExtraRoute(String subjectRc, String extraRc) async {
    if (subjectRc.isEmpty || extraRc.isEmpty || subjectRc == extraRc) return;
    final cur = List<String>.from(
      _B.countryExtraRoutes[subjectRc] ?? const <String>[],
    );
    if (!cur.contains(extraRc)) {
      cur.add(extraRc);
      _B.countryExtraRoutes[subjectRc] = cur;
      _emit();
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    }
  }

  Future<void> removeCountryExtraRoute(String subjectRc, String extraRc) async {
    final cur = List<String>.from(
      _B.countryExtraRoutes[subjectRc] ?? const <String>[],
    );
    if (cur.remove(extraRc)) {
      if (cur.isEmpty) {
        _B.countryExtraRoutes.remove(subjectRc);
      } else {
        _B.countryExtraRoutes[subjectRc] = cur;
      }
      _emit();
      await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    }
  }

  Future<void> moveCountryExtraRoute(
    String subjectRc,
    int index,
    int delta,
  ) async {
    final cur = List<String>.from(
      _B.countryExtraRoutes[subjectRc] ?? const <String>[],
    );
    final nxt = index + delta;
    if (index < 0 || index >= cur.length || nxt < 0 || nxt >= cur.length)
      return;
    final tmp = cur[index];
    cur[index] = cur[nxt];
    cur[nxt] = tmp;
    _B.countryExtraRoutes[subjectRc] = cur;
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
  }

  Future<void> toggleCountryRouteStrategy(String subjectRc) async {
    final cur = _B.countryRouteMode[subjectRc] ?? 'failover';
    _B.countryRouteMode[subjectRc] = cur == 'lowest' ? 'failover' : 'lowest';
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
  }

  Future<void> removeCountryWhitelistEntry(String ruleId) async {
    final target = _B.appRules.where((w) => w.id == ruleId).firstOrNull;
    if (target == null) return;
    final rest = _B.appRules.where((w) => w.id != ruleId).toList();
    _B.companions = _B.companions
        .where((c) => !(c.ownerKind == 'app' && c.ownerId == ruleId))
        .toList();
    await _B.saveAppRules(ref, rest, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchAppEntry(target, c.proc, c.procPath)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _emit();
    unawaited(_tf());
  }

  Future<void> setAppRuleExit(String ruleId, String exitCode) async {
    final target = _B.appRules.where((w) => w.id == ruleId).firstOrNull;
    if (target == null || target.exit == exitCode) return;
    final next = <AppRuleEntry>[
      for (final w in _B.appRules)
        w.id == ruleId
            ? (
                id: w.id,
                label: w.label,
                exe: w.exe,
                dir: w.dir,
                pkg: w.pkg,
                exit: exitCode,
              )
            : w,
    ];
    await _B.saveAppRules(ref, next, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      final want = _B.wlExitTargetOf(exitCode);
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchAppEntry(target, c.proc, c.procPath) &&
            !c.chains.contains(want)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _emit();
    unawaited(_tf());
  }

  void syncAppsState() => _emit();

  Future<void> applyBatchToCountry(
    String targetRc,
    Set<String> selectedIds,
    List<CatalogApp> pool,
  ) async {
    if (targetRc.isEmpty) return;
    final byId = <String, CatalogApp>{for (final a in pool) a.id: a};
    var nextRules = List<AppRuleEntry>.from(_B.appRules);
    var nextVendors = List<VendorSpec>.from(_B.vendors);
    bool sameApp(
      CatalogApp a, {
      required String rPkg,
      required String rExe,
      required String rDir,
    }) {
      return _smTg(
        itemPkg: rPkg,
        itemExe: rExe,
        itemDir: rDir,
        cp: a.pkg,
        ce: a.exe,
        dir: a.dir,
      );
    }

    nextRules = nextRules.where((w) {
      if (w.exit != targetRc) return true;
      for (final a in pool) {
        if (sameApp(a, rPkg: w.pkg, rExe: w.exe, rDir: w.dir)) {
          return selectedIds.contains(a.id);
        }
      }
      return true;
    }).toList();
    for (final aid in selectedIds) {
      final a = byId[aid];
      if (a == null) continue;
      nextVendors = <VendorSpec>[
        for (final v in nextVendors)
          () {
            final filtered = v.customApps
                .where(
                  (ca) => !sameApp(a, rPkg: ca.pkg, rExe: ca.exe, rDir: ca.dir),
                )
                .toList();
            return filtered.length == v.customApps.length
                ? v
                : _copyV(v, customApps: filtered);
          }(),
      ];
      nextRules = nextRules
          .where((w) => !sameApp(a, rPkg: w.pkg, rExe: w.exe, rDir: w.dir))
          .toList();
      final rid = a.pkg.isNotEmpty
          ? 'pkg:${a.pkg.toLowerCase()}'
          : (a.dir.toLowerCase().endsWith('.app')
                ? 'dir:${a.dir.toLowerCase()}'
                : 'exe:${a.exe.toLowerCase()}');
      nextRules.insert(0, (
        id: rid,
        label: a.label,
        exe: a.exe,
        dir: a.dir,
        pkg: a.pkg,
        exit: targetRc,
      ));
    }
    _B.vendors = nextVendors;
    _B.autoCompanion = true;
    await _B.saveAppRules(ref, nextRules, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      final want = _B.wlExitTargetOf(targetRc);
      for (final c in await _B.fetchConns(ref)) {
        for (final aid in selectedIds) {
          final a = byId[aid];
          if (a != null &&
              _B.matchSpecFields(
                rulePkg: a.pkg,
                ruleExe: a.exe,
                ruleDir: a.dir,
                proc: c.proc,
                path: c.procPath,
              ) &&
              !c.chains.contains(want)) {
            await _B.closeConn(ref, c.id);
          }
        }
      }
    }
    if (!Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    _emit();
    unawaited(_tf());
  }

  Future<void> applyBatchToVendor(
    String vendorId,
    Set<String> selectedIds,
    List<CatalogApp> pool,
  ) async {
    final targetV = _B.vendors.where((v) => v.id == vendorId).firstOrNull;
    if (targetV == null) return;
    final byId = <String, CatalogApp>{for (final a in pool) a.id: a};
    var nextRules = List<AppRuleEntry>.from(_B.appRules);
    bool sameApp(
      CatalogApp a, {
      required String rPkg,
      required String rExe,
      required String rDir,
    }) {
      return _smTg(
        itemPkg: rPkg,
        itemExe: rExe,
        itemDir: rDir,
        cp: a.pkg,
        ce: a.exe,
        dir: a.dir,
      );
    }

    for (final aid in selectedIds) {
      final a = byId[aid];
      if (a == null) continue;
      nextRules = nextRules
          .where((w) => !sameApp(a, rPkg: w.pkg, rExe: w.exe, rDir: w.dir))
          .toList();
    }
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        () {
          if (v.id != vendorId) {
            final rest = v.customApps.where((ca) {
              for (final aid in selectedIds) {
                final a = byId[aid];
                if (a != null &&
                    sameApp(a, rPkg: ca.pkg, rExe: ca.exe, rDir: ca.dir))
                  return false;
              }
              return true;
            }).toList();
            return rest.length == v.customApps.length
                ? v
                : _copyV(v, customApps: rest);
          }
          final kept = v.customApps.where((ca) {
            for (final a in pool) {
              if (sameApp(a, rPkg: ca.pkg, rExe: ca.exe, rDir: ca.dir)) {
                return selectedIds.contains(a.id);
              }
            }
            return true;
          }).toList();
          for (final aid in selectedIds) {
            final a = byId[aid];
            if (a == null) continue;
            final builtinHit = _B.matchVendorProcess(a.exe, a.path, a.pkg);
            if (builtinHit != null && builtinHit.id == vendorId) continue;
            if (kept.any(
              (ca) => sameApp(a, rPkg: ca.pkg, rExe: ca.exe, rDir: ca.dir),
            ))
              continue;
            final cid = a.pkg.isNotEmpty
                ? 'pkg:${a.pkg.toLowerCase()}'
                : (a.dir.toLowerCase().endsWith('.app')
                      ? 'dir:${a.dir.toLowerCase()}'
                      : 'exe:${a.exe.toLowerCase()}');
            kept.insert(0, (
              id: cid,
              label: a.label,
              exe: a.exe,
              dir: a.dir,
              pkg: a.pkg,
            ));
          }
          return _copyV(v, en: true, customApps: kept);
        }(),
    ];
    _B.autoCompanion = true;
    await _B.saveAppRules(ref, nextRules, onStatusChanged: _emit);
    if (!Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    _emit();
    unawaited(_tf());
  }

  Ref get gRef => ref;
  Ref? get safeRef => _disposed ? null : ref;
  Future<void> setCountrySubPref(String rc, int subId) async {
    final code = rc.trim().toUpperCase();
    if (code.isEmpty) return;
    if (subId <= 0) {
      _B.countrySubPref.remove(code);
    } else {
      _B.countrySubPref[code] = subId;
    }
    _B.stkNs.remove(code);
    _foOv.remove(code);
    _tpGen++;
    _cl.clear();
    _emit();
    await _B.syncProfileNodesFromDisk(ref, force: true);
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    await _rcGs();
    if (_B.isRunning(ref)) {
      try {
        final rGrp = _B.regGroup(code);
        final wGrp = _B.wlCountryGroup(code);
        for (final c in await _B.fetchConns(ref)) {
          if (c.chains.contains(rGrp) ||
              c.chains.contains(wGrp) ||
              (!_B.fbDir &&
                  code == _B.regCode &&
                  c.chains.contains(_B.hubGroup))) {
            await _B.closeConn(ref, c.id);
          }
        }
      } catch (_) {}
      unawaited(_tp(false));
    }
  }

  Future<void> reloadAfterRestore() async {
    _rsHl();
    _foOv.clear();
    _foCd.clear();
    _tpGen++;
    _ec.clear();
    _er.clear();
    await _rcGs();
    unawaited(refreshCatalogApps());
    _emit();
  }

  Future<void> syncAndApplyNow({bool force = true}) async {
    await _B.refreshAllSubDiskStats(ref, force: force);
    await _B.syncProfileNodesFromDisk(
      ref,
      force: force,
      forceDiskReload: force,
    );
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _ec.clear();
    await _rcGs();
  }

  Future<void> togRun(bool currentlyRunning) =>
      _B.setRunning(ref, !currentlyRunning);
  Future<void> setUi(bool simple) async {
    ref.read(simpleModeProvider.notifier).setMode(simple);
    await _B.switchUiMode(ref, simple, onStatusChanged: _emit);
    _log(
      LogCat.core,
      simple ? '已进入 ${_B.brandName} 主界面' : '已通过图标 5 连击进入旧版兼容界面',
      simple ? '主进程与伴生进程树整包分流已就绪' : '原版 selectedMap 与订阅分流规则已接手',
      true,
    );
    if (simple) {
      await _rcGs();
    }
  }

  Future<void> setFbDir(bool direct) =>
      setFbMode(direct ? FallbackMode.direct : FallbackMode.proxy);

  Future<void> cycleFbMode() => setFbMode(_B.nextFallbackMode(_B.fallbackMode));

  Future<void> setFbMode(FallbackMode mode) async {
    final leavingPassthrough =
        mode != FallbackMode.direct &&
        _B.splitTunnel.enabled &&
        (Platform.isAndroid
            ? _B.splitTunnel.androidAppMode !=
                  SplitTunnelAndroidAppMode.excludeDirect
            : _B.splitTunnel.usesDesktopPortOnly);
    if (_B.fallbackMode == mode && !leavingPassthrough) return;
    _B.fallbackMode = mode;
    if (leavingPassthrough) {
      _B.splitTunnel = _B.splitTunnel.copyWith(enabled: false);
      _B.splitTunnelRev++;
      _B.syncSplitTunnelToProviders(ref, onDisableTransition: true);
    }
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    if (mode != FallbackMode.proxy && _B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (!c.chains.contains('DIRECT') &&
            c.chains.contains(_B.hubGroup) &&
            _B.findAppRule(c.proc, c.procPath) == null &&
            _B.findEnabledBrowserEnv(c.proc, c.procPath) == null &&
            _B.findActiveCompanionRule(c.proc, c.procPath) == null &&
            _B.matchV(c.proc, c.procPath, c.host) == null) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    final (title, detail) = switch (mode) {
      FallbackMode.direct => (
        '默认出口已切为「全局直连 (仅代理规则列表)」',
        '已收起基准国家选择；仅白名单中的浏览器、AI 项目与指定软件走代理，其余走物理直连',
      ),
      FallbackMode.overseas => (
        '默认出口已切为「海外代理 (非中国大陆走 ${_cRl()})」',
        '中国大陆与局域网直连，非中国大陆请求自动走 ${_cRl()} 主干出口',
      ),
      FallbackMode.proxy => (
        '默认出口已切为「代理分流 (未命中走 ${_cRl()})」',
        '已恢复 ${_cRl()} 粘滞主干出口兜底',
      ),
    };
    _log(LogCat.core, title, detail, true);
    await _rcGs();
  }

  Future<void> applySplitTunnel(
    SplitTunnelConfig next, {
    bool onEnableTransition = false,
    bool onDisableTransition = false,
  }) async {
    final strictPassthrough =
        next.enabled &&
        (Platform.isAndroid
            ? next.androidAppMode != SplitTunnelAndroidAppMode.excludeDirect
            : next.usesDesktopPortOnly);
    if (strictPassthrough && _B.fallbackMode != FallbackMode.direct) {
      _B.fallbackMode = FallbackMode.direct;
    }
    _emit();
    await _B.applySplitTunnelConfig(
      ref,
      next,
      onEnableTransition: onEnableTransition,
      onDisableTransition: onDisableTransition,
      onStatusChanged: _emit,
    );
    if (strictPassthrough && _B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (!c.chains.contains('DIRECT') &&
            _B.findAppRule(c.proc, c.procPath) == null &&
            _B.findEnabledBrowserEnv(c.proc, c.procPath) == null &&
            _B.findActiveCompanionRule(c.proc, c.procPath) == null &&
            _B.matchV(c.proc, c.procPath, c.host) == null) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _emit();
    await _rcGs();
  }

  void setSysProxy(bool v) {
    if (v && !Platform.isAndroid && _B.splitTunnel.usesDesktopPortOnly) {
      _B.setSystemProxy(ref, false);
      _B.showBannerMsg('内网穿透模式下已锁定关闭系统代理（仅放行白名单隔离通道）', kind: 'warn');
      return;
    }
    _B.setSystemProxy(ref, v);
    _log(LogCat.core, v ? '已开启系统代理接管' : '已关闭系统代理接管', '与原版系统代理开关实时同步');
  }

  void setTun(bool v) {
    if (v && !Platform.isAndroid && _B.splitTunnel.usesDesktopPortOnly) {
      _B.setTunEnabled(ref, false);
      _B.showBannerMsg('内网穿透模式下已锁定关闭 TUN 网卡，以免与公司 iOA / 内网冲突', kind: 'warn');
      return;
    }
    _B.setTunEnabled(ref, v);
    _log(
      LogCat.core,
      v ? '已开启 TUN 虚拟网卡全进程接管' : '已关闭 TUN 虚拟网卡接管',
      '推荐开启以完整捕获 Harness 伴生子进程与浏览器 QUIC/UDP 流量',
    );
  }

  void togDrw(String key) {
    _B.drawers[key] = !(_B.drawers[key] ?? true);
    _emit();
    unawaited(_B.savePrefs());
  }

  void setAllDrw(bool open) {
    _B.drawers = <String, bool>{
      'vendors': open,
      'browsers': open,
      'apps': open,
      'apps_px': open,
      'apps_fb': open,
      'logs': open,
    };
    _emit();
    unawaited(_B.savePrefs());
  }

  void togIpP() {
    _B.ipOpen = !_B.ipOpen;
    _emit();
    unawaited(_B.savePrefs());
  }

  void togVExp(String id) {
    if (!_B.expV.remove(id)) _B.expV.add(id);
    _emit();
    unawaited(_B.savePrefs());
  }

  void togAExp(String key) {
    if (!_B.expA.remove(key)) _B.expA.add(key);
    _emit();
    unawaited(_B.savePrefs());
  }

  Future<void> rstLay() async {
    _B.drawers = <String, bool>{
      'vendors': true,
      'browsers': true,
      'apps': true,
      'apps_px': true,
      'apps_fb': true,
      'logs': false,
    };
    _B.ipOpen = false;
    _B.expV.clear();
    _B.expA.clear();
    _emit();
    await _B.savePrefs();
  }

  Future<int> _swBrw(BrowserEnvSpec b, {String? wantGroup}) async {
    if (!_B.isRunning(ref)) return 0;
    var closed = 0;
    for (final c in await _B.fetchConns(ref)) {
      final hitB = _B.matchBrowserEnv(b, c.proc, c.procPath);
      final hitComp = _B.findActiveCompanionRule(c.proc, c.procPath);
      final isCompOfB =
          hitComp != null &&
          hitComp.ownerKind == 'browser' &&
          hitComp.ownerId == b.id;
      if (hitB || isCompOfB) {
        if (wantGroup == null || !c.chains.contains(wantGroup)) {
          await _B.closeConn(ref, c.id);
          closed++;
        }
      }
    }
    return closed;
  }

  Future<void> togBrowserEnv(String id) async {
    BrowserEnvSpec? chg;
    _B.browserEnvs = <BrowserEnvSpec>[
      for (final b in _B.browserEnvs)
        if (b.id == id) (chg = _copyB(b, en: !b.enabled)) else b,
    ];
    final picked = chg;
    if (picked == null) return;
    if (!picked.enabled) {
      _pr.remove('brw:${picked.id}');
    }
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final closed = await _swBrw(
      picked,
      wantGroup: picked.enabled ? _B.browserUnifiedExit(picked) : null,
    );
    _log(
      LogCat.core,
      picked.enabled
          ? '已开启专享浏览器代理: ${picked.name} → ${_B.regLblOf(picked.exit)}'
          : '已关闭专享浏览器代理: ${picked.name}',
      picked.enabled
          ? '该浏览器及伴生内核全部流量将 100% 锁定走 ${_B.regLblOf(picked.exit)} · 已迁移 $closed 条连接'
          : '已恢复普通浏览器模式 · 已重连 $closed 条连接',
      true,
    );
    if (picked.enabled && !Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    unawaited(_tf());
  }

  Future<void> setBrowserEnvExit(String id, String exitCode) async {
    BrowserEnvSpec? chg;
    _B.browserEnvs = <BrowserEnvSpec>[
      for (final b in _B.browserEnvs)
        if (b.id == id) (chg = _copyB(b, en: true, exitCode: exitCode)) else b,
    ];
    final picked = chg;
    if (picked == null) return;
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final closed = await _swBrw(
      picked,
      wantGroup: _B.browserUnifiedExit(picked),
    );
    _log(
      LogCat.core,
      '${picked.name} 专享环境设为 ${_B.regLblOf(exitCode)}',
      '全浏览器与伴生子进程流量已统一锁定至 ${_B.regLblOf(exitCode)} · 已迁移 $closed 条连接',
      true,
    );
    if (!Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    unawaited(_tf());
  }

  Future<void> addCustomBrowserEnv(String rawInput, String exitCode) async {
    final v = rawInput.trim().replaceAll('"', '');
    if (v.isEmpty) return;
    final id = 'cb_${DateTime.now().millisecondsSinceEpoch}';
    BrowserEnvSpec added;
    if (Platform.isAndroid &&
        v.contains('.') &&
        !v.contains('/') &&
        !v.contains('\\') &&
        !v.toLowerCase().endsWith('.exe')) {
      added = (
        id: id,
        badge: 'Cu',
        colVal: 0xFF2563EB,
        name: v,
        hint: '自定义专享浏览器包名: $v',
        enabled: true,
        exit: exitCode,
        custom: true,
        procs: const <String>[],
        procRx: const <String>[],
        pkgs: <String>[v],
        pathRx: const <String>[],
        customDir: '',
      );
    } else {
      final norm = v.replaceAll('/', '\\');
      if (norm.contains('\\') && !norm.toLowerCase().endsWith('.exe')) {
        final folder = norm.replaceAll(RegExp(r'[\\*]+$'), '');
        final shortName = folder.split('\\').last;
        added = (
          id: id,
          badge: 'Cu',
          colVal: 0xFF2563EB,
          name: '$shortName (便携/多开目录)',
          hint: '目录整包锁定: $folder',
          enabled: true,
          exit: exitCode,
          custom: true,
          procs: const <String>[],
          procRx: const <String>[],
          pkgs: const <String>[],
          pathRx: const <String>[],
          customDir: folder,
        );
      } else {
        final exeName = norm.contains('\\')
            ? norm.split('\\').last
            : (norm.contains('.') ? norm : '$norm.exe');
        final dir = norm.contains('\\') ? _B.safeDir(norm) : '';
        added = (
          id: id,
          badge: 'Cu',
          colVal: 0xFF2563EB,
          name: exeName,
          hint: dir.isNotEmpty ? '浏览器进程 $exeName ($dir)' : '自定义浏览器进程: $exeName',
          enabled: true,
          exit: exitCode,
          custom: true,
          procs: <String>[exeName],
          procRx: const <String>[],
          pkgs: const <String>[],
          pathRx: const <String>[],
          customDir: dir,
        );
      }
    }
    _B.browserEnvs = <BrowserEnvSpec>[..._B.browserEnvs, added];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final closed = await _swBrw(added, wantGroup: _B.browserUnifiedExit(added));
    _log(
      LogCat.core,
      '已添加专享浏览器环境: ${added.name} → ${_B.regLblOf(exitCode)}',
      '已持久化保存并立即接管 $closed 条连接',
      true,
    );
    unawaited(_tf());
  }

  Future<void> rmCustomBrowserEnv(String id) async {
    final rem = _B.browserEnvs.where((b) => b.id == id).firstOrNull;
    if (rem == null || !rem.custom) return;
    _B.browserEnvs = _B.browserEnvs.where((b) => b.id != id).toList();
    _B.companions = _B.companions
        .where((c) => !(c.ownerKind == 'browser' && c.ownerId == id))
        .toList();
    _pr.remove('brw:$id');
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    await _swBrw(rem);
    _log(LogCat.core, '已移除自定义浏览器环境: ${rem.name}', '已恢复默认分流', true);
    unawaited(_tf());
  }

  Future<void> enableBrowserForFallbackProc({
    required String label,
    required String exitCode,
    String exe = '',
    String path = '',
    String pkg = '',
  }) async {
    final slot = _B.findCandidateBrowserSlot(exe, path, pkg);
    if (slot != null) {
      await setBrowserEnvExit(slot.id, exitCode);
      return;
    }
    final raw = path.trim().isNotEmpty
        ? path.trim()
        : (pkg.trim().isNotEmpty ? pkg.trim() : exe.trim());
    if (raw.isNotEmpty) {
      await addCustomBrowserEnv(raw, exitCode);
    }
  }

  Future<void> togVEn(String id) async {
    VendorSpec? chg;
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == id) (chg = _copyV(v, en: !v.enabled)) else v,
    ];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final picked = chg;
    if (picked != null) {
      _log(
        LogCat.core,
        '${picked.name}: ${picked.enabled ? "已开启代理配置" : "已关闭独立代理"}',
        picked.enabled
            ? '旗下主进程、已投送应用及伴生白名单统一走 ${_B.regLblOf(picked.defEx)}'
            : '旗下主进程与伴生白名单已暂停独立代理',
        true,
      );
      if (picked.enabled && !Platform.isAndroid) {
        unawaited(scanProcessTreeNow(silentIfNoNew: true));
      }
    }
  }

  Future<void> setVEx(String id, String exitCode) async {
    if (id.startsWith('custom_')) {
      _B.custActiveEx[id] = exitCode;
      if (_B.custBakEx[id] == exitCode) {
        _B.custBakEx[id] = '';
      }
    }
    VendorSpec? chg;
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == id)
          (chg = _copyV(
            v,
            en: true,
            defExit: exitCode,
            subs: <SublaneSpec>[
              for (final sl in v.subs)
                (
                  id: sl.id,
                  name: sl.name,
                  domains: sl.domains,
                  exit: (sl.exit == 'DIRECT' || exitCode == 'FOLLOW')
                      ? sl.exit
                      : exitCode,
                ),
            ],
          ))
        else
          v,
    ];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final picked = chg;
    if (picked != null && _B.isRunning(ref)) {
      final wantGroup = _B.vendorUnifiedExit(picked);
      for (final c in await _B.fetchConns(ref)) {
        final hitV = _B.matchVendorProcess(c.proc, c.procPath);
        final hitC = _B.findActiveCompanionRule(c.proc, c.procPath);
        final isOwned =
            hitV?.id == picked.id ||
            (hitC != null &&
                hitC.ownerKind == 'vendor' &&
                hitC.ownerId == picked.id);
        if (isOwned && !c.chains.contains(wantGroup)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    if (picked != null) {
      final isC = picked.id.startsWith('custom_');
      final bak = _B.custBakEx[picked.id] ?? '';
      _log(
        LogCat.core,
        isC
            ? '${picked.name} 高优国家设为 ${_B.regLblOf(exitCode)}'
            : '${picked.name} 整包出口设为 ${_B.regLblOf(exitCode)}',
        isC && bak.isNotEmpty
            ? '优先走高优 ${_B.regLblOf(exitCode)}；仅当高优全部 IP 失效时自动切换低优 ${_B.regLblOf(bak)}'
            : '该配置下主进程、投送应用与全部伴生进程统一走 ${_B.regLblOf(exitCode)}',
        true,
      );
      if (isC && _B.isRunning(ref)) {
        unawaited(_tp(false));
      }
    }
  }

  Future<void> setSEx(String vendorId, String subId, String exitCode) async {
    var subName = '';
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == vendorId)
          _copyV(
            v,
            en: true,
            subs: <SublaneSpec>[
              for (final sl in v.subs)
                if (sl.id == subId)
                  () {
                    subName = sl.name;
                    return (
                      id: sl.id,
                      name: sl.name,
                      domains: sl.domains,
                      exit: exitCode,
                    );
                  }()
                else
                  sl,
            ],
          )
        else
          v,
    ];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    if (subName.isNotEmpty) {
      _log(
        LogCat.core,
        '普通浏览器网页子域更新: $subName → ${_B.regLblOf(exitCode)}',
        '仅作用于未开启专享锁定的普通浏览器；已锁定浏览器、主进程及伴生进程仍 100% 整包统一走代理',
        true,
      );
    }
  }

  Future<void> addCDom(String rawDomain, String exitCode) async {
    final dom = rawDomain
        .trim()
        .replaceAll(' ', '')
        .replaceAll(
          RegExp(
            '^[a-z]+:'
            '//',
          ),
          '',
        )
        .split('/')
        .first;
    if (dom.isEmpty) return;
    const targetId = 'collab';
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == targetId)
          _copyV(
            v,
            en: true,
            subs: <SublaneSpec>[
              (
                id: 'cust_${DateTime.now().millisecondsSinceEpoch}',
                name: '自定义 · $dom',
                domains: <String>[dom],
                exit: exitCode,
              ),
              ...v.subs,
            ],
          )
        else
          v,
    ];
    _B.expV.add(targetId);
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _log(LogCat.core, '已新增自定义域名分流: $dom', '出口: ${_B.regLblOf(exitCode)}', true);
  }

  Future<void> clrHIps(String vendorId) async {
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == vendorId)
          _copyV(v, healed: const <String>[], learnedDirs: const <String>[])
        else
          v,
    ];
    _rsHl();
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
  }

  void _rsHl() {
    _hlSn
      ..clear()
      ..addAll(<String>[for (final v in _B.vendors) ...v.hIps]);
  }

  Future<void> ldApps() async {
    if (!Platform.isAndroid) return;
    _apps = await _B.loadApps(ref);
    _emit();
  }

  bool _smTg({
    required String itemPkg,
    required String itemExe,
    required String itemDir,
    required String cp,
    required String ce,
    required String dir,
  }) {
    if (cp.isNotEmpty && itemPkg.toLowerCase() == cp.toLowerCase()) return true;
    if (ce.isNotEmpty && itemExe.toLowerCase() == ce.toLowerCase()) return true;
    if (dir.isNotEmpty && itemDir.toLowerCase() == dir.toLowerCase()) {
      return true;
    }
    return false;
  }

  Future<void> dispatchToVendor({
    required String vendorId,
    required String label,
    String exe = '',
    String path = '',
    String pkg = '',
  }) async {
    final dir = path.isNotEmpty ? _B.safeDir(path) : '';
    final ce = exe.trim();
    final cp = pkg.trim();
    if (ce.isEmpty && cp.isEmpty && dir.isEmpty) return;
    final dirRt = cp.isEmpty && dir.isNotEmpty && _B.isSharedCliRuntime(ce);
    final saveExe = dirRt ? '' : ce;
    final clnLbl = dirRt
        ? '${dir.split(RegExp(r'[/\\]')).last} ($ce)'
        : (label.trim().isNotEmpty
              ? label.trim()
              : (cp.isNotEmpty ? cp : (ce.isNotEmpty ? ce : dir)));
    final id = cp.isNotEmpty
        ? 'pkg:${cp.toLowerCase()}'
        : (saveExe.isNotEmpty
              ? 'exe:${saveExe.toLowerCase()}'
              : 'dir:${dir.toLowerCase()}');
    final newItem = (id: id, label: clnLbl, exe: saveExe, dir: dir, pkg: cp);
    _B.appRules = _B.appRules
        .where(
          (w) => !_smTg(
            itemPkg: w.pkg,
            itemExe: w.exe,
            itemDir: w.dir,
            cp: cp,
            ce: saveExe.isNotEmpty ? saveExe : ce,
            dir: dir,
          ),
        )
        .toList();
    VendorSpec? targetV;
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        () {
          final rest = v.customApps
              .where(
                (a) =>
                    a.id != id &&
                    !_smTg(
                      itemPkg: a.pkg,
                      itemExe: a.exe,
                      itemDir: a.dir,
                      cp: cp,
                      ce: saveExe,
                      dir: dir,
                    ),
              )
              .toList();
          if (v.id == vendorId) {
            final updated = _copyV(
              v,
              en: true,
              customApps: <VendorAppItem>[newItem, ...rest],
            );
            targetV = updated;
            return updated;
          }
          return rest.length == v.customApps.length
              ? v
              : _copyV(v, customApps: rest);
        }(),
    ];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    final picked = targetV;
    var closed = 0;
    if (picked != null && _B.isRunning(ref)) {
      final wantGroup = _B.vendorUnifiedExit(picked);
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchVendorAppItem(newItem, c.proc, c.procPath) &&
            !c.chains.contains(wantGroup)) {
          await _B.closeConn(ref, c.id);
          closed++;
        }
      }
    }
    if (picked != null) {
      _log(
        LogCat.core,
        '已投送至「${picked.name}」: $clnLbl',
        '已作为主进程写入厂商配置（统一走 ${_B.regLblOf(picked.defEx)}，其拉起的伴生子进程也将自动纳管）· 已迁移 $closed 条连接',
        true,
      );
    }
    if (!Platform.isAndroid) {
      unawaited(scanProcessTreeNow(silentIfNoNew: true));
    }
    unawaited(_tf());
  }

  Future<void> rmVendorCustomApp(String vendorId, String itemId) async {
    var rmLbl = '';
    var vName = '';
    VendorAppItem? rmIt;
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == vendorId)
          () {
            vName = v.name;
            final hit = v.customApps.where((a) => a.id == itemId).firstOrNull;
            if (hit != null) {
              rmIt = hit;
              rmLbl = hit.label;
            }
            return _copyV(
              v,
              customApps: v.customApps.where((a) => a.id != itemId).toList(),
            );
          }()
        else
          v,
    ];
    final rem = rmIt;
    if (rem == null) return;
    _pr.remove(itemId);
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        if (_B.matchVendorAppItem(rem, c.proc, c.procPath)) {
          await _B.closeConn(ref, c.id);
        }
      }
    }
    _log(LogCat.core, '已从「$vName」移回兜底: $rmLbl', '已同步更新代理配置记录并断开旧代理连接', true);
    unawaited(_tf());
  }

  Future<void> setVBakEx(String id, String bakCode) async {
    if (!id.startsWith('custom_')) return;
    final v = _B.vendors.where((x) => x.id == id).firstOrNull;
    if (v == null) return;
    final cln = (bakCode == 'NONE' || bakCode == v.defEx) ? '' : bakCode.trim();
    _B.custBakEx[id] = cln;
    if (cln.isEmpty) {
      _B.custActiveEx[id] = v.defEx;
    }
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _log(
      LogCat.core,
      cln.isEmpty
          ? '已关闭「${v.name}」低优备选国家'
          : '「${v.name}」低优备选国家设为 ${_B.regLblOf(cln)}',
      cln.isEmpty
          ? '仅使用高优出口 ${_B.regLblOf(v.defEx)}'
          : '高优 ${_B.regLblOf(v.defEx)} 全部 IP 失效时自动切至 ${_B.regLblOf(cln)}，每次切换优先探测高优',
      true,
    );
    if (_B.isRunning(ref)) {
      unawaited(_tp(false));
    }
  }

  Future<String> createCustomGroup({
    required String name,
    String badge = '',
    required String exitCode,
    String bakExitCode = '',
  }) async {
    final cln = name.trim().isEmpty
        ? '自定义分组 ${_B.vendors.where((v) => v.id.startsWith("custom_")).length + 1}'
        : name.trim();
    final bgRaw = badge.trim().isEmpty
        ? String.fromCharCodes(cln.runes.take(1))
        : badge.trim();
    final bg = String.fromCharCodes(bgRaw.runes.take(2));
    const pal = <int>[
      0xFFD97706,
      0xFF4F46E5,
      0xFF0D9488,
      0xFFDB2777,
      0xFF0284C7,
      0xFF059669,
    ];
    final col = pal[_B.vendors.length % pal.length];
    final id = 'custom_grp_${DateTime.now().millisecondsSinceEpoch}';
    final clnBak = (bakExitCode == 'NONE' || bakExitCode == exitCode)
        ? ''
        : bakExitCode.trim();
    _B.custBakEx[id] = clnBak;
    _B.custActiveEx[id] = exitCode;
    final created = (
      id: id,
      badge: bg,
      colVal: col,
      name: cln,
      enabled: true,
      defEx: exitCode,
      procs: const <String>[],
      procRx: const <String>[],
      pkgs: const <String>[],
      pathRx: const <String>[],
      learnedDirs: const <String>[],
      customApps: const <VendorAppItem>[],
      cidrs: const <String>[],
      hIps: const <String>[],
      subs: const <SublaneSpec>[],
    );
    final custs = _B.vendors.where((v) => v.id.startsWith('custom_')).toList();
    final rest = _B.vendors.where((v) => !v.id.startsWith('custom_')).toList();
    _B.vendors = <VendorSpec>[...custs, created, ...rest];
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    _log(
      LogCat.core,
      '已新建自定义分组「$cln」',
      '高优: ${_B.regLblOf(exitCode)}${clnBak.isNotEmpty ? " · 低优备选: ${_B.regLblOf(clnBak)}" : ""} · 已持久化保存',
      true,
    );
    if (_B.isRunning(ref) && clnBak.isNotEmpty) {
      unawaited(_tp(false));
    }
    return id;
  }

  Future<void> renameCustomGroup(String id, String newName) async {
    final cln = newName.trim();
    if (cln.isEmpty || !id.startsWith('custom_')) return;
    final bg = String.fromCharCodes(cln.runes.take(1));
    _B.vendors = <VendorSpec>[
      for (final v in _B.vendors)
        if (v.id == id)
          _copyV(v, name: cln, badge: v.id == 'custom_default' ? v.badge : bg)
        else
          v,
    ];
    _emit();
    await _B.savePrefs();
    _log(LogCat.core, '自定义分组已重命名为「$cln」', '配置记录已更新保存', true);
  }

  Future<void> deleteCustomGroup(String id) async {
    if (!id.startsWith('custom_grp_')) return;
    final target = _B.vendors.where((v) => v.id == id).firstOrNull;
    if (target == null) return;
    for (final ca in target.customApps) {
      _pr.remove(ca.id);
    }
    _B.custBakEx.remove(id);
    _B.custActiveEx.remove(id);
    _B.companions = _B.companions
        .where((c) => !(c.ownerKind == 'vendor' && c.ownerId == id))
        .toList();
    _B.expV.remove(id);
    _B.vendors = _B.vendors.where((v) => v.id != id).toList();
    _rsHl();
    _emit();
    await _B.requestApplyProfile(ref, onStatusChanged: _emit);
    if (_B.isRunning(ref)) {
      for (final c in await _B.fetchConns(ref)) {
        for (final ca in target.customApps) {
          if (_B.matchVendorAppItem(ca, c.proc, c.procPath)) {
            await _B.closeConn(ref, c.id);
          }
        }
      }
    }
    _log(
      LogCat.core,
      '已删除自定义分组「${target.name}」',
      '原分组内软件已移回兜底策略，关联伴生规则已同步清理',
      true,
    );
    unawaited(_tf());
  }

  Future<void> addSoftwareToCategory(String vendorId, String rawInput) async {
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
    if (v.toLowerCase().endsWith('.app')) {
      final stem = v
          .split(RegExp(r'[/\\]'))
          .last
          .replaceAll(RegExp(r'\.app$', caseSensitive: false), '');
      final pth = v.startsWith('/') ? '$v/Contents/MacOS/$stem' : v;
      await dispatchToVendor(
        vendorId: vendorId,
        label: stem,
        exe: stem,
        path: pth,
      );
      return;
    }
    if (v.contains('/') || v.contains('\\')) {
      final last = v.split(RegExp(r'[/\\]')).last;
      if (RegExp(r'\.(exe|bin)$', caseSensitive: false).hasMatch(last) ||
          (!Platform.isWindows && !last.contains('.')) &&
              v.startsWith('/Applications/')) {
        await dispatchToVendor(
          vendorId: vendorId,
          label: last,
          exe: last,
          path: v,
        );
      } else {
        final folder = v.replaceAll(RegExp(r'[/\\*]+$'), '');
        final nm = '${folder.split(RegExp(r"[/\\\\]")).last} (目录)';
        final sep = folder.startsWith('/') ? '/' : '\\';
        await dispatchToVendor(
          vendorId: vendorId,
          label: nm,
          path: '$folder${sep}__dir__.exe',
        );
      }
      return;
    }
    final exe = (!v.contains('.') && Platform.isWindows) ? '$v.exe' : v;
    await dispatchToVendor(vendorId: vendorId, label: exe, exe: exe);
  }
}
