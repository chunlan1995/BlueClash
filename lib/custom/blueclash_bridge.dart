// ignore_for_file: require_trailing_commas, lines_longer_than_80_chars, dead_null_aware_expression, invalid_null_aware_operator, unused_import, unnecessary_import, unawaited_futures, curly_braces_in_flow_control_structures
import 'dart:async';
import 'dart:isolate';
import 'dart:convert';
import 'dart:typed_data';

import 'package:yaml/yaml.dart' as pkg_yaml;

import 'dart:ffi' as ffi;
import 'dart:io';

import 'package:ffi/ffi.dart' as pkg_ffi;
import 'package:blue_clash/common/common.dart';
import 'package:blue_clash/core/core.dart';
import 'package:blue_clash/database/database.dart';
import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/models/models.dart'; // v128_pure_core_bridge
// v129_qr_wake_defaults
import 'package:blue_clash/common/window.dart';
import 'package:blue_clash/plugins/app.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:archive/archive_io.dart';
import 'package:blue_clash/pages/scan.dart';
import 'package:blue_clash/providers/providers.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as pkg_path;
import 'package:blue_clash/widgets/widgets.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import 'blue_skin.dart';
import 'blue_skin_assets.dart';
import 'blue_split_tunnel.dart';

export 'blue_split_tunnel.dart';

enum FallbackMode { proxy, overseas, direct }

final class _WinProcEntry32W extends ffi.Struct {
  @ffi.Uint32()
  external int dwSize;
  @ffi.Uint32()
  external int cntUsage;
  @ffi.Uint32()
  external int th32ProcessID;
  @ffi.IntPtr()
  external int th32DefaultHeapID;
  @ffi.Uint32()
  external int th32ModuleID;
  @ffi.Uint32()
  external int cntThreads;
  @ffi.Uint32()
  external int th32ParentProcessID;
  @ffi.Int32()
  external int pcPriClassBase;
  @ffi.Uint32()
  external int dwFlags;
  @ffi.Array(260)
  external ffi.Array<ffi.Uint16> szExeFile;
}

typedef _SnapNative = ffi.IntPtr Function(ffi.Uint32, ffi.Uint32);
typedef _SnapDart = int Function(int, int);
typedef _ProcIterNative =
    ffi.Int32 Function(ffi.IntPtr, ffi.Pointer<_WinProcEntry32W>);
typedef _ProcIterDart = int Function(int, ffi.Pointer<_WinProcEntry32W>);
typedef _OpenProcNative =
    ffi.IntPtr Function(ffi.Uint32, ffi.Int32, ffi.Uint32);
typedef _OpenProcDart = int Function(int, int, int);
typedef _QueryImgNative =
    ffi.Int32 Function(
      ffi.IntPtr,
      ffi.Uint32,
      ffi.Pointer<ffi.Uint16>,
      ffi.Pointer<ffi.Uint32>,
    );
typedef _QueryImgDart =
    int Function(int, int, ffi.Pointer<ffi.Uint16>, ffi.Pointer<ffi.Uint32>);
typedef _CloseNative = ffi.Int32 Function(ffi.IntPtr);
typedef _CloseDart = int Function(int);
typedef OsProcNode = ({
  int pid,
  int ppid,
  int threads,
  String exe,
  String path,
});
typedef RealtimeTrafficSnap = ({
  int upSpeed,
  int downSpeed,
  int upTotal,
  int downTotal,
  List<int> upHist,
  List<int> downHist,
  int revision,
});

class _DesktopProcScanner {
  static bool _winInitTried = false;
  static _SnapDart? _createSnap;
  static _ProcIterDart? _procFirst;
  static _ProcIterDart? _procNext;
  static _OpenProcDart? _openProc;
  static _QueryImgDart? _queryImg;
  static _CloseDart? _closeH;
  static final Map<int, (int ppid, String exe, String path)> _winPathCache =
      <int, (int ppid, String exe, String path)>{};
  static bool _ensureWin32Loaded() {
    if (_winInitTried) return _createSnap != null;
    _winInitTried = true;
    try {
      final k32 = ffi.DynamicLibrary.open('kernel32.dll');
      _createSnap = k32.lookupFunction<_SnapNative, _SnapDart>(
        'CreateToolhelp32Snapshot',
      );
      _procFirst = k32.lookupFunction<_ProcIterNative, _ProcIterDart>(
        'Process32FirstW',
      );
      _procNext = k32.lookupFunction<_ProcIterNative, _ProcIterDart>(
        'Process32NextW',
      );
      _openProc = k32.lookupFunction<_OpenProcNative, _OpenProcDart>(
        'OpenProcess',
      );
      _queryImg = k32.lookupFunction<_QueryImgNative, _QueryImgDart>(
        'QueryFullProcessImageNameW',
      );
      _closeH = k32.lookupFunction<_CloseNative, _CloseDart>('CloseHandle');
      return true;
    } catch (_) {
      _createSnap = null;
      return false;
    }
  }

  static bool _scanBusy = false;
  static List<OsProcNode> _lastScan = const <OsProcNode>[];
  static List<OsProcNode> _scanWin32Ffi([
    Map<int, (int, String, String)>? extCache,
  ]) {
    final cache = extCache ?? _winPathCache;
    if (!_ensureWin32Loaded()) return const <OsProcNode>[];
    final snap = _createSnap!(0x00000002, 0);
    if (snap == -1 || snap == 0) return const <OsProcNode>[];
    final entry = pkg_ffi.calloc<_WinProcEntry32W>();
    final pathBuf = pkg_ffi.calloc<ffi.Uint16>(1024);
    final sizePtr = pkg_ffi.calloc<ffi.Uint32>();
    final out = <OsProcNode>[];
    final alive = <int>{};
    try {
      entry.ref.dwSize = ffi.sizeOf<_WinProcEntry32W>();
      var ok = _procFirst!(snap, entry);
      while (ok != 0) {
        final pid = entry.ref.th32ProcessID;
        final ppid = entry.ref.th32ParentProcessID;
        final ths = entry.ref.cntThreads;
        final units = <int>[];
        for (var i = 0; i < 260; i++) {
          final ch = entry.ref.szExeFile[i];
          if (ch == 0) break;
          units.add(ch);
        }
        final exe = String.fromCharCodes(units).trim();
        if (pid > 4 && exe.isNotEmpty) {
          alive.add(pid);
          var fullPath = '';
          final cached = cache[pid];
          if (cached != null && cached.$1 == ppid && cached.$2 == exe) {
            fullPath = cached.$3;
          } else {
            final hp = _openProc!(0x1000, 0, pid);
            if (hp != 0 && hp != -1) {
              try {
                sizePtr.value = 1024;
                if (_queryImg!(hp, 0, pathBuf, sizePtr) != 0) {
                  final n = sizePtr.value;
                  if (n > 0 && n <= 1024) {
                    final pUnits = <int>[
                      for (var i = 0; i < n; i++) pathBuf[i],
                    ];
                    fullPath = String.fromCharCodes(
                      pUnits,
                    ).replaceFirst(RegExp(r'^\\\\\?\\'), '').trim();
                  }
                }
              } finally {
                _closeH!(hp);
              }
            }
            cache[pid] = (ppid, exe, fullPath);
          }
          out.add((
            pid: pid,
            ppid: ppid,
            threads: ths > 0 ? ths : 1,
            exe: exe,
            path: fullPath,
          ));
        }
        entry.ref.dwSize = ffi.sizeOf<_WinProcEntry32W>();
        ok = _procNext!(snap, entry);
      }
      cache.removeWhere((k, _) => !alive.contains(k));
    } catch (_) {
      return const <OsProcNode>[];
    } finally {
      pkg_ffi.calloc.free(sizePtr);
      pkg_ffi.calloc.free(pathBuf);
      pkg_ffi.calloc.free(entry);
      _closeH!(snap);
    }
    return out;
  }

  static List<OsProcNode> _scanLinuxProc() {
    final out = <OsProcNode>[];
    try {
      final dir = Directory('/proc');
      if (!dir.existsSync()) return out;
      for (final ent in dir.listSync(followLinks: false)) {
        final name = ent.path.split('/').last;
        final pid = int.tryParse(name);
        if (pid == null || pid <= 2) continue;
        try {
          final statRaw = File('/proc/$pid/stat').readAsStringSync();
          final lPar = statRaw.indexOf('(');
          final rPar = statRaw.lastIndexOf(')');
          if (lPar < 0 || rPar <= lPar) continue;
          final comm = statRaw.substring(lPar + 1, rPar).trim();
          final rest = statRaw.substring(rPar + 1).trim().split(RegExp(r'\s+'));
          if (rest.length < 18) continue;
          final ppid = int.tryParse(rest[1]) ?? 0;
          final ths = int.tryParse(rest[17]) ?? 1;
          var exePath = '';
          try {
            exePath = Link('/proc/$pid/exe').resolveSymbolicLinksSync();
          } catch (_) {}
          final exeName = exePath.isNotEmpty ? exePath.split('/').last : comm;
          if (exeName.isNotEmpty) {
            out.add((
              pid: pid,
              ppid: ppid,
              threads: ths > 0 ? ths : 1,
              exe: exeName,
              path: exePath,
            ));
          }
        } catch (_) {}
      }
    } catch (_) {}
    return out;
  }

  static Future<List<OsProcNode>> scan() async {
    if (Platform.isAndroid || Platform.isIOS) return const <OsProcNode>[];
    if (_scanBusy) return _lastScan;
    _scanBusy = true;
    try {
      if (Platform.isWindows) {
        final seed = Map<int, (int, String, String)>.from(_winPathCache);
        final res = await Isolate.run(() {
          final m = Map<int, (int, String, String)>.from(seed);
          return (_scanWin32Ffi(m), m);
        });
        _winPathCache
          ..clear()
          ..addAll(res.$2);
        return _lastScan = res.$1;
      }
      if (Platform.isLinux)
        return _lastScan = await Isolate.run(_scanLinuxProc);
      if (Platform.isMacOS) {
        try {
          final res = await Process.run('ps', const <String>[
            '-axo',
            'pid=,ppid=,comm=',
          ]).timeout(const Duration(milliseconds: 1200));
          if (res.exitCode != 0) return const <OsProcNode>[];
          final out = <OsProcNode>[];
          for (final raw in const LineSplitter().convert('${res.stdout}')) {
            final m = RegExp(r'^\s*(\d+)\s+(\d+)\s+(.+)$').firstMatch(raw);
            if (m == null) continue;
            final pid = int.tryParse(m.group(1)!) ?? 0;
            final ppid = int.tryParse(m.group(2)!) ?? 0;
            final pth = m.group(3)!.trim();
            if (pid <= 1 || pth.isEmpty) continue;
            out.add((
              pid: pid,
              ppid: ppid,
              threads: 1,
              exe: pth.split('/').last,
              path: pth.startsWith('/') ? pth : '',
            ));
          }
          return _lastScan = out;
        } catch (_) {
          return _lastScan;
        }
      }
      return const <OsProcNode>[];
    } finally {
      _scanBusy = false;
    }
  }
}

typedef SubRichItem = ({
  int id,
  String label,
  String typeKind,
  String url,
  String ageKey,
  bool autoUpdate,
  int autoUpdateMin,
  String extendKind,
  int usedBytes,
  int totalBytes,
  int expireSec,
  int lastUpdateMs,
  bool selected,
  bool updating,
  int nodes,
  int groups,
  int rules,
  int providers,
  String fileName,
});
typedef SubSyncOutcome = ({
  bool ok,
  int okCnt,
  int failCnt,
  int oldNodes,
  int newNodes,
  String title,
  String detail,
  int retryId,
});
typedef BridgeProfile = ({
  int id,
  String label,
  bool selected,
  VoidCallback onSelect,
});
typedef BridgeGroup = ({
  String name,
  bool isSelector,
  String now,
  List<String> all,
});
typedef BridgeConn = ({
  String id,
  int up,
  int down,
  String proc,
  String procPath,
  int? uid,
  String host,
  String ip,
  String port,
  String target,
  String net,
  List<String> chains,
});
typedef BridgeLog = ({String level, String payload, String time});
typedef AppRuleEntry = ({
  String id,
  String label,
  String exe,
  String dir,
  String pkg,
  String exit,
});
typedef VendorAppItem = ({
  String id,
  String label,
  String exe,
  String dir,
  String pkg,
});
typedef CompanionRule = ({
  String id,
  String exe,
  String exePath,
  String dir,
  String ownerKind,
  String ownerId,
  String rootExe,
  String chain,
  bool enabled,
});
typedef LiveTreeStat = ({int rootCount, int childCount, int totalThreads});
typedef LiveChildOwner = ({
  String ownerKind,
  String ownerId,
  String ownerName,
  String exitCode,
  String rootExe,
  String chain,
  int threads,
});
typedef BrowserEnvSpec = ({
  String id,
  String badge,
  int colVal,
  String name,
  String hint,
  bool enabled,
  String exit,
  bool custom,
  List<String> procs,
  List<String> procRx,
  List<String> pkgs,
  List<String> pathRx,
  String customDir,
});
typedef InstalledApp = ({String pkg, String label, bool system});
typedef CatalogApp = ({
  String id,
  String label,
  String ident,
  String pkg,
  String exe,
  String path,
  String dir,
  bool isMobile,
  bool system,
});
typedef SublaneSpec = ({
  String id,
  String name,
  List<String> domains,
  String exit,
});
typedef VendorSpec = ({
  String id,
  String badge,
  int colVal,
  String name,
  bool enabled,
  String defEx,
  List<String> procs,
  List<String> procRx,
  List<String> pkgs,
  List<String> pathRx,
  List<String> learnedDirs,
  List<VendorAppItem> customApps,
  List<String> cidrs,
  List<String> hIps,
  List<SublaneSpec> subs,
});
typedef BlacklistRule = ({
  String id,
  String target,
  String kind,
  bool matchSubdomain,
  String note,
  bool enabled,
  int upLimitKbps,
  int downLimitKbps,
  int blockedBytes,
  int hits,
});
typedef LiveHostItem = ({
  String host,
  String kind,
  String proc,
  int upBps,
  int downBps,
});
typedef ProxySwitchResult = ({bool ok, String prev, String error});

class _RpcGate {
  _RpcGate(this.maxConcurrent);
  final int maxConcurrent;
  int _active = 0;
  final List<Completer<void>> _queue = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() task) async {
    if (_active >= maxConcurrent) {
      final c = Completer<void>();
      _queue.add(c);
      await c.future;
    } else {
      _active++;
    }
    try {
      return await task();
    } finally {
      if (_queue.isNotEmpty) {
        _queue.removeAt(0).complete();
      } else {
        _active--;
      }
    }
  }
}

class _Mmdb {
  _Mmdb(this.b, this.nc, this.rs, this.ipv, this.nbs, this.ds, this.v4s);
  final Uint8List b;
  final int nc, rs, ipv, nbs, ds, v4s;
  static _Mmdb? tryParse(Uint8List buf) {
    const mk = <int>[
      0xAB,
      0xCD,
      0xEF,
      0x4D,
      0x61,
      0x78,
      0x4D,
      0x69,
      0x6E,
      0x64,
      0x2E,
      0x63,
      0x6F,
      0x6D,
    ];
    final st = buf.length > 131072 ? buf.length - 131072 : 0;
    var pos = -1;
    for (var i = buf.length - mk.length; i >= st; i--) {
      if (buf[i] == 0xAB && buf[i + 1] == 0xCD && buf[i + 2] == 0xEF) {
        var ok = true;
        for (var j = 3; j < mk.length; j++) {
          if (buf[i + j] != mk[j]) {
            ok = false;
            break;
          }
        }
        if (ok) {
          pos = i;
          break;
        }
      }
    }
    if (pos < 0) return null;
    final m = _dec(buf, pos + 14, pos + 14, 0).$1;
    if (m is! Map) return null;
    final nc = m['node_count'] is int ? m['node_count'] as int : 0;
    final rs = m['record_size'] is int ? m['record_size'] as int : 0;
    final ipv = m['ip_version'] is int ? m['ip_version'] as int : 6;
    if (nc <= 0 || (rs != 24 && rs != 28 && rs != 32)) return null;
    final nbs = (rs * 2) ~/ 8, ds = nc * nbs + 16;
    if (ds > pos) return null;
    final tmp = _Mmdb(buf, nc, rs, ipv, nbs, ds, 0);
    var v4 = 0;
    if (ipv == 6) {
      for (var i = 0; i < 96 && v4 < nc; i++) {
        v4 = tmp._edge(v4, 0);
      }
    }
    return _Mmdb(buf, nc, rs, ipv, nbs, ds, v4);
  }

  int _edge(int nd, int bit) {
    final o = nd * nbs;
    if (rs == 24) {
      final p = o + (bit == 1 ? 3 : 0);
      return (b[p] << 16) | (b[p + 1] << 8) | b[p + 2];
    }
    if (rs == 28)
      return bit == 1
          ? (((b[o + 3] & 0x0F) << 24) |
                (b[o + 4] << 16) |
                (b[o + 5] << 8) |
                b[o + 6])
          : (((b[o + 3] & 0xF0) << 20) |
                (b[o] << 16) |
                (b[o + 1] << 8) |
                b[o + 2]);
    final p = o + (bit == 1 ? 4 : 0);
    return ((b[p] & 0xFF) << 24) |
        (b[p + 1] << 16) |
        (b[p + 2] << 8) |
        b[p + 3];
  }

  static (Object?, int) _dec(Uint8List b, int off, int base, int d) {
    if (d > 8 || off >= b.length) return (null, off);
    final c = b[off++];
    var tp = c >> 5;
    if (tp == 1) {
      final ps = (c >> 3) & 3, v = c & 7;
      int ptr;
      if (ps == 0) {
        ptr = (v << 8) | b[off++];
      } else if (ps == 1) {
        ptr = ((v << 16) | (b[off] << 8) | b[off + 1]) + 2048;
        off += 2;
      } else if (ps == 2) {
        ptr =
            ((v << 24) | (b[off] << 16) | (b[off + 1] << 8) | b[off + 2]) +
            526336;
        off += 3;
      } else {
        ptr =
            ((b[off] & 0xFF) << 24) |
            (b[off + 1] << 16) |
            (b[off + 2] << 8) |
            b[off + 3];
        off += 4;
      }
      return (_dec(b, base + ptr, base, d + 1).$1, off);
    }
    if (tp == 0) tp = b[off++] + 7;
    var sz = c & 31;
    if (sz == 29) {
      sz = 29 + b[off++];
    } else if (sz == 30) {
      sz = 285 + ((b[off] << 8) | b[off + 1]);
      off += 2;
    } else if (sz == 31) {
      sz = 65821 + ((b[off] << 16) | (b[off + 1] << 8) | b[off + 2]);
      off += 3;
    }
    if (tp == 2)
      return (
        utf8.decode(
          b.sublist(off, (off + sz).clamp(off, b.length)),
          allowMalformed: true,
        ),
        off + sz,
      );
    if (tp == 5 || tp == 6 || tp == 8 || tp == 9 || tp == 10) {
      var v = 0;
      for (var i = 0; i < sz && off + i < b.length; i++) {
        v = (v * 256) + b[off + i];
      }
      return (v, off + sz);
    }
    if (tp == 7) {
      final m = <String, Object?>{};
      for (var i = 0; i < sz; i++) {
        final kr = _dec(b, off, base, d + 1);
        off = kr.$2;
        final vr = _dec(b, off, base, d + 1);
        off = vr.$2;
        if (kr.$1 is String) m[kr.$1 as String] = vr.$1;
      }
      return (m, off);
    }
    if (tp == 11) {
      final arr = <Object?>[];
      for (var i = 0; i < sz; i++) {
        final vr = _dec(b, off, base, d + 1);
        off = vr.$2;
        arr.add(vr.$1);
      }
      return (arr, off);
    }
    if (tp == 14) return (sz != 0, off);
    if (tp == 3) return (0.0, off + 8);
    if (tp == 15) return (0.0, off + 4);
    return (null, off + sz);
  }

  String lookupRaw(Uint8List raw) {
    if (raw.length == 16 && ipv == 4) return '';
    var nd = (raw.length == 4 && ipv == 6) ? v4s : 0;
    final bits = raw.length * 8;
    for (var i = 0; i < bits && nd < nc; i++) {
      nd = _edge(nd, (raw[i >> 3] >> (7 - (i & 7))) & 1);
    }
    if (nd <= nc) return '';
    final dOff = (nd - nc) - 16 + ds, val = _dec(b, dOff, ds, 0).$1;
    if (val is List) {
      final tags = <String>[
        for (final x in val)
          if (x != null) '$x'.trim().toUpperCase(),
      ];
      if (tags.any(
        (t) => const <String>{
          'PRIVATE',
          'CLOUDFLARE',
          'CLOUDFRONT',
          'FASTLY',
          'CDN',
        }.contains(t),
      ))
        return 'ANYCAST';
      for (final t in tags) {
        if (t.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(t))
          return t == 'UK' ? 'GB' : t;
      }
    } else if (val is Map) {
      final c = val['country'] ?? val['registered_country'];
      if (c is Map && c['iso_code'] != null) {
        final iso = '${c['iso_code']}'.trim().toUpperCase();
        if (iso.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(iso))
          return iso == 'UK' ? 'GB' : iso;
      }
    } else if (val is String && val.trim().length == 2) {
      final iso = val.trim().toUpperCase();
      if (RegExp(r'^[A-Z]{2}$').hasMatch(iso)) return iso == 'UK' ? 'GB' : iso;
    }
    return '';
  }
}

typedef WakeupAppItem = ({
  String id,
  String label,
  String exe,
  String path,
  String pkg,
  bool isMobile,
});
typedef QrDecodedSummary = ({String rawJson, int subs, int bl, int wake});
typedef SplitLaunchTarget = ({
  String id,
  String label,
  String badge,
  int colVal,
  String kind,
  String ownerId,
  bool enabled,
  String exe,
  String path,
  String exitCode,
  bool isRunning,
  List<int> pids,
});

class _BcQr {
  static const List<(int, int, int, int, int)> _vL =
      <(int, int, int, int, int)>[
        (7, 1, 19, 0, 0),
        (10, 1, 34, 0, 0),
        (15, 1, 55, 0, 0),
        (20, 1, 80, 0, 0),
        (26, 1, 108, 0, 0),
        (18, 2, 68, 0, 0),
        (20, 2, 78, 0, 0),
        (24, 2, 97, 0, 0),
        (30, 2, 116, 0, 0),
        (18, 2, 68, 2, 69),
        (20, 4, 81, 0, 0),
        (24, 2, 92, 2, 93),
        (26, 4, 107, 0, 0),
        (30, 3, 115, 1, 116),
        (22, 5, 87, 1, 88),
        (24, 5, 98, 1, 99),
        (28, 1, 107, 5, 108),
        (30, 5, 120, 1, 121),
        (28, 3, 113, 4, 114),
        (28, 3, 107, 5, 108),
        (28, 4, 116, 4, 117),
        (28, 2, 111, 7, 112),
        (30, 4, 121, 5, 122),
        (30, 6, 117, 4, 118),
        (26, 8, 106, 4, 107),
        (28, 10, 114, 2, 115),
      ];
  static const List<List<int>> _aln = <List<int>>[
    <int>[],
    <int>[6, 18],
    <int>[6, 22],
    <int>[6, 26],
    <int>[6, 30],
    <int>[6, 34],
    <int>[6, 22, 38],
    <int>[6, 24, 42],
    <int>[6, 26, 46],
    <int>[6, 28, 50],
    <int>[6, 30, 54],
    <int>[6, 32, 58],
    <int>[6, 34, 62],
    <int>[6, 26, 46, 66],
    <int>[6, 26, 48, 70],
    <int>[6, 26, 50, 74],
    <int>[6, 30, 54, 78],
    <int>[6, 30, 56, 82],
    <int>[6, 30, 58, 86],
    <int>[6, 34, 62, 90],
    <int>[6, 28, 50, 72, 94],
    <int>[6, 26, 50, 74, 98],
    <int>[6, 30, 54, 78, 102],
    <int>[6, 28, 54, 80, 106],
    <int>[6, 32, 58, 84, 110],
    <int>[6, 30, 58, 86, 114],
  ];
  static Uint8List? _gfExp, _gfLog;
  static Uint32List? _crcTbl;

  static void _init() {
    if (_gfExp != null) return;
    final exp = Uint8List(512), log = Uint8List(256);
    var x = 1;
    for (var i = 0; i < 255; i++) {
      exp[i] = x;
      log[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) x ^= 0x11D;
    }
    for (var i = 255; i < 512; i++) {
      exp[i] = exp[i - 255];
    }
    _gfExp = exp;
    _gfLog = log;
    final ct = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
      }
      ct[n] = c;
    }
    _crcTbl = ct;
  }

  static int _mul(int a, int b) =>
      (a == 0 || b == 0) ? 0 : _gfExp![_gfLog![a] + _gfLog![b]];

  static Uint8List _rs(Uint8List data, int ecLen) {
    var gen = <int>[1];
    for (var i = 0; i < ecLen; i++) {
      final nxt = List<int>.filled(gen.length + 1, 0);
      final root = _gfExp![i];
      for (var j = 0; j < gen.length; j++) {
        nxt[j] ^= gen[j];
        nxt[j + 1] ^= _mul(gen[j], root);
      }
      gen = nxt;
    }
    final rem = Uint8List(ecLen);
    for (final b in data) {
      final f = b ^ rem[0];
      for (var i = 0; i < ecLen - 1; i++) {
        rem[i] = rem[i + 1];
      }
      rem[ecLen - 1] = 0;
      if (f != 0) {
        for (var i = 0; i < ecLen; i++) {
          rem[i] ^= _mul(gen[i + 1], f);
        }
      }
    }
    return rem;
  }

  static bool fits(String text) {
    final sp = _vL.last;
    final capCw = sp.$2 * sp.$3 + sp.$4 * sp.$5;
    return 20 + utf8.encode(text).length * 8 <= capCw * 8;
  }

  static List<List<bool>> encode(String text) {
    _init();
    final raw = utf8.encode(text);
    var ver = 1;
    while (ver <= _vL.length) {
      final sp = _vL[ver - 1];
      final capCw = sp.$2 * sp.$3 + sp.$4 * sp.$5;
      final hdrBits = 4 + (ver <= 9 ? 8 : 16);
      if (hdrBits + raw.length * 8 <= capCw * 8) break;
      ver++;
    }
    if (ver > _vL.length) ver = _vL.length;
    final sp = _vL[ver - 1];
    final ecLen = sp.$1, g1B = sp.$2, g1Cw = sp.$3, g2B = sp.$4, g2Cw = sp.$5;
    final totalDataCw = g1B * g1Cw + g2B * g2Cw;
    final bits = <int>[];
    void push(int val, int len) {
      for (var i = len - 1; i >= 0; i--) {
        bits.add((val >> i) & 1);
      }
    }

    final clipped = raw.length * 8 + 4 + (ver <= 9 ? 8 : 16) > totalDataCw * 8
        ? raw.sublist(0, totalDataCw - 3)
        : raw;
    push(4, 4);
    push(clipped.length, ver <= 9 ? 8 : 16);
    for (final b in clipped) {
      push(b, 8);
    }
    final remBits = totalDataCw * 8 - bits.length;
    for (var i = 0; i < (remBits < 4 ? remBits : 4); i++) {
      bits.add(0);
    }
    while ((bits.length & 7) != 0) {
      bits.add(0);
    }
    final dataCw = Uint8List(totalDataCw);
    final byteCnt = bits.length >> 3;
    for (var i = 0; i < byteCnt; i++) {
      var v = 0;
      for (var j = 0; j < 8; j++) {
        v = (v << 1) | bits[(i << 3) + j];
      }
      dataCw[i] = v;
    }
    for (var i = byteCnt; i < totalDataCw; i++) {
      dataCw[i] = ((i - byteCnt) & 1) == 0 ? 0xEC : 0x11;
    }
    final dBlocks = <Uint8List>[], eBlocks = <Uint8List>[];
    var off = 0;
    for (var i = 0; i < g1B + g2B; i++) {
      final len = i < g1B ? g1Cw : g2Cw;
      final blk = dataCw.sublist(off, off + len);
      off += len;
      dBlocks.add(blk);
      eBlocks.add(_rs(blk, ecLen));
    }
    final codewords = <int>[];
    final maxDCw = g2B > 0 ? g2Cw : g1Cw;
    for (var c = 0; c < maxDCw; c++) {
      for (final blk in dBlocks) {
        if (c < blk.length) codewords.add(blk[c]);
      }
    }
    for (var c = 0; c < ecLen; c++) {
      for (final eb in eBlocks) {
        codewords.add(eb[c]);
      }
    }
    final sz = ver * 4 + 17;
    final mod = List<List<bool>>.generate(
      sz,
      (_) => List<bool>.filled(sz, false),
    );
    final isFn = List<List<bool>>.generate(
      sz,
      (_) => List<bool>.filled(sz, false),
    );
    void setFn(int r, int c, bool dark) {
      if (r >= 0 && r < sz && c >= 0 && c < sz) {
        mod[r][c] = dark;
        isFn[r][c] = true;
      }
    }

    void drawFinder(int r0, int c0) {
      for (var dy = -1; dy <= 7; dy++) {
        for (var dx = -1; dx <= 7; dx++) {
          final dark =
              dy >= 0 &&
              dy <= 6 &&
              dx >= 0 &&
              dx <= 6 &&
              (dy == 0 ||
                  dy == 6 ||
                  dx == 0 ||
                  dx == 6 ||
                  (dy >= 2 && dy <= 4 && dx >= 2 && dx <= 4));
          setFn(r0 + dy, c0 + dx, dark);
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, sz - 7);
    drawFinder(sz - 7, 0);
    for (var i = 8; i < sz - 8; i++) {
      setFn(6, i, (i & 1) == 0);
      setFn(i, 6, (i & 1) == 0);
    }
    final ac = _aln[ver - 1];
    for (var i = 0; i < ac.length; i++) {
      for (var j = 0; j < ac.length; j++) {
        if ((i == 0 && j == 0) ||
            (i == 0 && j == ac.length - 1) ||
            (i == ac.length - 1 && j == 0)) {
          continue;
        }
        final cr = ac[i], cc = ac[j];
        for (var dy = -2; dy <= 2; dy++) {
          for (var dx = -2; dx <= 2; dx++) {
            final d = dy.abs() > dx.abs() ? dy.abs() : dx.abs();
            setFn(cr + dy, cc + dx, d != 1);
          }
        }
      }
    }
    for (var i = 0; i <= 8; i++) {
      if (i != 6) {
        if (!isFn[8][i]) setFn(8, i, false);
        if (!isFn[i][8]) setFn(i, 8, false);
      }
    }
    for (var i = 0; i < 8; i++) {
      setFn(8, sz - 1 - i, false);
      setFn(sz - 1 - i, 8, false);
    }
    setFn(sz - 8, 8, true);
    if (ver >= 7) {
      var rem = ver;
      for (var i = 0; i < 12; i++) {
        rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25);
      }
      final vBits = (ver << 12) | rem;
      for (var i = 0; i < 18; i++) {
        final dark = ((vBits >> i) & 1) != 0;
        final a = sz - 11 + (i % 3), b = i ~/ 3;
        setFn(a, b, dark);
        setFn(b, a, dark);
      }
    }
    var bitIdx = 0;
    final totalBits = codewords.length * 8;
    var upward = true;
    for (var right = sz - 1; right >= 1; right -= 2) {
      if (right == 6) right = 5;
      for (var v = 0; v < sz; v++) {
        final r = upward ? (sz - 1 - v) : v;
        for (var j = 0; j < 2; j++) {
          final c = right - j;
          if (!isFn[r][c]) {
            var dark = false;
            if (bitIdx < totalBits) {
              dark = ((codewords[bitIdx >> 3] >> (7 - (bitIdx & 7))) & 1) != 0;
              bitIdx++;
            }
            mod[r][c] = dark;
          }
        }
      }
      upward = !upward;
    }
    void writeFmt(List<List<bool>> m, int mask) {
      final data = (1 << 3) | mask;
      var rem = data;
      for (var i = 0; i < 10; i++) {
        rem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537);
      }
      final bits15 = ((data << 10) | rem) ^ 0x5412;
      bool b(int idx) => ((bits15 >> idx) & 1) != 0;
      for (var i = 0; i <= 5; i++) {
        m[8][i] = b(14 - i);
      }
      m[8][7] = b(8);
      m[8][8] = b(7);
      m[7][8] = b(6);
      for (var i = 0; i <= 5; i++) {
        m[5 - i][8] = b(5 - i);
      }
      for (var i = 0; i < 7; i++) {
        m[sz - 1 - i][8] = b(14 - i);
      }
      for (var i = 0; i < 8; i++) {
        m[8][sz - 8 + i] = b(7 - i);
      }
      m[sz - 8][8] = true;
    }

    bool maskBit(int mask, int r, int c) => switch (mask) {
      0 => ((r + c) & 1) == 0,
      1 => (r & 1) == 0,
      2 => c % 3 == 0,
      3 => (r + c) % 3 == 0,
      4 => (((r ~/ 2) + (c ~/ 3)) & 1) == 0,
      5 => ((r * c) & 1) + ((r * c) % 3) == 0,
      6 => ((((r * c) & 1) + ((r * c) % 3)) & 1) == 0,
      _ => ((((r + c) & 1) + ((r * c) % 3)) & 1) == 0,
    };
    int penalty(List<List<bool>> m) {
      var p = 0, darkCnt = 0;
      for (var r = 0; r < sz; r++) {
        var runR = 1, runC = 1;
        for (var c = 0; c < sz; c++) {
          if (m[r][c]) darkCnt++;
          if (c > 0) {
            if (m[r][c] == m[r][c - 1]) {
              runR++;
              if (runR == 5) {
                p += 3;
              } else if (runR > 5) {
                p++;
              }
            } else {
              runR = 1;
            }
            if (m[c][r] == m[c - 1][r]) {
              runC++;
              if (runC == 5) {
                p += 3;
              } else if (runC > 5) {
                p++;
              }
            } else {
              runC = 1;
            }
          }
          if (r < sz - 1 && c < sz - 1) {
            final v = m[r][c];
            if (v == m[r][c + 1] && v == m[r + 1][c] && v == m[r + 1][c + 1]) {
              p += 3;
            }
          }
        }
      }
      final k = ((darkCnt * 20 - sz * sz * 10).abs()) ~/ (sz * sz);
      return p + k * 10;
    }

    var bestScore = 1 << 30;
    List<List<bool>>? bestMat;
    for (var mk = 0; mk < 8; mk++) {
      final cand = List<List<bool>>.generate(
        sz,
        (r) => List<bool>.generate(
          sz,
          (c) => isFn[r][c] ? mod[r][c] : (mod[r][c] ^ maskBit(mk, r, c)),
        ),
      );
      writeFmt(cand, mk);
      final sc = penalty(cand);
      if (sc < bestScore) {
        bestScore = sc;
        bestMat = cand;
      }
    }
    return bestMat!;
  }

  static int _crc32(List<int> bytes) {
    _init();
    final tbl = _crcTbl!;
    var c = 0xFFFFFFFF;
    for (final b in bytes) {
      c = tbl[(c ^ b) & 0xFF] ^ (c >>> 8);
    }
    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  static Uint8List toPng(
    String qrPayload, {
    String? embedFullPayload,
    int scale = 6,
    int quiet = 4,
  }) {
    final mat = encode(qrPayload);
    final sz = mat.length, imgSz = (sz + quiet * 2) * scale;
    final raw = BytesBuilder(copy: false);
    for (var y = 0; y < imgSz; y++) {
      raw.addByte(0);
      final mr = (y ~/ scale) - quiet;
      final row = Uint8List(imgSz);
      for (var x = 0; x < imgSz; x++) {
        final mc = (x ~/ scale) - quiet;
        final dark = mr >= 0 && mr < sz && mc >= 0 && mc < sz && mat[mr][mc];
        row[x] = dark ? 0 : 255;
      }
      raw.add(row);
    }
    final out = BytesBuilder(copy: false);
    out.add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
    void writeChunk(String type, List<int> data) {
      final tb = ascii.encode(type);
      final lenB = ByteData(4)..setUint32(0, data.length);
      out.add(lenB.buffer.asUint8List());
      out.add(tb);
      out.add(data);
      final crc = _crc32(<int>[...tb, ...data]);
      final crcB = ByteData(4)..setUint32(0, crc);
      out.add(crcB.buffer.asUint8List());
    }

    final ihdr = ByteData(13)
      ..setUint32(0, imgSz)
      ..setUint32(4, imgSz)
      ..setUint8(8, 8)
      ..setUint8(9, 0)
      ..setUint8(10, 0)
      ..setUint8(11, 0)
      ..setUint8(12, 0);
    writeChunk('IHDR', ihdr.buffer.asUint8List());
    final txtPayload = embedFullPayload ?? qrPayload;
    writeChunk('tEXt', <int>[
      ...ascii.encode('bcqr'),
      0,
      ...utf8.encode(txtPayload),
    ]);
    writeChunk('IDAT', zlib.encode(raw.takeBytes()));
    writeChunk('IEND', const <int>[]);
    return out.takeBytes();
  }

  static String? extractPngText(Uint8List png) {
    if (png.length < 24 || png[0] != 0x89 || png[1] != 0x50) return null;
    var off = 8;
    while (off + 12 <= png.length) {
      final len =
          (png[off] << 24) |
          (png[off + 1] << 16) |
          (png[off + 2] << 8) |
          png[off + 3];
      if (len < 0 || off + 12 + len > png.length) break;
      final tp = String.fromCharCodes(png.sublist(off + 4, off + 8));
      if (tp == 'tEXt' && len > 5) {
        final d = png.sublist(off + 8, off + 8 + len);
        if (d[0] == 0x62 &&
            d[1] == 0x63 &&
            d[2] == 0x71 &&
            d[3] == 0x72 &&
            d[4] == 0) {
          return utf8.decode(d.sublist(5), allowMalformed: true);
        }
      }
      off += 12 + len;
    }
    return null;
  }
}

// v127_win_zero_stall_bridge
class BlueClashBridge {
  static final Map<String, String> resolvedNodeIpCache = <String, String>{};
  static final Map<String, RegExp> _rxCache = <String, RegExp>{};
  static RegExp _cachedRx(String pat, {bool caseSensitive = true}) =>
      _rxCache.putIfAbsent(
        '${caseSensitive ? "1" : "0"}:$pat',
        () => RegExp(pat, caseSensitive: caseSensitive),
      );
  static bool isAppVisible(Ref ref) {
    try {
      return ref.read(appVisibleProvider);
    } catch (_) {
      return true;
    }
  }

  static bool watchAppVisible(WidgetRef ref) {
    try {
      return ref.watch(appVisibleProvider);
    } catch (_) {
      return true;
    }
  }

  static Future<
    (List<Map<String, dynamic>>, Map<String, Map<String, dynamic>>, int, int)
  >
  _readSubInIsolate(String homeDir, int pid) => Isolate.run(() {
    final pxs = <Map<String, dynamic>>[],
        provs = <String, Map<String, dynamic>>{};
    var gCnt = 0, rCnt = 0;
    final pf = File('$homeDir/profiles/$pid.yaml');
    if (pf.existsSync()) {
      try {
        final c = _extractFileProxiesAndCounts(
          pf.readAsStringSync(),
          pxs,
          provs,
        );
        gCnt = c.$1;
        rCnt = c.$2;
      } catch (_) {}
    }
    final provDir = Directory('$homeDir/profiles/providers/$pid');
    if (provDir.existsSync()) {
      try {
        for (final e in provDir.listSync(recursive: true, followLinks: false)) {
          if (e is! File) continue;
          final pLow = e.path.replaceAll('\\', '/').toLowerCase();
          if (pLow.contains('/rules/') ||
              pLow.endsWith('.mmdb') ||
              pLow.endsWith('.metadb') ||
              pLow.endsWith('.dat') ||
              pLow.endsWith('.mrs') ||
              e.lengthSync() >= 8388608)
            continue;
          try {
            _extractFileProxiesAndCounts(
              e.readAsStringSync(),
              pxs,
              <String, Map<String, dynamic>>{},
            );
          } catch (_) {}
        }
      } catch (_) {}
    }
    return (pxs, provs, gCnt, rCnt);
  });
  static final Map<
    int,
    ({int nodes, int groups, int rules, int providers, int mtime})
  >
  subDiskStats =
      <int, ({int nodes, int groups, int rules, int providers, int mtime})>{};
  static final Map<int, String> _subProvSigs = <int, String>{};
  static bool _scanningStats = false;
  static Future<void> refreshAllSubDiskStats(
    Ref ref, {
    bool force = false,
  }) async {
    if (_scanningStats && !force) return;
    _scanningStats = true;
    try {
      final h = await appPath.homeDirPath, list = ref.read(profilesProvider);
      final sigs = await _probeProfileDiskSigs(h, <int>[
        for (final p in list) p.id,
      ]);
      for (final p in list) {
        final sInfo = sigs[p.id];
        final mt = sInfo?.mtime ?? 0,
            pSig = sInfo?.provSig ?? '0',
            prev = subDiskStats[p.id];
        if (!force &&
            prev != null &&
            prev.mtime == mt &&
            _subProvSigs[p.id] == pSig &&
            mt > 0 &&
            subRegNodeCounts.containsKey(p.id)) {
          subNodeCounts[p.id] = prev.nodes;
          continue;
        }
        final parsed = await _readSubInIsolate(h, p.id),
            pxs = parsed.$1,
            provs = parsed.$2,
            gCnt = parsed.$3,
            rCnt = parsed.$4;
        var validCnt = 0;
        final regCnts = <String, int>{};
        for (final rp in pxs) {
          final nm = '${rp['name'] ?? ''}'.trim();
          final sv = '${rp['server'] ?? ''}'.trim();
          final pt = int.tryParse('${rp['port'] ?? ''}') ?? 0;
          if (nm.isNotEmpty &&
              sv.isNotEmpty &&
              pt > 0 &&
              !builtInOutbounds.contains(nm.toUpperCase()) &&
              !isManagedGroup(nm) &&
              !isInfoNode(nm)) {
            validCnt++;
            final rc0 = _regOfRaw(rp, nm, sv);
            regCnts[rc0] = (regCnts[rc0] ?? 0) + 1;
          }
        }
        subRegNodeCounts[p.id] = regCnts;
        _subProvSigs[p.id] = pSig;
        subDiskStats[p.id] = (
          nodes: validCnt,
          groups: gCnt,
          rules: rCnt,
          providers: provs.length,
          mtime: mt,
        );
        subNodeCounts[p.id] = validCnt;
      }
    } catch (_) {
    } finally {
      _scanningStats = false;
    }
  }

  static bool hasAnyProfile(WidgetRef ref) =>
      ref.read(profilesProvider).isNotEmpty;

  static List<SubRichItem> watchRichProfiles(WidgetRef ref) {
    try {
      final list = ref.watch(profilesProvider);
      final updatingKeys = ref.watch(updatingKeysProvider);
      final ntf = ref.read(profilesProvider.notifier);
      final curId = ref.watch(currentProfileIdProvider);
      return <SubRichItem>[
        for (final raw in list)
          () {
            final p = ntf.labeled(raw);
            final lbl = p.realLabel.trim().isNotEmpty
                ? p.realLabel.trim()
                : '订阅 #${p.id}';
            final upd = updatingKeys.contains(p.updatingKey);
            final info = p.subscriptionInfo;
            final used = (info != null) ? (info.upload + info.download) : 0;
            final tot = info?.total ?? 0;
            final exp = info?.expire ?? 0;
            final tk = switch (p.type) {
              ProfileType.url => 'url',
              ProfileType.file => 'file',
              ProfileType.custom => 'custom',
            };
            final ek = p.scriptId != null ? 'script' : 'standard';
            final st = subDiskStats[p.id];
            final nCnt = st?.nodes ?? (subNodeCounts[p.id] ?? 0);
            return (
              id: p.id,
              label: lbl,
              typeKind: tk,
              url: p.url,
              ageKey: p.ageSecretKey,
              autoUpdate: p.autoUpdate,
              autoUpdateMin: p.autoUpdateDuration.inMinutes,
              extendKind: ek,
              usedBytes: used,
              totalBytes: tot,
              expireSec: exp,
              lastUpdateMs: p.lastUpdateDate?.millisecondsSinceEpoch ?? 0,
              selected: p.id == curId,
              updating: upd,
              nodes: nCnt,
              groups: st?.groups ?? 0,
              rules: st?.rules ?? 0,
              providers: st?.providers ?? 0,
              fileName: p.exportFileName,
            );
          }(),
      ];
    } catch (_) {
      return const <SubRichItem>[];
    }
  }

  static void showBannerMsg(String msg, {String kind = 'info'}) {
    if (simpleTakeover && onBottomToast != null) {
      try {
        onBottomToast!(msg, kind);
        return;
      } catch (_) {}
    }
    try {
      final lv = switch (kind) {
        'success' => BannerLevel.success,
        'warn' => BannerLevel.warning,
        'error' => BannerLevel.error,
        _ => BannerLevel.info,
      };
      dialogs.showBanner(msg, level: lv);
    } catch (_) {}
  }

  static void showSubQr(String title, String url) {
    if (url.trim().isEmpty) return;
    try {
      dialogs.showQrCode(title: title, data: url.trim());
    } catch (_) {}
  }

  static Future<({bool ok, String msg, int nodes})> importSubFromUrl(
    Ref ref, {
    required String url,
    String label = '',
    String ageKey = '',
  }) async {
    final lines = <String>[
      for (final ln in const LineSplitter().convert(url.trim()))
        if (ln.trim().isNotEmpty) ln.trim(),
    ];
    if (lines.isEmpty) return (ok: false, msg: '请输入有效的订阅链接或节点分享链接', nodes: 0);
    try {
      final core = ref.read(coreHandlerProvider),
          pAct = ref.read(profilesActionProvider.notifier);
      final shareLinks = <String>[
        for (final l in lines)
          if (l.isShareLink) l,
      ];
      final urlLinks = <String>[
        for (final l in lines)
          if (!l.isShareLink) l,
      ];
      final badUrl = urlLinks
          .where((u) => !u.startsWith('http://') && !u.startsWith('https://'))
          .firstOrNull;
      if (badUrl != null) {
        return (ok: false, msg: '链接格式无效：$badUrl', nodes: 0);
      }
      var addedCnt = 0, lastId = 0;
      if (shareLinks.isNotEmpty) {
        final decoded = await core.decodeShareLinks(shareLinks);
        final taken = <String>{...reservedCustomProxyNames};
        final proxies = <Map<String, dynamic>>[];
        for (final defs in decoded) {
          for (final def in defs) {
            final nm = freeProxyName(linkProxyName(def), taken);
            proxies.add(<String, dynamic>{...def, 'name': nm});
          }
        }
        if (proxies.isEmpty) return (ok: false, msg: '未能解析出有效分享节点', nodes: 0);
        final firstNm = '${proxies.first['name']}';
        final effLbl = label.trim().isNotEmpty
            ? label.trim()
            : (proxies.length == 1
                  ? firstNm
                  : '$firstNm 等 ${proxies.length} 节点');
        final cfgYaml = await encodeYamlTask(<String, dynamic>{
          'proxies': proxies,
        });
        final saved = await Profile.normal(label: effLbl).saveFile(
          Uint8List.fromList(utf8.encode(cfgYaml)),
          validate: (path, _) => core.validateConfig(path),
        );
        pAct.putProfile(saved);
        lastId = saved.id;
        addedCnt++;
      }
      for (var idx = 0; idx < urlLinks.length; idx++) {
        final u = urlLinks[idx];
        final effLbl = label.trim().isNotEmpty
            ? (urlLinks.length > 1
                  ? '${label.trim()} #${idx + 1}'
                  : label.trim())
            : null;
        final baseP = Profile.normal(
          label: effLbl,
          url: u,
        ).copyWith(ageSecretKey: ageKey.trim());
        final dl = await baseP.update(
          validate: (path, key) => core.validateProfile(path, key),
        );
        pAct.putProfile(dl);
        lastId = dl.id;
        addedCnt++;
      }
      if (addedCnt <= 0) return (ok: false, msg: '未导入任何订阅', nodes: 0);
      await refreshAllSubDiskStats(ref, force: true);
      await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);
      await requestApplyProfile(ref);
      final nCnt = lastId > 0
          ? (subDiskStats[lastId]?.nodes ??
                subNodeCounts[lastId] ??
                cfgProxyNodes.length)
          : cfgProxyNodes.length;
      showBannerMsg('订阅导入成功 · 新增 $addedCnt 项 ($nCnt 节点)', kind: 'success');
      return (ok: true, msg: '已成功导入 $addedCnt 项订阅（$nCnt 节点）', nodes: nCnt);
    } catch (e) {
      return (ok: false, msg: '导入失败：$e', nodes: 0);
    }
  }

  static Future<({bool ok, String msg})> importSubFromLocalFile(Ref ref) async {
    try {
      final pf = await picker.pickerFile();
      if (pf == null) return (ok: false, msg: '');
      final bytes = await pf.readBytes();
      if (bytes.isEmpty) return (ok: false, msg: '所选文件为空');
      final rawLbl = pf.name
          .replaceAll(RegExp(r'\.(ya?ml|txt|conf)$', caseSensitive: false), '')
          .trim();
      final saved =
          await Profile.normal(
            label: rawLbl.isNotEmpty ? rawLbl : pf.name,
          ).saveFile(
            bytes,
            validate: (path, key) =>
                ref.read(coreHandlerProvider).validateProfile(path, key),
          );
      ref.read(profilesActionProvider.notifier).putProfile(saved);
      await refreshAllSubDiskStats(ref, force: true);
      await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);
      await requestApplyProfile(ref);
      final nCnt =
          subDiskStats[saved.id]?.nodes ?? subNodeCounts[saved.id] ?? 0;
      final msg = '已导入本地配置「${saved.realLabel}」（$nCnt 节点）';
      showBannerMsg(msg, kind: 'success');
      return (ok: true, msg: msg);
    } catch (e) {
      showBannerMsg('本地文件导入失败：$e', kind: 'error');
      return (ok: false, msg: '本地文件导入失败：$e');
    }
  }

  static Future<({bool ok, String msg})> importSubFromQr(
    BuildContext c,
    Ref ref, {
    bool fromGallery = false,
  }) async {
    try {
      String? qrUrl;
      if (!fromGallery && (Platform.isAndroid || Platform.isIOS)) {
        qrUrl = await BaseNavigator.push<String>(c, const ScanPage());
      } else {
        qrUrl = await picker.pickerConfigQRCode();
      }
      if (qrUrl == null || qrUrl.trim().isEmpty) return (ok: false, msg: '');
      final res = await importSubFromUrl(ref, url: qrUrl.trim());
      if (!res.ok && res.msg.isNotEmpty) showBannerMsg(res.msg, kind: 'error');
      return (ok: res.ok, msg: res.msg);
    } catch (e) {
      showBannerMsg('二维码识别失败：$e', kind: 'error');
      return (ok: false, msg: '二维码识别失败：$e');
    }
  }

  static Future<({bool ok, String msg})> exportFullBackupZip(Ref ref) async {
    try {
      await savePrefs();
      await syncBlacklistKernelFile();
      final h = await appPath.homeDirPath;
      final tmpRoot = Directory(
        '${await appPath.tempPath}/bc_bak_${DateTime.now().millisecondsSinceEpoch}',
      );
      await tmpRoot.create(recursive: true);
      try {
        final savedOk = await ref.read(backupActionProvider.notifier).backup((
          archPath,
        ) async {
          final stageDir = Directory('${tmpRoot.path}/stage');
          await stageDir.create(recursive: true);
          final inp = InputFileStream(archPath);
          try {
            final arch = ZipDecoder().decodeStream(inp);
            for (final af in arch.files) {
              if (!af.isFile) continue;
              final outP = pkg_path.normalize(
                pkg_path.joinAll(<String>[
                  stageDir.path,
                  ...pkg_path.posix.split(af.name.replaceAll('\\', '/')),
                ]),
              );
              if (!pkg_path.isWithin(stageDir.path, outP)) continue;
              await Directory(pkg_path.dirname(outP)).create(recursive: true);
              final outS = OutputFileStream(outP);
              try {
                af.writeContent(outS);
              } finally {
                await outS.close();
              }
            }
          } finally {
            await inp.close();
          }
          final extDir = Directory('${stageDir.path}/blueclash_ext');
          await extDir.create(recursive: true);
          for (final rel in const <String>[
            'custom_minimal_v2.json',
            'blueclash_blacklist.json',
            'profiles/blueclash_whoami_exits.json',
          ]) {
            final srcF = File('$h/$rel');
            if (await srcF.exists())
              await srcF.copy('${extDir.path}/${rel.replaceAll('/', '__')}');
          }
          final mergedZip = '${tmpRoot.path}/merged_backup.zip';
          final enc = ZipFileEncoder()..create(mergedZip);
          try {
            for (final ent in stageDir.listSync(
              recursive: true,
              followLinks: false,
            )) {
              if (ent is! File) continue;
              final relP = pkg_path.posix.joinAll(
                pkg_path.split(
                  pkg_path.relative(ent.path, from: stageDir.path),
                ),
              );
              await enc.addFile(ent, relP);
            }
          } finally {
            await enc.close();
          }
          final d = DateTime.now();
          final ts =
              '${d.year}${d.month.toString().padLeft(2, "0")}${d.day.toString().padLeft(2, "0")}-${d.hour.toString().padLeft(2, "0")}${d.minute.toString().padLeft(2, "0")}';
          final uri = await picker.saveFileWithPath(
            'BlueClash-Backup-$ts.zip',
            mergedZip,
          );
          return uri != null;
        });
        if (!savedOk) return (ok: false, msg: '');
        const m = '完整备份已导出（含全部订阅、分流规则、浏览器与黑名单）';
        showBannerMsg(m, kind: 'success');
        return (ok: true, msg: m);
      } finally {
        try {
          if (await tmpRoot.exists()) await tmpRoot.delete(recursive: true);
        } catch (_) {}
      }
    } catch (e) {
      showBannerMsg('导出备份失败：$e', kind: 'error');
      return (ok: false, msg: '导出备份失败：$e');
    }
  }

  static Future<({bool ok, String msg})> restoreFullBackupZip(Ref ref) async {
    try {
      final pf = await picker.pickerFile();
      if (pf == null) return (ok: false, msg: '');
      final bytes = await pf.readBytes();
      if (bytes.isEmpty) return (ok: false, msg: '备份文件为空');
      final h = await appPath.homeDirPath;
      final tmpRoot = Directory(
        '${await appPath.tempPath}/bc_rst_${DateTime.now().millisecondsSinceEpoch}',
      );
      await tmpRoot.create(recursive: true);
      try {
        final zipPath = '${tmpRoot.path}/input.zip',
            stageDir = Directory('${tmpRoot.path}/unz');
        await File(zipPath).writeAsBytes(bytes, flush: true);
        await stageDir.create(recursive: true);
        var hasCoreBackup = false, hasBcExt = false;
        final inp = InputFileStream(zipPath);
        try {
          final arch = ZipDecoder().decodeStream(inp);
          for (final af in arch.files) {
            if (!af.isFile) continue;
            final norm = af.name.replaceAll('\\', '/');
            if (norm == 'config.json') hasCoreBackup = true;
            if (norm.startsWith('blueclash_ext/')) hasBcExt = true;
            final outP = pkg_path.normalize(
              pkg_path.joinAll(<String>[
                stageDir.path,
                ...pkg_path.posix.split(norm),
              ]),
            );
            if (!pkg_path.isWithin(stageDir.path, outP)) continue;
            await Directory(pkg_path.dirname(outP)).create(recursive: true);
            final outS = OutputFileStream(outP);
            try {
              af.writeContent(outS);
            } finally {
              await outS.close();
            }
          }
        } finally {
          await inp.close();
        }
        if (!hasCoreBackup && !hasBcExt)
          return (ok: false, msg: '无效的备份包（未检测到配置数据）');
        if (hasCoreBackup) {
          await ref.read(backupActionProvider.notifier).restore(
            RestoreOption.all,
            (dlPath) async {
              await File(zipPath).copy(dlPath);
              return dlPath;
            },
          );
        }
        final extDir = Directory('${stageDir.path}/blueclash_ext');
        if (await extDir.exists()) {
          const mapBack = <String, String>{
            'custom_minimal_v2.json': 'custom_minimal_v2.json',
            'blueclash_blacklist.json': 'blueclash_blacklist.json',
            'profiles__blueclash_whoami_exits.json':
                'profiles/blueclash_whoami_exits.json',
          };
          for (final entry in mapBack.entries) {
            final sf = File('${extDir.path}/${entry.key}');
            if (await sf.exists()) {
              final df = File('$h/${entry.value}');
              await df.parent.create(recursive: true);
              await sf.copy(df.path);
            }
          }
        }
        _loadCompleter = null;
        _lastDiskSig = '';
        await ensureLoaded();
        await syncBlacklistKernelFile();
        await refreshAllSubDiskStats(ref, force: true);
        await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);
        await requestApplyProfile(ref);
        const m = '备份恢复完成，全部订阅、分流与黑名单规则已热生效';
        showBannerMsg(m, kind: 'success');
        return (ok: true, msg: m);
      } finally {
        try {
          if (await tmpRoot.exists()) await tmpRoot.delete(recursive: true);
        } catch (_) {}
      }
    } catch (e) {
      showBannerMsg('恢复备份失败：$e', kind: 'error');
      return (ok: false, msg: '恢复备份失败：$e');
    }
  }

  static ({
    bool autoLaunch,
    bool silentLaunch,
    bool autoRun,
    bool minimizeOnExit,
    bool showTrayTitle,
    bool notifStop,
    bool autoCheckUpdate,
  })
  watchSysSettings(WidgetRef ref) => ref.watch(
    appSettingProvider.select(
      (x) => (
        autoLaunch: x.autoLaunch,
        silentLaunch: x.silentLaunch,
        autoRun: x.autoRun,
        minimizeOnExit: x.minimizeOnExit,
        showTrayTitle: x.showTrayTitle,
        notifStop: x.showNotificationStopAction,
        autoCheckUpdate: x.autoCheckUpdate,
      ),
    ),
  );
  static bool isAutoCheckUpdate(WidgetRef ref) =>
      ref.read(appSettingProvider).autoCheckUpdate;
  static Future<void> exitForUpdate(WidgetRef ref) =>
      ref.read(systemActionProvider.notifier).handleExit();
  static void updateSysSetting(
    WidgetRef ref, {
    bool? autoLaunch,
    bool? silentLaunch,
    bool? autoRun,
    bool? minimizeOnExit,
    bool? showTrayTitle,
    bool? notifStop,
    bool? autoCheckUpdate,
  }) {
    ref
        .read(appSettingProvider.notifier)
        .update(
          (s) => s.copyWith(
            autoLaunch: autoLaunch ?? s.autoLaunch,
            silentLaunch: silentLaunch ?? s.silentLaunch,
            autoRun: autoRun ?? s.autoRun,
            minimizeOnExit: minimizeOnExit ?? s.minimizeOnExit,
            showTrayTitle: showTrayTitle ?? s.showTrayTitle,
            showNotificationStopAction:
                notifStop ?? s.showNotificationStopAction,
            autoCheckUpdate: autoCheckUpdate ?? s.autoCheckUpdate,
          ),
        );
  }

  static ({ThemeMode mode, bool pureBlack}) watchThemeCfg(WidgetRef ref) =>
      ref.watch(
        themeSettingProvider.select(
          (s) => (mode: s.themeMode, pureBlack: s.pureBlack),
        ),
      );
  static void updateThemeCfg(
    WidgetRef ref, {
    ThemeMode? mode,
    bool? pureBlack,
  }) {
    ref
        .read(themeSettingProvider.notifier)
        .update(
          (s) => s.copyWith(
            themeMode: mode ?? s.themeMode,
            pureBlack: pureBlack ?? s.pureBlack,
          ),
        );
  }

  static const List<(HotAction, String, String)> kBlueClashHotActions =
      <(HotAction, String, String)>[
        (HotAction.view, '显示 / 隐藏主窗口', '随时呼出或隐藏桌面主界面'),
        (HotAction.start, '启动 / 停止代理', '一键切换核心代理运行状态'),
        (HotAction.mode, '切换默认出口模式', '在代理分流、海外代理与全局直连间切换'),
        (HotAction.proxy, '开关系统代理', '切换操作系统全局系统代理'),
        (HotAction.tun, '开关 TUN 模式', '切换虚拟网卡接管模式'),
        (HotAction.delayTest, '一键节点测速', '对当前出口执行即时延迟测速'),
        (HotAction.updateProfiles, '同步全部订阅', '后台静默更新全部远程订阅'),
      ];
  static List<
    ({
      HotAction action,
      String title,
      String subtitle,
      Set<KeyboardModifier> modifiers,
      int? key,
      List<String> caps,
      String? err,
    })
  >
  watchHotKeyRows(WidgetRef ref) {
    final list = ref.watch(hotKeyActionsProvider),
        fails = ref.watch(hotKeyFailuresProvider),
        labels = ShortcutLabels.host();
    return <
      ({
        HotAction action,
        String title,
        String subtitle,
        Set<KeyboardModifier> modifiers,
        int? key,
        List<String> caps,
        String? err,
      })
    >[
      for (final (act, ttl, sub) in kBlueClashHotActions)
        () {
          final hit =
              list.where((x) => x.action == act).firstOrNull ??
              HotKeyAction(action: act);
          final k = hit.key;
          return (
            action: act,
            title: ttl,
            subtitle: sub,
            modifiers: hit.modifiers,
            key: k,
            caps: k != null ? labels.parts(hit.modifiers, k) : const <String>[],
            err: fails[act],
          );
        }(),
    ];
  }

  static void setHotKeyRecMode(WidgetRef ref, bool recording) {
    try {
      ref.read(hotKeyRecordingProvider.notifier).value = recording;
    } catch (_) {}
  }

  static String? checkHotKeyConflictTitle(
    WidgetRef ref,
    HotAction selfAct,
    Set<KeyboardModifier> mods,
    int? key,
  ) {
    if (key == null) return null;
    for (final item in ref.read(hotKeyActionsProvider)) {
      if (item.action != selfAct &&
          item.key == key &&
          keyboardModifierListEquality.equals(item.modifiers, mods)) {
        final hit = kBlueClashHotActions
            .where((x) => x.$1 == item.action)
            .firstOrNull;
        return hit?.$2 ?? item.action.name;
      }
    }
    return null;
  }

  static void saveHotKeyRow(
    WidgetRef ref,
    HotAction action,
    Set<KeyboardModifier> mods,
    int? key,
  ) {
    final ntf = ref.read(hotKeyActionsProvider.notifier), cur = ntf.value;
    final isBound = key != null && isValidHotKey(mods, key);
    final binding = HotKeyAction(action: action, modifiers: mods, key: key);
    final out = <HotKeyAction>[];
    var placed = false;
    for (final item in cur) {
      if (item.action == action) {
        placed = true;
        if (isBound) out.add(binding);
      } else if (!(isBound &&
          item.key == key &&
          keyboardModifierListEquality.equals(item.modifiers, mods))) {
        out.add(item);
      }
    }
    if (isBound && !placed) out.add(binding);
    ntf.value = out;
  }

  static LogLevel watchCoreLogLevel(WidgetRef ref) =>
      ref.watch(patchClashConfigProvider.select((s) => s.logLevel));
  static void setCoreLogLevel(WidgetRef ref, LogLevel lv) {
    ref
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith(logLevel: lv));
  }

  static List<BridgeLog> watchCoreLogsFull(
    WidgetRef ref, {
    int maxItems = 240,
  }) {
    try {
      final l = ref.watch(logsProvider).list;
      final start = l.length > maxItems ? l.length - maxItems : 0;
      final sub = l.sublist(start);
      return <BridgeLog>[
        for (var i = sub.length - 1; i >= 0; i--)
          (
            level: sub[i].logLevel.name,
            payload: sub[i].payload,
            time: '${sub[i].dateTime}',
          ),
      ];
    } catch (_) {
      return const <BridgeLog>[];
    }
  }

  static void clearCoreLogs(WidgetRef ref) {
    try {
      ref.read(logsProvider.notifier).value = FixedList(maxLogsLength);
    } catch (_) {}
  }

  static Future<bool> exportCoreLogsFile(
    WidgetRef ref,
    List<String> gLogLines,
  ) async {
    try {
      final sb = StringBuffer()
        ..writeln('=== BlueClash v$appVersion Diagnostic Logs ===')
        ..writeln('Exported: ${DateTime.now().toIso8601String()}')
        ..writeln('\n--- Guardian Events (${gLogLines.length}) ---');
      for (final ln in gLogLines) {
        sb.writeln(ln);
      }
      final cLogs = ref.read(logsProvider).list;
      sb.writeln('\n--- Mihomo Core Logs (${cLogs.length}) ---');
      for (final lg in cLogs) {
        sb.writeln(
          '[${lg.dateTime}] [${lg.logLevel.name.toUpperCase()}] ${lg.payload}',
        );
      }
      final d = DateTime.now();
      final ts =
          '${d.year}${d.month.toString().padLeft(2, "0")}${d.day.toString().padLeft(2, "0")}-${d.hour.toString().padLeft(2, "0")}${d.minute.toString().padLeft(2, "0")}';
      final uri = await picker.saveFile(
        'BlueClash-Logs-$ts.log',
        Uint8List.fromList(utf8.encode(sb.toString())),
      );
      if (uri != null) showBannerMsg('日志文件已导出', kind: 'success');
      return uri != null;
    } catch (e) {
      showBannerMsg('导出日志失败：$e', kind: 'error');
      return false;
    }
  }

  static Future<int> closeAllActiveConns(Ref ref) async {
    try {
      final list = await ref
          .read(coreHandlerProvider)
          .getConnectionsWith((list) => list)
          .timeout(const Duration(milliseconds: 1500));
      await Future.wait(
        list.map((c) async {
          try {
            await ref
                .read(coreHandlerProvider)
                .closeConnection(c.id)
                .timeout(const Duration(milliseconds: 800));
          } catch (_) {}
        }),
      );
      return list.length;
    } catch (_) {
      return 0;
    }
  }

  static Future<String> readSubYaml(int id) async {
    try {
      final h = await appPath.homeDirPath;
      final pf = File('$h/profiles/$id.yaml');
      if (await pf.exists()) {
        return await pf.readAsString();
      }
    } catch (_) {}
    return '';
  }

  static Future<bool> exportSubYaml(int id, String exportName) async {
    try {
      final h = await appPath.homeDirPath;
      final pf = File('$h/profiles/$id.yaml');
      if (!await pf.exists()) return false;
      final res = await picker.saveFile(exportName, await pf.readAsBytes());
      if (res != null) {
        showBannerMsg('已导出配置文件：$exportName', kind: 'success');
        return true;
      }
    } catch (_) {}
    return false;
  }

  static Future<SubSyncOutcome> syncOneSubWithReport(Ref ref, int id) async {
    await refreshAllSubDiskStats(ref);
    final list = ref.read(profilesProvider);
    final p = list.getProfile(id);
    if (p == null)
      return (
        ok: false,
        okCnt: 0,
        failCnt: 1,
        oldNodes: 0,
        newNodes: 0,
        title: '未找到该订阅',
        detail: '订阅记录不存在或已被删除',
        retryId: 0,
      );
    final ntf = ref.read(profilesProvider.notifier);
    final lbl = ntf.labeled(p).realLabel;
    final oldN = subDiskStats[id]?.nodes ?? (subNodeCounts[id] ?? 0);
    if (p.type != ProfileType.url) {
      try {
        final fp = await appPath.getProfilePath(id.toString());
        final err = await ref
            .read(coreHandlerProvider)
            .validateProfile(fp, p.ageSecretKey);
        if (err != null && err.trim().isNotEmpty) {
          showBannerMsg('配置校验未通过：$err', kind: 'error');
          return (
            ok: false,
            okCnt: 0,
            failCnt: 1,
            oldNodes: oldN,
            newNodes: oldN,
            title: '「$lbl」校验未通过',
            detail: err,
            retryId: 0,
          );
        }
        ref.read(profilesActionProvider.notifier).touchProfile(id);
        await refreshAllSubDiskStats(ref, force: true);
        await syncProfileNodesFromDisk(ref, force: true);
        await requestApplyProfile(ref);
        final newN = subDiskStats[id]?.nodes ?? oldN;
        showBannerMsg('本地配置「$lbl」校验通过 · $newN 节点就绪', kind: 'success');
        return (
          ok: true,
          okCnt: 1,
          failCnt: 0,
          oldNodes: oldN,
          newNodes: newN,
          title: '「$lbl」本地校验通过',
          detail: 'YAML 配置合法，共 $newN 个有效节点已同步至核心。',
          retryId: 0,
        );
      } catch (e) {
        return (
          ok: false,
          okCnt: 0,
          failCnt: 1,
          oldNodes: oldN,
          newNodes: oldN,
          title: '「$lbl」读取失败',
          detail: '$e',
          retryId: 0,
        );
      }
    }
    try {
      await ref
          .read(profilesActionProvider.notifier)
          .updateProfile(p, showLoading: true);
      await refreshAllSubDiskStats(ref, force: true);
      await syncProfileNodesFromDisk(ref, force: true);
      await requestApplyProfile(ref);
      final newN = subDiskStats[id]?.nodes ?? (subNodeCounts[id] ?? oldN);
      final diff = newN - oldN;
      final diffStr = diff > 0
          ? ' (+$diff)'
          : (diff < 0 ? ' ($diff)' : ' (无变化)');
      final latest = ref.read(profilesProvider).getProfile(id);
      final info = latest?.subscriptionInfo;
      var quotaStr = '';
      if (info != null && info.total > 0) {
        final usedGb = ((info.upload + info.download) / 1073741824.0)
            .toStringAsFixed(1);
        final totGb = (info.total / 1073741824.0).toStringAsFixed(1);
        quotaStr = ' · 流量 $usedGb/$totGb GB';
      }
      showBannerMsg('「$lbl」更新成功 · 节点 $oldN → $newN$diffStr', kind: 'success');
      return (
        ok: true,
        okCnt: 1,
        failCnt: 0,
        oldNodes: oldN,
        newNodes: newN,
        title: '「$lbl」更新成功',
        detail: '节点数 $oldN → $newN$diffStr$quotaStr · 已自动热应用至核心。',
        retryId: 0,
      );
    } catch (e) {
      showBannerMsg('「$lbl」更新失败，已保留缓存节点', kind: 'warn');
      return (
        ok: false,
        okCnt: 0,
        failCnt: 1,
        oldNodes: oldN,
        newNodes: oldN,
        title: '「$lbl」更新失败（已启用缓存兜底）',
        detail: '拉取异常：$e · 已自动保留本地缓存的 $oldN 个节点继续工作。',
        retryId: id,
      );
    }
  }

  static Future<SubSyncOutcome> syncAllSubsWithReport(Ref ref) async {
    final list = ref.read(profilesProvider);
    final urlList = <Profile>[
      for (final p in list)
        if (p.type == ProfileType.url) p,
    ];
    if (urlList.isEmpty) {
      await refreshAllSubDiskStats(ref, force: true);
      await syncProfileNodesFromDisk(ref, force: true);
      await requestApplyProfile(ref);
      return (
        ok: true,
        okCnt: 0,
        failCnt: 0,
        oldNodes: cfgProxyNodes.length,
        newNodes: cfgProxyNodes.length,
        title: '本地配置已同步',
        detail: '当前无远程 URL 订阅，已重新校验本地节点池（共 ${cfgProxyNodes.length} 节点）。',
        retryId: 0,
      );
    }
    final oldPool = cfgProxyNodes.length;
    final ntf = ref.read(profilesProvider.notifier);
    var okCnt = 0, failCnt = 0, firstFailId = 0;
    var failMsg = '';
    for (final p in urlList) {
      try {
        await ref
            .read(profilesActionProvider.notifier)
            .updateProfile(p, showLoading: true);
        okCnt++;
      } catch (e) {
        failCnt++;
        if (firstFailId == 0) {
          firstFailId = p.id;
          failMsg = '「${ntf.labeled(p).realLabel}」$e';
        }
      }
    }
    await refreshAllSubDiskStats(ref, force: true);
    await syncProfileNodesFromDisk(ref, force: true);
    await requestApplyProfile(ref);
    final newPool = cfgProxyNodes.length;
    final diff = newPool - oldPool;
    final diffStr = diff > 0 ? ' (+$diff)' : (diff < 0 ? ' ($diff)' : '');
    if (failCnt > 0) {
      showBannerMsg('同步完成：$okCnt 成功，$failCnt 失败（缓存兜底生效）', kind: 'warn');
      return (
        ok: false,
        okCnt: okCnt,
        failCnt: failCnt,
        oldNodes: oldPool,
        newNodes: newPool,
        title: '批量更新完成：$okCnt 成功，$failCnt 失败',
        detail: '$failMsg · 已保留失败订阅的本地缓存，当前合并池共 $newPool 节点$diffStr。',
        retryId: firstFailId,
      );
    }
    showBannerMsg('全部订阅同步成功 · 合并池 $newPool 节点$diffStr', kind: 'success');
    return (
      ok: true,
      okCnt: okCnt,
      failCnt: 0,
      oldNodes: oldPool,
      newNodes: newPool,
      title: '全部订阅更新完成（$okCnt/${urlList.length} 成功）',
      detail: '合并池节点 $oldPool → $newPool$diffStr，国家白名单与 AI 厂商路由已无感热更新。',
      retryId: 0,
    );
  }

  static Future<SubSyncOutcome> saveSubEdit(
    Ref ref, {
    required int id,
    required String label,
    required String url,
    required String ageKey,
    required bool autoUpdate,
    required int autoMin,
    required String extendKind,
    String? yamlContent,
    required bool syncNow,
  }) async {
    final cur = ref.read(profilesProvider).getProfile(id);
    if (cur == null)
      return (
        ok: false,
        okCnt: 0,
        failCnt: 1,
        oldNodes: 0,
        newNodes: 0,
        title: '保存失败',
        detail: '未找到对应订阅记录',
        retryId: 0,
      );
    final urlChanged =
        cur.type == ProfileType.url && cur.url.trim() != url.trim();
    var next = cur.copyWith(
      label: label.trim(),
      url: cur.type == ProfileType.url ? url.trim() : cur.url,
      ageSecretKey: ageKey.trim(),
      autoUpdate: cur.type == ProfileType.url ? autoUpdate : false,
      autoUpdateDuration: autoMin > 0
          ? Duration(minutes: autoMin)
          : cur.autoUpdateDuration,
    );
    if (yamlContent != null) {
      try {
        next = await next.saveFile(
          Uint8List.fromList(utf8.encode(yamlContent)),
          validate: (path, key) =>
              ref.read(coreHandlerProvider).validateProfile(path, key),
        );
      } catch (e) {
        showBannerMsg('YAML 语法校验未通过：$e', kind: 'error');
        return (
          ok: false,
          okCnt: 0,
          failCnt: 1,
          oldNodes: 0,
          newNodes: 0,
          title: 'YAML 源码校验未通过',
          detail: '$e',
          retryId: 0,
        );
      }
    }
    ref.read(profilesActionProvider.notifier).putProfile(next);
    if (cur.type == ProfileType.url && (syncNow || urlChanged)) {
      return syncOneSubWithReport(ref, id);
    }
    await refreshAllSubDiskStats(ref, force: true);
    await syncProfileNodesFromDisk(ref, force: true);
    await requestApplyProfile(ref);
    final nCnt = subDiskStats[id]?.nodes ?? (subNodeCounts[id] ?? 0);
    showBannerMsg('已保存「${label.trim()}」配置', kind: 'success');
    return (
      ok: true,
      okCnt: 1,
      failCnt: 0,
      oldNodes: nCnt,
      newNodes: nCnt,
      title: '已保存「${label.trim()}」的订阅配置',
      detail:
          '自动更新：${next.autoUpdate ? "每 ${next.autoUpdateDuration.inMinutes} 分钟" : "已关闭"} · 当前共 $nCnt 个节点生效。',
      retryId: 0,
    );
  }

  static Future<void> reorderSub(Ref ref, int id, int delta) async {
    final cur = List<Profile>.from(ref.read(profilesProvider));
    final idx = cur.indexWhere((x) => x.id == id);
    final nIdx = idx + delta;
    if (idx < 0 || nIdx < 0 || nIdx >= cur.length) return;
    final item = cur.removeAt(idx);
    cur.insert(nIdx, item);
    ref.read(profilesProvider.notifier).reorder(cur);
    if (mergeAllSubs && cur.isNotEmpty) {
      final firstEn =
          cur.where((x) => !disabledSubIds.contains(x.id)).firstOrNull ??
          cur.first;
      disabledSubIds.remove(firstEn.id);
      ref.read(currentProfileIdProvider.notifier).value = firstEn.id;
    }
    await syncProfileNodesFromDisk(ref, force: true);
    await requestApplyProfile(ref);
  }

  static Future<void> deleteSubById(Ref ref, int id) async {
    disabledSubIds.remove(id);
    subDiskStats.remove(id);
    subNodeCounts.remove(id);
    subRegNodeCounts.remove(id);
    countrySubPref.removeWhere((_, v) => v == id);
    await ref.read(profilesActionProvider.notifier).deleteProfile(id);
    final remProfs = ref.read(profilesProvider);
    if (remProfs.isNotEmpty) {
      if (mergeAllSubs) {
        final firstEn =
            remProfs.where((x) => !disabledSubIds.contains(x.id)).firstOrNull ??
            remProfs.first;
        disabledSubIds.remove(firstEn.id);
        ref.read(currentProfileIdProvider.notifier).value = firstEn.id;
      } else if (ref.read(currentProfileIdProvider) == null ||
          !remProfs.any((x) => x.id == ref.read(currentProfileIdProvider))) {
        ref.read(currentProfileIdProvider.notifier).value = remProfs.first.id;
      }
    }
    await savePrefs();
    await refreshAllSubDiskStats(ref, force: true);
    await syncProfileNodesFromDisk(ref, force: true);
    if (ref.read(profilesProvider).isNotEmpty) {
      await requestApplyProfile(ref);
    } else {
      cfgProxyNodes = const <(String, String)>[];
      providerNodesPending = false;
      cfgRegs.clear();
    }
  }

  static Map<String, int> countrySubPref = <String, int>{};
  static final Map<String, int> nodeSubId = <String, int>{};
  static final Map<String, int> fpSubId = <String, int>{};
  static final Map<int, Map<String, int>> subRegNodeCounts =
      <int, Map<String, int>>{};
  static int primaryMergedSubId = 0;
  static void Function(String msg, String kind)? onBottomToast;
  static int activePrefSubIdOf(String rc) {
    if (!mergeAllSubs || rc.isEmpty) return 0;
    final pid = countrySubPref[rc] ?? 0;
    if (pid <= 0 || disabledSubIds.contains(pid)) return 0;
    if (knownSubs.isNotEmpty && !knownSubs.any((s) => s.$1 == pid)) return 0;
    return pid;
  }

  static String activePrefSubLabelOf(String rc) {
    final pid = activePrefSubIdOf(rc);
    if (pid <= 0) return '';
    for (final s in knownSubs) {
      if (s.$1 == pid) return s.$2;
    }
    return '';
  }

  static bool isPrefSubNode(String rc, String node) {
    final pid = activePrefSubIdOf(rc);
    return pid > 0 && nodeSubId[node] == pid;
  }

  static List<String> prefNodesOf(String rc, Iterable<String> rNs) {
    final pid = activePrefSubIdOf(rc);
    if (pid <= 0) return const <String>[];
    return <String>[
      for (final n in rNs)
        if (nodeSubId[n] == pid) n,
    ];
  }

  static List<String> orderNodesBySubPref(String rc, Iterable<String> rNs) {
    final pid = activePrefSubIdOf(rc);
    if (pid <= 0) return rNs.toList();
    final hi = <String>[];
    final lo = <String>[];
    for (final n in rNs) {
      if (nodeSubId[n] == pid) {
        hi.add(n);
      } else {
        lo.add(n);
      }
    }
    return hi.isEmpty ? lo : <String>[...hi, ...lo];
  }

  static Map<String, List<String>> countryExtraRoutes =
      <String, List<String>>{};
  static Map<String, String> countryRouteMode = <String, String>{};
  static List<CatalogApp> cachedCatalogApps = const <CatalogApp>[];
  static String wlCountryGroup(String rc) => '🎯 极简-国白-$rc';
  static String wlExitTargetOf(String rc) {
    if (rc == 'DIRECT') return 'DIRECT';
    if (rc == 'FOLLOW' || rc.isEmpty) return hubGroup;
    final ex = countryExtraRoutes[rc];
    if (ex != null && ex.isNotEmpty) return wlCountryGroup(rc);
    return exitTargetOf(rc);
  }

  static final RegExp _winSkipLnkRx = RegExp(
    r'(uninstall|卸载|移除|帮助|help|readme|说明|website|官网|update|updater|repair|修复|诊断|license)',
    caseSensitive: false,
  );
  static final RegExp _winSkipExeRx = RegExp(
    r'^(unins\d*|uninstall.*|setup.*|install.*|update|updater|squirrel|elevate|crashpad.*|crashreporter.*|createdump|cmd|powershell|pwsh|conhost|msiexec|rundll32|regsvr32|explorer|taskmgr|mmc|svchost|consent|dllhost|backgroundtaskhost)\.exe$',
    caseSensitive: false,
  );
  static final RegExp _asciiWinExeRx = RegExp(
    r'[A-Za-z]:\\[^\x00-\x1f"<>|*?\r\n]{2,220}?\.exe',
    caseSensitive: false,
  );
  static String _extractExeFromLnkBytes(Uint8List b) {
    final cands = <String>[];
    final latin = String.fromCharCodes(
      b.map((x) => (x >= 32 && x < 127) ? x : 0),
    );
    for (final m in _asciiWinExeRx.allMatches(latin)) {
      final p = m.group(0)!.trim();
      if (p.isNotEmpty && !cands.contains(p)) cands.add(p);
    }
    for (final off in const <int>[0, 1]) {
      final sb = StringBuffer();
      for (var i = off; i + 1 < b.length; i += 2) {
        final code = b[i] | (b[i + 1] << 8);
        if (code >= 32 && code != 0xFFFD && code < 0xD800) {
          sb.writeCharCode(code);
        } else {
          sb.writeCharCode(0);
        }
      }
      for (final m in _asciiWinExeRx.allMatches(sb.toString())) {
        final p = m.group(0)!.trim();
        if (p.isNotEmpty && !cands.contains(p)) cands.add(p);
      }
    }
    String fallback = '';
    for (final c in cands) {
      final base = c.split(RegExp(r'[/\\]')).last;
      if (_winSkipExeRx.hasMatch(base) || isSelfProcess(base)) continue;
      try {
        if (File(c).existsSync()) return c;
      } catch (_) {}
      if (fallback.isEmpty) fallback = c;
    }
    return fallback;
  }

  static Future<List<CatalogApp>> scanAllInstalledApps(Ref ref) async {
    if (Platform.isAndroid) {
      final raw = await loadApps(ref);
      final seen = <String>{};
      final out = <CatalogApp>[];
      for (final a in raw) {
        final k = 'pkg:${a.pkg.toLowerCase()}';
        if (!seen.add(k)) continue;
        out.add((
          id: k,
          label: a.label,
          ident: a.pkg,
          pkg: a.pkg,
          exe: '',
          path: '',
          dir: '',
          isMobile: true,
          system: a.system,
        ));
      }
      for (final w in appRules) {
        if (w.pkg.isNotEmpty) {
          final k = 'pkg:${w.pkg.toLowerCase()}';
          if (seen.add(k)) {
            out.add((
              id: k,
              label: w.label.isNotEmpty ? w.label : w.pkg,
              ident: w.pkg,
              pkg: w.pkg,
              exe: '',
              path: '',
              dir: '',
              isMobile: true,
              system: false,
            ));
          }
        }
      }
      cachedCatalogApps = out;
      return out;
    }
    final byKey = <String, CatalogApp>{};
    void putDesktop({
      required String label,
      required String exe,
      required String path,
      bool system = false,
      bool preferLabel = false,
    }) {
      final clnExe = exe.trim().split(RegExp(r'[/\\]')).last;
      if (clnExe.isEmpty ||
          isSelfProcess(clnExe) ||
          isOsNoiseProcess(clnExe) ||
          isOsTreeStopBoundary(clnExe))
        return;
      if (Platform.isWindows && _winSkipExeRx.hasMatch(clnExe)) return;
      final dir = path.isNotEmpty ? safeDir(path) : '';
      final key = Platform.isMacOS && dir.toLowerCase().endsWith('.app')
          ? 'dir:${dir.toLowerCase()}'
          : 'exe:${clnExe.toLowerCase()}';
      final ident = Platform.isMacOS && dir.toLowerCase().endsWith('.app')
          ? dir.split('/').last
          : clnExe;
      final cleanLbl = label.trim().isNotEmpty
          ? label.trim()
          : ident.replaceAll(RegExp(r'\.(exe|app)$', caseSensitive: false), '');
      final prev = byKey[key];
      if (prev == null) {
        byKey[key] = (
          id: key,
          label: cleanLbl,
          ident: ident,
          pkg: '',
          exe: clnExe,
          path: path,
          dir: dir,
          isMobile: false,
          system: system,
        );
      } else if (preferLabel || (prev.path.isEmpty && path.isNotEmpty)) {
        byKey[key] = (
          id: key,
          label: preferLabel ? cleanLbl : prev.label,
          ident: prev.ident,
          pkg: '',
          exe: prev.exe.isNotEmpty ? prev.exe : clnExe,
          path: path.isNotEmpty ? path : prev.path,
          dir: dir.isNotEmpty ? dir : prev.dir,
          isMobile: false,
          system: prev.system && system,
        );
      }
    }

    if (cachedCatalogApps.isNotEmpty &&
        _lastDesktopScanAt != null &&
        DateTime.now().difference(_lastDesktopScanAt!).inSeconds < 30) {
      return cachedCatalogApps;
    }
    _lastDesktopScanAt = DateTime.now();
    if (Platform.isWindows) {
      final env = Platform.environment;
      final lnkRoots = <String>[
        if ((env['APPDATA'] ?? '').isNotEmpty)
          '${env['APPDATA']}\\Microsoft\\Windows\\Start Menu\\Programs',
        if ((env['ProgramData'] ?? '').isNotEmpty)
          '${env['ProgramData']}\\Microsoft\\Windows\\Start Menu\\Programs',
        if ((env['USERPROFILE'] ?? '').isNotEmpty)
          '${env['USERPROFILE']}\\Desktop',
        if ((env['PUBLIC'] ?? '').isNotEmpty) '${env['PUBLIC']}\\Desktop',
      ];
      final deskRows = await Isolate.run(() {
        final rows = <(String, String, String)>[];
        void walkLnk(Directory d, int depth) {
          if (depth > 3) return;
          List<FileSystemEntity> items;
          try {
            items = d.listSync(followLinks: false);
          } catch (_) {
            return;
          }
          for (final ent in items) {
            if (ent is Directory) {
              walkLnk(ent, depth + 1);
            } else if (ent is File && ent.path.toLowerCase().endsWith('.lnk')) {
              final stem = ent.uri.pathSegments.last
                  .replaceAll(RegExp(r'\.lnk$', caseSensitive: false), '')
                  .trim();
              if (stem.isEmpty || _winSkipLnkRx.hasMatch(stem)) continue;
              try {
                final len = ent.lengthSync();
                if (len <= 0 || len > 131072) continue;
                final target = _extractExeFromLnkBytes(ent.readAsBytesSync());
                if (target.isNotEmpty) {
                  final exe = target.split(RegExp(r'[/\\]')).last;
                  rows.add((stem, exe, target));
                }
              } catch (_) {}
            }
          }
        }

        for (final r in lnkRoots) {
          if (r.startsWith(r'\\')) continue;
          final d = Directory(r);
          if (d.existsSync()) walkLnk(d, 0);
        }
        return rows;
      });
      for (final it in deskRows) {
        putDesktop(label: it.$1, exe: it.$2, path: it.$3, preferLabel: true);
      }
    }
    for (final w in appRules) {
      if (w.exe.isNotEmpty) putDesktop(label: w.label, exe: w.exe, path: w.dir);
    }
    for (final v in vendors) {
      if (v.id.startsWith('custom_')) continue;
      for (final ca in v.customApps) {
        if (ca.exe.isNotEmpty)
          putDesktop(label: ca.label, exe: ca.exe, path: ca.dir);
      }
    }
    final list = byKey.values.toList()
      ..sort(
        (a, b) => a.system != b.system
            ? (a.system ? 1 : -1)
            : a.label.toLowerCase().compareTo(b.label.toLowerCase()),
      );
    cachedCatalogApps = list;
    return list;
  }

  static const String probeGroup = '🎯 极简-探针0';
  static String probeGroupAt(int i) => '🎯 极简-探针$i';
  static bool isProbeGroup(String g) => g.startsWith('🎯 极简-探针');
  static final _RpcGate _whoamiGate = _RpcGate(8);
  static final Map<String, String> ipGeoCache = <String, String>{};
  static final Map<String, String> nodeExitCache = <String, String>{};
  static final Map<String, String> whoamiFpCache = <String, String>{};
  static final Map<String, String> proxyFpByName = <String, String>{};
  static bool autoWhoamiDaily = true;
  static String lastWhoamiDate = '';
  static String lastWhoamiAt = '';
  static bool whoamiRunning = false;
  static int whoamiDone = 0;
  static int whoamiTotal = 0;
  static bool mergeAllSubs = true;
  static Set<int> disabledSubIds = <int>{};
  static List<(int, String)> knownSubs = <(int, String)>[];
  static final Map<int, int> subNodeCounts = <int, int>{};
  static List<Map<String, dynamic>> mergedSubProxies = <Map<String, dynamic>>[];
  static Map<String, Map<String, dynamic>> mergedSubProviders =
      <String, Map<String, dynamic>>{};
  static String _lastDiskSig = '';
  static String todayStr() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  static String nowShortStr() {
    final d = DateTime.now();
    return '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  static _Mmdb? _mmdb;
  static String _geoDatPath = '';
  static bool _geoInitDone = false;
  static bool _isPrivOrCf(InternetAddress a) {
    final r = a.rawAddress;
    if (r.length == 4) {
      final b0 = r[0],
          b1 = r[1],
          u = (b0 << 24) | (b1 << 16) | (r[2] << 8) | r[3];
      if (b0 == 0 ||
          b0 == 10 ||
          b0 == 127 ||
          b0 >= 224 ||
          (b0 == 192 && b1 == 168) ||
          (b0 == 172 && b1 >= 16 && b1 <= 31) ||
          (b0 == 100 && b1 >= 64 && b1 <= 127) ||
          (b0 == 169 && b1 == 254) ||
          (b0 == 198 && (b1 == 18 || b1 == 19)))
        return true;
      for (final (net, mask) in const <(int, int)>[
        (0x68100000, 0xFFF00000),
        (0xAC400000, 0xFFF80000),
        (0xA29E0000, 0xFFFE0000),
        (0xC6298000, 0xFFFF8000),
        (0x8D654000, 0xFFFFC000),
        (0x6CA2C000, 0xFFFFC000),
        (0xBC726000, 0xFFFFF000),
        (0xBE5DF000, 0xFFFFF000),
        (0x6715F400, 0xFFFFFC00),
        (0xC5EAF000, 0xFFFFFC00),
      ]) {
        if ((u & mask) == net) return true;
      }
      return false;
    }
    if (r.length == 16)
      return a.isLoopback ||
          a.isLinkLocal ||
          (r[0] & 0xFE) == 0xFC ||
          (r[0] == 0x26 && r[1] == 0x06 && r[2] == 0x47 && r[3] == 0x00);
    return false;
  }

  static Future<void> ensureGeoIpLoaded() async {
    if (_geoInitDone && (_mmdb != null || _geoDatPath.isNotEmpty)) return;
    _geoInitDone = true;
    try {
      final h = await appPath.homeDirPath, dir = Directory(h);
      if (!dir.existsSync()) return;
      File? mmdbF;
      for (final nm in const <String>[
        'GEOIP.metadb',
        'geoip.metadb',
        'Country.mmdb',
        'country.mmdb',
        'GeoIP.mmdb',
        'geoip.mmdb',
      ]) {
        final f = File('$h/$nm');
        if (f.existsSync() && f.lengthSync() > 1024) {
          mmdbF = f;
          break;
        }
      }
      for (final e in dir.listSync(followLinks: false)) {
        if (e is! File) continue;
        final low = e.path.split(RegExp(r'[/\\]')).last.toLowerCase();
        if (mmdbF == null &&
            (low.endsWith('.metadb') ||
                (low.endsWith('.mmdb') && !low.contains('asn'))) &&
            e.lengthSync() > 1024)
          mmdbF = e;
        if (_geoDatPath.isEmpty && low == 'geoip.dat' && e.lengthSync() > 1024)
          _geoDatPath = e.path;
      }
      if (mmdbF != null) {
        final raw = await mmdbF.readAsBytes();
        _mmdb = await Isolate.run(() => _Mmdb.tryParse(raw));
      }
    } catch (_) {}
  }

  static String lookupIpSync(String rawIp) {
    final ip = rawIp.trim();
    if (ip.isEmpty) return '';
    final hit = ipGeoCache[ip];
    if (hit != null && hit.isNotEmpty) return hit;
    final a = InternetAddress.tryParse(ip);
    if (a == null) return '';
    if (_isPrivOrCf(a)) return ipGeoCache[ip] = 'ANYCAST';
    final mm = _mmdb;
    if (mm != null) {
      final cc = mm.lookupRaw(a.rawAddress);
      if (cc.isNotEmpty) return ipGeoCache[ip] = cc;
    }
    return '';
  }

  static Future<void> scanGeoDatBatch(Iterable<String> ips) async {
    if (_mmdb != null || _geoDatPath.isEmpty) return;
    final targets = <String, Uint8List>{};
    for (final ip in ips) {
      if (ipGeoCache.containsKey(ip)) continue;
      final a = InternetAddress.tryParse(ip);
      if (a == null) continue;
      if (_isPrivOrCf(a)) {
        ipGeoCache[ip] = 'ANYCAST';
        continue;
      }
      targets[ip] = a.rawAddress;
    }
    if (targets.isEmpty) return;
    final datPath = _geoDatPath, reqMap = Map<String, Uint8List>.from(targets);
    try {
      final hits = await Isolate.run(() {
        final found = <String, String>{},
            buf = File(datPath).readAsBytesSync(),
            targets = Map<String, Uint8List>.from(reqMap),
            tmp = <int>[0];
        int rdVar(int o) {
          var v = 0, sh = 0;
          while (o < buf.length) {
            final b = buf[o++];
            v |= (b & 0x7F) << sh;
            if ((b & 0x80) == 0) break;
            sh += 7;
          }
          tmp[0] = v;
          return o;
        }

        var o = 0;
        while (o < buf.length && targets.isNotEmpty) {
          o = rdVar(o);
          if ((tmp[0] & 7) != 2) break;
          o = rdVar(o);
          final eEnd = o + tmp[0];
          if (eEnd > buf.length) break;
          var eo = o, cc = '';
          while (eo < eEnd) {
            eo = rdVar(eo);
            final fn = tmp[0] >> 3, wt = tmp[0] & 7;
            if (wt == 2) {
              eo = rdVar(eo);
              final fLen = tmp[0];
              if (fn == 1) {
                cc = utf8
                    .decode(buf.sublist(eo, eo + fLen), allowMalformed: true)
                    .trim()
                    .toUpperCase();
                if (cc == 'UK') cc = 'GB';
              } else if (fn == 2 &&
                  (cc.length == 2 ||
                      cc == 'CLOUDFLARE' ||
                      cc == 'FASTLY' ||
                      cc == 'CLOUDFRONT' ||
                      cc == 'PRIVATE')) {
                var co = eo, ipOff = -1, ipLen = 0, pfx = -1;
                final cEnd = eo + fLen;
                while (co < cEnd) {
                  co = rdVar(co);
                  final cFn = tmp[0] >> 3, cWt = tmp[0] & 7;
                  if (cWt == 2 && cFn == 1) {
                    co = rdVar(co);
                    ipLen = tmp[0];
                    ipOff = co;
                    co += ipLen;
                  } else if (cWt == 0 && cFn == 2) {
                    co = rdVar(co);
                    pfx = tmp[0];
                  } else if (cWt == 0) {
                    co = rdVar(co);
                  } else if (cWt == 2) {
                    co = rdVar(co);
                    co += tmp[0];
                  } else
                    break;
                }
                if (ipOff >= 0 && (ipLen == 4 || ipLen == 16) && pfx >= 0) {
                  final fullB = pfx >> 3,
                      remB = pfx & 7,
                      mask = remB == 0 ? 0 : ((0xFF << (8 - remB)) & 0xFF),
                      matched = <String>[];
                  targets.forEach((k, raw) {
                    if (raw.length != ipLen) return;
                    for (var bi = 0; bi < fullB; bi++) {
                      if (raw[bi] != buf[ipOff + bi]) return;
                    }
                    if (remB > 0 &&
                        ((raw[fullB] ^ buf[ipOff + fullB]) & mask) != 0)
                      return;
                    found[k] = cc.length == 2 ? cc : 'ANYCAST';
                    if (cc.length == 2) matched.add(k);
                  });
                  for (final mk in matched) {
                    targets.remove(mk);
                  }
                }
              }
              eo += fLen;
            } else if (wt == 0) {
              eo = rdVar(eo);
            } else
              break;
          }
          o = eEnd;
        }
        return found;
      });
      ipGeoCache.addAll(hits);
    } catch (_) {}
  }

  static Future<void> fetchOnlineGeoBatch(
    Iterable<String> rawIps, {
    int proxyPort = 0,
    bool force = false,
    int limit = 40,
  }) async {
    final todo = <String>[];
    for (final ip in rawIps) {
      if (ip.isEmpty) continue;
      if (!force && (ipGeoCache[ip] ?? '').isNotEmpty) continue;
      final a = InternetAddress.tryParse(ip);
      if (a != null && !_isPrivOrCf(a) && !todo.contains(ip)) todo.add(ip);
    }
    if (todo.isEmpty) return;
    final pMode = proxyPort > 0 ? 'PROXY 127.0.0.1:$proxyPort' : 'DIRECT';
    final rem = todo
        .where(
          (x) => force
              ? !(ipGeoCache[x] != null && ipGeoCache[x]!.length == 2)
              : (ipGeoCache[x] ?? '').isEmpty,
        )
        .toList();
    if (rem.isEmpty) return;
    final hc = HttpClient()
      ..connectionTimeout = const Duration(milliseconds: 2200)
      ..findProxy = (_) => pMode;
    try {
      for (final ip in rem.take(limit)) {
        try {
          final req = await hc
              .getUrl(Uri.https('api.country.is', '/$ip'))
              .timeout(const Duration(milliseconds: 2200));
          req.persistentConnection = false;
          final resp = await req.close().timeout(
            const Duration(milliseconds: 2200),
          );
          final d = jsonDecode(
            await utf8.decoder
                .bind(resp)
                .join()
                .timeout(const Duration(milliseconds: 2000)),
          );
          if (d is Map && '${d['country'] ?? ''}'.trim().length == 2) {
            final c0 = '${d['country']}'.trim().toUpperCase();
            ipGeoCache[ip] = c0 == 'UK' ? 'GB' : c0;
            continue;
          }
        } catch (_) {}
        try {
          final req = await hc
              .getUrl(Uri.https('ipwho.is', '/$ip'))
              .timeout(const Duration(milliseconds: 2200));
          req.persistentConnection = false;
          final resp = await req.close().timeout(
            const Duration(milliseconds: 2200),
          );
          final d = jsonDecode(
            await utf8.decoder
                .bind(resp)
                .join()
                .timeout(const Duration(milliseconds: 2000)),
          );
          if (d is Map && d['success'] == true) {
            final c0 = '${d['country_code'] ?? ''}'.trim().toUpperCase();
            final conn = d['connection'];
            final org = conn is Map
                ? '${conn['org'] ?? ''} ${conn['isp'] ?? ''}'.toLowerCase()
                : '';
            if (c0.length == 2) {
              ipGeoCache[ip] =
                  (org.contains('cloudflare') ||
                      org.contains('fastly') ||
                      org.contains('cloudfront') ||
                      org.contains('akamai'))
                  ? 'ANYCAST'
                  : (c0 == 'UK' ? 'GB' : c0);
            }
          }
        } catch (_) {}
      }
    } finally {
      hc.close(force: true);
    }
  }

  static int _detectMixedPort(Ref ref) {
    try {
      final p = (ref.read(patchClashConfigProvider) as dynamic).mixedPort;
      if (p is int && p > 0 && p < 65536) return p;
    } catch (_) {}
    for (final lg in readLogs(ref).reversed) {
      final m = RegExp(
        r'Mixed\(http\+socks\)\s+proxy\s+listening\s+at:\s*[^:\s]+:(\d+)',
      ).firstMatch(lg.payload);
      if (m != null) {
        final v = int.tryParse(m.group(1)!);
        if (v != null && v > 0) return v;
      }
    }
    return 7890;
  }

  static String? _whoamiEntry(String n) {
    final e1 = nodeExitCache[n];
    if (e1 != null && e1.contains('|')) return e1;
    final fp = proxyFpByName[n];
    if (fp != null && fp.isNotEmpty) {
      final e2 = whoamiFpCache[fp];
      if (e2 != null && e2.contains('|')) return e2;
    }
    return null;
  }

  static String whoamiExitIpOf(String n) {
    final e = _whoamiEntry(n);
    if (e == null) return '';
    final ip = e.split('|').first.trim();
    return InternetAddress.tryParse(ip) != null ? ip : '';
  }

  static Future<int> runWhoAmIAllNodes(
    Ref ref, {
    required List<String> candidates,
    VoidCallback? onProgress,
  }) async {
    final cleanCandidates = prioritizeNodesForIoa(
      candidates.where((n) => !isIoaFallbackProxyName(n)),
    );
    if (whoamiRunning || !isRunning(ref) || cleanCandidates.isEmpty) return 0;
    whoamiRunning = true;
    whoamiDone = 0;
    whoamiTotal = cleanCandidates.length;
    onProgress?.call();
    var updated = 0;
    try {
      await ensureGeoIpLoaded();
      final mp = _detectMixedPort(ref);
      final geoPort = effectiveScopedPort(ref);
      final dMap = <String, int>{};
      for (var i = 0; i < cleanCandidates.length; i += 8) {
        final batch = cleanCandidates.skip(i).take(8).toList();
        final rs = await Future.wait(
          batch.map((n) async {
            if (lastDetectedIoaRunning && isUdpOnlyProxyName(n)) {
              return -1;
            }
            try {
              final r = await _whoamiGate.run(
                () => ref
                    .read(coreHandlerProvider)
                    .testDelay(
                      TestDelayParams(
                        proxyName: n,
                        testUrl: probeUrl,
                        timeout: 2300,
                      ),
                    )
                    .timeout(const Duration(milliseconds: 2500)),
              );
              return r.value ?? -1;
            } catch (_) {
              return -1;
            }
          }),
        );
        for (var j = 0; j < batch.length; j++) {
          dMap[batch[j]] = rs[j];
        }
      }
      final alive = <String>[
        for (final n in cleanCandidates)
          if ((dMap[n] ?? 0) > 0) n,
      ];
      final dead = <String>[
        for (final n in cleanCandidates)
          if ((dMap[n] ?? 0) <= 0 &&
              !(lastDetectedIoaRunning && isUdpOnlyProxyName(n)))
            n,
      ];
      final queue = <String>[
        ...alive,
        if (alive.isEmpty || dead.length <= 16) ...dead,
      ];
      final skipped = cleanCandidates.length - queue.length;
      if (skipped > 0) {
        whoamiDone = skipped;
        onProgress?.call();
      }
      final hitIps = <String, String>{};
      var qIdx = 0, lastEmit = 0;
      const echoHosts = <List<(String, String)>>[
        [('checkip.amazonaws.com', '/'), ('api.ipify.org', '/')],
        [('ipv4.icanhazip.com', '/'), ('v4.ident.me', '/')],
        [('icanhazip.com', '/'), ('ident.me', '/')],
        [('api64.ipify.org', '/'), ('wtfismyip.com', '/text')],
      ];
      Future<void> worker(int lane) async {
        final grp = probeGroupAt(lane), hosts = echoHosts[lane];
        try {
          while (isRunning(ref)) {
            if (qIdx >= queue.length) break;
            final nm = queue[qIdx++];
            final fastSkip = (dMap[nm] ?? 0) <= 0;
            try {
              final sw = await _whoamiGate.run(
                () => ref
                    .read(coreHandlerProvider)
                    .changeProxy(
                      ChangeProxyParams(groupName: grp, proxyName: nm),
                    ),
              );
              if (sw.message.isNotEmpty) {
                whoamiDone++;
                continue;
              }
            } catch (_) {
              whoamiDone++;
              continue;
            }
            await Future<void>.delayed(const Duration(milliseconds: 35));
            var exIp = '';
            final tmo = Duration(milliseconds: fastSkip ? 1500 : 2500);
            for (final (h, pth) in hosts) {
              final hc = HttpClient()
                ..connectionTimeout = tmo
                ..idleTimeout = Duration.zero
                ..findProxy = (_) => 'PROXY 127.0.0.1:$mp';
              try {
                final req = await hc.getUrl(Uri.https(h, pth)).timeout(tmo);
                req.persistentConnection = false;
                final resp = await req.close().timeout(tmo);
                final rawTxt =
                    (await utf8.decoder
                            .bind(resp)
                            .join()
                            .timeout(const Duration(milliseconds: 1800)))
                        .trim()
                        .split(RegExp(r'\s+'))
                        .first;
                if (InternetAddress.tryParse(rawTxt) != null) {
                  exIp = rawTxt;
                  break;
                }
              } catch (_) {
              } finally {
                hc.close(force: true);
              }
              if (fastSkip) break;
            }
            if (exIp.isNotEmpty) hitIps[nm] = exIp;
            whoamiDone++;
            final msNow = DateTime.now().millisecondsSinceEpoch;
            if (msNow - lastEmit >= 220 || whoamiDone >= whoamiTotal) {
              lastEmit = msNow;
              onProgress?.call();
            }
          }
        } finally {
          try {
            await _whoamiGate.run(
              () => ref
                  .read(coreHandlerProvider)
                  .changeProxy(
                    ChangeProxyParams(groupName: grp, proxyName: hubGroup),
                  ),
            );
          } catch (_) {}
        }
      }

      await Future.wait(<Future<void>>[for (var k = 0; k < 4; k++) worker(k)]);
      if (hitIps.isNotEmpty) {
        final uniq = hitIps.values.toSet();
        await fetchOnlineGeoBatch(
          uniq,
          proxyPort: geoPort,
          force: true,
          limit: 200,
        );
        await scanGeoDatBatch(uniq);
        hitIps.forEach((nm, exIp) {
          var cc = ipGeoCache[exIp] ?? '';
          if (cc.isEmpty || cc == 'ANYCAST') {
            final a = InternetAddress.tryParse(exIp), mm = _mmdb;
            final local = a != null && mm != null && !_isPrivOrCf(a)
                ? mm.lookupRaw(a.rawAddress)
                : '';
            cc = local.isNotEmpty ? local : lookupIpSync(exIp);
          }
          if (cc.length == 2 && cc != 'CN' && cc != 'ANYCAST') {
            final val = '$exIp|$cc';
            nodeExitCache
              ..remove(nm)
              ..[nm] = val;
            final fp = proxyFpByName[nm];
            if (fp != null && fp.isNotEmpty) {
              whoamiFpCache
                ..remove(fp)
                ..[fp] = val;
            }
            updated++;
          }
        });
      }
      lastWhoamiDate = todayStr();
      lastWhoamiAt = nowShortStr();
      try {
        final h = await appPath.homeDirPath;
        await File('$h/profiles/blueclash_whoami_exits.json').writeAsString(
          jsonEncode(<String, dynamic>{
            'updatedAt': lastWhoamiAt,
            'date': lastWhoamiDate,
            'exits': nodeExitCache,
          }),
        );
      } catch (_) {}
      cfgRegs
        ..clear()
        ..addAll(<String>[
          for (final p in cfgProxyNodes)
            resolveReg(p.$1, p.$2, resolvedNodeIpCache[p.$1] ?? '').$1,
        ]);
      await savePrefs();
      _lastDiskSig = '';
      await refreshAllSubDiskStats(ref, force: true);
      await requestApplyProfile(ref, onStatusChanged: onProgress);
      return updated;
    } finally {
      whoamiRunning = false;
      onProgress?.call();
    }
  }

  static Map<String, String> _newestOf(Map<String, String> m, int n) =>
      <String, String>{
        for (final e in m.entries.skip(m.length > n ? m.length - n : 0))
          e.key: e.value,
      };

  static String _flagOfIso(String cc) =>
      (cc.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(cc))
      ? String.fromCharCodes(<int>[
          0x1F1E6 + cc.codeUnitAt(0) - 65,
          0x1F1E6 + cc.codeUnitAt(1) - 65,
        ])
      : '🌐';
  static (String, String) _byIso(String cc) {
    final c0 = cc == 'UK' ? 'GB' : cc;
    for (final (c, l, _) in rDefs) {
      if (c == c0) return (c, l);
    }
    return (c0, dynRegLbls[c0] ??= '${_flagOfIso(c0)} $c0');
  }

  static bool _hasTransitHint(String n) =>
      RegExp(r'(中转|入口|专线|relay|transit)', caseSensitive: false).hasMatch(n);
  static String _stripTransitTag(String n) => n
      .replaceAll(
        RegExp(
          r'[（(\[【][^）)\]】]*(?:中转|入口|relay|transit)[^）)\]】]*[）)\]】]',
          caseSensitive: false,
        ),
        ' ',
      )
      .replaceAll(
        RegExp(r'[\u4e00-\u9fa5A-Za-z]{1,4}(?:中转|入口)', caseSensitive: false),
        ' ',
      )
      .trim();
  static (String, String) resolveReg(String n, String srv, String resolvedIp) {
    final ex = _whoamiEntry(n);
    if (ex != null) {
      final cc = ex.split('|').last.trim().toUpperCase();
      if (cc.length == 2 && cc != 'CN' && cc != 'ANYCAST') return _byIso(cc);
    }
    if (_hasTransitHint(n)) {
      final cln = _stripTransitTag(n);
      if (cln.isNotEmpty) {
        final tr = detReg(cln, '');
        if (tr.$1 != 'OTHER') return tr;
      }
    }
    for (final cand in <String>[resolvedIp.trim(), srv.trim()]) {
      if (cand.isEmpty) continue;
      final cc = lookupIpSync(cand);
      if (cc.length == 2 && cc != 'CN' && cc != 'ANYCAST') return _byIso(cc);
    }
    final svKey = srv.trim().toLowerCase();
    if (svKey.isNotEmpty) {
      final sHit = ipGeoCache['srv:$svKey'];
      if (sHit != null && sHit.length == 2 && sHit != 'CN' && sHit != 'ANYCAST')
        return _byIso(sHit);
    }
    return detReg(_stripTransitTag(n), srv);
  }

  static const String brandName = 'BlueClash';
  static const String appVersion = '3.0.0';
  static const String appBuildDate = '2026-12-05';
  static const String repoUrl = 'https://github.com/$repository';
  static const String upstreamRepoUrl = 'https://github.com/chen08209/FlClash';
  static const String coreRepoUrl = 'https://github.com/MetaCubeX/mihomo';
  static const String hubGroup = '🎯 极简-代理主干';
  static String regGroup(String rc) => '🎯 极简-$rc';
  static String custCatGroup(String id) => '🎯 极简-自定-$id';
  static final Map<String, String> custBakEx = <String, String>{
    'custom_default': 'HK',
  };
  static final Map<String, String> custActiveEx = <String, String>{};
  static String effVendorExitCode(VendorSpec v) {
    final hi = v.defEx == 'DIRECT' ? 'FOLLOW' : v.defEx;
    if (!v.id.startsWith('custom_')) return hi;
    final lo = (custBakEx[v.id] ?? '').trim();
    final cur = (custActiveEx[v.id] ?? '').trim();
    return (lo.isNotEmpty && lo != hi && cur == lo) ? lo : hi;
  }

  static String custTargetRegGroup(VendorSpec v) =>
      exitTargetOf(effVendorExitCode(v));
  static bool isManagedGroup(String name) => name.startsWith('🎯 极简-');
  static const List<String> _defFb = <String>[
    'HK',
    'SG',
    'TW',
    'JP',
    'KR',
    'MY',
    'PH',
    'TH',
    'VN',
    'ID',
    'IN',
    'US',
    'GB',
    'DE',
    'FR',
    'NL',
    'CA',
    'AU',
  ];
  static final Set<String> cfgRegs = <String>{};
  static final Map<String, String> dynRegLbls = <String, String>{};
  static List<(String, String)> cfgProxyNodes = const <(String, String)>[];
  static final Map<String, String> proxyTypeByName = <String, String>{};
  static final Set<String> udpOnlyProxyNames = <String>{};

  static const Set<String> _udpOnlyProxyTypes = <String>{
    'hysteria',
    'hysteria2',
    'hy2',
    'tuic',
    'wireguard',
    'wg',
    'shadowquic',
    'masque',
  };

  static bool isUdpOnlyProxyType(String rawType) {
    final t = rawType.trim().toLowerCase();
    return t.isNotEmpty && _udpOnlyProxyTypes.contains(t);
  }

  static bool isUdpOnlyProxyMap(Map p) {
    final t = '${p['type'] ?? ''}'.trim().toLowerCase();
    if (_udpOnlyProxyTypes.contains(t)) return true;
    final net = '${p['network'] ?? p['transport'] ?? ''}'.trim().toLowerCase();
    if (net == 'quic' || net == 'kcp' || net == 'mkcp') return true;
    if (t == 'mieru' && net == 'udp') return true;
    return false;
  }

  static bool isUdpOnlyProxyName(String name) =>
      udpOnlyProxyNames.contains(name);

  static bool isIoaFallbackProxyName(String name) =>
      name.isNotEmpty &&
      (name == ioaHttpFallbackName ||
          (activeIoaFallbackProxyName.isNotEmpty &&
              name == activeIoaFallbackProxyName));

  static void recordProxyTypeFromMap(String name, Map p) {
    final t = '${p['type'] ?? ''}'.trim().toLowerCase();
    if (t.isNotEmpty) proxyTypeByName[name] = t;
    if (isUdpOnlyProxyMap(p)) {
      udpOnlyProxyNames.add(name);
    } else {
      udpOnlyProxyNames.remove(name);
    }
  }

  static void syncProxyTypesFromGroups(Ref ref) {
    try {
      for (final g in ref.read(groupsProvider)) {
        for (final p in g.all) {
          final nm = p.name.trim();
          final tp = p.type.trim().toLowerCase();
          if (nm.isEmpty || tp.isEmpty) continue;
          if (!proxyTypeByName.containsKey(nm)) {
            proxyTypeByName[nm] = tp;
          }
          if (isUdpOnlyProxyType(tp)) {
            udpOnlyProxyNames.add(nm);
          }
        }
      }
    } catch (_) {}
  }

  static List<String> prioritizeNodesForIoa(Iterable<String> nodes) {
    final list = nodes.toList();
    if (!lastDetectedIoaRunning || list.length <= 1) return list;
    final nonUdp = <String>[];
    final udp = <String>[];
    for (final n in list) {
      if (isUdpOnlyProxyName(n)) {
        udp.add(n);
      } else {
        nonUdp.add(n);
      }
    }
    if (nonUdp.isEmpty || udp.isEmpty) return list;
    return <String>[...nonUdp, ...udp];
  }

  static void syncHttpProxyPortOverride() {
    BlueClashHttpOverrides.localProxyPortOverride = (int mixedPort) {
      if (!Platform.isAndroid &&
          !Platform.isIOS &&
          simpleTakeover &&
          splitTunnel.usesDesktopPortOnly) {
        return SplitTunnelConfig.scopedProxyPortOf(mixedPort);
      }
      return mixedPort;
    };
  }

  static bool providerNodesPending = false;
  static bool get hasStartableNodes =>
      cfgProxyNodes.isNotEmpty || providerNodesPending;

  static String _providerFilesSig(String homeDir, int pid) {
    final dir = Directory('$homeDir/profiles/providers/$pid');
    var cnt = 0, mtimes = 0, sizes = 0;
    try {
      if (!dir.existsSync()) return '0';
      for (final e in dir.listSync(recursive: true, followLinks: false)) {
        if (e is! File ||
            e.path.replaceAll('\\', '/').toLowerCase().contains('/rules/')) {
          continue;
        }
        final st = e.statSync();
        cnt++;
        mtimes += st.modified.millisecondsSinceEpoch;
        sizes += st.size;
      }
    } catch (_) {}
    return '$cnt/$mtimes/$sizes';
  }

  static Future<Map<int, ({int mtime, String provSig})>> _probeProfileDiskSigs(
    String homeDir,
    List<int> pids,
  ) {
    if (pids.isEmpty) {
      return Future<Map<int, ({int mtime, String provSig})>>.value(
        const <int, ({int mtime, String provSig})>{},
      );
    }
    return Isolate.run(() {
      final out = <int, ({int mtime, String provSig})>{};
      for (final pid in pids) {
        final pf = File('$homeDir/profiles/$pid.yaml');
        final mt = pf.existsSync()
            ? pf.lastModifiedSync().millisecondsSinceEpoch
            : 0;
        out[pid] = (mtime: mt, provSig: _providerFilesSig(homeDir, pid));
      }
      return out;
    });
  }

  static bool isValidRegCode(String c) =>
      c.isNotEmpty && c != 'DIRECT' && c != 'FOLLOW' && c != 'NONE';
  static List<String> get mRegs {
    final s = <String>{...cfgRegs};
    if (s.isEmpty) s.addAll(_defFb);
    if (isValidRegCode(regCode)) s.add(regCode);
    for (final v in vendors) {
      if (isValidRegCode(v.defEx)) s.add(v.defEx);
      final bk = (custBakEx[v.id] ?? '').trim();
      if (isValidRegCode(bk)) s.add(bk);
      for (final sl in v.subs) {
        if (isValidRegCode(sl.exit)) s.add(sl.exit);
      }
    }
    for (final b in browserEnvs) {
      if (isValidRegCode(b.exit)) s.add(b.exit);
    }
    for (final a in appRules) {
      if (isValidRegCode(a.exit)) s.add(a.exit);
    }
    for (final k in countrySubPref.keys) {
      if (isValidRegCode(k)) s.add(k);
    }
    for (final e in countryExtraRoutes.entries) {
      if (isValidRegCode(e.key)) s.add(e.key);
      for (final x in e.value) {
        if (isValidRegCode(x)) s.add(x);
      }
    }
    final ord = <String, int>{
      for (var i = 0; i < rDefs.length; i++) rDefs[i].$1: i,
    };
    return s.toList()..sort(
      (a, b) => a == 'OTHER'
          ? 1
          : (b == 'OTHER' ? -1 : (ord[a] ?? 999).compareTo(ord[b] ?? 999)),
    );
  }

  static Object? _plainYaml(Object? v) {
    if (v is Map)
      return <String, dynamic>{
        for (final e in v.entries) '${e.key}': _plainYaml(e.value),
      };
    if (v is Iterable) return <dynamic>[for (final x in v) _plainYaml(x)];
    return v;
  }

  static String _regOfRaw(Map p, String nm, String sv, [String? fp]) {
    final ex = whoamiFpCache[fp ?? _proxyFp(p)];
    if (ex != null && ex.contains('|')) {
      final cc = ex.split('|').last.trim().toUpperCase();
      if (cc.length == 2 && cc != 'CN' && cc != 'ANYCAST') return _byIso(cc).$1;
    }
    return resolveReg(nm, sv, resolvedNodeIpCache[nm] ?? '').$1;
  }

  static String _proxyFp(Map p) {
    String g(String k) => '${p[k] ?? ''}'.trim();
    final ws = p['ws-opts'] is Map ? p['ws-opts'] as Map : const {},
        gr = p['grpc-opts'] is Map ? p['grpc-opts'] as Map : const {},
        rl = p['reality-opts'] is Map ? p['reality-opts'] as Map : const {},
        hd = ws['headers'] is Map ? ws['headers'] as Map : const {};
    return <String>[
      g('type').toLowerCase(),
      g('server').toLowerCase(),
      g('port'),
      g('uuid'),
      g('password'),
      g('username'),
      g('cipher'),
      g('sni'),
      g('servername'),
      '${ws['path'] ?? ''}',
      '${hd['Host'] ?? hd['host'] ?? ''}',
      '${gr['grpc-service-name'] ?? ''}',
      '${rl['public-key'] ?? ''}',
      '${rl['short-id'] ?? ''}',
    ].join('|');
  }

  static Map<String, dynamic>? uriToProxy(String line) {
    final l = line.trim();
    const sep =
        ':'
        '//';
    final idx = l.indexOf(sep);
    if (idx <= 0) return null;
    final sch = l.substring(0, idx).toLowerCase();
    if (sch == 'vmess') {
      try {
        final jm = jsonDecode(
          utf8.decode(
            base64.decode(
              base64.normalize(l.substring(idx + 3).split('?').first.trim()),
            ),
            allowMalformed: true,
          ),
        );
        if (jm is! Map) return null;
        final nm = '${jm['ps'] ?? ''}'.trim(),
            sv = '${jm['add'] ?? ''}'.trim(),
            pt = int.tryParse('${jm['port'] ?? ''}') ?? 0,
            id = '${jm['id'] ?? ''}'.trim();
        if (nm.isEmpty || sv.isEmpty || pt <= 0 || id.isEmpty) return null;
        final net = '${jm['net'] ?? 'tcp'}'.trim().toLowerCase(),
            tls = '${jm['tls'] ?? ''}'.toLowerCase() == 'tls',
            sni = '${jm['sni'] ?? jm['host'] ?? ''}'.trim(),
            pth = '${jm['path'] ?? ''}'.trim(),
            hst = '${jm['host'] ?? ''}'.trim();
        return <String, dynamic>{
          'name': nm,
          'type': 'vmess',
          'server': sv,
          'port': pt,
          'uuid': id,
          'alterId': int.tryParse('${jm['aid'] ?? '0'}') ?? 0,
          'cipher': '${jm['scy'] ?? 'auto'}',
          'udp': true,
          if (tls) 'tls': true,
          if (sni.isNotEmpty) 'servername': sni,
          if (net == 'ws') ...<String, dynamic>{
            'network': 'ws',
            'ws-opts': <String, dynamic>{
              if (pth.isNotEmpty) 'path': pth,
              if (hst.isNotEmpty) 'headers': <String, dynamic>{'Host': hst},
            },
          },
          if (net == 'grpc') ...<String, dynamic>{
            'network': 'grpc',
            'grpc-opts': <String, dynamic>{'grpc-service-name': pth},
          },
        };
      } catch (_) {
        return null;
      }
    }
    if (!const <String>{
      'vless',
      'trojan',
      'ss',
      'hysteria2',
      'hy2',
      'socks5',
      'socks',
    }.contains(sch))
      return null;
    try {
      final hPos = l.indexOf('#');
      final mainPart = hPos > 0 ? l.substring(0, hPos) : l;
      var nm = hPos > 0 && hPos + 1 < l.length
          ? l.substring(hPos + 1).trim()
          : '';
      try {
        nm = Uri.decodeComponent(nm);
      } catch (_) {}
      final legacySs = sch == 'ss' && !mainPart.contains('@');
      final u = legacySs ? Uri() : Uri.parse(mainPart);
      var sv = u.host.trim();
      var pt = legacySs ? 0 : u.port;
      var ui = u.userInfo;
      try {
        ui = Uri.decodeComponent(ui);
      } catch (_) {}
      if (legacySs) {
        final dec = utf8.decode(
          base64.decode(
            base64.normalize(mainPart.substring(idx + 3).split('?').first),
          ),
          allowMalformed: true,
        );
        final at = dec.lastIndexOf('@');
        if (at > 0) {
          ui = dec.substring(0, at);
          final hp = dec.substring(at + 1).trim();
          final cp = hp.lastIndexOf(':');
          if (cp > 0) {
            sv = hp.substring(0, cp).replaceAll(RegExp(r'^\[|\]$'), '');
            pt = int.tryParse(hp.substring(cp + 1).split('/').first) ?? 0;
          }
        }
      }
      if (sv.isEmpty || pt <= 0) return null;
      if (nm.isEmpty) nm = '$sch-$sv:$pt';
      final q = u.queryParameters;
      if (sch == 'vless') {
        final sec = (q['security'] ?? '').toLowerCase(),
            net = (q['type'] ?? 'tcp').toLowerCase(),
            sni = (q['sni'] ?? q['servername'] ?? '').trim(),
            pbk = (q['pbk'] ?? '').trim();
        return <String, dynamic>{
          'name': nm,
          'type': 'vless',
          'server': sv,
          'port': pt,
          'uuid': ui,
          'udp': true,
          if (q['flow'] != null && q['flow']!.isNotEmpty) 'flow': q['flow'],
          if (sec == 'tls' || sec == 'reality') 'tls': true,
          if (sni.isNotEmpty) 'servername': sni,
          if (q['fp'] != null && q['fp']!.isNotEmpty)
            'client-fingerprint': q['fp'],
          if (sec == 'reality' && pbk.isNotEmpty)
            'reality-opts': <String, dynamic>{
              'public-key': pbk,
              if (q['sid'] != null) 'short-id': q['sid'],
            },
          if (net == 'ws') ...<String, dynamic>{
            'network': 'ws',
            'ws-opts': <String, dynamic>{
              if (q['path'] != null) 'path': q['path'],
              if (q['host'] != null && q['host']!.isNotEmpty)
                'headers': <String, dynamic>{'Host': q['host']},
            },
          },
          if (net == 'grpc') ...<String, dynamic>{
            'network': 'grpc',
            'grpc-opts': <String, dynamic>{
              'grpc-service-name': q['serviceName'] ?? q['path'] ?? '',
            },
          },
        };
      }
      if (sch == 'trojan') {
        final net = (q['type'] ?? 'tcp').toLowerCase(),
            sni = (q['sni'] ?? q['peer'] ?? '').trim();
        return <String, dynamic>{
          'name': nm,
          'type': 'trojan',
          'server': sv,
          'port': pt,
          'password': ui,
          'udp': true,
          if (sni.isNotEmpty) 'sni': sni,
          if (q['allowInsecure'] == '1') 'skip-cert-verify': true,
          if (net == 'ws') ...<String, dynamic>{
            'network': 'ws',
            'ws-opts': <String, dynamic>{
              if (q['path'] != null) 'path': q['path'],
              if (q['host'] != null && q['host']!.isNotEmpty)
                'headers': <String, dynamic>{'Host': q['host']},
            },
          },
          if (net == 'grpc') ...<String, dynamic>{
            'network': 'grpc',
            'grpc-opts': <String, dynamic>{
              'grpc-service-name': q['serviceName'] ?? '',
            },
          },
        };
      }
      if (sch == 'hysteria2' || sch == 'hy2') {
        return <String, dynamic>{
          'name': nm,
          'type': 'hysteria2',
          'server': sv,
          'port': pt,
          'password': ui,
          'udp': true,
          if (q['sni'] != null && q['sni']!.isNotEmpty) 'sni': q['sni'],
          if (q['insecure'] == '1') 'skip-cert-verify': true,
          if (q['obfs'] != null && q['obfs']!.isNotEmpty) ...<String, dynamic>{
            'obfs': q['obfs'],
            if (q['obfs-password'] != null) 'obfs-password': q['obfs-password'],
          },
        };
      }
      if (sch == 'ss') {
        var usr = ui;
        if (!usr.contains(':')) {
          try {
            usr = utf8.decode(
              base64.decode(base64.normalize(usr)),
              allowMalformed: true,
            );
          } catch (_) {}
        }
        final cp = usr.indexOf(':');
        if (cp <= 0) return null;
        return <String, dynamic>{
          'name': nm,
          'type': 'ss',
          'server': sv,
          'port': pt,
          'cipher': usr.substring(0, cp),
          'password': usr.substring(cp + 1),
          'udp': true,
        };
      }
      if (sch == 'socks5' || sch == 'socks') {
        final cp = ui.indexOf(':');
        return <String, dynamic>{
          'name': nm,
          'type': 'socks5',
          'server': sv,
          'port': pt,
          'udp': true,
          if (cp > 0) ...<String, dynamic>{
            'username': ui.substring(0, cp),
            'password': ui.substring(cp + 1),
          },
        };
      }
    } catch (_) {}
    return null;
  }

  static (int, int) _extractFileProxiesAndCounts(
    String raw,
    List<Map<String, dynamic>> pxOut,
    Map<String, Map<String, dynamic>> provOut,
  ) {
    final t = raw.trim();
    if (t.isEmpty) return (0, 0);
    var gCnt = 0, rCnt = 0;
    void parseLines(String s) {
      for (final ln in const LineSplitter().convert(s)) {
        final m = uriToProxy(ln);
        if (m != null) pxOut.add(m);
      }
    }

    try {
      final d = pkg_yaml.loadYaml(t);
      if (d is Map) {
        if (d['proxy-groups'] is List)
          gCnt = (d['proxy-groups'] as List).length;
        if (d['rules'] is List) rCnt = (d['rules'] as List).length;
        if (d['proxies'] is Iterable) {
          for (final p in d['proxies'] as Iterable) {
            if (p is Map) {
              final mp = _plainYaml(p);
              if (mp is Map<String, dynamic> &&
                  '${mp['name'] ?? ''}'.trim().isNotEmpty &&
                  '${mp['server'] ?? ''}'.trim().isNotEmpty)
                pxOut.add(mp);
            }
          }
        }
        if (d['proxy-providers'] is Map) {
          for (final e in (d['proxy-providers'] as Map).entries) {
            if (e.value is Map) {
              final pm = _plainYaml(e.value);
              if (pm is Map<String, dynamic>) provOut['${e.key}'.trim()] = pm;
            }
          }
        }
        if (pxOut.isNotEmpty || provOut.isNotEmpty) return (gCnt, rCnt);
      }
      if (d is String && !t.contains('\n')) {
        try {
          parseLines(
            utf8.decode(
              base64.decode(base64.normalize(t.replaceAll(RegExp(r'\s+'), ''))),
              allowMalformed: true,
            ),
          );
          if (pxOut.isNotEmpty) return (gCnt, rCnt);
        } catch (_) {}
      }
    } catch (_) {}
    parseLines(t);
    return (gCnt, rCnt);
  }

  static Future<bool> reloadMergedFromDisk({
    int? primaryId,
    List<(int, String)>? subsOverride,
  }) async {
    await ensureGeoIpLoaded();
    try {
      final h = await appPath.homeDirPath;
      var subs = subsOverride ?? knownSubs;
      if (subsOverride == null && subs.isEmpty) {
        final pDir = Directory('$h/profiles');
        if (pDir.existsSync()) {
          final ids = <int>[];
          for (final f in pDir.listSync(followLinks: false)) {
            if (f is File && f.path.endsWith('.yaml')) {
              final stem = f.path
                  .split(RegExp(r'[/\\]'))
                  .last
                  .replaceAll('.yaml', '');
              final pid = int.tryParse(stem);
              if (pid != null) ids.add(pid);
            }
          }
          ids.sort();
          subs = <(int, String)>[for (final pid in ids) (pid, '订阅 #$pid')];
          knownSubs = subs;
        }
      }
      if (subs.isEmpty) {
        final hadAny =
            cfgProxyNodes.isNotEmpty ||
            providerNodesPending ||
            cfgRegs.isNotEmpty;
        cfgProxyNodes = const <(String, String)>[];
        providerNodesPending = false;
        mergedSubProxies = const <Map<String, dynamic>>[];
        mergedSubProviders = const <String, Map<String, dynamic>>{};
        nodeSubId.clear();
        fpSubId.clear();
        proxyTypeByName.clear();
        udpOnlyProxyNames.clear();
        cfgRegs.clear();
        _lastDiskSig = '';
        return hadAny;
      }
      final rawCurId = primaryId ?? subs.first.$1;
      var targetSubs = mergeAllSubs
          ? <(int, String)>[
              for (final s in subs)
                if (!disabledSubIds.contains(s.$1)) s,
            ]
          : <(int, String)>[
              subs.firstWhere(
                (s) => s.$1 == rawCurId,
                orElse: () => subs.first,
              ),
            ];
      if (mergeAllSubs && targetSubs.isEmpty && subs.isNotEmpty) {
        disabledSubIds.remove(subs.first.$1);
        targetSubs = <(int, String)>[subs.first];
      }
      final effSubs = targetSubs.isNotEmpty
          ? targetSubs
          : <(int, String)>[subs.first];
      final curId = effSubs.any((s) => s.$1 == rawCurId)
          ? rawCurId
          : effSubs.first.$1;
      final ordered = <(int, String)>[
        ...effSubs.where((s) => s.$1 == curId),
        ...effSubs.where((s) => s.$1 != curId),
      ];
      final prefSig = countrySubPref.entries
          .map((e) => '${e.key}=${e.value}')
          .join(',');
      final disSig = mergeAllSubs
          ? (disabledSubIds.toList()..sort()).join(',')
          : 'single';
      final sigParts = <String>[
        'm:$mergeAllSubs',
        'c:$curId',
        'd:$disSig',
        'p:$prefSig',
      ];
      final diskSigs = await _probeProfileDiskSigs(h, <int>[
        for (final (pid, _) in ordered) pid,
      ]);
      for (final (pid, lbl) in ordered) {
        final sInfo = diskSigs[pid];
        final mt = sInfo?.mtime ?? 0;
        final pSig = sInfo?.provSig ?? '0';
        sigParts.add('$pid:$lbl:$mt:$pSig');
      }
      final sig = sigParts.join(';');
      if (sig == _lastDiskSig &&
          (cfgProxyNodes.isNotEmpty || providerNodesPending)) {
        return false;
      }
      _lastDiskSig = sig;
      primaryMergedSubId = curId;
      nodeSubId.clear();
      fpSubId.clear();
      proxyTypeByName.clear();
      udpOnlyProxyNames.clear();
      final allNodes = <(String, String)>[];
      final seenNodeNames = <String>{};
      final seenFps = <String>{};
      final fpToName = <String, String>{};
      final extraPxs = <Map<String, dynamic>>[];
      final extraProvs = <String, Map<String, dynamic>>{};
      var pendingProv = false;
      for (final (pid, lbl) in ordered) {
        final isPrim = pid == curId;
        final mt = diskSigs[pid]?.mtime ?? 0;
        final parsed = await _readSubInIsolate(h, pid),
            pxs = parsed.$1,
            provs = parsed.$2;
        var validSubCnt = 0;
        final regCnts = <String, int>{};
        final shortLbl = lbl.replaceAll(RegExp(r'[,\]\[]'), '').trim();
        for (final rawP in pxs) {
          var nm = '${rawP['name'] ?? ''}'.trim();
          final sv = '${rawP['server'] ?? ''}'.trim();
          final pt = int.tryParse('${rawP['port'] ?? ''}') ?? 0;
          if (nm.isEmpty ||
              sv.isEmpty ||
              pt <= 0 ||
              builtInOutbounds.contains(nm.toUpperCase()) ||
              isManagedGroup(nm) ||
              isInfoNode(nm))
            continue;
          validSubCnt++;
          final fp = _proxyFp(rawP);
          final rc0 = _regOfRaw(rawP, nm, sv, fp);
          regCnts[rc0] = (regCnts[rc0] ?? 0) + 1;
          if (!isPrim && seenFps.contains(fp)) {
            if (countrySubPref[rc0] == pid) {
              fpSubId[fp] = pid;
              final exNm = fpToName[fp];
              if (exNm != null) nodeSubId[exNm] = pid;
            }
            continue;
          }
          if (!seenNodeNames.add(nm)) {
            if (isPrim) continue;
            var cand = '$nm [${shortLbl.isEmpty ? pid : shortLbl}]';
            var seq = 2;
            while (!seenNodeNames.add(cand)) {
              cand = '$nm [${shortLbl.isEmpty ? pid : shortLbl} #$seq]';
              seq++;
            }
            nm = cand;
          }
          seenFps.add(fp);
          fpToName[fp] = nm;
          fpSubId[fp] = pid;
          nodeSubId[nm] = pid;
          proxyFpByName[nm] = fp;
          recordProxyTypeFromMap(nm, rawP);
          allNodes.add((nm, sv));
          if (!isPrim) {
            final cp = Map<String, dynamic>.from(rawP);
            cp['name'] = nm;
            cp['_bcSubId'] = pid;
            extraPxs.add(cp);
          }
        }
        subNodeCounts[pid] = validSubCnt;
        subRegNodeCounts[pid] = regCnts;
        subDiskStats[pid] = (
          nodes: validSubCnt,
          groups: parsed.$3,
          rules: parsed.$4,
          providers: provs.length,
          mtime: mt,
        );
        if (validSubCnt == 0 && provs.isNotEmpty) pendingProv = true;
        if (!isPrim && provs.isNotEmpty) {
          provs.forEach((pk, pv) {
            final pType = '${pv['type'] ?? ''}'.trim().toLowerCase();
            final pUrl = '${pv['url'] ?? ''}'.trim();
            if (pType != 'inline' && (pType != 'http' || pUrl.isEmpty)) {
              return;
            }
            final mPv = Map<String, dynamic>.from(pv)
              ..remove('proxy')
              ..remove('dialer-proxy');
            if (mPv['override'] is Map) {
              mPv['override'] = Map<String, dynamic>.from(
                mPv['override'] as Map,
              )..remove('dialer-proxy');
            }
            final origPath = '${mPv['path'] ?? ''}'.trim();
            if (origPath.isNotEmpty && !origPath.startsWith('/')) {
              final cleanRel = origPath
                  .replaceAll('\\', '/')
                  .split('/')
                  .where((seg) => seg.isNotEmpty && seg != '.' && seg != '..')
                  .join('_');
              mPv['path'] = './providers/sub_${pid}_$cleanRel';
            }
            extraProvs['sub${pid}_$pk'] = mPv;
          });
        }
      }
      mergedSubProxies = extraPxs;
      mergedSubProviders = extraProvs;
      providerNodesPending = pendingProv;
      cfgProxyNodes = allNodes;
      if (allNodes.isNotEmpty) {
        await scanGeoDatBatch(<String>[
          for (final p in allNodes)
            if (InternetAddress.tryParse(p.$2) != null) p.$2,
        ]);
      }
      cfgRegs
        ..clear()
        ..addAll(<String>[
          for (final p in allNodes)
            resolveReg(p.$1, p.$2, resolvedNodeIpCache[p.$1] ?? '').$1,
        ]);
      return true;
    } catch (_) {
      _lastDiskSig = '';
      return false;
    }
  }

  static Future<void> syncProfileNodesFromDisk(
    Ref ref, {
    bool force = false,
    bool forceDiskReload = false,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!force &&
        !forceDiskReload &&
        cfgProxyNodes.isNotEmpty &&
        nowMs - _lastSyncDiskMs < 4000)
      return;
    _lastSyncDiskMs = nowMs;
    try {
      final list = ref.read(profilesProvider);
      final ntf = ref.read(profilesProvider.notifier);
      var curId = ref.read(currentProfileIdProvider);
      if (list.isNotEmpty) {
        if (mergeAllSubs) {
          if (curId == null ||
              disabledSubIds.contains(curId) ||
              !list.any((x) => x.id == curId)) {
            final firstEn =
                list.where((x) => !disabledSubIds.contains(x.id)).firstOrNull ??
                list.first;
            disabledSubIds.remove(firstEn.id);
            curId = firstEn.id;
            Future<void>.microtask(() {
              try {
                ref.read(currentProfileIdProvider.notifier).value = curId;
              } catch (_) {}
            });
          }
        } else if (curId == null || !list.any((x) => x.id == curId)) {
          curId = list.first.id;
          Future<void>.microtask(() {
            try {
              ref.read(currentProfileIdProvider.notifier).value = curId;
            } catch (_) {}
          });
        }
      }
      final subs = <(int, String)>[
        for (final raw in list)
          () {
            final p = ntf.labeled(raw);
            final l = p.realLabel.trim();
            return (p.id, l.isNotEmpty ? l : '订阅 #${p.id}');
          }(),
      ];
      knownSubs = subs;
      if (forceDiskReload) _lastDiskSig = '';
      final changed = await reloadMergedFromDisk(
        primaryId: curId,
        subsOverride: subs,
      );
      if (changed &&
          mergeAllSubs &&
          subs.length > 1 &&
          simpleTakeover &&
          configAppliedCount > 0 &&
          !applyingProfile) {
        unawaited(requestApplyProfile(ref));
      }
    } catch (_) {}
  }

  static Future<int> refreshAllSubscriptions(Ref ref) async {
    var cnt = 0;
    try {
      final list = ref.read(profilesProvider);
      final act = ref.read(profilesActionProvider.notifier);
      for (final p in list) {
        if (p.type == ProfileType.url) {
          try {
            await act.updateProfile(p, showLoading: false);
            cnt++;
          } catch (_) {}
        }
      }
      await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);
      await requestApplyProfile(ref);
    } catch (_) {}
    return cnt;
  }

  static const Set<String> builtInOutbounds = <String>{
    'DIRECT',
    'REJECT',
    'REJECT-DROP',
    'PASS',
    'COMPATIBLE',
    'GLOBAL',
  };
  static final RegExp selfProcessRx = RegExp(
    r'^(blueclash|blueclashcore|blueclashhelperservice|libclash)(\.(exe|app|bin|so))?$',
    caseSensitive: false,
  );
  static final RegExp osTreeStopBoundaryRx = RegExp(
    r'^(explorer|services|wininit|winlogon|svchost|lsass|csrss|smss|system|registry|sihost|taskhostw|runtimebroker|launchd|systemd|finder|dock|loginwindow|windowserver|spotlight|systemuiserver|usereventagent)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp osNoiseProcessRx = RegExp(
    r'^(conhost|openconsole|dwm|fontdrvhost|spoolsv|searchindexer|searchprotocolhost|audiodg|wmiprvse|dllhost|werfault|backgroundtaskhost|ctfmon|msmpeng|nissrv|securityhealthservice|smartscreen)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp transientShellOrWebViewRx = RegExp(
    r'^(cmd|powershell|pwsh|wt|windowsterminal|bash|zsh|sh|fish|wsl|wslhost|msedgewebview2|rundll32|reg|tasklist|where|findstr|chcp)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp sharedHostBinaryRx = RegExp(
    r'^(chrome|msedge|msedgewebview2|firefox|zen|waterfox|librewolf|floorp|brave|opera|vivaldi|arc|safari|iexplore|explorer|svchost|services|lsass|system|cmd|powershell|pwsh|conhost|wt|windowsterminal|bash|zsh|sh|fish|curl|wget|git|ssh|python|python3|pythonw|node|deno|bun|java|javaw|dotnet)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp sharedCliRuntimeRx = RegExp(
    r'^(python|python3|pythonw|py|pyw|node|deno|bun|java|javaw|dotnet|go|cargo|ruby|php|perl|curl|wget|git|svn|p4|hg|ssh|pip|pip3|uv|npm|npx|pnpm|yarn)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp nonProxyCompanionExeRx = RegExp(
    r'^(qqpy.*|sogou.*|baiduime.*|ifly.*|wechatime.*|bingime.*|svn.*|tortoise.*|p4.*|hg|uasset.*|ue[45].*|unreal.*|py|pyw|ioa.*|ngnclient.*|smartvpn.*|fullmesh.*|wxwork.*|wework.*|weixin.*|wechat.*|qq|qqprotect.*|idisk.*|workbuddy.*|tt-switch.*|tencent.*)(\.(exe|app|bin))?$',
    caseSensitive: false,
  );
  static final RegExp nonProxyCompanionPathRx = RegExp(
    r'([/\\](tencent|tortoisesvn|ioa|ngnclient|smartvpn|wxwork|wechat|qqpinyin|windows|system32|syswow64)[/\\]|^[a-z]:[/\\]program files( \(x86\))?[/\\]git[/\\])',
    caseSensitive: false,
  );
  static const Set<String> sharedAndroidPkgs = <String>{
    'com.android.chrome',
    'org.mozilla.firefox',
    'org.mozilla.fenix',
    'com.microsoft.emmx',
    'com.brave.browser',
    'com.opera.browser',
    'com.vivaldi.browser',
    'com.sec.android.app.sbrowser',
    'com.google.android.webview',
    'com.android.webview',
  };
  static const List<String> iKws = <String>[
    '剩余流量',
    '距离下次',
    '套餐到期',
    '过期时间',
    '有效期',
    '流量重置',
    '官网地址',
    '最新网址',
    'traffic:',
    'expire:',
  ];
  static final String probeUrl = <String>[
    'ht',
    'tps://www.gs',
    'tatic.com/generate_204',
  ].join();
  static final _RpcGate _rpcGate = _RpcGate(6);
  static final List<(String, String, List<String>)>
  rDefs = <(String, String, List<String>)>[
    (
      'HK',
      '🇭🇰 香港',
      <String>['🇭🇰', 'hong kong', 'hongkong', '香港', '港', 'hkg', 'hk'],
    ),
    (
      'TW',
      '🇹🇼 台湾',
      <String>[
        '🇹🇼',
        'taiwan',
        'taipei',
        '台湾',
        '台北',
        '新北',
        '彰化',
        '高雄',
        'tpe',
        'tw',
      ],
    ),
    (
      'SG',
      '🇸🇬 新加坡',
      <String>['🇸🇬', 'singapore', '新加坡', '狮城', 'sin', 'sgp', 'sg'],
    ),
    (
      'JP',
      '🇯🇵 日本',
      <String>[
        '🇯🇵',
        'japan',
        'tokyo',
        'osaka',
        '日本',
        '东京',
        '大阪',
        '名古屋',
        '沪日',
        'nrt',
        'kix',
        'tyo',
        'jp',
      ],
    ),
    (
      'KR',
      '🇰🇷 韩国',
      <String>[
        '🇰🇷',
        'korea',
        'seoul',
        '韩国',
        '首尔',
        '春川',
        '釜山',
        'icn',
        'sel',
        'kr',
      ],
    ),
    (
      'US',
      '🇺🇸 美国',
      <String>[
        '🇺🇸',
        'america',
        'los angeles',
        'san jose',
        'seattle',
        'silicon',
        'dallas',
        'new york',
        '美国',
        '洛杉矶',
        '圣何塞',
        '西雅图',
        '硅谷',
        '芝加哥',
        '纽约',
        'lax',
        'sjc',
        'sea',
        'ord',
        'ewr',
        'us',
      ],
    ),
    (
      'GB',
      '🇬🇧 英国',
      <String>['🇬🇧', 'britain', 'london', '英国', '伦敦', 'lhr', 'uk', 'gb'],
    ),
    (
      'DE',
      '🇩🇪 德国',
      <String>[
        '🇩🇪',
        'germany',
        'frankfurt',
        '德国',
        '法兰克福',
        '慕尼黑',
        'fra',
        'de',
      ],
    ),
    (
      'FR',
      '🇫🇷 法国',
      <String>['🇫🇷', 'france', 'paris', '法国', '巴黎', 'cdg', 'fr'],
    ),
    (
      'NL',
      '🇳🇱 荷兰',
      <String>['🇳🇱', 'netherlands', 'amsterdam', '荷兰', '阿姆斯特丹', 'ams', 'nl'],
    ),
    (
      'CA',
      '🇨🇦 加拿大',
      <String>[
        '🇨🇦',
        'canada',
        'toronto',
        'vancouver',
        '加拿大',
        '温哥华',
        '多伦多',
        'yyz',
        'yvr',
        'ca',
      ],
    ),
    (
      'AU',
      '🇦🇺 澳洲',
      <String>[
        '🇦🇺',
        'australia',
        'sydney',
        '澳大利亚',
        '澳洲',
        '悉尼',
        '墨尔本',
        'syd',
        'au',
      ],
    ),
    (
      'RU',
      '🇷🇺 俄罗斯',
      <String>['🇷🇺', 'russia', 'moscow', '俄罗斯', '莫斯科', '伯力', 'svo', 'ru'],
    ),
    (
      'IN',
      '🇮🇳 印度',
      <String>['🇮🇳', 'india', 'mumbai', '印度', '孟买', 'bom', 'ind'],
    ),
    (
      'MY',
      '🇲🇾 马来西亚',
      <String>[
        '🇲🇾',
        'malaysia',
        'kuala',
        '马来西亚',
        '馬來西亞',
        '吉隆坡',
        '檳城',
        '港马',
        '新马',
        '马来',
        '大马',
        '吉隆坡',
        '新山',
        '槟城',
        '沪马',
        '深马',
        '广马',
        'lumpur',
        'johor',
        'penang',
        'kul',
        'mys',
        'my',
      ],
    ),
    (
      'TH',
      '🇹🇭 泰国',
      <String>['🇹🇭', 'thailand', 'bangkok', '泰国', '曼谷', 'bkk', 'th'],
    ),
    (
      'VN',
      '🇻🇳 越南',
      <String>['🇻🇳', 'vietnam', '越南', '河内', '胡志明', 'sgn', 'vn'],
    ),
    (
      'PH',
      '🇵🇭 菲律宾',
      <String>[
        '🇵🇭',
        'philippines',
        'philippine',
        '菲律宾',
        '菲律賓',
        '馬尼拉',
        '宿霧',
        '克拉克',
        '马卡蒂',
        '帕赛',
        '达沃',
        '港菲',
        '新菲',
        '台菲',
        'clark',
        'makati',
        'pasay',
        'davao',
        'flb',
        '菲国',
        '马尼拉',
        '宿务',
        '沪菲',
        '广菲',
        '深菲',
        'manila',
        'cebu',
        'mnl',
        'phl',
        'ph',
        '菲',
      ],
    ),
    (
      'ID',
      '🇮🇩 印尼',
      <String>['🇮🇩', 'indonesia', 'jakarta', '印尼', '雅加达', 'cgk', 'idn'],
    ),
    (
      'TR',
      '🇹🇷 土耳其',
      <String>['🇹🇷', 'turkey', 'istanbul', '土耳其', 'ist', 'tr'],
    ),
    ('BR', '🇧🇷 巴西', <String>['🇧🇷', 'brazil', '巴西', '圣保罗', 'gru', 'br']),
    ('AR', '🇦🇷 阿根廷', <String>['🇦🇷', 'argentina', '阿根廷', 'eze', 'ar']),
    (
      'AE',
      '🇦🇪 阿联酋',
      <String>['🇦🇪', 'dubai', 'emirates', '阿联酋', '迪拜', 'dxb', 'ae'],
    ),
    (
      'CH',
      '🇨🇭 瑞士',
      <String>['🇨🇭', 'switzerland', 'zurich', '瑞士', '苏黎世', 'zrh', 'ch'],
    ),
    ('MO', '🇲🇴 澳门', <String>['🇲🇴', 'macau', 'macao', '澳门', 'mfm']),
    ('KH', '🇰🇭 柬埔寨', <String>['🇰🇭', 'cambodia', '柬埔寨', '金边', '西港', 'pnh']),
    ('MM', '🇲🇲 缅甸', <String>['🇲🇲', 'myanmar', '缅甸', '仰光']),
    ('LA', '🇱🇦 老挝', <String>['🇱🇦', 'laos', '老挝', '万象']),
    ('PK', '🇵🇰 巴基斯坦', <String>['🇵🇰', 'pakistan', '巴基斯坦', 'khi']),
    ('BD', '🇧🇩 孟加拉', <String>['🇧🇩', 'bangladesh', '孟加拉', 'dac']),
    ('NP', '🇳🇵 尼泊尔', <String>['🇳🇵', 'nepal', '尼泊尔']),
    (
      'KZ',
      '🇰🇿 哈萨克斯坦',
      <String>['🇰🇿', 'kazakhstan', '哈萨克', '阿拉木图', 'ala', 'kz'],
    ),
    ('MX', '🇲🇽 墨西哥', <String>['🇲🇽', 'mexico', '墨西哥', 'mex']),
    ('CL', '🇨🇱 智利', <String>['🇨🇱', 'chile', '智利', 'scl']),
    ('CO', '🇨🇴 哥伦比亚', <String>['🇨🇴', 'colombia', '哥伦比亚']),
    (
      'IT',
      '🇮🇹 意大利',
      <String>['🇮🇹', 'italy', 'milan', 'rome', '意大利', '米兰', '罗马', 'mxp'],
    ),
    (
      'ES',
      '🇪🇸 西班牙',
      <String>['🇪🇸', 'spain', 'madrid', '西班牙', '马德里', '巴塞罗那', 'mad'],
    ),
    ('PT', '🇵🇹 葡萄牙', <String>['🇵🇹', 'portugal', '葡萄牙', '里斯本']),
    ('IE', '🇮🇪 爱尔兰', <String>['🇮🇪', 'ireland', '爱尔兰', '都柏林']),
    ('AT', '🇦🇹 奥地利', <String>['🇦🇹', 'austria', '奥地利', '维也纳']),
    ('SE', '🇸🇪 瑞典', <String>['🇸🇪', 'sweden', '瑞典', 'arn']),
    ('NO', '🇳🇴 挪威', <String>['🇳🇴', 'norway', '挪威', '奥斯陆']),
    ('FI', '🇫🇮 芬兰', <String>['🇫🇮', 'finland', '芬兰', 'hel']),
    ('PL', '🇵🇱 波兰', <String>['🇵🇱', 'poland', '波兰', '华沙', 'waw']),
    ('UA', '🇺🇦 乌克兰', <String>['🇺🇦', 'ukraine', '乌克兰', '基辅']),
    ('IL', '🇮🇱 以色列', <String>['🇮🇱', 'israel', '以色列']),
    ('SA', '🇸🇦 沙特', <String>['🇸🇦', 'saudi', '沙特', '利雅得']),
    (
      'NZ',
      '🇳🇿 新西兰',
      <String>['🇳🇿', 'new zealand', 'auckland', '新西兰', '奥克兰', 'akl', 'nz'],
    ),
    (
      'ZA',
      '🇿🇦 南非',
      <String>['🇿🇦', 'south africa', '南非', '约翰内斯堡', 'jnb', 'za'],
    ),
    ('NG', '🇳🇬 尼日利亚', <String>['🇳🇬', 'nigeria', '尼日利亚', 'los', 'ng']),
    ('EG', '🇪🇬 埃及', <String>['🇪🇬', 'egypt', '埃及', '开罗', 'cai', 'eg']),
  ];
  static BrowserEnvSpec _b(
    String id,
    String bg,
    int col,
    String nm,
    String ht,
    String ex, {
    required List<String> procs,
    List<String> procRx = const <String>[],
    List<String> pkgs = const <String>[],
    required List<String> pathRx,
  }) => (
    id: id,
    badge: bg,
    colVal: col,
    name: nm,
    hint: ht,
    enabled: false,
    exit: ex,
    custom: false,
    procs: procs,
    procRx: procRx,
    pkgs: pkgs,
    pathRx: pathRx,
    customDir: '',
  );
  static List<BrowserEnvSpec> defBrowserEnvs() => <BrowserEnvSpec>[
    _b(
      'edge',
      'Ed',
      0xFF0284C7,
      'Microsoft Edge',
      'msedge.exe · 精准排除系统组件 msedgewebview2.exe，全标签页锁定目标地区',
      'SG',
      procs: const <String>['msedge.exe', 'msedge_proxy.exe', 'Microsoft Edge'],
      pkgs: const <String>['com.microsoft.emmx'],
      pathRx: const <String>[
        r'.*[/\\]microsoft[/\\]edge[/\\]application[/\\].*',
        r'.*[/\\]microsoft edge\.app[/\\].*',
      ],
    ),
    _b(
      'edge_chrome_dev',
      'Dv',
      0xFF0D9488,
      'Edge / Chrome 预览版 (Beta·Dev·Canary)',
      '仅按预览版目录匹配，可与日常正式版浏览器双开隔离（正式版直连/分流，预览版锁死单区）',
      'SG',
      procs: const <String>[],
      pathRx: const <String>[
        r'.*[/\\]microsoft[/\\]edge (beta|dev|sxs)[/\\]application[/\\].*',
        r'.*[/\\]google[/\\]chrome (beta|dev|sxs)[/\\]application[/\\].*',
        r'.*[/\\](microsoft edge|google chrome) (beta|dev|canary)\.app[/\\].*',
      ],
    ),
    _b(
      'chrome',
      'Cr',
      0xFFEA580C,
      'Google Chrome',
      'chrome.exe · 开启后全量网页/IP 均走指定国家代理（不再按子域拆分）',
      'HK',
      procs: const <String>['chrome.exe', 'chrome_proxy.exe', 'Google Chrome'],
      pkgs: const <String>['com.android.chrome'],
      pathRx: const <String>[
        r'.*[/\\]google[/\\]chrome[/\\]application[/\\].*',
        r'.*[/\\]google chrome\.app[/\\].*',
      ],
    ),
    _b(
      'brave',
      'Br',
      0xFFF97316,
      'Brave 隐私浏览器',
      'brave.exe · 适合作为海外业务 / AI / Web3 专享隔离浏览器环境',
      'SG',
      procs: const <String>['brave.exe', 'Brave Browser'],
      pkgs: const <String>['com.brave.browser'],
      pathRx: const <String>[
        r'.*[/\\]bravesoftware[/\\]brave-browser[/\\]application[/\\].*',
        r'.*[/\\]brave browser\.app[/\\].*',
      ],
    ),
    _b(
      'firefox',
      'Fx',
      0xFFD97706,
      'Firefox / Zen / Waterfox',
      'firefox.exe / zen.exe · 独立内核与证书库，整包锁定指定国家出口',
      'US',
      procs: const <String>[
        'firefox.exe',
        'firefox',
        'zen.exe',
        'waterfox.exe',
        'librewolf.exe',
        'floorp.exe',
      ],
      pkgs: const <String>['org.mozilla.firefox', 'org.mozilla.fenix'],
      pathRx: const <String>[
        r'.*[/\\](mozilla firefox|zen browser|waterfox|librewolf|floorp)[/\\].*',
        r'.*[/\\](firefox|zen browser|zen|waterfox|librewolf|floorp)\.app[/\\].*',
      ],
    ),
    _b(
      'arc_vivaldi',
      'Ar',
      0xFF7C3AED,
      'Arc / Vivaldi / Opera',
      'Arc.exe / vivaldi.exe / opera.exe · 独立工作空间专享出口',
      'JP',
      procs: const <String>['Arc.exe', 'Arc', 'vivaldi.exe', 'opera.exe'],
      pkgs: const <String>['com.opera.browser', 'com.vivaldi.browser'],
      pathRx: const <String>[
        r'.*[/\\](vivaldi|opera|opera gx)[/\\].*',
        r'.*[/\\]packages[/\\]thebrowsercompany\.arc.*',
        r'.*[/\\](arc|vivaldi|opera|opera gx)\.app[/\\].*',
      ],
    ),
    _b(
      'fp_browser',
      'FP',
      0xFF059669,
      '指纹与跨境多开浏览器',
      'AdsPower / BitBrowser 比特 / MoreLogin / Hubstudio / SunBrowser 全子进程接管',
      'SG',
      procs: const <String>[
        'SunBrowser.exe',
        'AdsPower Global.exe',
        'AdsPower.exe',
        'BitBrowser.exe',
        'MoreLogin.exe',
        'Hubstudio.exe',
        'ixBrowser.exe',
      ],
      procRx: const <String>[
        r'^(sunbrowser|adspower|bitbrowser|morelogin|hubstudio|ixbrowser)([ _.-].*|\.(exe|app|bin))?$',
      ],
      pathRx: const <String>[
        r'.*[/\\](adspower_global|adspower|bitbrowser|morelogin|hubstudio|ixbrowser)[/\\].*',
      ],
    ),
  ];
  static SublaneSpec _s(String id, String nm, String ex, List<String> ds) =>
      (id: id, name: nm, domains: ds, exit: ex);
  static VendorSpec _v(
    String id,
    String bg,
    int col,
    String nm,
    bool en,
    String ex, {
    required List<String> procs,
    required List<String> procRx,
    required List<String> pkgs,
    required List<String> pathRx,
    required List<String> cidrs,
    required List<SublaneSpec> subs,
  }) => (
    id: id,
    badge: bg,
    colVal: col,
    name: nm,
    enabled: en,
    defEx: ex,
    procs: procs,
    procRx: procRx,
    pkgs: pkgs,
    pathRx: pathRx,
    learnedDirs: const <String>[],
    customApps: const <VendorAppItem>[],
    cidrs: cidrs,
    hIps: const <String>[],
    subs: subs,
  );
  static List<VendorSpec> defVendors() => <VendorSpec>[
    _v(
      'custom_default',
      '自',
      0xFFD97706,
      '我的自定义分类',
      false,
      'SG',
      procs: const <String>[],
      procRx: const <String>[],
      pkgs: const <String>[],
      pathRx: const <String>[],
      cidrs: const <String>[],
      subs: <SublaneSpec>[],
    ),
    _v(
      'google',
      'G',
      0xFF2563EB,
      'Google & Antigravity',
      true,
      'US',
      procs: const <String>[
        'Antigravity.exe',
        'antigravity',
        'Antigravity',
        'Antigravity Helper.exe',
        'Antigravity Helper',
        'antigravity-cli',
        'gemini.exe',
        'gemini-cli.exe',
        'jetski',
        'GoogleDriveFS.exe',
      ],
      procRx: const <String>[
        r'^(antigravity|jetski|gemini-cli)([ _.-].*|\.(exe|app|bin))?$',
      ],
      pkgs: const <String>[
        'com.google.android.apps.bard',
        'com.google.android.youtube',
        'com.google.android.apps.youtube.music',
        'app.revanced.android.youtube',
        'com.google.android.googlequicksearchbox',
        'com.google.android.apps.docs',
        'com.google.android.gm',
        'com.android.vending',
        'com.google.android.gms',
      ],
      pathRx: const <String>[
        r'.*([/\\]|@)(antigravity|\.antigravity|google[/\\]antigravity|gemini-cli|\.gemini|google[/\\]gemini-cli)([/\\].*|$)',
      ],
      cidrs: const <String>['142.250.0.0/15', '172.217.0.0/16'],
      subs: <SublaneSpec>[
        _s('ag', 'Antigravity IDE & CLI', 'US', const <String>[
          'antigravity.google',
          'antigravity-unleash.goog',
          'rep.googleapis.com',
        ]),
        _s('gemini', 'Gemini & AI Studio', 'US', const <String>[
          'gemini.google.com',
          'aistudio.google.com',
          'generativelanguage.googleapis.com',
          'ai.google.dev',
          'notebooklm.google.com',
          'deepmind.google',
          'makersuite.google.com',
          'alkalimakersuite-pa.clients6.google.com',
          'proactivebackend-pa.googleapis.com',
        ]),
        _s('yt', 'YouTube 流媒体 (普通浏览器)', 'HK', const <String>[
          'youtube.com',
          'youtu.be',
          'googlevideo.com',
          'ytimg.com',
          'ggpht.com',
        ]),
        _s('gcore', 'Google 搜索与云盘 (普通浏览器)', 'JP', const <String>[
          'google.com',
          'googleapis.com',
          'gstatic.com',
          'googleusercontent.com',
          'gmail.com',
          '1e100.net',
        ]),
      ],
    ),
    _v(
      'openai',
      'OA',
      0xFF059669,
      'OpenAI & Codex',
      true,
      'US',
      procs: const <String>[
        'ChatGPT.exe',
        'ChatGPT',
        'ChatGPT Helper.exe',
        'ChatGPTDesktop.exe',
        'codex.exe',
        'codex',
        'codex-cli.exe',
        'codex-windows-sandbox.exe',
        'OpenAI.exe',
      ],
      procRx: const <String>[r'^(chatgpt|codex)([ _.-].*|\.(exe|app|bin))?$'],
      pkgs: const <String>['com.openai.chatgpt', 'com.openai.sora'],
      pathRx: const <String>[
        r'.*([/\\]|@)(openai|chatgpt|openai\.chatgpt|\.codex|openai[/\\]codex)([/\\].*|$)',
      ],
      cidrs: const <String>[],
      subs: <SublaneSpec>[
        _s('codex', 'Codex CLI & API', 'US', const <String>[
          'api.openai.com',
          'developers.openai.com',
          'learn.chatgpt.com',
          'platform.openai.com',
        ]),
        _s('chatgpt', 'ChatGPT 网页与服务', 'US', const <String>[
          'chatgpt.com',
          'openai.com',
          'oaistatic.com',
          'oaiusercontent.com',
          'oaipro.com',
          'auth0.openai.com',
        ]),
        _s('sora', 'Sora 视频生成', 'US', const <String>['sora.com']),
      ],
    ),
    _v(
      'anthropic',
      'C',
      0xFFD97706,
      'Anthropic & Claude',
      true,
      'US',
      procs: const <String>[
        'Claude.exe',
        'claude.exe',
        'claude',
        'Claude',
        'Claude Helper.exe',
        'AnthropicClaude.exe',
        'claude-code',
        'claude-code.exe',
        'claude-desktop',
      ],
      procRx: const <String>[
        r'^(claude|anthropicclaude)([ _.-].*|\.(exe|app|bin))?$',
      ],
      pkgs: const <String>['com.anthropic.claude'],
      pathRx: const <String>[
        r'.*([/\\]|@)(anthropic|anthropicclaude|claude|claude-code|\.claude|anthropic-ai)([/\\].*|$)',
      ],
      cidrs: const <String>['160.79.104.0/23'],
      subs: <SublaneSpec>[
        _s('ccode', 'Claude Code 终端与 API', 'US', const <String>[
          'api.anthropic.com',
          'platform.claude.com',
          'downloads.claude.ai',
          'statsig.anthropic.com',
        ]),
        _s('cweb', 'Claude Web & 验证链', 'US', const <String>[
          'claude.ai',
          'claude.com',
          'anthropic.com',
          'hcaptcha.com',
          'intercom.io',
          'stripe.com',
        ]),
      ],
    ),
    _v(
      'xai',
      'X',
      0xFF334155,
      'xAI & Grok / X',
      true,
      'US',
      procs: const <String>[
        'Grok.exe',
        'grok.exe',
        'grok',
        'grok-cli',
        'grok-cli.exe',
        'X.exe',
      ],
      procRx: const <String>[r'^(grok|xai)([ _.-].*|\.(exe|app|bin))?$'],
      pkgs: const <String>[
        'ai.x.grok',
        'com.twitter.android',
        'com.twitter.android.lite',
      ],
      pathRx: const <String>[r'.*[/\\](xai|grok|\.grok)[/\\].*'],
      cidrs: const <String>['104.244.42.0/24'],
      subs: <SublaneSpec>[
        _s('grok', 'Grok 网页 / API / CLI', 'US', const <String>[
          'grok.com',
          'x.ai',
          'api.x.ai',
          'auth.x.ai',
          'cli-chat-proxy.grok.com',
        ]),
        _s('xmedia', 'X (Twitter) 网页媒体', 'JP', const <String>[
          'x.com',
          'twitter.com',
          'twimg.com',
          't.co',
        ]),
      ],
    ),
    _v(
      'aiide',
      'ID',
      0xFF7C3AED,
      'AI 编程 IDE 与 Harness',
      true,
      'US',
      procs: const <String>[
        'Cursor.exe',
        'cursor',
        'Cursor',
        'Cursor Helper.exe',
        'cursor-tunnel.exe',
        'Windsurf.exe',
        'windsurf',
        'Windsurf',
        'Windsurf Helper.exe',
        'Trae.exe',
        'trae',
        'Kiro.exe',
        'kiro',
        'Qoder.exe',
        'qoder',
        'Zed.exe',
        'zed',
        'opencode.exe',
        'opencode',
        'opencode-cli.exe',
        'aider.exe',
        'aider',
        'goose.exe',
        'Goose.exe',
        'goosed.exe',
        'cline-cli.exe',
        'amp.exe',
        'crush.exe',
        'droid.exe',
        'Warp.exe',
        'warp.exe',
        'Cherry Studio.exe',
        'CherryStudio.exe',
        'Chatbox.exe',
        'ChatWise.exe',
        'LM Studio.exe',
        'LMStudio.exe',
        'AnythingLLM.exe',
      ],
      procRx: const <String>[
        r'^(cursor|windsurf|codeium|supermaven|trae|kiro|qoder|opencode|aider|goose|goosed|cline-cli|cherrystudio|cherry studio|chatbox|chatwise|lm ?studio|anythingllm|language_server_(windows|macos|linux))([ _.-].*|\.(exe|app|bin))?$',
      ],
      pkgs: const <String>['xyz.chatboxapp.chatbox'],
      pathRx: const <String>[
        r'.*[/\\](\.?(cursor|anysphere|windsurf|codeium|supermaven|trae|kiro|qoder|opencode|aider|goose|cline|roo-cline|cherrystudio|cherry-studio|chatbox|chatwise|lm-studio|anythingllm))[/\\].*',
      ],
      cidrs: const <String>[],
      subs: <SublaneSpec>[
        _s('cursor', 'Cursor 编辑器服务', 'US', const <String>[
          'cursor.com',
          'cursor.sh',
          'cursorapi.com',
          'cursor-cdn.com',
        ]),
        _s('windsurf', 'Windsurf & Codeium & Trae', 'US', const <String>[
          'windsurf.com',
          'codeium.com',
          'codeiumdata.com',
          'supermaven.com',
          'trae.ai',
        ]),
      ],
    ),
    _v(
      'msgh',
      'GH',
      0xFF1E293B,
      'GitHub & Copilot',
      true,
      'HK',
      procs: const <String>[
        'GitHubDesktop.exe',
        'GitHubDesktop',
        'gh.exe',
        'gh',
        'copilot.exe',
        'copilot-agent-win.exe',
        'copilot-language-server.exe',
      ],
      procRx: const <String>[
        r'^(githubdesktop|copilot[-_a-z0-9]*|gh)(\.(exe|app|bin))?$',
      ],
      pkgs: const <String>['com.github.android'],
      pathRx: const <String>[
        r'.*[/\\](github desktop|github cli|github[.-]?copilot|copilot-cli)[/\\].*',
      ],
      cidrs: const <String>['140.82.112.0/20'],
      subs: <SublaneSpec>[
        _s('github', 'GitHub & Copilot', 'HK', const <String>[
          'github.com',
          'githubusercontent.com',
          'githubassets.com',
          'githubcopilot.com',
          'ghcr.io',
        ]),
        _s('office', 'Office 365 & OneDrive (普通浏览器)', 'DIRECT', const <String>[
          'office.com',
          'office365.com',
          'live.com',
          'sharepoint.com',
          'onedrive.com',
        ]),
      ],
    ),
    _v(
      'gateway',
      'GW',
      0xFF0284C7,
      'AI 搜索与模型网关',
      true,
      'US',
      procs: const <String>['Perplexity.exe', 'Perplexity', 'Poe.exe', 'Poe'],
      procRx: const <String>[r'^(perplexity|poe)([ _.-].*|\.(exe|app|bin))?$'],
      pkgs: const <String>[
        'ai.perplexity.app.android',
        'com.quora.poe',
        'co.huggingface.chat',
      ],
      pathRx: const <String>[r'.*[/\\](perplexity|poe)[/\\].*'],
      cidrs: const <String>[],
      subs: <SublaneSpec>[
        _s('pplx', 'Perplexity & Poe', 'US', const <String>[
          'perplexity.ai',
          'pplx.ai',
          'poe.com',
        ]),
        _s('hub', 'OpenRouter & HuggingFace', 'US', const <String>[
          'openrouter.ai',
          'huggingface.co',
          'hf.co',
          'replicate.com',
          'together.ai',
          'groq.com',
        ]),
      ],
    ),
    _v(
      'collab',
      'DV',
      0xFF4F46E5,
      '开发协作与镜像源',
      false,
      'SG',
      procs: const <String>[
        'Telegram.exe',
        'telegram-desktop',
        'AyuGram.exe',
        '64Gram.exe',
        'Discord.exe',
        'DiscordPTB.exe',
        'DiscordCanary.exe',
        'Vesktop.exe',
        'Notion.exe',
        'Linear.exe',
        'Slack.exe',
        'Figma.exe',
        'figmadaemon.exe',
        'com.docker.backend.exe',
      ],
      procRx: const <String>[
        r'^(telegram|ayugram|64gram|discord|discordptb|discordcanary|vesktop|notion|linear|figma|figmadaemon|com\.docker\.backend)([ _.-].*|\.(exe|app|bin))?$',
      ],
      pkgs: const <String>[
        'org.telegram.messenger',
        'org.telegram.messenger.web',
        'org.thunderdog.challegram',
        'tw.nekomimi.nekogram',
        'com.radolyn.ayugram',
        'com.discord',
        'notion.id',
        'com.linear',
        'com.Slack',
        'com.figma.mirror',
      ],
      pathRx: const <String>[
        r'.*[/\\](telegram desktop|ayugram|discord|discordptb|vesktop|notion|linear|figma)[/\\].*',
      ],
      cidrs: const <String>[
        '91.108.4.0/22',
        '91.108.56.0/22',
        '149.154.160.0/20',
      ],
      subs: <SublaneSpec>[
        _s('pkg', 'Docker / NPM / PyPI / Vercel', 'SG', const <String>[
          'docker.io',
          'docker.com',
          'registry.npmjs.org',
          'pypi.org',
          'vercel.app',
        ]),
        _s('im', 'Telegram / Discord / Notion / Linear', 'SG', const <String>[
          'telegram.org',
          't.me',
          'discord.com',
          'discordapp.com',
          'notion.so',
          'linear.app',
        ]),
      ],
    ),
  ];
  static bool simpleTakeover = true;
  static FallbackMode fallbackMode = FallbackMode.direct;
  static bool get fbDir => fallbackMode == FallbackMode.direct;
  static set fbDir(bool value) =>
      fallbackMode = value ? FallbackMode.direct : FallbackMode.proxy;
  static FallbackMode parseFallbackMode(Object? rawMode, Object? rawFbDir) {
    if (rawMode is String) {
      for (final m in FallbackMode.values) {
        if (m.name == rawMode) return m;
      }
    }
    if (rawFbDir is bool) {
      return rawFbDir ? FallbackMode.direct : FallbackMode.proxy;
    }
    return FallbackMode.direct;
  }

  static FallbackMode nextFallbackMode(FallbackMode mode) => switch (mode) {
    FallbackMode.direct => FallbackMode.overseas,
    FallbackMode.overseas => FallbackMode.proxy,
    FallbackMode.proxy => FallbackMode.direct,
  };
  static SplitTunnelConfig splitTunnel = const SplitTunnelConfig();
  static int splitTunnelRev = 0;
  static bool autoFo = true;
  static bool lkReg = true;
  static bool autoHeal = true;
  static bool autoCompanion = true;
  static bool ipOpen = false;
  static int limitMs = 1000;
  static String regCode = 'HK';
  static Map<String, String> stkNs = <String, String>{};
  static Map<String, bool> drawers = <String, bool>{
    'vendors': true,
    'browsers': true,
    'apps': true,
    'apps_px': true,
    'apps_fb': true,
    'logs': false,
  };
  static Set<String> expV = <String>{};
  static Set<String> expA = <String>{};
  static List<AppRuleEntry> appRules = const <AppRuleEntry>[];
  static List<CompanionRule> companions = const <CompanionRule>[];
  static List<BrowserEnvSpec> browserEnvs = defBrowserEnvs();
  static List<VendorSpec> vendors = defVendors();
  static final Map<String, String> liveAssigned = <String, String>{};
  static final Map<String, LiveTreeStat> liveRootStats =
      <String, LiveTreeStat>{};
  static final Map<String, LiveChildOwner> liveTransientChildren =
      <String, LiveChildOwner>{};
  static Completer<void>? _loadCompleter;
  static int configAppliedCount = 0;
  static bool applyingProfile = false;
  static bool _applyQueued = false;
  static Future<void>? _applyRunner;
  static Mode? _savedMode;
  static FindProcessMode? _savedFindProc;
  static Future<List<OsProcNode>> scanOsProcessTree() =>
      _DesktopProcScanner.scan();
  static List<AppRuleEntry> get directRules =>
      appRules.where((e) => e.exit == 'DIRECT').toList();
  static List<AppRuleEntry> get proxyAppRules =>
      appRules.where((e) => e.exit != 'DIRECT').toList();
  static (String, String) detReg(String n, String srv) {
    var bestPos = -1;
    (String, String)? bestHit;
    final rs = n.runes.toList();
    for (var i = 0; i + 1 < rs.length; i++) {
      final a = rs[i], b = rs[i + 1];
      if (a >= 0x1F1E6 && a <= 0x1F1FF && b >= 0x1F1E6 && b <= 0x1F1FF) {
        final rawCd = String.fromCharCodes(<int>[
          a - 0x1F1E6 + 65,
          b - 0x1F1E6 + 65,
        ]);
        if (rawCd != 'CN') {
          final flStr = String.fromCharCodes(<int>[a, b]),
              pos = n.lastIndexOf(flStr) + flStr.length;
          if (pos >= bestPos) {
            bestPos = pos;
            bestHit = _byIso(rawCd == 'UK' ? 'GB' : rawCd);
          }
        }
        i++;
      }
    }
    final nLow = n.toLowerCase(), sLow = '$nLow ${srv.toLowerCase()}';
    for (final (c, l, ts) in rDefs) {
      for (final t in ts) {
        final asc = t.length <= 3 && RegExp(r'^[a-z]+$').hasMatch(t);
        if (!asc && t.runes.length > 1) {
          final p = nLow.lastIndexOf(t);
          if (p >= 0 && p + t.length >= bestPos) {
            bestPos = p + t.length;
            bestHit = (c, l);
          } else if (p < 0 && bestHit == null && sLow.contains(t)) {
            bestHit = (c, l);
          }
        }
      }
    }
    if (bestHit != null) return bestHit;
    var subPos = -1;
    (String, String)? subHit;
    for (final (c, l, ts) in rDefs) {
      for (final t in ts) {
        final asc = t.length <= 3 && RegExp(r'^[a-z]+$').hasMatch(t);
        if (!asc && t.runes.length == 1) {
          final p = nLow.lastIndexOf(t);
          if (p >= subPos && p >= 0) {
            subPos = p;
            subHit = (c, l);
          }
        } else if (asc) {
          if (const <String>{
            'my',
            'id',
            'in',
            'it',
            'is',
            'no',
            'at',
            'us',
            'la',
            'mo',
          }.contains(t)) {
            final m1 = RegExp(
                  '(^|[^A-Za-z])${t.toUpperCase()}[0-9]*(?=[^A-Za-z0-9]|\$)',
                ).allMatches(n).lastOrNull,
                m2 = RegExp(
                  '(^|[-_.\\[\\(])$t([0-9]+|[-_.\\]\\)])',
                ).allMatches(sLow).lastOrNull;
            final p = m1 != null ? m1.end : (m2 != null ? m2.end : -1);
            if (p > subPos) {
              subPos = p;
              subHit = (c, l);
            }
          } else {
            final m = RegExp(
              '(^|[^a-z])${RegExp.escape(t)}[0-9]*(?=[^a-z0-9]|\$)',
            ).allMatches(sLow).lastOrNull;
            if (m != null && m.end > subPos) {
              subPos = m.end;
              subHit = (c, l);
            }
          }
        }
      }
    }
    return subHit ?? ('OTHER', '🌐 其他区域');
  }

  static String regLblOf(String rc) {
    for (final (c, l, _) in rDefs) {
      if (c == rc) return l;
    }
    if (dynRegLbls.containsKey(rc)) return dynRegLbls[rc]!;
    if (rc == 'DIRECT') return '🛡 物理直连';
    if (rc == 'FOLLOW') return '🌐 主干代理';
    if (rc == 'OTHER') return '🌐 其他区域';
    if (rc.length == 2 && RegExp(r'^[A-Z]{2}$').hasMatch(rc))
      return dynRegLbls[rc] = '${_flagOfIso(rc)} $rc';
    return '🌐 $rc';
  }

  static bool isInfoNode(String n) => iKws.any(n.toLowerCase().contains);
  static bool isSelfProcess(String rawProc, [String pkg = '']) {
    final p = rawProc.trim().split(RegExp(r'[/\\]')).last;
    final bp = pkg.isNotEmpty
        ? pkg.toLowerCase()
        : (p.contains(':')
              ? p.split(':').first.toLowerCase()
              : p.toLowerCase());
    if (bp == 'com.blueclash.app') return true;
    return p.isNotEmpty && selfProcessRx.hasMatch(p);
  }

  static bool isOsTreeStopBoundary(String rawExe) {
    final p = rawExe.trim().split(RegExp(r'[/\\]')).last;
    return p.isNotEmpty && osTreeStopBoundaryRx.hasMatch(p);
  }

  static bool isOsNoiseProcess(String rawExe) {
    final p = rawExe.trim().split(RegExp(r'[/\\]')).last;
    return p.isNotEmpty && osNoiseProcessRx.hasMatch(p);
  }

  static bool isTransientShellOrWebView(String rawExe, String rawPath) {
    final p = rawExe.trim().split(RegExp(r'[/\\]')).last;
    if (p.isEmpty) return false;
    if (p.toLowerCase() == 'msedgewebview2.exe') {
      final pt = rawPath.trim().replaceAll('/', '\\').toLowerCase();
      if (pt.isNotEmpty && !pt.contains(r'\microsoft\edgewebview\')) {
        return false;
      }
      return true;
    }
    return transientShellOrWebViewRx.hasMatch(p);
  }

  static bool isStandardDesktopBrowserInstall(String rawExe, String rawPath) {
    final pt = rawPath.trim();
    for (final b in defBrowserEnvs()) {
      if (b.id == 'fp_browser') continue;
      if (pt.isNotEmpty && matchBrowserEnvPathOnly(b, pt)) return true;
      if (pt.isEmpty && matchBrowserEnv(b, rawExe, '')) return true;
    }
    return false;
  }

  static bool isSharedBrowserOrShell(String rawProc) {
    final p = rawProc.trim().split(RegExp(r'[/\\]')).last;
    if (p.isEmpty) return false;
    final basePkg = p.contains(':') ? p.split(':').first : p;
    if (sharedAndroidPkgs.contains(basePkg.toLowerCase())) return true;
    return sharedHostBinaryRx.hasMatch(p);
  }

  static bool isSharedCliRuntime(String rawProc) {
    final p = rawProc.trim().split(RegExp(r'[/\\]')).last;
    return p.isNotEmpty && sharedCliRuntimeRx.hasMatch(p);
  }

  static bool isNonProxyCompanionCandidate(String rawExe, String rawPath) {
    final p = rawExe.trim().split(RegExp(r'[/\\]')).last;
    if (p.isEmpty) return false;
    if (nonProxyCompanionExeRx.hasMatch(p)) return true;
    final normPath = rawPath.trim().replaceAll('/', '\\');
    if (normPath.isEmpty) return false;
    if (nonProxyCompanionPathRx.hasMatch(normPath)) return true;
    final lowPath = normPath.toLowerCase();
    final isAiPrivatePath =
        lowPath.contains(r'\.cache\codex-runtimes\') ||
        lowPath.contains(r'\.antigravity') ||
        lowPath.contains(r'\.codex') ||
        lowPath.contains(r'\.claude') ||
        lowPath.contains(r'\.gemini') ||
        lowPath.contains(r'\.cursor') ||
        lowPath.contains(r'\.windsurf');
    if (isSharedCliRuntime(p) && !isAiPrivatePath) {
      return true;
    }
    return false;
  }

  static Future<File> _stateFile() async =>
      File('${await appPath.homeDirPath}/custom_minimal_v2.json');
  static Future<File> _legacyWlFile() async =>
      File('${await appPath.homeDirPath}/custom_direct_whitelist.json');
  static Future<void> ensureLoaded() async {
    if (_loadCompleter != null) {
      return _loadCompleter!.future;
    }
    final c = Completer<void>();
    _loadCompleter = c;
    try {
      final f = await _stateFile();
      if (f.existsSync()) {
        final m = jsonDecode(await f.readAsString());
        if (m is Map) {
          simpleTakeover = true;
          fallbackMode = parseFallbackMode(m['fbMode'], m['fbDir']);
          if (m.containsKey('splitTunnel')) {
            splitTunnel = SplitTunnelConfig.fromJson(m['splitTunnel']);
            if (splitTunnel.enabled &&
                (Platform.isAndroid
                    ? splitTunnel.androidAppMode !=
                          SplitTunnelAndroidAppMode.excludeDirect
                    : splitTunnel.usesDesktopPortOnly)) {
              fallbackMode = FallbackMode.direct;
            }
            splitTunnelRev++;
          }
          v129DefaultsApplied = m['v129DefaultsApplied'] == true;
          firstSubWizardDone = m['firstSubWizardDone'] == true;
          final savedBg = m['uiCustomBgPath'] is String
              ? (m['uiCustomBgPath'] as String).trim()
              : '';
          final validBg = savedBg.isNotEmpty && File(savedBg).existsSync()
              ? savedBg
              : null;
          BlueSkinController.instance.restore(
            m['uiSkin'] is String ? m['uiSkin'] as String : null,
            m['uiAmbient'] is bool ? m['uiAmbient'] as bool : null,
            customBgPath: validBg,
            customBgOpacity: m['uiCustomBgOpacity'] is num
                ? (m['uiCustomBgOpacity'] as num).toDouble()
                : null,
            customBgBlur: m['uiCustomBgBlur'] is num
                ? (m['uiCustomBgBlur'] as num).toDouble()
                : null,
          );
          wakeupEnabled = m['wakeupEnabled'] != false;
          wakeupActionMode =
              '${m['wakeupActionMode'] ?? 'direct_start'}' == 'wake_app_first'
              ? 'wake_app_first'
              : 'direct_start';
          wakeupAutoStop = m['wakeupAutoStop'] == true;
          if (m['wakeupApps'] is List) {
            final lw = <WakeupAppItem>[];
            final swk = <String>{};
            for (final x in m['wakeupApps'] as List) {
              if (x is Map) {
                final wid = '${x['id'] ?? ''}'.trim();
                if (wid.isNotEmpty && swk.add(wid)) {
                  lw.add((
                    id: wid,
                    label: '${x['label'] ?? wid}',
                    exe: '${x['exe'] ?? ''}',
                    path: '${x['path'] ?? ''}',
                    pkg: '${x['pkg'] ?? ''}',
                    isMobile: x['isMobile'] == true,
                  ));
                }
              }
            }
            wakeupApps = lw;
          }
          autoFo = m['autoFo'] != false;
          lkReg = m['lkReg'] != false;
          autoHeal = m['autoHeal'] != false;
          autoCompanion = m['autoCompanion'] != false;
          ipOpen = m['ipOpen'] == true;
          limitMs = (m['limitMs'] is int)
              ? (m['limitMs'] as int).clamp(400, 5000)
              : 1000;
          final rc = '${m['regCode'] ?? ''}'.trim();
          if (rc.isNotEmpty) regCode = rc;
          if (m['stkNs'] is Map) {
            stkNs = <String, String>{
              for (final e in (m['stkNs'] as Map).entries)
                if ('${e.key}'.isNotEmpty &&
                    '${e.value}'.isNotEmpty &&
                    '${e.value}' != 'DIRECT' &&
                    !isManagedGroup('${e.value}'))
                  '${e.key}': '${e.value}',
            };
          }
          if (m['drawers'] is Map) {
            for (final e in (m['drawers'] as Map).entries) {
              drawers['${e.key}'] = e.value == true;
            }
          }
          drawers.putIfAbsent('browsers', () => true);
          drawers.putIfAbsent('apps_px', () => true);
          drawers.putIfAbsent('apps_fb', () => true);
          if (m['expV'] is List) {
            expV = <String>{for (final x in m['expV'] as List) '$x'};
          }
          if (m['expA'] is List) {
            expA = <String>{for (final x in m['expA'] as List) '$x'};
          }
          final loadedRules = <AppRuleEntry>[];
          final seenIds = <String>{};
          if (m['appRules'] is List) {
            for (final e in m['appRules'] as List) {
              if (e is Map) {
                final id = '${e['id'] ?? ''}';
                if (id.isNotEmpty && seenIds.add(id)) {
                  final ex = '${e['exit'] ?? 'DIRECT'}'.trim();
                  loadedRules.add((
                    id: id,
                    label: '${e['label'] ?? ''}',
                    exe: '${e['exe'] ?? ''}',
                    dir: '${e['dir'] ?? ''}',
                    pkg: '${e['pkg'] ?? ''}',
                    exit: ex.isEmpty ? 'DIRECT' : ex,
                  ));
                }
              }
            }
          }
          if (m['whitelist'] is List) {
            for (final e in m['whitelist'] as List) {
              if (e is Map) {
                final id = '${e['id'] ?? ''}';
                if (id.isNotEmpty && seenIds.add(id)) {
                  loadedRules.add((
                    id: id,
                    label: '${e['label'] ?? ''}',
                    exe: '${e['exe'] ?? ''}',
                    dir: '${e['dir'] ?? ''}',
                    pkg: '${e['pkg'] ?? ''}',
                    exit: 'DIRECT',
                  ));
                }
              }
            }
          }
          appRules = loadedRules;
          final loadedCompanions = <CompanionRule>[];
          final seenCompIds = <String>{};
          if (m['companions'] is List) {
            for (final cp in m['companions'] as List) {
              if (cp is Map) {
                final id = '${cp['id'] ?? ''}'.trim();
                final exe = '${cp['exe'] ?? ''}'.trim();
                final exePath = '${cp['exePath'] ?? ''}'.trim();
                if (id.isNotEmpty &&
                    (exe.isNotEmpty || exePath.isNotEmpty) &&
                    seenCompIds.add(id)) {
                  loadedCompanions.add((
                    id: id,
                    exe: exe,
                    exePath: exePath,
                    dir: '${cp['dir'] ?? ''}'.trim(),
                    ownerKind: '${cp['ownerKind'] ?? 'vendor'}'.trim(),
                    ownerId: '${cp['ownerId'] ?? 'aiide'}'.trim(),
                    rootExe: '${cp['rootExe'] ?? ''}'.trim(),
                    chain: '${cp['chain'] ?? ''}'.trim(),
                    enabled: cp['enabled'] != false,
                  ));
                }
              }
            }
          }
          if (m['companions'] is List) companions = loadedCompanions;
          final loadedBrowsers = <BrowserEnvSpec>[];
          final bMap = m['browserEnvs'] is Map
              ? m['browserEnvs'] as Map
              : const <String, dynamic>{};
          for (final db in defBrowserEnvs()) {
            final ov = bMap[db.id];
            if (ov is Map) {
              final ex = '${ov['exit'] ?? db.exit}'.trim();
              loadedBrowsers.add((
                id: db.id,
                badge: db.badge,
                colVal: db.colVal,
                name: db.name,
                hint: db.hint,
                enabled: ov['enabled'] is bool
                    ? ov['enabled'] as bool
                    : db.enabled,
                exit: ex.isEmpty || ex == 'DIRECT' ? db.exit : ex,
                custom: false,
                procs: db.procs,
                procRx: db.procRx,
                pkgs: db.pkgs,
                pathRx: db.pathRx,
                customDir: db.customDir,
              ));
            } else {
              loadedBrowsers.add(db);
            }
          }
          if (m['customBrowsers'] is List) {
            final seenCustomB = <String>{};
            for (final cb in m['customBrowsers'] as List) {
              if (cb is Map) {
                final id = '${cb['id'] ?? ''}'.trim();
                if (id.isNotEmpty && seenCustomB.add(id)) {
                  final exe = '${cb['exe'] ?? ''}'.trim();
                  final pkg = '${cb['pkg'] ?? ''}'.trim();
                  final cDir = '${cb['dir'] ?? ''}'.trim();
                  final ex = '${cb['exit'] ?? 'SG'}'.trim();
                  loadedBrowsers.add((
                    id: id,
                    badge: 'Cu',
                    colVal: 0xFF2563EB,
                    name: '${cb['name'] ?? (exe.isNotEmpty ? exe : cDir)}',
                    hint: cDir.isNotEmpty
                        ? '自定义便携/多开目录: $cDir'
                        : '自定义专享浏览器进程: ${exe.isNotEmpty ? exe : pkg}',
                    enabled: cb['enabled'] != false,
                    exit: ex.isEmpty || ex == 'DIRECT' ? 'SG' : ex,
                    custom: true,
                    procs: exe.isNotEmpty ? <String>[exe] : const <String>[],
                    procRx: const <String>[],
                    pkgs: pkg.isNotEmpty ? <String>[pkg] : const <String>[],
                    pathRx: const <String>[],
                    customDir: cDir,
                  ));
                }
              }
            }
          }
          browserEnvs = loadedBrowsers;
          if (m['vendors'] is Map) {
            final vm = m['vendors'] as Map;
            vendors = <VendorSpec>[
              for (final dv in defVendors())
                () {
                  final ov = vm[dv.id];
                  if (ov is! Map) return dv;
                  final subExit = ov['subExit'] is Map
                      ? ov['subExit'] as Map
                      : const <String, dynamic>{};
                  final cSubs = <SublaneSpec>[
                    if (ov['customSubs'] is List)
                      for (final cs in ov['customSubs'] as List)
                        if (cs is Map && '${cs['domains'] ?? ''}'.isNotEmpty)
                          (
                            id: '${cs['id'] ?? ''}',
                            name: '${cs['name'] ?? ''}',
                            domains: <String>[
                              for (final d in '${cs['domains']}'.split(','))
                                if (d.trim().isNotEmpty) d.trim(),
                            ],
                            exit: '${cs['exit'] ?? dv.defEx}',
                          ),
                  ];
                  final hIps = <String>[
                    if (ov['hIps'] is List)
                      for (final ip in ov['hIps'] as List)
                        if ('$ip'.trim().isNotEmpty) '$ip'.trim(),
                  ];
                  final lDirs = <String>[
                    if (ov['learnedDirs'] is List)
                      for (final d in ov['learnedDirs'] as List)
                        if ('$d'.trim().isNotEmpty) '$d'.trim(),
                  ];
                  final seenAppIds = <String>{};
                  final cApps = <VendorAppItem>[
                    if (ov['customApps'] is List)
                      for (final ca in ov['customApps'] as List)
                        if (ca is Map &&
                            '${ca['id'] ?? ''}'.isNotEmpty &&
                            seenAppIds.add('${ca['id']}'))
                          (
                            id: '${ca['id']}',
                            label: '${ca['label'] ?? ''}',
                            exe: '${ca['exe'] ?? ''}',
                            dir: '${ca['dir'] ?? ''}',
                            pkg: '${ca['pkg'] ?? ''}',
                          ),
                  ];
                  if (dv.id == 'custom_default' && ov.containsKey('bakEx')) {
                    custBakEx['custom_default'] = '${ov['bakEx'] ?? ''}'.trim();
                  }
                  final cNm =
                      dv.id == 'custom_default' &&
                          '${ov['name'] ?? ''}'.trim().isNotEmpty
                      ? '${ov['name']}'.trim()
                      : dv.name;
                  final cBg =
                      dv.id == 'custom_default' &&
                          '${ov['badge'] ?? ''}'.trim().isNotEmpty
                      ? '${ov['badge']}'.trim()
                      : dv.badge;
                  return (
                    id: dv.id,
                    badge: cBg,
                    colVal: dv.colVal,
                    name: cNm,
                    enabled: ov['enabled'] is bool
                        ? ov['enabled'] as bool
                        : dv.enabled,
                    defEx: '${ov['defEx'] ?? dv.defEx}',
                    procs: dv.procs,
                    procRx: dv.procRx,
                    pkgs: dv.pkgs,
                    pathRx: dv.pathRx,
                    learnedDirs: lDirs,
                    customApps: cApps,
                    cidrs: dv.cidrs,
                    hIps: hIps,
                    subs: <SublaneSpec>[
                      ...cSubs,
                      for (final sl in dv.subs)
                        (
                          id: sl.id,
                          name: sl.name,
                          domains: sl.domains,
                          exit: '${subExit[sl.id] ?? sl.exit}',
                        ),
                    ],
                  );
                }(),
            ];
            final extraCust = <VendorSpec>[
              for (final me in vm.entries)
                if ('${me.key}'.startsWith('custom_grp_') && me.value is Map)
                  () {
                    final ov = me.value as Map;
                    final ex = '${ov['defEx'] ?? 'SG'}'.trim();
                    custBakEx['${me.key}'] = '${ov['bakEx'] ?? ''}'.trim();
                    final cSubs = <SublaneSpec>[
                      if (ov['customSubs'] is List)
                        for (final cs in ov['customSubs'] as List)
                          if (cs is Map && '${cs['domains'] ?? ''}'.isNotEmpty)
                            (
                              id: '${cs['id'] ?? ''}',
                              name: '${cs['name'] ?? ''}',
                              domains: <String>[
                                for (final d in '${cs['domains']}'.split(','))
                                  if (d.trim().isNotEmpty) d.trim(),
                              ],
                              exit: '${cs['exit'] ?? ex}',
                            ),
                    ];
                    final hIps = <String>[
                      if (ov['hIps'] is List)
                        for (final ip in ov['hIps'] as List)
                          if ('$ip'.trim().isNotEmpty) '$ip'.trim(),
                    ];
                    final lDirs = <String>[
                      if (ov['learnedDirs'] is List)
                        for (final d in ov['learnedDirs'] as List)
                          if ('$d'.trim().isNotEmpty) '$d'.trim(),
                    ];
                    final seenA = <String>{};
                    final cApps = <VendorAppItem>[
                      if (ov['customApps'] is List)
                        for (final ca in ov['customApps'] as List)
                          if (ca is Map &&
                              '${ca['id'] ?? ''}'.isNotEmpty &&
                              seenA.add('${ca['id']}'))
                            (
                              id: '${ca['id']}',
                              label: '${ca['label'] ?? ''}',
                              exe: '${ca['exe'] ?? ''}',
                              dir: '${ca['dir'] ?? ''}',
                              pkg: '${ca['pkg'] ?? ''}',
                            ),
                    ];
                    final nm = '${ov['name'] ?? '自定义分组'}'.trim();
                    final bg = '${ov['badge'] ?? '自'}'.trim();
                    final col = ov['colVal'] is int
                        ? ov['colVal'] as int
                        : 0xFF4F46E5;
                    return (
                      id: '${me.key}',
                      badge: bg.isEmpty ? '自' : bg,
                      colVal: col,
                      name: nm.isEmpty ? '自定义分组' : nm,
                      enabled: ov['enabled'] != false,
                      defEx: ex.isEmpty ? 'SG' : ex,
                      procs: const <String>[],
                      procRx: const <String>[],
                      pkgs: const <String>[],
                      pathRx: const <String>[],
                      learnedDirs: lDirs,
                      customApps: cApps,
                      cidrs: const <String>[],
                      hIps: hIps,
                      subs: cSubs,
                    );
                  }(),
            ];
            if (extraCust.isNotEmpty) {
              vendors = <VendorSpec>[
                vendors.first,
                ...extraCust,
                ...vendors.skip(1),
              ];
            }
          }
          autoCompanion = true;
          if (m['countryExtraRoutes'] is Map) {
            countryExtraRoutes = <String, List<String>>{};
            for (final ce in (m['countryExtraRoutes'] as Map).entries) {
              final k = '${ce.key}'.trim();
              if (k.isNotEmpty && ce.value is List) {
                final ls = <String>[
                  for (final x in ce.value as List)
                    if ('$x'.trim().isNotEmpty && '$x'.trim() != k) '$x'.trim(),
                ];
                if (ls.isNotEmpty) countryExtraRoutes[k] = ls;
              }
            }
          }
          if (m['countryRouteMode'] is Map) {
            countryRouteMode = <String, String>{
              for (final me in (m['countryRouteMode'] as Map).entries)
                if ('${me.key}'.isNotEmpty && '${me.value}'.isNotEmpty)
                  '${me.key}': '${me.value}',
            };
          }
          if (m['countrySubPref'] is Map) {
            countrySubPref = <String, int>{
              for (final pe in (m['countrySubPref'] as Map).entries)
                if ('${pe.key}'.trim().isNotEmpty &&
                    (int.tryParse('${pe.value}') ?? 0) > 0)
                  '${pe.key}'.trim().toUpperCase(): int.parse('${pe.value}'),
            };
          }
          blacklistMasterEnabled = m['blacklistMasterEnabled'] != false;
          blacklistResetEpoch = (m['blacklistResetEpoch'] is int)
              ? m['blacklistResetEpoch'] as int
              : 1;
          if (m['blacklistRules'] is List) {
            final loadedBl = <BlacklistRule>[];
            final seenBl = <String>{};
            for (final rawBl in m['blacklistRules'] as List) {
              if (rawBl is Map) {
                final bid = '${rawBl['id'] ?? ''}'.trim();
                final tgt = '${rawBl['target'] ?? ''}'.trim();
                if (bid.isNotEmpty && tgt.isNotEmpty && seenBl.add(bid)) {
                  loadedBl.add((
                    id: bid,
                    target: tgt,
                    kind: '${rawBl['kind'] ?? 'DOM'}'.trim().toUpperCase(),
                    matchSubdomain: rawBl['matchSubdomain'] == true,
                    note: '${rawBl['note'] ?? ''}'.trim(),
                    enabled: rawBl['enabled'] != false,
                    upLimitKbps:
                        int.tryParse('${rawBl['upLimitKbps'] ?? 0}') ?? 0,
                    downLimitKbps:
                        int.tryParse('${rawBl['downLimitKbps'] ?? 0}') ?? 0,
                    blockedBytes:
                        int.tryParse('${rawBl['blockedBytes'] ?? 0}') ?? 0,
                    hits: int.tryParse('${rawBl['hits'] ?? 0}') ?? 0,
                  ));
                }
              }
            }
            blacklistRules = loadedBl;
          }
          unawaited(syncBlacklistKernelFile());
          mergeAllSubs = m['mergeAllSubs'] != false;
          autoWhoamiDaily = m['autoWhoamiDaily'] != false;
          lastWhoamiDate = '${m['lastWhoamiDate'] ?? ''}'.trim();
          lastWhoamiAt = '${m['lastWhoamiAt'] ?? ''}'.trim();
          if (m['disabledSubIds'] is List) {
            disabledSubIds = <int>{
              for (final x in m['disabledSubIds'] as List)
                if (int.tryParse('$x') != null) int.parse('$x'),
            };
          }
          if (m['knownSubs'] is List) {
            final ks = <(int, String)>[];
            for (final x in m['knownSubs'] as List) {
              if (x is Map) {
                final id = int.tryParse('${x['id'] ?? ''}');
                if (id != null) ks.add((id, '${x['label'] ?? '订阅 #$id'}'));
              }
            }
            if (ks.isNotEmpty) knownSubs = ks;
          }
          if (m['ipGeoCache'] is Map) {
            for (final ge in (m['ipGeoCache'] as Map).entries) {
              if ('${ge.key}'.isNotEmpty && '${ge.value}'.isNotEmpty)
                ipGeoCache['${ge.key}'] = '${ge.value}';
            }
          }
          if (m['nodeExitCache'] is Map) {
            for (final ne in (m['nodeExitCache'] as Map).entries) {
              if ('${ne.key}'.isNotEmpty && '${ne.value}'.isNotEmpty)
                nodeExitCache['${ne.key}'] = '${ne.value}';
            }
          }
          if (m['whoamiFpCache'] is Map) {
            for (final fe in (m['whoamiFpCache'] as Map).entries) {
              if ('${fe.key}'.isNotEmpty && '${fe.value}'.isNotEmpty)
                whoamiFpCache['${fe.key}'] = '${fe.value}';
            }
          }
          return;
        }
      }
      final lf = await _legacyWlFile();
      if (lf.existsSync()) {
        final raw = jsonDecode(await lf.readAsString());
        if (raw is List) {
          appRules = <AppRuleEntry>[
            for (final e in raw)
              if (e is Map)
                (
                  id: '${e['id'] ?? ''}',
                  label: '${e['label'] ?? ''}',
                  exe: '${e['exe'] ?? ''}',
                  dir: '${e['dir'] ?? ''}',
                  pkg: '${e['pkg'] ?? ''}',
                  exit: 'DIRECT',
                ),
          ];
        }
      }
    } catch (_) {
    } finally {
      autoCompanion = true;
      syncHttpProxyPortOverride();
      unawaited(SkinAssetPackManager.loadFromDisk());
      await ensureGeoIpLoaded();
      if (!Platform.isAndroid && !Platform.isIOS) {
        await refreshIoaEnvironment();
      }
      if (sanitizeLoadedSplitState()) {
        unawaited(savePrefs());
      }
      await reloadMergedFromDisk();
      if (!c.isCompleted) c.complete();
    }
  }

  static int lastSanitizedPoisonCount = 0;

  @visibleForTesting
  static bool sanitizeLoadedSplitState() {
    var removed = 0;
    final cleanCompanions = <CompanionRule>[];
    for (final cp in companions) {
      if (isNonProxyCompanionCandidate(cp.exe, cp.exePath)) {
        removed++;
      } else {
        cleanCompanions.add(cp);
      }
    }
    if (cleanCompanions.length != companions.length) {
      companions = cleanCompanions;
    }
    var vendorsChanged = false;
    final cleanVendors = <VendorSpec>[];
    for (final v in vendors) {
      if (v.hIps.isEmpty) {
        cleanVendors.add(v);
        continue;
      }
      final keptIps = <String>[];
      for (final rawIp in v.hIps) {
        final ip = rawIp.trim();
        final parsed = InternetAddress.tryParse(ip);
        final cc = ip.isNotEmpty ? lookupIpSync(ip) : '';
        if (parsed == null || cc == 'CN' || cc == 'ANYCAST') {
          removed++;
        } else {
          keptIps.add(ip);
        }
      }
      if (keptIps.length != v.hIps.length) {
        vendorsChanged = true;
        cleanVendors.add((
          id: v.id,
          badge: v.badge,
          colVal: v.colVal,
          name: v.name,
          enabled: v.enabled,
          defEx: v.defEx,
          procs: v.procs,
          procRx: v.procRx,
          pkgs: v.pkgs,
          pathRx: v.pathRx,
          learnedDirs: v.learnedDirs,
          customApps: v.customApps,
          cidrs: v.cidrs,
          hIps: keptIps,
          subs: v.subs,
        ));
      } else {
        cleanVendors.add(v);
      }
    }
    if (vendorsChanged) {
      vendors = cleanVendors;
    }
    if (removed > 0) {
      lastSanitizedPoisonCount += removed;
    }
    return removed > 0;
  }

  static Future<void> _saveChain = Future<void>.value();

  static Future<void> _writeFileAtomically(File target, String content) async {
    await target.parent.create(recursive: true);
    final tmp = File(
      '${target.path}.tmp.${DateTime.now().microsecondsSinceEpoch}',
    );
    try {
      await tmp.writeAsString(content, flush: true);
      await tmp.rename(target.path);
    } catch (_) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      await target.writeAsString(content, flush: true);
    }
  }

  static Future<void> savePrefs() {
    final next = _saveChain.then((_) => _savePrefsImpl(), onError: (_) {});
    _saveChain = next.catchError((_) {});
    return next;
  }

  static Future<void> _savePrefsImpl() async {
    try {
      final defIds = <String, Set<String>>{
        for (final dv in defVendors())
          dv.id: <String>{for (final sl in dv.subs) sl.id},
      };
      final vJson = <String, dynamic>{
        for (final v in vendors)
          v.id: <String, dynamic>{
            'name': v.name,
            'badge': v.badge,
            'colVal': v.colVal,
            'bakEx': custBakEx[v.id] ?? '',
            'enabled': v.enabled,
            'defEx': v.defEx,
            'hIps': v.hIps.take(64).toList(),
            'learnedDirs': v.learnedDirs.take(32).toList(),
            'customApps': <Map<String, String>>[
              for (final ca in v.customApps.take(64))
                <String, String>{
                  'id': ca.id,
                  'label': ca.label,
                  'exe': ca.exe,
                  'dir': ca.dir,
                  'pkg': ca.pkg,
                },
            ],
            'subExit': <String, String>{
              for (final sl in v.subs)
                if ((defIds[v.id] ?? const <String>{}).contains(sl.id))
                  sl.id: sl.exit,
            },
            'customSubs': <Map<String, String>>[
              for (final sl in v.subs)
                if (!(defIds[v.id] ?? const <String>{}).contains(sl.id))
                  <String, String>{
                    'id': sl.id,
                    'name': sl.name,
                    'domains': sl.domains.join(','),
                    'exit': sl.exit,
                  },
            ],
          },
      };
      final bJson = <String, dynamic>{
        for (final b in browserEnvs)
          if (!b.custom)
            b.id: <String, dynamic>{'enabled': b.enabled, 'exit': b.exit},
      };
      final cbJson = <Map<String, dynamic>>[
        for (final b in browserEnvs)
          if (b.custom)
            <String, dynamic>{
              'id': b.id,
              'name': b.name,
              'enabled': b.enabled,
              'exit': b.exit,
              'exe': b.procs.isNotEmpty ? b.procs.first : '',
              'pkg': b.pkgs.isNotEmpty ? b.pkgs.first : '',
              'dir': b.customDir,
            },
      ];
      final compJson = <Map<String, dynamic>>[
        for (final cp in companions.take(128))
          <String, dynamic>{
            'id': cp.id,
            'exe': cp.exe,
            'exePath': cp.exePath,
            'dir': cp.dir,
            'ownerKind': cp.ownerKind,
            'ownerId': cp.ownerId,
            'rootExe': cp.rootExe,
            'chain': cp.chain,
            'enabled': cp.enabled,
          },
      ];
      final f = await _stateFile();
      await _writeFileAtomically(
        f,
        jsonEncode(<String, dynamic>{
          'simpleTakeover': simpleTakeover,
          'fbDir': fbDir,
          'fbMode': fallbackMode.name,
          'v129DefaultsApplied': v129DefaultsApplied,
          'firstSubWizardDone': firstSubWizardDone,
          'uiSkin': BlueSkinController.instance.skin.id.name,
          'uiAmbient': BlueSkinController.instance.ambient,
          'uiCustomBgPath': BlueSkinController.instance.customBgPath,
          'uiCustomBgOpacity': BlueSkinController.instance.customBgOpacity,
          'uiCustomBgBlur': BlueSkinController.instance.customBgBlur,
          'splitTunnel': splitTunnel.toJson(),
          'wakeupEnabled': wakeupEnabled,
          'wakeupActionMode': wakeupActionMode,
          'wakeupAutoStop': wakeupAutoStop,
          'wakeupApps': <Map<String, dynamic>>[
            for (final w in wakeupApps)
              <String, dynamic>{
                'id': w.id,
                'label': w.label,
                'exe': w.exe,
                'path': w.path,
                'pkg': w.pkg,
                'isMobile': w.isMobile,
              },
          ],
          'autoFo': autoFo,
          'lkReg': lkReg,
          'autoHeal': autoHeal,
          'autoCompanion': autoCompanion,
          'ipOpen': ipOpen,
          'limitMs': limitMs,
          'regCode': regCode,
          'stkNs': stkNs,
          'drawers': drawers,
          'expV': expV.toList(),
          'expA': expA.toList(),
          'appRules': <Map<String, String>>[
            for (final e in appRules)
              <String, String>{
                'id': e.id,
                'label': e.label,
                'exe': e.exe,
                'dir': e.dir,
                'pkg': e.pkg,
                'exit': e.exit,
              },
          ],
          'companions': compJson,
          'browserEnvs': bJson,
          'customBrowsers': cbJson,
          'vendors': vJson,
          'countryExtraRoutes': countryExtraRoutes,
          'countryRouteMode': countryRouteMode,
          'countrySubPref': countrySubPref,
          'blacklistMasterEnabled': blacklistMasterEnabled,
          'blacklistResetEpoch': blacklistResetEpoch,
          'blacklistRules': <Map<String, dynamic>>[
            for (final r in blacklistRules)
              <String, dynamic>{
                'id': r.id,
                'target': r.target,
                'kind': r.kind,
                'matchSubdomain': r.matchSubdomain,
                'note': r.note,
                'enabled': r.enabled,
                'upLimitKbps': r.upLimitKbps,
                'downLimitKbps': r.downLimitKbps,
                'blockedBytes': r.blockedBytes,
                'hits': r.hits,
              },
          ],
          'mergeAllSubs': mergeAllSubs,
          'disabledSubIds': disabledSubIds.toList(),
          'knownSubs': <Map<String, dynamic>>[
            for (final s in knownSubs)
              <String, dynamic>{'id': s.$1, 'label': s.$2},
          ],
          'autoWhoamiDaily': autoWhoamiDaily,
          'lastWhoamiDate': lastWhoamiDate,
          'lastWhoamiAt': lastWhoamiAt,
          'ipGeoCache': _newestOf(ipGeoCache, 3000),
          'nodeExitCache': _newestOf(nodeExitCache, 5000),
          'whoamiFpCache': _newestOf(whoamiFpCache, 5000),
        }),
      );
    } catch (_) {}
  }

  static String safeDir(String pp) {
    final rawT = pp.trim();
    if (rawT.startsWith('/')) {
      final mApp = RegExp(
        r'^(/[^,]+?\.app)(?:/|$)',
        caseSensitive: false,
      ).firstMatch(rawT);
      if (mApp != null) {
        final bDir = mApp.group(1)!;
        return isStandardDesktopBrowserInstall('', '$bDir/Contents/MacOS/x')
            ? ''
            : bDir;
      }
      final pLow = rawT.toLowerCase();
      if (RegExp(
            r'^/(applications|usr|bin|sbin|opt|system|library)(/|$)',
          ).hasMatch(pLow) ||
          RegExp(
            r'^/(users|home)/[^/]+(/(applications|desktop|downloads|library|\.local|\.local/bin))?/?$',
          ).hasMatch(pLow))
        return '';
    }
    final c = pp.trim().replaceAll('/', '\\');
    if (c.isEmpty || !c.contains('\\')) return '';
    var ds = c.split('\\').where((s) => s.isNotEmpty).toList();
    if (ds.length < 3) return '';
    ds = ds.sublist(0, ds.length - 1);
    while (ds.length >= 3 &&
        RegExp(
          r'^([vV]?\d+[.\d_-]*|app-\d+[.\d_-]*|bin|x64|x86|win64|client|resources|app|extensions)$',
          caseSensitive: false,
        ).hasMatch(ds.last)) {
      ds = ds.sublist(0, ds.length - 1);
    }
    if (ds.length < 2) return '';
    final j = ds.join('\\');
    final lw = j.toLowerCase();
    if (RegExp(
          r'^[a-z]:\\(windows|windows\\system32|windows\\syswow64|program files|program files \(x86\)|program files\\windowsapps|programdata)$',
        ).hasMatch(lw) ||
        RegExp(
          r'^[a-z]:\\users\\[^\\]+(\\(desktop|downloads|appdata|appdata\\local|appdata\\local\\programs|appdata\\roaming|\.local|\.local\\bin))?$',
        ).hasMatch(lw)) {
      return '';
    }
    return pp.trim().startsWith('/') ? '/${ds.join('/')}' : j;
  }

  static String exitTargetOf(String code) {
    if (code == 'DIRECT') return 'DIRECT';
    if (code == 'FOLLOW' || !isValidRegCode(code)) return hubGroup;
    return regGroup(code);
  }

  static String vendorUnifiedExit(VendorSpec v) {
    if (v.id.startsWith('custom_')) return custCatGroup(v.id);
    final code = v.defEx == 'DIRECT' ? 'FOLLOW' : v.defEx;
    return exitTargetOf(code);
  }

  static String browserUnifiedExit(BrowserEnvSpec b) {
    final code = b.exit == 'DIRECT' ? 'FOLLOW' : b.exit;
    return exitTargetOf(code);
  }

  static (bool active, String ownerName, String exitCode, String targetGroup)
  resolveCompanionOwner(CompanionRule cp) {
    if (!cp.enabled) return (false, '', '', '');
    if (cp.ownerKind == 'browser') {
      final b = browserEnvs.where((x) => x.id == cp.ownerId).firstOrNull;
      if (b == null || !b.enabled) return (false, b?.name ?? '', '', '');
      return (true, b.name, b.exit, browserUnifiedExit(b));
    }
    if (cp.ownerKind == 'app') {
      final a = appRules.where((x) => x.id == cp.ownerId).firstOrNull;
      if (a == null || a.exit == 'DIRECT')
        return (false, a?.label ?? '', '', '');
      return (true, a.label, a.exit, wlExitTargetOf(a.exit));
    }
    final v = vendors.where((x) => x.id == cp.ownerId).firstOrNull;
    if (v == null || !v.enabled) return (false, v?.name ?? '', '', '');
    return (true, v.name, effVendorExitCode(v), vendorUnifiedExit(v));
  }

  static void _emitExactFileRule(
    void Function(String) ad,
    String rawPath,
    String target,
  ) {
    final clean = rawPath.trim();
    if (clean.isEmpty) return;
    final segs = clean
        .split(RegExp(r'[/\\]+'))
        .where((s) => s.isNotEmpty)
        .map((s) => RegExp.escape(s).replaceAll(',', '.'))
        .toList();
    if (segs.length >= 2) {
      final prefix = clean.startsWith('/') ? r'/' : '';
      ad('PROCESS-PATH-REGEX,(?i)^$prefix${segs.join(r'[/\\]')}\$,$target');
    }
  }

  static void _emitDirPathRule(
    void Function(String) ad,
    String rawDir,
    String target,
  ) {
    if (rawDir.isEmpty || rawDir.contains(',')) return;
    final ps = rawDir
        .split(RegExp(r'[/\\]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (ps.length >= 2) {
      final prefix = rawDir.startsWith('/') ? r'/' : '';
      ad(
        'PROCESS-PATH-REGEX,(?i)^$prefix${ps.map(RegExp.escape).join(r'[/\\]')}[/\\\\].+,$target',
      );
    }
  }

  static void _emitPackageAndExeRules(
    void Function(String) ad, {
    required String pkg,
    required String exe,
    required String dir,
    required String target,
  }) {
    if (pkg.isNotEmpty && !pkg.contains(',')) {
      ad('PROCESS-NAME,$pkg,$target');
      ad('PROCESS-NAME-REGEX,^${RegExp.escape(pkg)}(:.*)?\$,$target');
    }
    if (exe.isNotEmpty && !exe.contains(',')) {
      ad('PROCESS-NAME,$exe,$target');
      if (!Platform.isAndroid && !exe.contains('.')) {
        ad('PROCESS-NAME,$exe.exe,$target');
      }
      final st = exe.replaceAll(
        RegExp(r'\.(exe|app|bin)$', caseSensitive: false),
        '',
      );
      if (st.length >= 3 &&
          st.toLowerCase() != 'msedge' &&
          RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(st)) {
        ad(
          'PROCESS-NAME-REGEX,(?i)^${RegExp.escape(st)}([ _.-].*|\\.(exe|app|bin))?\$,$target',
        );
      }
    }
    _emitDirPathRule(ad, dir, target);
  }

  static void _emitCompanionRule(
    void Function(String) ad,
    CompanionRule cp,
    String target,
  ) {
    if (cp.exePath.isNotEmpty) {
      _emitExactFileRule(ad, cp.exePath, target);
    }
    final isSharedName =
        isSharedBrowserOrShell(cp.exe) ||
        isSharedCliRuntime(cp.exe) ||
        isTransientShellOrWebView(cp.exe, cp.exePath);
    if (!isSharedName && cp.exe.isNotEmpty && !cp.exe.contains(',')) {
      ad('PROCESS-NAME,${cp.exe},$target');
    } else if (cp.exePath.isEmpty &&
        cp.exe.isNotEmpty &&
        !cp.exe.contains(',') &&
        !isTransientShellOrWebView(cp.exe, '')) {
      ad('PROCESS-NAME,${cp.exe},$target');
    }
    if (!isSharedName && cp.dir.isNotEmpty) {
      _emitDirPathRule(ad, cp.dir, target);
    }
  }

  static List<String> simpleRules() {
    final out = <String>[];
    final sn = <String>{};
    void ad(String r) {
      if (!r.contains(',,') && sn.add(r)) out.add(r);
    }

    ad('DOMAIN,checkip.amazonaws.com,${probeGroupAt(0)}');
    ad('DOMAIN,api.ipify.org,${probeGroupAt(0)}');
    ad('DOMAIN,ipv4.icanhazip.com,${probeGroupAt(1)}');
    ad('DOMAIN,v4.ident.me,${probeGroupAt(1)}');
    ad('DOMAIN,icanhazip.com,${probeGroupAt(2)}');
    ad('DOMAIN,ident.me,${probeGroupAt(2)}');
    ad('DOMAIN,api64.ipify.org,${probeGroupAt(3)}');
    ad('DOMAIN,wtfismyip.com,${probeGroupAt(3)}');
    for (final lan in const <String>[
      '127.0.0.0/8',
      '10.0.0.0/8',
      '172.16.0.0/12',
      '192.168.0.0/16',
      '100.64.0.0/10',
      '169.254.0.0/16',
    ]) {
      ad('IP-CIDR,$lan,DIRECT,no-resolve');
    }
    if (splitTunnel.enabled) {
      for (final r in splitTunnel.directCidrRules()) {
        ad(r);
      }
      for (final r in splitTunnel.directDomainRules()) {
        ad(r);
      }
    }
    for (final selfProc in const <String>[
      'BlueClash.exe',
      'BlueClash',
      'com.blueclash.app',
    ]) {
      ad('AND,((PROCESS-NAME,$selfProc),(DOMAIN-SUFFIX,github.com)),$hubGroup');
      ad(
        'AND,((PROCESS-NAME,$selfProc),(DOMAIN-SUFFIX,githubusercontent.com)),$hubGroup',
      );
    }
    if (blacklistMasterEnabled) {
      for (final br in blacklistRules) {
        if (!br.enabled) continue;
        if (br.upLimitKbps == 0 && br.downLimitKbps == 0) {
          final cleanT = br.target.trim().toLowerCase();
          if (cleanT.isEmpty || cleanT.contains(',')) continue;
          if (br.kind == 'CIDR') {
            ad(
              '${cleanT.contains(':') ? "IP-CIDR6" : "IP-CIDR"},$cleanT,REJECT-DROP,no-resolve',
            );
          } else if (br.kind == 'IP') {
            ad(
              '${cleanT.contains(':') ? "IP-CIDR6,$cleanT/128" : "IP-CIDR,$cleanT/32"},REJECT-DROP,no-resolve',
            );
          } else if (br.kind == 'SUFFIX') {
            final bare = cleanT
                .replaceFirst(RegExp(r'^\*\.'), '')
                .replaceFirst(RegExp(r'^\.'), '');
            if (bare.isNotEmpty) ad('DOMAIN-SUFFIX,$bare,REJECT-DROP');
          } else {
            final bare = cleanT.replaceFirst(RegExp(r'^\*\.'), '');
            if (bare.isNotEmpty) ad('DOMAIN,$bare,REJECT-DROP');
          }
        }
      }
    }
    for (final w in appRules) {
      if (w.exit == 'DIRECT') {
        _emitPackageAndExeRules(
          ad,
          pkg: w.pkg,
          exe: w.exe,
          dir: w.dir,
          target: wlExitTargetOf(w.exit),
        );
      }
    }
    if (splitTunnel.enabled) {
      ad('GEOSITE,private,DIRECT');
      ad('GEOIP,private,DIRECT,no-resolve');
      ad('GEOSITE,cn,DIRECT');
      ad('GEOIP,CN,DIRECT,no-resolve');
    }
    for (final w in appRules) {
      if (w.exit != 'DIRECT') {
        _emitPackageAndExeRules(
          ad,
          pkg: w.pkg,
          exe: w.exe,
          dir: w.dir,
          target: wlExitTargetOf(w.exit),
        );
      }
    }
    for (final b in browserEnvs) {
      if (!b.enabled) continue;
      final bt = browserUnifiedExit(b);
      _emitDirPathRule(ad, b.customDir, bt);
      for (final rx in b.pathRx) {
        if (rx.isNotEmpty) {
          ad(
            'PROCESS-PATH-REGEX,${rx.startsWith("(?i)") ? rx : "(?i)$rx"},$bt',
          );
        }
      }
    }
    for (final b in browserEnvs) {
      if (!b.enabled) continue;
      final bt = browserUnifiedExit(b);
      for (final pkg in b.pkgs) {
        if (pkg.isNotEmpty && !pkg.contains(',')) {
          ad('PROCESS-NAME,$pkg,$bt');
          ad('PROCESS-NAME-REGEX,^${RegExp.escape(pkg)}(:.*)?\$,$bt');
        }
      }
      for (final p in b.procs) {
        if (p.isNotEmpty && !p.contains(',')) {
          ad('PROCESS-NAME,$p,$bt');
        }
      }
      for (final prx in b.procRx) {
        if (prx.isNotEmpty) {
          ad(
            'PROCESS-NAME-REGEX,${prx.startsWith("(?i)") ? prx : "(?i)$prx"},$bt',
          );
        }
      }
    }
    for (final v in vendors) {
      if (!v.enabled) continue;
      final vt = vendorUnifiedExit(v);
      for (final ca in v.customApps) {
        _emitPackageAndExeRules(
          ad,
          pkg: ca.pkg,
          exe: ca.exe,
          dir: ca.dir,
          target: vt,
        );
      }
    }
    for (final v in vendors) {
      if (!v.enabled) continue;
      final vt = vendorUnifiedExit(v);
      for (final d in v.learnedDirs) {
        _emitDirPathRule(ad, d, vt);
      }
      for (final rx in v.pathRx) {
        if (rx.isNotEmpty) {
          ad(
            'PROCESS-PATH-REGEX,${rx.startsWith("(?i)") ? rx : "(?i)$rx"},$vt',
          );
        }
      }
    }
    for (final v in vendors) {
      if (!v.enabled) continue;
      final vt = vendorUnifiedExit(v);
      for (final pkg in v.pkgs) {
        if (pkg.isNotEmpty && !pkg.contains(',')) {
          ad('PROCESS-NAME,$pkg,$vt');
          ad('PROCESS-NAME-REGEX,^${RegExp.escape(pkg)}(:.*)?\$,$vt');
        }
      }
      for (final p in v.procs) {
        if (p.isNotEmpty && !p.contains(',')) {
          ad('PROCESS-NAME,$p,$vt');
        }
      }
      for (final prx in v.procRx) {
        if (prx.isNotEmpty) {
          ad(
            'PROCESS-NAME-REGEX,${prx.startsWith("(?i)") ? prx : "(?i)$prx"},$vt',
          );
        }
      }
    }
    for (final cp in companions) {
      final own = resolveCompanionOwner(cp);
      if (!own.$1) continue;
      _emitCompanionRule(ad, cp, own.$4);
    }
    final strictDesktopPort =
        !Platform.isAndroid && splitTunnel.usesDesktopPortOnly;
    if (!strictDesktopPort) {
      for (final v in vendors) {
        if (!v.enabled) continue;
        final vt = vendorUnifiedExit(v);
        for (final ip in v.hIps) {
          final cleanIp = ip.trim();
          if (cleanIp.isNotEmpty && !cleanIp.contains(',')) {
            if (splitTunnel.enabled) {
              final cc = lookupIpSync(cleanIp);
              if (cc == 'CN' || cc == 'ANYCAST') continue;
            }
            ad('IP-CIDR,$cleanIp/32,$vt,no-resolve');
          }
        }
        for (final sl in v.subs) {
          final st = exitTargetOf(sl.exit);
          for (final rd in sl.domains) {
            final d = rd.trim().replaceAll(RegExp(r'^\*\.'), '');
            if (d.isNotEmpty && !d.contains(',')) {
              ad(
                d.contains('.')
                    ? 'DOMAIN-SUFFIX,$d,$st'
                    : 'DOMAIN-KEYWORD,$d,$st',
              );
            }
          }
        }
        for (final c in v.cidrs) {
          if (c.isNotEmpty && !c.contains(',')) {
            ad('IP-CIDR,$c,$vt,no-resolve');
          }
        }
      }
    }
    if (fallbackMode == FallbackMode.overseas) {
      if (splitTunnel.enabled) {
        ad('GEOSITE,private,DIRECT');
        ad('GEOIP,private,DIRECT,no-resolve');
        ad('GEOSITE,geolocation-!cn,$hubGroup');
        ad('GEOSITE,cn,DIRECT');
        ad('GEOIP,CN,DIRECT,no-resolve');
        ad('MATCH,$hubGroup');
      } else {
        ad('GEOSITE,private,DIRECT');
        ad('GEOSITE,cn,DIRECT');
        ad('GEOSITE,geolocation-!cn,$hubGroup');
        ad('GEOIP,lan,DIRECT,no-resolve');
        ad('GEOIP,CN,DIRECT');
        ad('MATCH,$hubGroup');
      }
    } else if (fallbackMode == FallbackMode.direct) {
      if (!splitTunnel.enabled) {
        ad('DOMAIN,github.com,$hubGroup');
        ad('DOMAIN,api.github.com,$hubGroup');
        ad('DOMAIN,release-assets.githubusercontent.com,$hubGroup');
        ad('DOMAIN,objects.githubusercontent.com,$hubGroup');
      }
      if (splitTunnel.enabled && !Platform.isAndroid) {
        if (strictDesktopPort) {
          for (final v in vendors) {
            if (!v.enabled) continue;
            for (final sl in v.subs) {
              final st = exitTargetOf(sl.exit);
              for (final rd in sl.domains) {
                final d = rd.trim().replaceAll(RegExp(r'^\*\.'), '');
                if (d.isNotEmpty && !d.contains(',')) {
                  final kind = d.contains('.')
                      ? 'DOMAIN-SUFFIX'
                      : 'DOMAIN-KEYWORD';
                  ad(
                    'AND,((IN-NAME,${SplitTunnelConfig.scopedListenerName}),($kind,$d)),$st',
                  );
                }
              }
            }
          }
        }
        ad('GEOIP,CN,DIRECT,no-resolve');
        ad('IN-NAME,${SplitTunnelConfig.scopedListenerName},$hubGroup');
      }
      ad('MATCH,DIRECT');
    } else {
      ad('MATCH,$hubGroup');
    }
    return out;
  }

  static const Set<String> _ioaBlockedDnsHosts = <String>{
    '223.5.5.5',
    '8.8.8.8',
    '1.0.0.1',
  };

  static bool _isIoaBlockedDnsServer(String raw) {
    var s = raw.trim();
    if (s.isEmpty) return false;
    final hash = s.indexOf('#');
    if (hash >= 0) s = s.substring(0, hash).trim();
    final scheme = s.indexOf('://');
    if (scheme >= 0) s = s.substring(scheme + 3);
    final slash = s.indexOf('/');
    if (slash >= 0) s = s.substring(0, slash);
    final colon = s.lastIndexOf(':');
    if (colon > 0 && !s.contains(']')) {
      s = s.substring(0, colon);
    }
    return _ioaBlockedDnsHosts.contains(s.trim());
  }

  @visibleForTesting
  static Map<String, dynamic> sanitizeDnsConfig(
    Map<String, dynamic> rawDns, {
    required Set<String> validOutbounds,
    bool ioaActive = false,
  }) {
    final dns = Map<String, dynamic>.from(rawDns);
    String rewriteServer(String raw) {
      final hash = raw.indexOf('#');
      if (hash < 0 || hash == raw.length - 1) return raw;
      final prefix = raw.substring(0, hash);
      final frag = raw.substring(hash + 1);
      final parts = frag.split('&');
      var changed = false;
      for (var i = 0; i < parts.length; i++) {
        final seg = parts[i];
        if (seg.isEmpty || seg.contains('=')) continue;
        if (!validOutbounds.contains(seg) &&
            !builtInOutbounds.contains(seg.toUpperCase())) {
          parts[i] = hubGroup;
          changed = true;
        }
      }
      return changed ? '$prefix#${parts.join('&')}' : raw;
    }

    List<String>? cleanServerList(dynamic raw, {bool filterBlocked = false}) {
      if (raw is! List) return null;
      return <String>[
        for (final item in raw)
          if ('$item'.trim().isNotEmpty &&
              (!filterBlocked || !_isIoaBlockedDnsServer('$item')))
            rewriteServer('$item'.trim()),
      ];
    }

    dynamic cleanPolicyValue(dynamic val) {
      if (val is String) return rewriteServer(val.trim());
      if (val is List) return cleanServerList(val) ?? const <String>[];
      return val;
    }

    Map<String, dynamic> cleanPolicyMap(Map rawPolicy) {
      final out = <String, dynamic>{};
      for (final entry in rawPolicy.entries) {
        final key = '${entry.key}'.trim();
        if (key.isEmpty) continue;
        final lower = key.toLowerCase();
        if (lower.startsWith('rule-set:')) continue;
        if (key.contains(',') && !lower.startsWith('geosite:')) {
          final kept = <String>[
            for (final sub in key.split(','))
              if (sub.trim().isNotEmpty &&
                  !sub.trim().toLowerCase().startsWith('rule-set:'))
                sub.trim(),
          ];
          if (kept.isEmpty) continue;
          out[kept.join(',')] = cleanPolicyValue(entry.value);
          continue;
        }
        out[key] = cleanPolicyValue(entry.value);
      }
      return out;
    }

    for (final k in const <String>[
      'default-nameserver',
      'nameserver',
      'fallback',
      'proxy-server-nameserver',
      'direct-nameserver',
    ]) {
      final cleaned = cleanServerList(dns[k], filterBlocked: ioaActive);
      if (cleaned != null) dns[k] = cleaned;
    }
    if (ioaActive) {
      dns['ipv6'] = false;
      final defList = dns['default-nameserver'];
      if (defList is! List || defList.isEmpty) {
        dns['default-nameserver'] = <String>['119.29.29.29', '114.114.114.114'];
      }
      final nsList = dns['nameserver'];
      if (nsList is! List || nsList.isEmpty) {
        dns['nameserver'] = <String>[
          'https://doh.pub/dns-query',
          'https://dns.alidns.com/dns-query',
        ];
      }
    } else if (dns['default-nameserver'] is List &&
        (dns['default-nameserver'] as List).isEmpty) {
      dns.remove('default-nameserver');
    }
    if (dns['nameserver-policy'] is Map) {
      final cleaned = cleanPolicyMap(dns['nameserver-policy'] as Map);
      if (cleaned.isEmpty) {
        dns.remove('nameserver-policy');
      } else {
        dns['nameserver-policy'] = cleaned;
      }
    }
    final hasProxyNs =
        dns['proxy-server-nameserver'] is List &&
        (dns['proxy-server-nameserver'] as List).isNotEmpty;
    if (dns['proxy-server-nameserver-policy'] is Map) {
      final cleaned = hasProxyNs
          ? cleanPolicyMap(dns['proxy-server-nameserver-policy'] as Map)
          : const <String, dynamic>{};
      if (cleaned.isEmpty) {
        dns.remove('proxy-server-nameserver-policy');
      } else {
        dns['proxy-server-nameserver-policy'] = cleaned;
      }
    }
    if (dns['respect-rules'] == true && !hasProxyNs) {
      dns['respect-rules'] = false;
    }
    if (dns['fake-ip-filter'] is List) {
      final kept = <String>[];
      for (final item in dns['fake-ip-filter'] as List) {
        final s = '$item'.trim();
        if (s.isEmpty) continue;
        final low = s.toLowerCase();
        if (low.startsWith('rule-set:') || low.startsWith('rule-set,')) {
          continue;
        }
        kept.add(s);
      }
      if (kept.isEmpty) {
        dns.remove('fake-ip-filter');
      } else {
        dns['fake-ip-filter'] = kept;
      }
    }
    return dns;
  }

  static Map<String, dynamic> applyCfg(
    Map<String, dynamic> rawConfig, {
    Iterable<String> injectedProviderKeys = const <String>[],
    int? mixedPort,
    bool allowIpv6Override = false,
  }) {
    final cfg = Map<String, dynamic>.from(rawConfig)
      ..remove('rule-providers')
      ..remove('sub-rules');
    final forceDisableIpv6 =
        splitTunnel.enabled ||
        (!allowIpv6Override && (lastDetectedIoaRunning || simpleTakeover));
    if (forceDisableIpv6) {
      cfg['ipv6'] = false;
    }
    final rawMixed = rawConfig['mixed-port'];
    final effMixedPort = (mixedPort != null && mixedPort > 0)
        ? mixedPort
        : (rawMixed is num && rawMixed.toInt() > 0
              ? rawMixed.toInt()
              : defaultMixedPort);
    if (splitTunnel.enabled) {
      final useTun = Platform.isAndroid
          ? splitTunnel.usesAndroidVpn
          : splitTunnel.usesDesktopTun;
      cfg['tun'] = useTun
          ? splitTunnel.buildTunPatch(
              cfg['tun'] is Map
                  ? Map<String, dynamic>.from(cfg['tun'] as Map)
                  : null,
            )
          : <String, dynamic>{'enable': false};
      cfg['dns'] = splitTunnel.buildDnsConfig(forTun: useTun);
      if (!Platform.isAndroid && !useTun) {
        final scoped = SplitTunnelConfig.buildScopedListeners(effMixedPort);
        final scopedPort = scoped.first['port'];
        final existing = cfg['listeners'] is List
            ? <dynamic>[
                for (final item in cfg['listeners'] as List)
                  if (item is! Map ||
                      ('${item['name'] ?? ''}' !=
                              SplitTunnelConfig.scopedListenerName &&
                          item['port'] != scopedPort))
                    item,
              ]
            : <dynamic>[];
        cfg['listeners'] = <dynamic>[...existing, ...scoped];
      }
    } else if (cfg['tun'] is Map) {
      cfg['tun'] = Map<String, dynamic>.from(cfg['tun'] as Map)
        ..remove('route-address-set')
        ..remove('route-exclude-address-set');
    }
    cfg['find-process-mode'] = 'always';
    cfg['sniffer'] = splitTunnel.enabled
        ? splitTunnel.buildSnifferConfig()
        : <String, dynamic>{
            'enable': true,
            'override-destination': false,
            'sniff': <String, dynamic>{
              'TLS': <String, dynamic>{
                'ports': <int>[443, 8443],
              },
              'HTTP': <String, dynamic>{
                'ports': <int>[80, 8080, 8088],
                'override-destination': true,
              },
              'QUIC': <String, dynamic>{
                'ports': <int>[443, 8443],
              },
            },
          };
    List<String> dedup(Iterable<String> xs) {
      final seen = <String>{};
      return <String>[
        for (final x in xs)
          if (x.isNotEmpty && seen.add(x)) x,
      ];
    }

    final skipRawBase =
        mergeAllSubs &&
        primaryMergedSubId > 0 &&
        disabledSubIds.contains(primaryMergedSubId);
    if (skipRawBase) {
      cfg.remove('proxies');
      cfg.remove('proxy-providers');
    }
    if (mergeAllSubs && mergedSubProviders.isNotEmpty) {
      final basePv = cfg['proxy-providers'] is Map
          ? Map<String, dynamic>.from(cfg['proxy-providers'] as Map)
          : <String, dynamic>{};
      mergedSubProviders.forEach((k, v) {
        basePv.putIfAbsent(k, () => Map<String, dynamic>.from(v));
      });
      cfg['proxy-providers'] = basePv;
    }
    final provSet = <String>{
      for (final k in injectedProviderKeys)
        if (k.trim().isNotEmpty) k.trim(),
    };
    if (cfg['proxy-providers'] is Map) {
      for (final k in (cfg['proxy-providers'] as Map).keys) {
        final ks = '$k'.trim();
        if (ks.isNotEmpty) provSet.add(ks);
      }
    }
    final provKeys = provSet.toList();
    final mergedPxList = <Map<String, dynamic>>[];
    final seenPxNms = <String>{};
    final seenPxFps = <String>{};
    if (!skipRawBase && cfg['proxies'] is List) {
      for (final p in cfg['proxies'] as List) {
        if (p is Map) {
          final nm = '${p['name'] ?? ''}'.trim();
          if (nm.isEmpty ||
              builtInOutbounds.contains(nm.toUpperCase()) ||
              isManagedGroup(nm) ||
              !seenPxNms.add(nm)) {
            continue;
          }
          final fp = _proxyFp(p);
          seenPxFps.add(fp);
          proxyFpByName[nm] = fp;
          recordProxyTypeFromMap(nm, p);
          final pid = fpSubId[fp] ?? (nodeSubId[nm] ?? primaryMergedSubId);
          if (pid > 0) nodeSubId[nm] = pid;
          mergedPxList.add(Map<String, dynamic>.from(p));
        }
      }
    }
    if (mergeAllSubs && mergedSubProxies.isNotEmpty) {
      for (final ep in mergedSubProxies) {
        var nm = '${ep['name'] ?? ''}'.trim();
        if (nm.isEmpty ||
            builtInOutbounds.contains(nm.toUpperCase()) ||
            isManagedGroup(nm)) {
          continue;
        }
        final fp = _proxyFp(ep);
        final subPid = ep['_bcSubId'] is int
            ? ep['_bcSubId'] as int
            : (fpSubId[fp] ?? 0);
        if (seenPxFps.contains(fp)) continue;
        final cleanP = Map<String, dynamic>.from(ep)..remove('_bcSubId');
        if (!seenNodeNamesAdd(seenPxNms, nm)) {
          var seq = 2;
          var cand = '$nm #$seq';
          while (!seenPxNms.add(cand)) {
            seq++;
            cand = '$nm #$seq';
          }
          cleanP['name'] = cand;
          nm = cand;
        }
        seenPxFps.add(fp);
        proxyFpByName[nm] = fp;
        recordProxyTypeFromMap(nm, cleanP);
        if (subPid > 0) nodeSubId[nm] = subPid;
        mergedPxList.add(cleanP);
      }
    }
    final inAll = <String>[];
    final byR = <String, List<String>>{};
    for (final p in mergedPxList) {
      final nm = '${p['name'] ?? ''}'.trim();
      final sv = '${p['server'] ?? ''}'.trim();
      if (nm.isEmpty) continue;
      inAll.add(nm);
      if (!isInfoNode(nm)) {
        (byR[resolveReg(nm, sv, resolvedNodeIpCache[nm] ?? '').$1] ??=
                <String>[])
            .add(nm);
      }
    }
    for (final rcKey in byR.keys.toList()) {
      byR[rcKey] = prioritizeNodesForIoa(
        orderNodesBySubPref(rcKey, byR[rcKey]!),
      );
    }
    if (byR.isNotEmpty) {
      cfgRegs
        ..clear()
        ..addAll(byR.keys);
    } else if (provKeys.isEmpty) {
      cfgRegs.clear();
    }
    final cln = inAll.where((n) => !isInfoNode(n)).toList();
    final uIn = cln.isNotEmpty ? cln : inAll;

    final managedNames = <String>{
      hubGroup,
      for (var ps = 0; ps < 4; ps++) probeGroupAt(ps),
      for (final wc in countryExtraRoutes.keys)
        if ((countryExtraRoutes[wc]?.isNotEmpty ?? false)) wlCountryGroup(wc),
      for (final rc in mRegs) regGroup(rc),
      for (final cv in vendors)
        if (cv.id.startsWith('custom_')) custCatGroup(cv.id),
    };

    var ioaFallback = '';
    if (!Platform.isAndroid &&
        !Platform.isIOS &&
        lastDetectedIoaRunning &&
        lastDetectedIoaHttpPort > 0) {
      var cand = ioaHttpFallbackName;
      var seq = 2;
      while (seenPxNms.contains(cand) ||
          managedNames.contains(cand) ||
          builtInOutbounds.contains(cand.toUpperCase())) {
        cand = '$ioaHttpFallbackName #$seq';
        seq++;
      }
      seenPxNms.add(cand);
      ioaFallback = cand;
      final fbNode = <String, dynamic>{
        'name': cand,
        'type': 'http',
        'server': '127.0.0.1',
        'port': lastDetectedIoaHttpPort,
        'udp': false,
      };
      mergedPxList.add(fbNode);
      recordProxyTypeFromMap(cand, fbNode);
    }
    activeIoaFallbackProxyName = ioaFallback;

    final tcpUIn = lastDetectedIoaRunning
        ? <String>[
            for (final n in uIn)
              if (!isUdpOnlyProxyName(n)) n,
          ]
        : uIn;
    final udpUIn = lastDetectedIoaRunning
        ? <String>[
            for (final n in uIn)
              if (isUdpOnlyProxyName(n)) n,
          ]
        : const <String>[];

    var origG = <Map<String, dynamic>>[];
    if (!skipRawBase && cfg['proxy-groups'] is List) {
      final seenOrigNames = <String>{};
      for (final g in cfg['proxy-groups'] as List) {
        if (g is! Map) continue;
        final gn = '${g['name'] ?? ''}'.trim();
        if (gn.isEmpty ||
            isManagedGroup(gn) ||
            managedNames.contains(gn) ||
            seenPxNms.contains(gn) ||
            builtInOutbounds.contains(gn.toUpperCase()) ||
            !seenOrigNames.add(gn)) {
          continue;
        }
        origG.add(Map<String, dynamic>.from(g));
      }
      var pruned = true;
      while (pruned && origG.isNotEmpty) {
        pruned = false;
        final liveOrigNames = <String>{
          for (final g in origG) '${g['name'] ?? ''}'.trim(),
        };
        final nextOrig = <Map<String, dynamic>>[];
        for (final g in origG) {
          final copy = Map<String, dynamic>.from(g);
          final keptUse = <String>[
            if (copy['use'] is List)
              for (final u in copy['use'] as List)
                if (provSet.contains('$u'.trim())) '$u'.trim(),
          ];
          if (keptUse.isEmpty) {
            copy.remove('use');
          } else {
            copy['use'] = dedup(keptUse);
          }
          final keptProxies = <String>[
            if (copy['proxies'] is List)
              for (final px in copy['proxies'] as List)
                () {
                  final pn = '$px'.trim();
                  return (seenPxNms.contains(pn) ||
                          liveOrigNames.contains(pn) ||
                          managedNames.contains(pn) ||
                          builtInOutbounds.contains(pn.toUpperCase()))
                      ? pn
                      : '';
                }(),
          ]..removeWhere((s) => s.isEmpty);
          if (keptProxies.isEmpty) {
            copy.remove('proxies');
          } else {
            copy['proxies'] = dedup(keptProxies);
          }
          final includeAll =
              copy['include-all'] == true ||
              copy['include-all-proxies'] == true ||
              copy['include-all-providers'] == true;
          if (keptProxies.isEmpty && keptUse.isEmpty && !includeAll) {
            pruned = true;
            continue;
          }
          nextOrig.add(copy);
        }
        origG = nextOrig;
      }
    }

    String? fbOrig;
    for (final g in origG) {
      final gn = '${g['name'] ?? ''}'.trim();
      final gt = '${g['type'] ?? ''}'.toLowerCase();
      if (gn.isNotEmpty &&
          (gt == 'select' || gt == 'url-test' || gt == 'fallback')) {
        fbOrig = gn;
        break;
      }
    }
    final dStk = stkNs[regCode];
    final pNs = byR[regCode] ?? const <String>[];
    final prefHubNs = prefNodesOf(regCode, pNs);
    final keepHubStk =
        dStk != null &&
        uIn.contains(dStk) &&
        (prefHubNs.isEmpty || prefHubNs.contains(dStk));
    final tcpPNs = lastDetectedIoaRunning
        ? <String>[
            for (final n in pNs)
              if (!isUdpOnlyProxyName(n)) n,
          ]
        : pNs;
    final udpPNs = lastDetectedIoaRunning
        ? <String>[
            for (final n in pNs)
              if (isUdpOnlyProxyName(n)) n,
          ]
        : const <String>[];
    final keepSafeHubStk =
        keepHubStk && (!lastDetectedIoaRunning || !isUdpOnlyProxyName(dStk));
    final hubProxies = lastDetectedIoaRunning
        ? (uIn.isNotEmpty
              ? dedup(<String>[
                  if (keepSafeHubStk) dStk,
                  ...tcpPNs,
                  ...tcpUIn,
                  if (ioaFallback.isNotEmpty) ioaFallback,
                  'DIRECT',
                  ...udpPNs,
                  ...udpUIn,
                ])
              : dedup(<String>[
                  ?fbOrig,
                  if (ioaFallback.isNotEmpty) ioaFallback,
                  'DIRECT',
                ]))
        : (uIn.isNotEmpty
              ? dedup(<String>[if (keepHubStk) dStk, ...pNs, ...uIn, 'DIRECT'])
              : dedup(<String>[?fbOrig, 'DIRECT']));
    const infoExcludeRx =
        '(?i)(剩余流量|距离下次|到期|有效期|官网|群组|公告|重置|客服|traffic:|expire:)';
    Map<String, dynamic> buildHubGroup() {
      final m = <String, dynamic>{
        'name': hubGroup,
        'type': 'select',
        'proxies': hubProxies,
      };
      if (provKeys.isNotEmpty) {
        m['use'] = provKeys;
        m['exclude-filter'] = infoExcludeRx;
      }
      return m;
    }

    Map<String, dynamic> buildRegionGroup(String rc) {
      final rNs = byR[rc] ?? const <String>[];
      final prefRNs = prefNodesOf(rc, rNs);
      final st = stkNs[rc];
      final keepSt =
          st != null &&
          uIn.contains(st) &&
          (prefRNs.isEmpty || prefRNs.contains(st));
      final List<String> list;
      if (lastDetectedIoaRunning) {
        final tcpRNs = <String>[
          for (final n in rNs)
            if (!isUdpOnlyProxyName(n)) n,
        ];
        final udpRNs = <String>[
          for (final n in rNs)
            if (isUdpOnlyProxyName(n)) n,
        ];
        final keepSafeSt = keepSt && !isUdpOnlyProxyName(st);
        list = dedup(<String>[
          if (keepSafeSt) st,
          ...tcpRNs,
          hubGroup,
          ...tcpUIn,
          if (ioaFallback.isNotEmpty) ioaFallback,
          'DIRECT',
          ...udpRNs,
          ...udpUIn,
        ]);
      } else {
        list = rNs.isNotEmpty
            ? dedup(<String>[if (keepSt) st, ...rNs, hubGroup, ...uIn])
            : dedup(<String>[if (keepSt) st, hubGroup, ...uIn]);
      }
      final m = <String, dynamic>{
        'name': regGroup(rc),
        'type': 'select',
        'proxies': list,
      };
      if (provKeys.isNotEmpty) {
        m['use'] = provKeys;
        m['exclude-filter'] = infoExcludeRx;
      }
      return m;
    }

    Map<String, dynamic> buildProbeGroup(int slot) {
      final List<String> proxies;
      if (lastDetectedIoaRunning) {
        proxies = (tcpUIn.isNotEmpty || ioaFallback.isNotEmpty)
            ? dedup(<String>[
                hubGroup,
                ...tcpUIn,
                if (ioaFallback.isNotEmpty) ioaFallback,
                'DIRECT',
                ...udpUIn,
              ])
            : dedup(<String>['DIRECT', hubGroup, ...udpUIn]);
      } else {
        proxies = uIn.isNotEmpty
            ? dedup(<String>[hubGroup, ...uIn, 'DIRECT'])
            : <String>[hubGroup, 'DIRECT'];
      }
      final m = <String, dynamic>{
        'name': probeGroupAt(slot),
        'type': 'select',
        'proxies': proxies,
      };
      if (provKeys.isNotEmpty) {
        m['use'] = provKeys;
        m['exclude-filter'] = infoExcludeRx;
      }
      return m;
    }

    Map<String, dynamic> buildWlCountryGroup(String rc) {
      final chain = <String>[rc, ...?(countryExtraRoutes[rc])];
      final rawCNs = dedup(<String>[
        for (final c in chain) ...<String>[
          if (stkNs[c] != null &&
              uIn.contains(stkNs[c]!) &&
              (prefNodesOf(c, byR[c] ?? const <String>[]).isEmpty ||
                  isPrefSubNode(c, stkNs[c]!)))
            stkNs[c]!,
          ...?(byR[c]),
        ],
      ]);
      final isLow = (countryRouteMode[rc] ?? 'failover') == 'lowest';
      final mSet = mRegs.toSet();
      final fbChain = dedup(<String>[
        for (final c in chain)
          if (mSet.contains(c)) regGroup(c),
        hubGroup,
      ]);
      final List<String> proxies;
      if (lastDetectedIoaRunning && rawCNs.isNotEmpty) {
        final tcpCNs = <String>[
          for (final n in rawCNs)
            if (!isUdpOnlyProxyName(n)) n,
        ];
        final udpCNs = <String>[
          for (final n in rawCNs)
            if (isUdpOnlyProxyName(n)) n,
        ];
        proxies = dedup(<String>[
          ...tcpCNs,
          if (tcpCNs.isEmpty && ioaFallback.isNotEmpty) ioaFallback,
          if (tcpCNs.isEmpty) ...fbChain,
          ...udpCNs,
        ]);
      } else {
        proxies = rawCNs.isNotEmpty ? rawCNs : fbChain;
      }
      return <String, dynamic>{
        'name': wlCountryGroup(rc),
        'type': isLow ? 'url-test' : 'fallback',
        'url': probeUrl,
        'interval': isLow ? 180 : 120,
        if (isLow) 'tolerance': 25,
        'proxies': proxies,
      };
    }

    final finalGroups = <Map<String, dynamic>>[
      buildHubGroup(),
      for (var ps = 0; ps < 4; ps++) buildProbeGroup(ps),
      for (final wc in countryExtraRoutes.keys)
        if ((countryExtraRoutes[wc]?.isNotEmpty ?? false))
          buildWlCountryGroup(wc),
      for (final rc in mRegs) buildRegionGroup(rc),
      for (final cv in vendors)
        if (cv.id.startsWith('custom_'))
          <String, dynamic>{
            'name': custCatGroup(cv.id),
            'type': 'select',
            'proxies': dedup(<String>[
              exitTargetOf(cv.defEx == 'DIRECT' ? 'FOLLOW' : cv.defEx),
              if ((custBakEx[cv.id] ?? '').trim().isNotEmpty)
                exitTargetOf((custBakEx[cv.id] ?? '').trim()),
              hubGroup,
            ]),
          },
      ...origG,
    ];
    cfg['proxy-groups'] = finalGroups;

    final validOutbounds = <String>{
      ...seenPxNms,
      for (final g in finalGroups) '${g['name'] ?? ''}'.trim(),
      ...builtInOutbounds,
    };

    for (final p in mergedPxList) {
      final dp = '${p['dialer-proxy'] ?? ''}'.trim();
      if (dp.isNotEmpty && !validOutbounds.contains(dp)) {
        p.remove('dialer-proxy');
      }
    }
    if (mergedPxList.isNotEmpty) {
      cfg['proxies'] = mergedPxList;
    }

    if (cfg['proxy-providers'] is Map) {
      final cleanedPv = <String, dynamic>{};
      for (final entry in (cfg['proxy-providers'] as Map).entries) {
        if (entry.value is! Map) {
          cleanedPv['${entry.key}'] = entry.value;
          continue;
        }
        final pv = Map<String, dynamic>.from(entry.value as Map);
        final px = '${pv['proxy'] ?? ''}'.trim();
        if (px.isNotEmpty && !validOutbounds.contains(px)) {
          pv.remove('proxy');
        }
        final dp = '${pv['dialer-proxy'] ?? ''}'.trim();
        if (dp.isNotEmpty && !validOutbounds.contains(dp)) {
          pv.remove('dialer-proxy');
        }
        if (pv['override'] is Map) {
          final ov = Map<String, dynamic>.from(pv['override'] as Map);
          final odp = '${ov['dialer-proxy'] ?? ''}'.trim();
          if (odp.isNotEmpty && !validOutbounds.contains(odp)) {
            ov.remove('dialer-proxy');
          }
          pv['override'] = ov;
        }
        cleanedPv['${entry.key}'] = pv;
      }
      cfg['proxy-providers'] = cleanedPv;
    }

    if (cfg['tunnels'] is List) {
      final keptTunnels = <dynamic>[
        for (final t in cfg['tunnels'] as List)
          if (t is! Map ||
              '${t['proxy'] ?? ''}'.trim().isEmpty ||
              validOutbounds.contains('${t['proxy'] ?? ''}'.trim()))
            t,
      ];
      if (keptTunnels.isEmpty) {
        cfg.remove('tunnels');
      } else {
        cfg['tunnels'] = keptTunnels;
      }
    }

    if (cfg['dns'] is Map) {
      cfg['dns'] = sanitizeDnsConfig(
        Map<String, dynamic>.from(cfg['dns'] as Map),
        validOutbounds: validOutbounds,
        ioaActive: !splitTunnel.enabled && lastDetectedIoaRunning,
      );
    }

    cfg['rules'] = simpleRules();
    liveAssigned.clear();
    configAppliedCount++;
    return cfg;
  }

  static bool seenNodeNamesAdd(Set<String> set, String value) => set.add(value);

  static bool isRunning(Ref ref) => ref.read(isStartProvider);
  static bool watchRunning(WidgetRef ref) => ref.watch(isStartProvider);
  static bool watchSystemProxy(WidgetRef ref) =>
      ref.watch(networkSettingProvider.select((s) => s.systemProxy));
  static bool watchTunEnabled(WidgetRef ref) => Platform.isAndroid
      ? ref.watch(vpnSettingProvider.select((s) => s.enable))
      : ref.watch(patchClashConfigProvider.select((s) => s.tun.enable));

  static void setSystemProxy(Ref ref, bool enable) {
    ref
        .read(networkSettingProvider.notifier)
        .update(
          (s) => s.copyWith(systemProxy: enable, bypassPrivateRoute: true),
        );
  }

  static void setTunEnabled(Ref ref, bool enable) {
    if (Platform.isAndroid) {
      ref
          .read(vpnSettingProvider.notifier)
          .update((s) => s.copyWith(enable: enable));
      if (ref.read(patchClashConfigProvider).tun.enable) {
        ref
            .read(patchClashConfigProvider.notifier)
            .update((s) => s.copyWith.tun(enable: false));
      }
      return;
    }
    ref
        .read(patchClashConfigProvider.notifier)
        .update((s) => s.copyWith.tun(enable: enable));
  }

  static List<String> activeAiPacDomains() {
    final seen = <String>{'github.com', 'githubusercontent.com'};
    for (final v in vendors) {
      if (!v.enabled) continue;
      for (final sl in v.subs) {
        if (sl.exit.trim().toUpperCase() == 'DIRECT') continue;
        for (final rd in sl.domains) {
          final norm = SplitTunnelConfig.normalizeDomain(rd);
          if (norm != null) seen.add(norm);
        }
      }
    }
    return seen.toList();
  }

  static int readMixedPort(Ref ref) {
    try {
      final p = ref.read(patchClashConfigProvider).mixedPort;
      if (p > 0 && p <= 65535) return p;
    } catch (_) {}
    return defaultMixedPort;
  }

  static List<String> androidAiWhitelistPackages() {
    final seen = <String>{};
    void addPkg(String raw) {
      final s = raw.trim();
      if (s.isNotEmpty && !s.contains(',')) seen.add(s);
    }

    for (final v in vendors) {
      if (!v.enabled) continue;
      for (final pkg in v.pkgs) {
        addPkg(pkg);
      }
      for (final ca in v.customApps) {
        addPkg(ca.pkg);
      }
    }
    for (final b in browserEnvs) {
      if (!b.enabled) continue;
      for (final pkg in b.pkgs) {
        addPkg(pkg);
      }
    }
    for (final w in appRules) {
      if (w.exit != 'DIRECT') addPkg(w.pkg);
    }
    return seen.toList();
  }

  static bool _sameStringList(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static void _syncAndroidVpnAccess(
    Ref ref,
    bool simple, {
    bool allowWhenRunning = false,
  }) {
    if (!Platform.isAndroid) return;
    if (!allowWhenRunning && isRunning(ref)) return;
    final cur = ref.read(vpnSettingProvider);
    if (simple) {
      final proxyOnly =
          splitTunnel.enabled &&
          splitTunnel.androidAppMode == SplitTunnelAndroidAppMode.proxyOnly;
      if (proxyOnly) {
        if (cur.enable) {
          ref
              .read(vpnSettingProvider.notifier)
              .update((s) => s.copyWith(enable: false));
        }
        return;
      }
      final directPkgs = <String>[
        for (final w in directRules)
          if (w.pkg.isNotEmpty) w.pkg,
      ];
      final aiOnly =
          splitTunnel.enabled &&
          splitTunnel.androidAppMode == SplitTunnelAndroidAppMode.aiOnly;
      final acceptPkgs = aiOnly
          ? androidAiWhitelistPackages()
          : cur.accessControlProps.acceptList;
      final wantMode = aiOnly
          ? AccessControlMode.acceptSelected
          : AccessControlMode.rejectSelected;
      final wantEnable = aiOnly ? true : directPkgs.isNotEmpty;
      final wantIpv6 = splitTunnel.enabled ? false : cur.ipv6;
      final sameReject = _sameStringList(
        cur.accessControlProps.rejectList,
        directPkgs,
      );
      final sameAccept = _sameStringList(
        cur.accessControlProps.acceptList,
        acceptPkgs,
      );
      if (!cur.enable ||
          !cur.allowBypass ||
          cur.ipv6 != wantIpv6 ||
          cur.accessControlProps.enable != wantEnable ||
          cur.accessControlProps.mode != wantMode ||
          !sameReject ||
          !sameAccept) {
        ref
            .read(vpnSettingProvider.notifier)
            .update(
              (s) => s.copyWith(
                enable: true,
                allowBypass: true,
                ipv6: wantIpv6,
                accessControlProps: s.accessControlProps.copyWith(
                  enable: wantEnable,
                  mode: wantMode,
                  acceptList: acceptPkgs,
                  rejectList: directPkgs,
                ),
              ),
            );
      }
    } else if (cur.accessControlProps.enable) {
      ref
          .read(vpnSettingProvider.notifier)
          .update(
            (s) => s.copyWith(
              accessControlProps: s.accessControlProps.copyWith(enable: false),
            ),
          );
    }
  }

  static void syncSplitTunnelToProviders(
    Ref ref, {
    bool onEnableTransition = false,
    bool onDisableTransition = false,
    bool allowRunningAndroidUpdate = false,
  }) {
    syncHttpProxyPortOverride();
    final cfg = splitTunnel;
    try {
      final curTun = ref.read(patchClashConfigProvider).tun;
      if (cfg.enabled) {
        final wantStack = cfg.resolvedTunStack;
        final wantMtu = cfg.tunMtu;
        final wantExcl = cfg.allExcludedCidrs;
        final bool wantEnable;
        if (Platform.isAndroid) {
          wantEnable = false;
        } else if (cfg.usesDesktopTun) {
          wantEnable = onEnableTransition ? true : curTun.enable;
        } else {
          wantEnable = false;
        }
        if (curTun.enable != wantEnable ||
            curTun.stack != wantStack ||
            curTun.mtu != wantMtu ||
            !_sameStringList(curTun.routeExcludeAddress, wantExcl)) {
          ref
              .read(patchClashConfigProvider.notifier)
              .update(
                (s) => s.copyWith.tun(
                  enable: wantEnable,
                  stack: wantStack,
                  mtu: wantMtu,
                  routeExcludeAddress: wantExcl,
                ),
              );
        }
      } else if (onDisableTransition) {
        if (curTun.routeExcludeAddress.isNotEmpty ||
            curTun.mtu != defaultTunMtu ||
            curTun.stack != TunStack.mips) {
          ref
              .read(patchClashConfigProvider.notifier)
              .update(
                (s) => s.copyWith.tun(
                  stack: TunStack.mips,
                  mtu: defaultTunMtu,
                  routeExcludeAddress: const <String>[],
                ),
              );
        }
      }
    } catch (_) {}

    try {
      final curNet = ref.read(networkSettingProvider);
      if (cfg.enabled) {
        final wantBypass = <String>{
          ...defaultBypassDomain,
          ...cfg.bypassDomainEntries(),
        }.toList();
        final bool wantSysPx;
        final bool wantPacMode;
        final String wantPacScript;
        if (Platform.isAndroid) {
          wantSysPx = curNet.systemProxy;
          wantPacMode = false;
          wantPacScript = curNet.pacScript;
        } else if (cfg.usesDesktopPac) {
          wantSysPx = true;
          wantPacMode = true;
          wantPacScript = cfg.buildPacScript(aiDomains: activeAiPacDomains());
        } else if (cfg.usesDesktopPortOnly) {
          wantSysPx = false;
          wantPacMode = false;
          wantPacScript = curNet.pacScript;
        } else {
          wantSysPx = onEnableTransition && cfg.autoDisableSystemProxy
              ? false
              : curNet.systemProxy;
          wantPacMode = false;
          wantPacScript = curNet.pacScript;
        }
        if (curNet.systemProxy != wantSysPx ||
            curNet.pacMode != wantPacMode ||
            curNet.pacScript != wantPacScript ||
            !curNet.bypassPrivateRoute ||
            !_sameStringList(curNet.bypassDomain, wantBypass)) {
          ref
              .read(networkSettingProvider.notifier)
              .update(
                (s) => s.copyWith(
                  systemProxy: wantSysPx,
                  pacMode: wantPacMode,
                  pacScript: wantPacScript,
                  bypassPrivateRoute: true,
                  bypassDomain: wantBypass,
                ),
              );
        }
      } else if (onDisableTransition) {
        final baseBypass = List<String>.from(defaultBypassDomain);
        if (curNet.pacMode ||
            curNet.pacScript != defaultPacScript ||
            !_sameStringList(curNet.bypassDomain, baseBypass)) {
          ref
              .read(networkSettingProvider.notifier)
              .update(
                (s) => s.copyWith(
                  pacMode: false,
                  pacScript: defaultPacScript,
                  bypassDomain: baseBypass,
                ),
              );
        }
      }
    } catch (_) {}

    if (Platform.isAndroid) {
      try {
        _syncAndroidVpnAccess(
          ref,
          true,
          allowWhenRunning: allowRunningAndroidUpdate,
        );
      } catch (_) {}
    }
  }

  static Future<void> applySplitTunnelConfig(
    Ref ref,
    SplitTunnelConfig next, {
    bool onEnableTransition = false,
    bool onDisableTransition = false,
    VoidCallback? onStatusChanged,
  }) async {
    splitTunnel = next;
    splitTunnelRev++;
    if (next.enabled &&
        (Platform.isAndroid
            ? next.androidAppMode != SplitTunnelAndroidAppMode.excludeDirect
            : next.usesDesktopPortOnly)) {
      fallbackMode = FallbackMode.direct;
    }
    syncSplitTunnelToProviders(
      ref,
      onEnableTransition: onEnableTransition,
      onDisableTransition: onDisableTransition,
      allowRunningAndroidUpdate: true,
    );
    await requestApplyProfile(ref, onStatusChanged: onStatusChanged);
  }

  static bool watchAndroidVpnNeedsRestart(WidgetRef ref) {
    if (!Platform.isAndroid) return false;
    final next = ref.watch(
      vpnOptionsProvider.select((s) => s.value?.effective),
    );
    final running = ref.watch(runningVpnOptionsProvider)?.effective;
    return next != null && running != null && running != next;
  }

  static Future<void> restartAndroidVpn(Ref ref) async {
    if (!Platform.isAndroid) return;
    await ref.read(setupActionProvider.notifier).restartVpn();
  }

  static void _ensureRuleAndProcessMode(Ref ref) {
    if (!simpleTakeover) return;
    final cur = ref.read(patchClashConfigProvider);
    _savedMode ??= cur.mode;
    _savedFindProc ??= cur.findProcessMode;
    if (cur.mode != Mode.rule ||
        cur.findProcessMode != FindProcessMode.always) {
      ref
          .read(patchClashConfigProvider.notifier)
          .update(
            (s) => s.copyWith(
              mode: Mode.rule,
              findProcessMode: FindProcessMode.always,
            ),
          );
    }
  }

  static void syncSelectedMapToProfile(Ref ref) {
    if (!simpleTakeover) return;
    try {
      final curProfile = ref.read(currentProfileProvider);
      if (curProfile == null) return;
      Map<String, String>? nextSel;
      void setSel(String g, String v) {
        if ((nextSel ?? curProfile.selectedMap)[g] != v) {
          nextSel ??= Map<String, String>.from(curProfile.selectedMap);
          nextSel![g] = v;
        }
      }

      final hubStk = stkNs[regCode];
      if (hubStk != null && hubStk.isNotEmpty && !isManagedGroup(hubStk))
        setSel(hubGroup, hubStk);
      for (final rc in mRegs) {
        final rStk = stkNs[rc];
        if (rStk != null && rStk.isNotEmpty && !isManagedGroup(rStk))
          setSel(regGroup(rc), rStk);
      }
      for (final cv in vendors) {
        if (cv.id.startsWith('custom_'))
          setSel(custCatGroup(cv.id), custTargetRegGroup(cv));
      }
      if (nextSel != null)
        ref
            .read(profilesProvider.notifier)
            .put(curProfile.copyWith(selectedMap: nextSel!));
    } catch (_) {}
  }

  static Future<void> requestApplyProfile(
    Ref ref, {
    VoidCallback? onStatusChanged,
  }) async {
    await savePrefs();
    if (ref.read(currentProfileIdProvider) == null) return;
    _applyQueued = true;
    if (_applyRunner != null) {
      return _applyRunner!;
    }
    Future<void> loop() async {
      applyingProfile = true;
      onStatusChanged?.call();
      try {
        while (_applyQueued) {
          _applyQueued = false;
          final profList = ref.read(profilesProvider);
          final curPid = ref.read(currentProfileIdProvider);
          if (mergeAllSubs &&
              profList.isNotEmpty &&
              (curPid == null || disabledSubIds.contains(curPid))) {
            final firstEn =
                profList
                    .where((p) => !disabledSubIds.contains(p.id))
                    .firstOrNull ??
                profList.first;
            disabledSubIds.remove(firstEn.id);
            ref.read(currentProfileIdProvider.notifier).value = firstEn.id;
          }
          await syncProfileNodesFromDisk(ref, force: true);
          if (simpleTakeover) {
            _ensureRuleAndProcessMode(ref);
            syncSplitTunnelToProviders(ref);
            syncSelectedMapToProfile(ref);
          }
          try {
            final applied = await ref
                .read(setupActionProvider.notifier)
                .applyProfile(force: true, silence: true)
                .timeout(const Duration(seconds: 12));
            if (!applied) {
              if (isRunning(ref)) {
                await setRunning(ref, false);
                showBannerMsg('订阅配置校验未通过，已自动关闭代理以免网页无法访问', kind: 'error');
              }
            } else {
              await ref
                  .read(proxiesActionProvider.notifier)
                  .updateGroups()
                  .timeout(const Duration(seconds: 4));
            }
          } catch (_) {}
        }
      } finally {
        applyingProfile = false;
        _applyRunner = null;
        onStatusChanged?.call();
      }
    }

    _applyRunner = loop();
    return _applyRunner!;
  }

  static Future<void> switchUiMode(
    Ref ref,
    bool simple, {
    VoidCallback? onStatusChanged,
  }) async {
    simpleTakeover = true;
    _ensureRuleAndProcessMode(ref);
    syncSplitTunnelToProviders(ref);
    await requestApplyProfile(ref, onStatusChanged: onStatusChanged);
  }

  static Future<void> setRunning(Ref ref, bool enable) async {
    if (enable && simpleTakeover) {
      _ensureRuleAndProcessMode(ref);
      syncSplitTunnelToProviders(ref);
      if (!Platform.isAndroid) {
        final allowPurePort = splitTunnel.usesDesktopPortOnly;
        final sysPx = ref.read(networkSettingProvider).systemProxy;
        final tunOn = ref.read(patchClashConfigProvider).tun.enable;
        if (!allowPurePort && !sysPx && !tunOn) {
          if (splitTunnel.usesDesktopTun) {
            setTunEnabled(ref, true);
          } else {
            setSystemProxy(ref, true);
          }
        }
      }
      syncSelectedMapToProfile(ref);
    }
    final needInit = enable && !ref.read(initProvider);
    await ref
        .read(setupActionProvider.notifier)
        .setRunning(enable, initialize: needInit);
  }

  static Future<ProxySwitchResult> switchGroupProxy(
    Ref ref, {
    required String groupName,
    required String proxyName,
  }) async {
    if (groupName.isEmpty || proxyName.isEmpty) {
      return (ok: false, prev: '', error: 'empty');
    }
    try {
      if (ref.read(currentProfileProvider) != null) {
        ref
            .read(profilesActionProvider.notifier)
            .updateCurrentSelectedMap(groupName, proxyName);
      }
    } catch (_) {}
    final groups = ref.read(groupsProvider);
    final g = groups.where((x) => x.name == groupName).firstOrNull;
    if (g == null) {
      return (ok: false, prev: '', error: 'group_pending');
    }
    if (g.type != GroupType.Selector) {
      return (ok: false, prev: g.now ?? '', error: 'not_selector');
    }
    final hasCandidate = g.all.any((p) => p.name == proxyName);
    if (!hasCandidate) {
      return (ok: false, prev: g.now ?? '', error: 'candidate_missing');
    }
    final prev = g.now ?? '';
    if (prev == proxyName) {
      liveAssigned[groupName] = proxyName;
      return (ok: true, prev: prev, error: '');
    }
    try {
      final res = await _rpcGate
          .run(
            () => ref
                .read(coreHandlerProvider)
                .changeProxy(
                  ChangeProxyParams(groupName: groupName, proxyName: proxyName),
                )
                .timeout(const Duration(milliseconds: 2200)),
          )
          .timeout(const Duration(milliseconds: 3500));
      if (res.message.isNotEmpty) {
        return (ok: false, prev: prev, error: res.message);
      }
      liveAssigned[groupName] = proxyName;
      ref.read(proxiesActionProvider.notifier).updateGroupsDebounce();
      return (ok: true, prev: prev, error: '');
    } catch (e) {
      return (ok: false, prev: prev, error: '$e');
    }
  }

  static Future<void> saveAppRules(
    Ref ref,
    List<AppRuleEntry> items, {
    VoidCallback? onStatusChanged,
  }) async {
    appRules = List<AppRuleEntry>.unmodifiable(items);
    if (simpleTakeover) {
      await requestApplyProfile(ref, onStatusChanged: onStatusChanged);
    } else {
      await savePrefs();
    }
  }

  static bool matchSpecFields({
    required String rulePkg,
    required String ruleExe,
    required String ruleDir,
    required String proc,
    required String path,
    String pkg = '',
  }) {
    final raw = proc.trim().split(RegExp(r'[/\\]')).last;
    final p = raw.toLowerCase();
    final bp = pkg.isNotEmpty
        ? pkg.toLowerCase()
        : (p.contains(':') ? p.split(':').first : p);
    final pt = path.trim().replaceAll('/', '\\').toLowerCase();
    if (rulePkg.isNotEmpty) {
      final wp = rulePkg.toLowerCase();
      if (bp == wp || p == wp || p.startsWith('$wp:')) return true;
    }
    if (ruleExe.isNotEmpty) {
      final ex = ruleExe.toLowerCase();
      final st = ex.replaceAll(RegExp(r'\.(exe|app|bin)$'), '');
      if (p == ex || p == '$st.exe') return true;
      if (st.length >= 3 &&
          st != 'msedge' &&
          _cachedRx(
            '^${RegExp.escape(st)}([ _.-].*|\\.(exe|app|bin))?\$',
          ).hasMatch(p)) {
        return true;
      }
    }
    if (ruleDir.isNotEmpty && pt.isNotEmpty) {
      final wd = ruleDir.replaceAll('/', '\\').toLowerCase();
      if (pt == wd || pt.startsWith('$wd\\')) return true;
    }
    return false;
  }

  static bool matchCompanionRule(CompanionRule cp, String proc, String path) {
    final pt = path.trim().replaceAll('/', '\\').toLowerCase();
    if (cp.exePath.isNotEmpty && pt.isNotEmpty) {
      final cpPath = cp.exePath.replaceAll('/', '\\').toLowerCase();
      if (pt == cpPath) return true;
    }
    final raw = proc.trim().split(RegExp(r'[/\\]')).last.toLowerCase();
    final isSharedName =
        isSharedBrowserOrShell(cp.exe) ||
        isSharedCliRuntime(cp.exe) ||
        isTransientShellOrWebView(cp.exe, cp.exePath);
    if (!isSharedName && cp.exe.isNotEmpty && raw == cp.exe.toLowerCase()) {
      return true;
    }
    if (!isSharedName && cp.dir.isNotEmpty && pt.isNotEmpty) {
      final cd = cp.dir.replaceAll('/', '\\').toLowerCase();
      if (pt == cd || pt.startsWith('$cd\\')) return true;
    }
    if (cp.exePath.isEmpty &&
        cp.exe.isNotEmpty &&
        raw == cp.exe.toLowerCase() &&
        !isTransientShellOrWebView(cp.exe, '')) {
      return true;
    }
    return false;
  }

  static CompanionRule? findActiveCompanionRule(String proc, String path) {
    for (final cp in companions) {
      if (!cp.enabled) continue;
      final own = resolveCompanionOwner(cp);
      if (!own.$1) continue;
      if (matchCompanionRule(cp, proc, path)) return cp;
    }
    return null;
  }

  static CompanionRule? findAnyCompanionRecord(String proc, String path) {
    for (final cp in companions) {
      if (matchCompanionRule(cp, proc, path)) return cp;
    }
    return null;
  }

  static LiveChildOwner? findLiveTransientChild(String proc, String path) {
    final pt = path.trim().replaceAll('/', '\\').toLowerCase();
    if (pt.isNotEmpty) {
      final hit = liveTransientChildren['path:$pt'];
      if (hit != null) return hit;
    }
    final raw = proc.trim().split(RegExp(r'[/\\]')).last.toLowerCase();
    if (raw.isNotEmpty) {
      return liveTransientChildren['exe:$raw'];
    }
    return null;
  }

  static bool matchBrowserEnvPathOnly(BrowserEnvSpec b, String path) {
    final pt = path.trim();
    if (pt.isEmpty) return false;
    final ptNorm = pt.replaceAll('/', '\\').toLowerCase();
    if (b.customDir.isNotEmpty) {
      final cd = b.customDir.replaceAll('/', '\\').toLowerCase();
      if (ptNorm == cd || ptNorm.startsWith('$cd\\')) return true;
    }
    for (final rx in b.pathRx) {
      if (_cachedRx(
        rx.replaceFirst('(?i)', ''),
        caseSensitive: false,
      ).hasMatch(pt)) {
        return true;
      }
    }
    return false;
  }

  static bool matchBrowserEnv(
    BrowserEnvSpec b,
    String proc,
    String path, [
    String pkg = '',
  ]) {
    if (matchBrowserEnvPathOnly(b, path)) return true;
    final raw = proc.trim().split(RegExp(r'[/\\]')).last;
    final p = raw.toLowerCase();
    if (p == 'msedgewebview2.exe') return false;
    final bp = pkg.isNotEmpty
        ? pkg.toLowerCase()
        : (p.contains(':') ? p.split(':').first : p);
    if (bp.isNotEmpty) {
      for (final bpkg in b.pkgs) {
        final bpl = bpkg.toLowerCase();
        if (bp == bpl || p == bpl || p.startsWith('$bpl:')) return true;
      }
    }
    if (p.isNotEmpty) {
      for (final bpExe in b.procs) {
        if (p == bpExe.toLowerCase()) return true;
      }
      for (final prx in b.procRx) {
        if (_cachedRx(
          prx.replaceFirst('(?i)', ''),
          caseSensitive: false,
        ).hasMatch(raw)) {
          return true;
        }
      }
    }
    return false;
  }

  static BrowserEnvSpec? findEnabledBrowserEnv(
    String proc,
    String path, [
    String pkg = '',
  ]) {
    final raw = proc.trim().split(RegExp(r'[/\\]')).last.toLowerCase();
    if (raw == 'msedgewebview2.exe') return null;
    if (path.trim().isNotEmpty) {
      for (final b in browserEnvs) {
        if (b.enabled && matchBrowserEnvPathOnly(b, path)) return b;
      }
    }
    for (final b in browserEnvs) {
      if (b.enabled && matchBrowserEnv(b, proc, path, pkg)) return b;
    }
    return null;
  }

  static BrowserEnvSpec? findCandidateBrowserSlot(
    String proc,
    String path, [
    String pkg = '',
  ]) {
    final raw = proc.trim().split(RegExp(r'[/\\]')).last.toLowerCase();
    if (raw == 'msedgewebview2.exe') return null;
    if (path.trim().isNotEmpty) {
      for (final b in browserEnvs) {
        if (matchBrowserEnvPathOnly(b, path)) return b;
      }
    }
    for (final b in browserEnvs) {
      if (matchBrowserEnv(b, proc, path, pkg)) return b;
    }
    return null;
  }

  static bool matchAppEntry(
    AppRuleEntry w,
    String proc,
    String path, [
    String pkg = '',
  ]) => matchSpecFields(
    rulePkg: w.pkg,
    ruleExe: w.exe,
    ruleDir: w.dir,
    proc: proc,
    path: path,
    pkg: pkg,
  );
  static bool matchVendorAppItem(
    VendorAppItem a,
    String proc,
    String path, [
    String pkg = '',
  ]) => matchSpecFields(
    rulePkg: a.pkg,
    ruleExe: a.exe,
    ruleDir: a.dir,
    proc: proc,
    path: path,
    pkg: pkg,
  );
  static AppRuleEntry? findAppRule(
    String proc,
    String path, [
    String pkg = '',
  ]) {
    for (final w in appRules) {
      if (matchAppEntry(w, proc, path, pkg)) return w;
    }
    return null;
  }

  static (VendorSpec, VendorAppItem)? findDispatchedVendorApp(
    String proc,
    String path, [
    String pkg = '',
  ]) {
    for (final v in vendors) {
      if (!v.enabled) continue;
      for (final ca in v.customApps) {
        if (matchVendorAppItem(ca, proc, path, pkg)) return (v, ca);
      }
    }
    return null;
  }

  static VendorSpec? matchVendorProcess(
    String proc,
    String path, [
    String pkg = '',
  ]) {
    final dispatched = findDispatchedVendorApp(proc, path, pkg);
    if (dispatched != null) return dispatched.$1;
    final raw = proc.trim().split(RegExp(r'[/\\]')).last;
    if (isSharedBrowserOrShell(raw) && path.trim().isEmpty) return null;
    final p = raw.toLowerCase();
    final bp = pkg.isNotEmpty
        ? pkg.toLowerCase()
        : (p.contains(':') ? p.split(':').first : p);
    if (sharedAndroidPkgs.contains(bp)) return null;
    final pt = path.trim();
    final ptNorm = pt.replaceAll('/', '\\').toLowerCase();
    if (pt.isNotEmpty) {
      for (final v in vendors) {
        if (!v.enabled) continue;
        for (final ld in v.learnedDirs) {
          final lNorm = ld.replaceAll('/', '\\').toLowerCase();
          if (lNorm.isNotEmpty && ptNorm.startsWith('$lNorm\\')) return v;
        }
        for (final rx in v.pathRx) {
          if (_cachedRx(
            rx.replaceFirst('(?i)', ''),
            caseSensitive: false,
          ).hasMatch(pt)) {
            return v;
          }
        }
      }
    }
    if (isSharedBrowserOrShell(raw)) return null;
    for (final v in vendors) {
      if (!v.enabled) continue;
      if (bp.isNotEmpty) {
        for (final vp in v.pkgs) {
          final vpl = vp.toLowerCase();
          if (bp == vpl || p == vpl || p.startsWith('$vpl:')) return v;
        }
      }
      if (p.isNotEmpty) {
        for (final vp in v.procs) {
          if (p == vp.toLowerCase()) return v;
        }
        for (final prx in v.procRx) {
          if (_cachedRx(
            prx.replaceFirst('(?i)', ''),
            caseSensitive: false,
          ).hasMatch(raw)) {
            return v;
          }
        }
      }
    }
    return null;
  }

  static VendorSpec? matchV(
    String proc,
    String path,
    String host, [
    String pkg = '',
  ]) {
    if (findEnabledBrowserEnv(proc, path, pkg) != null) return null;
    final cpHit = findActiveCompanionRule(proc, path);
    if (cpHit != null) {
      if (cpHit.ownerKind == 'vendor') {
        return vendors.where((v) => v.id == cpHit.ownerId).firstOrNull;
      }
      return null;
    }
    final appHit = matchVendorProcess(proc, path, pkg);
    if (appHit != null) return appHit;
    final h = host.trim().toLowerCase();
    if (h.isEmpty) return null;
    for (final v in vendors) {
      if (!v.enabled) continue;
      for (final sl in v.subs) {
        for (final d in sl.domains) {
          final c = d.toLowerCase();
          if (h == c || h.endsWith('.$c')) return v;
        }
      }
    }
    return null;
  }

  static Future<List<InstalledApp>> loadApps(Ref ref) async {
    if (!Platform.isAndroid) return const <InstalledApp>[];
    try {
      if (ref.read(packagesProvider).isEmpty) {
        await ref.read(systemActionProvider.notifier).getPackages();
      }
      final l =
          <InstalledApp>[
            for (final p in ref.read(packagesProvider))
              if (p.packageName.isNotEmpty &&
                  p.packageName != 'com.blueclash.app')
                (
                  pkg: p.packageName,
                  label: p.label.isNotEmpty ? p.label : p.packageName,
                  system: p.system,
                ),
          ]..sort(
            (a, b) => a.system != b.system
                ? (a.system ? 1 : -1)
                : a.label.compareTo(b.label),
          );
      return l;
    } catch (_) {
      return const <InstalledApp>[];
    }
  }

  static List<BridgeProfile> watchProfiles(WidgetRef ref) {
    try {
      final list = ref.watch(profilesProvider);
      final ntf = ref.read(profilesProvider.notifier);
      final curId = ref.watch(currentProfileIdProvider);
      knownSubs = <(int, String)>[
        for (final raw in list)
          () {
            final p = ntf.labeled(raw);
            final l = p.realLabel.trim();
            return (p.id, l.isNotEmpty ? l : '订阅 #${p.id}');
          }(),
      ];
      return <BridgeProfile>[
        for (final raw in list)
          () {
            final p = ntf.labeled(raw);
            final lbl = p.realLabel;
            return (
              id: p.id,
              label: lbl.isNotEmpty ? lbl : '订阅 #${p.id}',
              selected: p.id == curId,
              onSelect: () =>
                  ref.read(currentProfileIdProvider.notifier).value = p.id,
            );
          }(),
      ];
    } catch (_) {
      return const <BridgeProfile>[];
    }
  }

  static List<BridgeGroup> readGroups(Ref ref) {
    try {
      return <BridgeGroup>[
        for (final g in ref.read(groupsProvider))
          (
            name: g.name,
            isSelector: g.type == GroupType.Selector,
            now: g.now ?? '',
            all: <String>[for (final p in g.all) p.name],
          ),
      ];
    } catch (_) {
      return const <BridgeGroup>[];
    }
  }

  static Map<String, String> readSelectedMap(Ref ref) {
    try {
      return ref.read(selectedMapProvider);
    } catch (_) {
      return const <String, String>{};
    }
  }

  static int? readSharedDelay(Ref ref, String proxyName) {
    try {
      final dm = ref.read(delayDataSourceProvider);
      final directHit = dm[probeUrl]?[proxyName];
      if (directHit != null && directHit != 0) return directHit;
      for (final sub in dm.values) {
        final v = sub[proxyName];
        if (v != null && v != 0) return v;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<String> queryServer(Ref ref, String name) async {
    try {
      final def = await _rpcGate
          .run(
            () => ref
                .read(coreHandlerProvider)
                .getProxyDefinition(name)
                .timeout(const Duration(milliseconds: 1500)),
          )
          .timeout(const Duration(milliseconds: 2500));
      return '${def?['server'] ?? ''}'.trim();
    } catch (_) {
      return '';
    }
  }

  static Future<int> testDelayMs(
    Ref ref,
    String name, {
    int timeoutMs = 1000,
  }) async {
    try {
      final effMs = timeoutMs.clamp(400, 2600);
      final res = await _rpcGate
          .run(
            () => ref
                .read(coreHandlerProvider)
                .testDelay(
                  TestDelayParams(
                    proxyName: name,
                    testUrl: probeUrl,
                    timeout: effMs,
                  ),
                )
                .timeout(Duration(milliseconds: effMs + 250)),
          )
          .timeout(Duration(milliseconds: effMs + 1500));
      return res.value ?? -1;
    } catch (_) {
      return -1;
    }
  }

  static Map<String, String> readPkgNames(Ref ref) {
    try {
      return <String, String>{
        for (final pkg in ref.read(packagesProvider))
          pkg.packageName: pkg.label.trim().isNotEmpty
              ? pkg.label.trim()
              : pkg.packageName,
      };
    } catch (_) {
      return const <String, String>{};
    }
  }

  static Future<List<BridgeConn>> fetchConns(Ref ref) async {
    try {
      final list = await ref
          .read(coreHandlerProvider)
          .getConnectionsWith((list) => list)
          .timeout(const Duration(milliseconds: 1500));
      return <BridgeConn>[
        for (final c in list)
          () {
            final h = c.metadata.host.trim();
            final dip = c.metadata.destinationIP.trim();
            final dp = '${c.metadata.destinationPort}'.trim();
            final hostOrIp = h.isNotEmpty ? h : dip;
            final tgt = hostOrIp.isNotEmpty ? '$hostOrIp:$dp' : '';
            return (
              id: c.id,
              up: c.upload,
              down: c.download,
              proc: c.metadata.process,
              procPath: c.metadata.processPath,
              uid: c.metadata.uid,
              host: h,
              ip: dip,
              port: dp,
              target: tgt,
              net: c.metadata.network,
              chains: c.chains,
            );
          }(),
      ];
    } catch (_) {
      return const <BridgeConn>[];
    }
  }

  static Future<void> closeConn(Ref ref, String id) async {
    try {
      await ref
          .read(coreHandlerProvider)
          .closeConnection(id)
          .timeout(const Duration(milliseconds: 1000));
    } catch (_) {}
  }

  static bool blacklistMasterEnabled = true;
  static int blacklistResetEpoch = 1;
  static List<BlacklistRule> blacklistRules = <BlacklistRule>[];
  static List<LiveHostItem> liveHostItems = <LiveHostItem>[];
  static final Map<String, (int, int)> _blConnPrev = <String, (int, int)>{};
  static DateTime? _blLastRateTs;

  static String detectBlKind(String raw) {
    var s = raw.trim().toLowerCase();
    s = s.replaceFirst(RegExp(r'^https?://'), '').split('/').first;
    if (RegExp(r'^(\d{1,3}\.){3}\d{1,3}/\d{1,2}$').hasMatch(s) ||
        (s.contains(':') && s.contains('/'))) {
      return 'CIDR';
    }
    if (InternetAddress.tryParse(s) != null) {
      return 'IP';
    }
    if (s.startsWith('*.') || s.startsWith('.')) {
      return 'SUFFIX';
    }
    return 'DOM';
  }

  static String normalizeBlTarget(String raw, String kind, bool matchSub) {
    var s = raw.trim().toLowerCase();
    s = s.replaceFirst(RegExp(r'^https?://'), '').split('/').first;
    if (kind != 'IP' && kind != 'CIDR' && s.contains(':')) {
      s = s.split(':').first;
    }
    while (s.endsWith('.')) {
      s = s.substring(0, s.length - 1);
    }
    if (s.startsWith('.')) s = '*.${s.substring(1)}';
    if (kind == 'SUFFIX') {
      final bare = s.replaceFirst(RegExp(r'^\*\.'), '');
      return bare.isEmpty ? '' : '*.$bare';
    }
    if (kind == 'DOM') {
      final bare = s.replaceFirst(RegExp(r'^\*\.'), '');
      return matchSub ? (bare.isEmpty ? '' : '*.$bare') : bare;
    }
    return s;
  }

  static bool matchConnWithBlacklist(BlacklistRule r, String host, String ip) {
    final h = host.trim().toLowerCase();
    final dip = ip.trim().toLowerCase();
    if (r.kind == 'IP') {
      return dip.isNotEmpty && dip == r.target.toLowerCase();
    }
    if (r.kind == 'CIDR') {
      final parts = r.target.split('/');
      if (parts.length != 2 || dip.isEmpty) return false;
      final netA = InternetAddress.tryParse(parts[0]);
      final dstA = InternetAddress.tryParse(dip);
      final pfx = int.tryParse(parts[1]) ?? -1;
      if (netA == null ||
          dstA == null ||
          netA.rawAddress.length != dstA.rawAddress.length ||
          pfx < 0) {
        return false;
      }
      final maxBits = netA.rawAddress.length * 8;
      if (pfx > maxBits) return false;
      final fullBytes = pfx ~/ 8;
      final remBits = pfx % 8;
      for (var i = 0; i < fullBytes; i++) {
        if (netA.rawAddress[i] != dstA.rawAddress[i]) return false;
      }
      if (remBits > 0) {
        final mask = (0xFF << (8 - remBits)) & 0xFF;
        if ((netA.rawAddress[fullBytes] & mask) !=
            (dstA.rawAddress[fullBytes] & mask)) {
          return false;
        }
      }
      return true;
    }
    final bare = r.target.toLowerCase().replaceFirst(RegExp(r'^\*\.'), '');
    if (bare.isEmpty || h.isEmpty) return false;
    if (r.kind == 'SUFFIX') {
      return h == bare || h.endsWith('.$bare');
    }
    return h == bare;
  }

  static Future<void> syncBlacklistKernelFile() async {
    try {
      final h = await appPath.homeDirPath;
      final f = File('$h/blueclash_blacklist.json');
      await f.parent.create(recursive: true);
      final payload = jsonEncode(<String, dynamic>{
        'enabled': blacklistMasterEnabled,
        'resetEpoch': blacklistResetEpoch,
        'rules': <Map<String, dynamic>>[
          for (final r in blacklistRules)
            <String, dynamic>{
              'id': r.id,
              'target': r.target,
              'kind': r.kind,
              'enabled': r.enabled,
              'upKbps': r.upLimitKbps,
              'downKbps': r.downLimitKbps,
            },
        ],
      });
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(payload);
      await tmp.rename(f.path);
    } catch (_) {}
  }

  static Future<void> closeConnectionsForRule(Ref ref, BlacklistRule r) async {
    if (!isRunning(ref)) return;
    try {
      final conns = await fetchConns(ref);
      for (final c in conns) {
        if (matchConnWithBlacklist(r, c.host, c.ip)) {
          await closeConn(ref, c.id);
        }
      }
    } catch (_) {}
  }

  static Future<void> commitBlacklistChange(
    Ref ref, {
    bool reloadRules = false,
    BlacklistRule? killTarget,
  }) async {
    await syncBlacklistKernelFile();
    await savePrefs();
    if (killTarget != null && blacklistMasterEnabled && killTarget.enabled) {
      unawaited(closeConnectionsForRule(ref, killTarget));
    }
    if (reloadRules && simpleTakeover) {
      unawaited(requestApplyProfile(ref));
    }
  }

  static Future<void> refreshLiveHostsAndBlStats(Ref ref) async {
    try {
      final h = await appPath.homeDirPath;
      final sf = File('$h/blueclash_blacklist_stats.json');
      if (sf.existsSync()) {
        final raw = jsonDecode(await sf.readAsString());
        if (raw is Map && blacklistRules.isNotEmpty) {
          var changed = false;
          final updated = <BlacklistRule>[];
          for (final r in blacklistRules) {
            final st = raw[r.id];
            if (st is Map) {
              final b = int.tryParse('${st['bytes'] ?? 0}') ?? r.blockedBytes;
              final ht = int.tryParse('${st['hits'] ?? 0}') ?? r.hits;
              if (b != r.blockedBytes || ht != r.hits) {
                changed = true;
                updated.add((
                  id: r.id,
                  target: r.target,
                  kind: r.kind,
                  matchSubdomain: r.matchSubdomain,
                  note: r.note,
                  enabled: r.enabled,
                  upLimitKbps: r.upLimitKbps,
                  downLimitKbps: r.downLimitKbps,
                  blockedBytes: b,
                  hits: ht,
                ));
                continue;
              }
            }
            updated.add(r);
          }
          if (changed) blacklistRules = updated;
        }
      }
    } catch (_) {}

    if (!isRunning(ref)) {
      _blConnPrev.clear();
      _blLastRateTs = null;
      liveHostItems = const <LiveHostItem>[];
      _idleBlRuntimeMeta(const <String>{});
      return;
    }
    try {
      final now = DateTime.now();
      final dtMs = _blLastRateTs == null
          ? 1000
          : now.difference(_blLastRateTs!).inMilliseconds.clamp(250, 5000);
      _blLastRateTs = now;
      final scale = 1000.0 / dtMs;
      final conns = await fetchConns(ref);
      final pkgMap = readPkgNames(ref);
      final seenIds = <String>{};
      final agg =
          <
            String,
            ({
              String kind,
              String proc,
              int du,
              int dd,
              int tot,
              String cc,
              bool via,
            })
          >{};
      const skipHosts = <String>{
        'checkip.amazonaws.com',
        'api.ipify.org',
        'ipv4.icanhazip.com',
        'v4.ident.me',
        'icanhazip.com',
        'ident.me',
        'api64.ipify.org',
        'wtfismyip.com',
      };
      for (final c in conns) {
        seenIds.add(c.id);
        if (c.chains.any(isProbeGroup)) continue;
        final prev = _blConnPrev[c.id];
        final du = prev == null ? 0 : (c.up >= prev.$1 ? c.up - prev.$1 : 0);
        final dd = prev == null
            ? 0
            : (c.down >= prev.$2 ? c.down - prev.$2 : 0);
        _blConnPrev[c.id] = (c.up, c.down);
        final hostKey = c.host.isNotEmpty ? c.host.toLowerCase() : c.ip;
        if (hostKey.isEmpty || skipHosts.contains(hostKey)) continue;
        if (c.host.isEmpty) {
          final a = InternetAddress.tryParse(c.ip);
          if (a != null &&
              _isPrivOrCf(a) &&
              (c.ip.startsWith('127.') ||
                  c.ip.startsWith('10.') ||
                  c.ip.startsWith('192.168.'))) {
            continue;
          }
        }
        final kind = c.host.isNotEmpty ? 'DOM' : 'IP';
        final rawP = c.proc.trim().split(RegExp(r'[/\\]')).last;
        final bp = rawP.contains(':') ? rawP.split(':').first : rawP;
        final pName = pkgMap[bp] ?? (rawP.isNotEmpty ? rawP : 'System');
        final viaPx = !c.chains.contains('DIRECT');
        final cc = _chainExitCountry(c.chains, c.ip);
        final cur = agg[hostKey];
        agg[hostKey] = (
          kind: kind,
          proc: cur?.proc ?? pName,
          du: (cur?.du ?? 0) + du,
          dd: (cur?.dd ?? 0) + dd,
          tot: (cur?.tot ?? 0) + c.up + c.down,
          cc: cur?.cc ?? cc,
          via: cur?.via ?? viaPx,
        );
      }
      _blConnPrev.removeWhere((id, _) => !seenIds.contains(id));
      _idleBlRuntimeMeta(agg.keys.toSet());
      for (final e in agg.entries) {
        final bps = ((e.value.du + e.value.dd) * scale).round();
        blRuntimeMeta[e.key] = (
          country: e.value.cc,
          viaProxy: e.value.via,
          liveBps: bps,
        );
      }
      final items = <LiveHostItem>[
        for (final e in agg.entries)
          (
            host: e.key,
            kind: e.value.kind,
            proc: e.value.proc,
            upBps: (e.value.du * scale).round(),
            downBps: (e.value.dd * scale).round(),
          ),
      ]..sort((a, b) => (b.upBps + b.downBps).compareTo(a.upBps + a.downBps));
      liveHostItems = items.take(20).toList();
    } catch (_) {}
  }

  static void _idleBlRuntimeMeta(Set<String> live) {
    for (final k in blRuntimeMeta.keys.toList()) {
      final v = blRuntimeMeta[k]!;
      if (v.liveBps != 0 && !live.contains(k)) {
        blRuntimeMeta[k] = (
          country: v.country,
          viaProxy: v.viaProxy,
          liveBps: 0,
        );
      }
    }
  }

  static DateTime? _lastDesktopScanAt;
  static int _lastSyncDiskMs = 0;
  static int? currentSubId(Ref ref) {
    try {
      return ref.read(currentProfileIdProvider);
    } catch (_) {
      return null;
    }
  }

  static void setCurrentSubId(Ref ref, int subId) {
    if (subId <= 0) return;
    try {
      ref.read(currentProfileIdProvider.notifier).value = subId;
    } catch (_) {}
  }

  static RealtimeTrafficSnap watchRealtimeTraffic(WidgetRef ref) {
    try {
      final tr = ref.watch(trafficsProvider);
      final tot = ref.watch(totalTrafficProvider);
      final list = tr.list;
      final upH = <int>[for (final x in list) x.up.toInt()];
      final dnH = <int>[for (final x in list) x.down.toInt()];
      final last = list.isNotEmpty ? list.last : const Traffic();
      return (
        upSpeed: last.up.toInt(),
        downSpeed: last.down.toInt(),
        upTotal: tot.up.toInt(),
        downTotal: tot.down.toInt(),
        upHist: upH,
        downHist: dnH,
        revision: tr.revision,
      );
    } catch (_) {
      return (
        upSpeed: 0,
        downSpeed: 0,
        upTotal: 0,
        downTotal: 0,
        upHist: const <int>[],
        downHist: const <int>[],
        revision: 0,
      );
    }
  }

  static void clearRealtimeTraffic(Ref ref) {
    try {
      ref.read(trafficsProvider.notifier).clear();
      ref.read(totalTrafficProvider.notifier).value = const Traffic();
    } catch (_) {}
  }

  static List<BridgeLog> readLogs(Ref ref) {
    try {
      final l = ref.read(logsProvider).list;
      final s = l.length > 30 ? l.length - 30 : 0;
      return <BridgeLog>[
        for (final i in l.sublist(s))
          (level: i.logLevel.name, payload: i.payload, time: '${i.dateTime}'),
      ];
    } catch (_) {
      return const <BridgeLog>[];
    }
  }

  static bool v129DefaultsApplied = false;
  static bool firstSubWizardDone = false;
  static bool wakeupEnabled = true;
  static String wakeupActionMode = 'direct_start';
  static bool wakeupAutoStop = false;
  static List<WakeupAppItem> wakeupApps = const <WakeupAppItem>[];
  static String wakeupLastEvent = '';
  static String pendingExternalQr = '';
  static void Function(String payload)? onExternalQrBackup;
  static final Map<String, ({String country, bool viaProxy, int liveBps})>
  blRuntimeMeta = <String, ({String country, bool viaProxy, int liveBps})>{};

  static bool watchBootReady(WidgetRef ref) {
    try {
      final inited = ref.watch(initProvider);
      final accepted = ref.watch(
        appSettingProvider.select((s) => s.acceptedDisclaimerVersion),
      );
      return inited && accepted >= disclaimerVersion;
    } catch (_) {
      return false;
    }
  }

  static bool isBootReady(Ref ref) {
    try {
      final inited = ref.read(initProvider);
      final accepted = ref.read(appSettingProvider).acceptedDisclaimerVersion;
      return inited && accepted >= disclaimerVersion;
    } catch (_) {
      return false;
    }
  }

  static Future<void> applyInitialV129DefaultsIfNeeded(Ref ref) async {
    if (Platform.isAndroid) {
      try {
        if (ref.read(patchClashConfigProvider).tun.enable) {
          ref
              .read(patchClashConfigProvider.notifier)
              .update((s) => s.copyWith.tun(enable: false));
        }
      } catch (_) {}
    }
    if (v129DefaultsApplied) {
      if (splitTunnel.enabled) syncSplitTunnelToProviders(ref);
      return;
    }
    v129DefaultsApplied = true;
    fbDir = true;
    if (Platform.isAndroid) {
      try {
        ref
            .read(vpnSettingProvider.notifier)
            .update(
              (s) => s.copyWith(
                enable: true,
                systemProxy: true,
                allowBypass: true,
              ),
            );
      } catch (_) {}
    } else {
      try {
        setSystemProxy(ref, true);
      } catch (_) {}
      try {
        setTunEnabled(ref, true);
      } catch (_) {}
    }
    await savePrefs();
  }

  static Future<void> markFirstSubWizardDone() async {
    firstSubWizardDone = true;
    await savePrefs();
  }

  static String _chainExitCountry(List<String> chains, String dstIp) {
    if (chains.contains('DIRECT')) return 'DIRECT';
    for (final ch in chains) {
      if (ch.startsWith('🎯 极简-国白-')) {
        return ch.substring('🎯 极简-国白-'.length).trim();
      }
      if (ch.startsWith('🎯 极简-') &&
          ch != hubGroup &&
          !ch.startsWith('🎯 极简-自定-') &&
          !isProbeGroup(ch)) {
        return ch.substring('🎯 极简-'.length).trim();
      }
    }
    if (chains.isNotEmpty) {
      final leaf = chains.first;
      if (!builtInOutbounds.contains(leaf.toUpperCase()) &&
          !isManagedGroup(leaf)) {
        final rc = resolveReg(leaf, '', resolvedNodeIpCache[leaf] ?? '').$1;
        if (rc.isNotEmpty && rc != 'OTHER') return rc;
      }
    }
    final ipCc = lookupIpSync(dstIp);
    if (ipCc.length == 2 && ipCc != 'CN' && ipCc != 'ANYCAST') return ipCc;
    return regCode.isNotEmpty ? regCode : 'US';
  }

  static ({String country, bool viaProxy, int liveBps}) liveHostMetaOf(
    String host,
  ) {
    final k = host.trim().toLowerCase();
    final hit = blRuntimeMeta[k];
    if (hit != null) return hit;
    final ipCc = lookupIpSync(k);
    final via =
        !fbDir && !(fallbackMode == FallbackMode.overseas && ipCc == 'CN');
    final cc = via
        ? ((ipCc.length == 2 && ipCc != 'ANYCAST') ? ipCc : regCode)
        : 'DIRECT';
    return (country: cc, viaProxy: via, liveBps: 0);
  }

  static ({String country, bool viaProxy, int liveBps}) blRuleMetaOf(
    BlacklistRule r,
  ) {
    final bare = r.target.trim().toLowerCase().replaceFirst(
      RegExp(r'^\*\.'),
      '',
    );
    final directHit = blRuntimeMeta[bare];
    if (directHit != null) return directHit;
    for (final e in blRuntimeMeta.entries) {
      if (matchConnWithBlacklist(r, e.key, e.key)) {
        return e.value;
      }
    }
    if (r.kind == 'IP' || r.kind == 'CIDR') {
      final ipOnly = bare.split('/').first;
      final cc = lookupIpSync(ipOnly);
      if (cc.length == 2 && cc != 'ANYCAST') {
        final via =
            !fbDir && !(fallbackMode == FallbackMode.overseas && cc == 'CN');
        return (
          country: via ? cc : 'DIRECT',
          viaProxy: via,
          liveBps: r.hits * 128,
        );
      }
    }
    for (final v in vendors) {
      if (!v.enabled) continue;
      for (final sl in v.subs) {
        for (final d in sl.domains) {
          final cd = d.toLowerCase();
          if (bare == cd || bare.endsWith('.$cd')) {
            final ex = sl.exit == 'DIRECT'
                ? 'DIRECT'
                : (sl.exit == 'FOLLOW' ? regCode : sl.exit);
            return (
              country: ex,
              viaProxy: ex != 'DIRECT',
              liveBps: r.hits * 128,
            );
          }
        }
      }
    }
    return (
      country: fbDir ? 'DIRECT' : regCode,
      viaProxy: !fbDir,
      liveBps: r.hits * 128,
    );
  }

  static bool isAppBoundWakeup({
    String id = '',
    String exe = '',
    String path = '',
    String pkg = '',
  }) {
    for (final w in wakeupApps) {
      if (id.isNotEmpty && w.id == id) return true;
      if (matchWakeupProcess(w, exe, path, pkg)) return true;
    }
    return false;
  }

  static bool matchWakeupProcess(
    WakeupAppItem w,
    String exe,
    String path, [
    String pkg = '',
  ]) {
    if (w.pkg.isNotEmpty && pkg.isNotEmpty) {
      if (w.pkg.toLowerCase() == pkg.toLowerCase()) return true;
    }
    final dir = w.path.isNotEmpty ? safeDir(w.path) : '';
    return matchSpecFields(
      rulePkg: w.pkg,
      ruleExe: w.exe,
      ruleDir: dir,
      proc: exe,
      path: path,
      pkg: pkg,
    );
  }

  static Future<bool> toggleWakeupApp(WakeupAppItem item) async {
    final exists = isAppBoundWakeup(
      id: item.id,
      exe: item.exe,
      path: item.path,
      pkg: item.pkg,
    );
    if (exists) {
      wakeupApps = wakeupApps
          .where(
            (w) =>
                w.id != item.id &&
                !matchWakeupProcess(w, item.exe, item.path, item.pkg),
          )
          .toList();
    } else {
      wakeupApps = <WakeupAppItem>[item, ...wakeupApps];
    }
    await savePrefs();
    return !exists;
  }

  static bool isWakeupDeepLink(String url) =>
      url.trim().startsWith('https://bc.wakeup/');

  static bool isQrBackupPayload(String url) {
    final s = url.trim();
    return s.startsWith('https://bc.qr/r#') || s.startsWith('https://bc.qr/s/');
  }

  static void receiveExternalQrBackup(String payload) {
    pendingExternalQr = payload.trim();
    final cb = onExternalQrBackup;
    if (cb != null) {
      cb(pendingExternalQr);
    }
  }

  static Future<void> triggerWakeupForApp(Ref ref, WakeupAppItem item) async {
    wakeupLastEvent = '${item.label} · ${nowShortStr()}';
    if (wakeupActionMode == 'wake_app_first') {
      unawaited(window?.show());
    }
    if (!isRunning(ref)) {
      await setRunning(ref, true);
    }
    showBannerMsg(
      wakeupActionMode == 'wake_app_first'
          ? '已唤起并开启代理 · ${item.label}'
          : '已静默开启代理 · ${item.label}',
      kind: 'success',
    );
  }

  static Future<void> requestAndroidAppsPerm() async {
    try {
      await app?.requestInstalledAppsPermission();
    } catch (_) {}
  }

  static bool _isUnsafePath(String p) {
    final t = p.trim();
    if (t.isEmpty) return true;
    if (t.contains('\r') || t.contains('\n') || t.contains('\x00')) {
      return true;
    }
    if (t.startsWith(r'\\') || t.startsWith('//')) return true;
    return false;
  }

  static String? resolveAllowedWakeupTarget({
    required Iterable<WakeupAppItem> registeredApps,
    String appId = '',
    String legacyTarget = '',
  }) {
    final id = appId.trim();
    final target = legacyTarget.trim();
    for (final w in registeredApps) {
      if (w.isMobile || _isUnsafePath(w.path)) continue;
      if (id.isNotEmpty && w.id == id) return w.path.trim();
      if (id.isEmpty && target.isNotEmpty && w.path.trim() == target) {
        return w.path.trim();
      }
    }
    return null;
  }

  static String escapePosixSingleQuoted(String raw) {
    final clean = raw.replaceAll(RegExp(r'[\r\n\x00]'), '');
    return "'${clean.replaceAll("'", "'\\''")}'";
  }

  static String sanitizeBatchArg(String raw) {
    return raw.replaceAll(RegExp(r'[\r\n\x00"&|<>^%!`]'), '');
  }

  static Future<void> handleWakeupDeepLink(Ref ref, String url) async {
    try {
      await ensureLoaded();
      final uri = Uri.parse(url.trim());
      final mode = uri.queryParameters['mode'] ?? wakeupActionMode;
      final label = uri.queryParameters['label'] ?? '联动应用';
      final allowedTarget = resolveAllowedWakeupTarget(
        registeredApps: wakeupApps,
        appId: uri.queryParameters['appId'] ?? '',
        legacyTarget: uri.queryParameters['target'] ?? '',
      );
      wakeupLastEvent = '$label · ${nowShortStr()}';
      if (mode == 'wake_app_first') {
        unawaited(window?.show());
      }
      if (!isRunning(ref)) {
        await setRunning(ref, true);
      }
      if (mode != 'wake_app_first' && Platform.isAndroid) {
        unawaited(app?.moveTaskToBack());
      }
      if (allowedTarget != null &&
          allowedTarget.isNotEmpty &&
          (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        try {
          if (File(allowedTarget).existsSync()) {
            await Process.start(
              allowedTarget,
              const <String>[],
              mode: ProcessStartMode.detached,
            );
          } else if (Platform.isMacOS &&
              allowedTarget.endsWith('.app') &&
              Directory(allowedTarget).existsSync()) {
            await Process.start('open', <String>['-a', allowedTarget]);
          }
        } catch (_) {}
      }
      showBannerMsg('联动代理已就绪 · $label', kind: 'success');
    } catch (_) {}
  }

  static String buildWakeupUriForApp([WakeupAppItem? item]) {
    final qp = <String, String>{
      'mode': wakeupActionMode,
      if (item != null && item.id.isNotEmpty) 'appId': item.id,
      if (item != null && item.label.isNotEmpty) 'label': item.label,
      if (item != null && item.pkg.isNotEmpty) 'pkg': item.pkg,
    };
    final inner = Uri.https('bc.wakeup', '/start', qp).toString();
    return 'blueclash://install-config?url=${Uri.encodeComponent(inner)}';
  }

  static String buildDesktopWakeupScript({
    required bool isWindows,
    required bool isMacOS,
    required String wakeUri,
    String appPath = '',
  }) {
    if (isWindows) {
      final safeUri = sanitizeBatchArg(wakeUri);
      final safePath = _isUnsafePath(appPath) ? '' : sanitizeBatchArg(appPath);
      final lines = <String>[
        '@echo off',
        'chcp 65001 >nul',
        'start "" "$safeUri"',
        if (safePath.isNotEmpty) ...<String>[
          'timeout /t 1 /nobreak >nul',
          'start "" "$safePath"',
        ],
      ];
      return lines.join('\r\n');
    }
    final openCmd = isMacOS ? 'open' : 'xdg-open';
    final qUri = escapePosixSingleQuoted(wakeUri);
    final safePath = _isUnsafePath(appPath) ? '' : appPath.trim();
    final lines = <String>[
      '#!/bin/sh',
      '$openCmd $qUri >/dev/null 2>&1 &',
      if (safePath.isNotEmpty) ...<String>[
        'sleep 1',
        isMacOS && safePath.endsWith('.app')
            ? 'open -a ${escapePosixSingleQuoted(safePath)} &'
            : '${escapePosixSingleQuoted(safePath)} >/dev/null 2>&1 &',
      ],
    ];
    return lines.join('\n');
  }

  static Future<bool> exportDesktopWakeupShortcuts() async {
    final deskApps = wakeupApps.where((w) => !w.isMobile).toList();
    final first = deskApps.isNotEmpty ? deskApps.first : null;
    final wakeUri = buildWakeupUriForApp(first);
    final appLbl =
        first?.label.replaceAll(RegExp('[^\\u4e00-\\u9fffA-Za-z0-9_-]'), '') ??
        'App';
    final script = buildDesktopWakeupScript(
      isWindows: Platform.isWindows,
      isMacOS: Platform.isMacOS,
      wakeUri: wakeUri,
      appPath: first?.path ?? '',
    );
    final ext = Platform.isWindows
        ? 'cmd'
        : (Platform.isMacOS ? 'command' : 'sh');
    final uri = await picker.saveFile(
      'BlueClash-联动-$appLbl.$ext',
      Uint8List.fromList(utf8.encode(script)),
    );
    if (uri != null) {
      showBannerMsg('已生成桌面联动脚本', kind: 'success');
      return true;
    }
    return false;
  }

  static Future<void> copyAndroidWakeupLink([WakeupAppItem? item]) async {
    final target = item ?? wakeupApps.where((w) => w.isMobile).firstOrNull;
    final link = buildWakeupUriForApp(target);
    await Clipboard.setData(ClipboardData(text: link));
    showBannerMsg('已复制联动唤醒链接', kind: 'success');
  }

  static const List<int> ioaCandidateHttpPorts = <int>[
    12639,
    12649,
    12679,
    12759,
    12769,
  ];
  static const String ioaHttpFallbackName = '🎯 iOA-本地代理';
  static bool lastDetectedIoaRunning = false;
  static int lastDetectedIoaHttpPort = 0;
  static String activeIoaFallbackProxyName = '';
  static DateTime? _lastIoaProbeAt;

  @visibleForTesting
  static Future<List<OsProcNode>> Function()? ioaProcessScannerOverride;

  @visibleForTesting
  static Future<bool> Function(int port)? ioaPortProbeOverride;

  static final RegExp _corpIoaProcRx = RegExp(
    r'^(ioa.*|ngnclient.*|smartvpn.*|fullmesh.*)(\.exe)?$',
    caseSensitive: false,
  );

  static bool isCorpIoaProcess(String rawExe) {
    final p = rawExe.trim().split(RegExp(r'[/\\]')).last;
    return p.isNotEmpty && _corpIoaProcRx.hasMatch(p);
  }

  static Future<bool> _probeLocalTcpPort(int port) async {
    final override = ioaPortProbeOverride;
    if (override != null) {
      try {
        return await override(port);
      } catch (_) {
        return false;
      }
    }
    if (safeModeBuild ||
        port <= 0 ||
        Platform.isAndroid ||
        Platform.isIOS ||
        Platform.environment.containsKey('FLUTTER_TEST')) {
      return false;
    }
    try {
      final sock = await Socket.connect(
        InternetAddress.loopbackIPv4,
        port,
        timeout: const Duration(milliseconds: 220),
      );
      sock.destroy();
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<int> probeIoaLocalHttpPort() async {
    if (Platform.isAndroid || Platform.isIOS) {
      lastDetectedIoaHttpPort = 0;
      return 0;
    }
    final results = await Future.wait<bool>(
      ioaCandidateHttpPorts.map(_probeLocalTcpPort),
    );
    for (var i = 0; i < ioaCandidateHttpPorts.length; i++) {
      if (results[i]) {
        lastDetectedIoaHttpPort = ioaCandidateHttpPorts[i];
        return lastDetectedIoaHttpPort;
      }
    }
    lastDetectedIoaHttpPort = 0;
    return 0;
  }

  static Future<({bool ioaRunning, int httpPort})> refreshIoaEnvironment({
    bool force = false,
    Duration maxAge = const Duration(seconds: 5),
  }) async {
    if (Platform.isAndroid || Platform.isIOS) {
      lastDetectedIoaRunning = false;
      lastDetectedIoaHttpPort = 0;
      return (ioaRunning: false, httpPort: 0);
    }
    final now = DateTime.now();
    if (!force &&
        _lastIoaProbeAt != null &&
        now.difference(_lastIoaProbeAt!) < maxAge) {
      return (
        ioaRunning: lastDetectedIoaRunning,
        httpPort: lastDetectedIoaHttpPort,
      );
    }
    _lastIoaProbeAt = now;
    if (ioaProcessScannerOverride != null) {
      try {
        final procs = await ioaProcessScannerOverride!();
        lastDetectedIoaRunning = procs.any((p) => isCorpIoaProcess(p.exe));
      } catch (_) {
        lastDetectedIoaRunning = false;
      }
    } else if (!safeModeBuild &&
        !Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        final procs = await scanOsProcessTree();
        lastDetectedIoaRunning = procs.any((p) => isCorpIoaProcess(p.exe));
      } catch (_) {}
    }
    if (lastDetectedIoaRunning) {
      await probeIoaLocalHttpPort();
    } else {
      lastDetectedIoaHttpPort = 0;
    }
    return (
      ioaRunning: lastDetectedIoaRunning,
      httpPort: lastDetectedIoaHttpPort,
    );
  }

  static int effectiveScopedPort(Ref ref) {
    final mixed = readMixedPort(ref);
    if (!Platform.isAndroid &&
        splitTunnel.enabled &&
        !splitTunnel.usesDesktopTun) {
      return SplitTunnelConfig.scopedProxyPortOf(mixed);
    }
    return mixed;
  }

  static String? _firstExistingBinary(List<String> candidates) {
    for (final raw in candidates) {
      final p = raw.trim();
      if (p.isEmpty) continue;
      if (Platform.isMacOS && p.endsWith('.app')) {
        if (Directory(p).existsSync()) return p;
      } else if (File(p).existsSync()) {
        return p;
      }
    }
    return null;
  }

  static String _macAppExecutableOrBundle(String targetPath) {
    if (!Platform.isMacOS || !targetPath.endsWith('.app')) return targetPath;
    final macDir = Directory('$targetPath/Contents/MacOS');
    if (!macDir.existsSync()) return targetPath;
    try {
      final bundleBase = pkg_path
          .basenameWithoutExtension(targetPath)
          .toLowerCase();
      final files = macDir.listSync().whereType<File>().toList();
      for (final f in files) {
        if (pkg_path.basename(f.path).toLowerCase() == bundleBase) {
          return f.path;
        }
      }
      if (files.length == 1) return files.first.path;
    } catch (_) {}
    return targetPath;
  }

  static String _normalizeDesktopAppRootPath(String procPath) {
    final p = procPath.trim();
    if (!Platform.isMacOS || p.isEmpty) return p;
    final m = RegExp(
      r'^(/[^,]+?\.app)(?:/|$)',
      caseSensitive: false,
    ).firstMatch(p);
    return m?.group(1) ?? p;
  }

  static Future<List<SplitLaunchTarget>> discoverDesktopSplitTargets() async {
    if (Platform.isAndroid || Platform.isIOS)
      return const <SplitLaunchTarget>[];
    final procs = await (ioaProcessScannerOverride != null
        ? ioaProcessScannerOverride!()
        : scanOsProcessTree());
    lastDetectedIoaRunning = procs.any((p) => isCorpIoaProcess(p.exe));
    _lastIoaProbeAt = DateTime.now();
    if (lastDetectedIoaRunning) {
      await probeIoaLocalHttpPort();
    } else {
      lastDetectedIoaHttpPort = 0;
    }
    final byPath = <String, List<OsProcNode>>{};
    final byExe = <String, List<OsProcNode>>{};
    for (final n in procs) {
      if (n.path.trim().isNotEmpty) {
        final norm = _normalizeDesktopAppRootPath(
          n.path,
        ).replaceAll('/', '\\').toLowerCase();
        (byPath[norm] ??= <OsProcNode>[]).add(n);
      }
      final lowExe = n.exe.trim().toLowerCase();
      if (lowExe.isNotEmpty) {
        (byExe[lowExe] ??= <OsProcNode>[]).add(n);
      }
    }

    final env = Platform.environment;
    final localApp = env['LOCALAPPDATA'] ?? '';
    final progFiles = env['ProgramFiles'] ?? '';
    final progFiles86 = env['ProgramFiles(x86)'] ?? '';
    final home = env['HOME'] ?? '';
    List<String> winPaths(List<String> rels) => <String>[
      for (final r in rels)
        if (r.isNotEmpty) r,
    ];
    List<String> macPaths(String appName) => <String>[
      '/Applications/$appName.app',
      if (home.isNotEmpty) '$home/Applications/$appName.app',
    ];

    final knownSpecs =
        <
          ({
            String id,
            String ownerId,
            String label,
            String badge,
            int colVal,
            String kind,
            List<String> exes,
            List<String> candidates,
            String defaultExit,
          })
        >[
          (
            id: 'chrome',
            ownerId: 'chrome',
            label: 'Google Chrome (隔离)',
            badge: 'Cr',
            colVal: 0xFFEA580C,
            kind: 'browser',
            exes: const <String>[
              'chrome.exe',
              'Google Chrome',
              'google-chrome',
            ],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (progFiles.isNotEmpty)
                      '$progFiles\\Google\\Chrome\\Application\\chrome.exe',
                    if (progFiles86.isNotEmpty)
                      '$progFiles86\\Google\\Chrome\\Application\\chrome.exe',
                    if (localApp.isNotEmpty)
                      '$localApp\\Google\\Chrome\\Application\\chrome.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Google Chrome')
                      : const <String>[
                          '/usr/bin/google-chrome',
                          '/usr/bin/chromium',
                        ]),
            defaultExit: 'US',
          ),
          (
            id: 'edge',
            ownerId: 'edge',
            label: 'Microsoft Edge (隔离)',
            badge: 'Ed',
            colVal: 0xFF0284C7,
            kind: 'browser',
            exes: const <String>[
              'msedge.exe',
              'Microsoft Edge',
              'microsoft-edge',
            ],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (progFiles86.isNotEmpty)
                      '$progFiles86\\Microsoft\\Edge\\Application\\msedge.exe',
                    if (progFiles.isNotEmpty)
                      '$progFiles\\Microsoft\\Edge\\Application\\msedge.exe',
                    if (localApp.isNotEmpty)
                      '$localApp\\Microsoft\\Edge\\Application\\msedge.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Microsoft Edge')
                      : const <String>['/usr/bin/microsoft-edge']),
            defaultExit: 'SG',
          ),
          (
            id: 'brave',
            ownerId: 'brave',
            label: 'Brave (隔离)',
            badge: 'Br',
            colVal: 0xFFF97316,
            kind: 'browser',
            exes: const <String>['brave.exe', 'Brave Browser', 'brave-browser'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (progFiles.isNotEmpty)
                      '$progFiles\\BraveSoftware\\Brave-Browser\\Application\\brave.exe',
                    if (localApp.isNotEmpty)
                      '$localApp\\BraveSoftware\\Brave-Browser\\Application\\brave.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Brave Browser')
                      : const <String>['/usr/bin/brave-browser']),
            defaultExit: 'SG',
          ),
          (
            id: 'firefox',
            ownerId: 'firefox',
            label: 'Firefox (隔离)',
            badge: 'Fx',
            colVal: 0xFFD97706,
            kind: 'browser',
            exes: const <String>['firefox.exe', 'firefox'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (progFiles.isNotEmpty)
                      '$progFiles\\Mozilla Firefox\\firefox.exe',
                    if (progFiles86.isNotEmpty)
                      '$progFiles86\\Mozilla Firefox\\firefox.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Firefox')
                      : const <String>['/usr/bin/firefox']),
            defaultExit: 'US',
          ),
          (
            id: 'antigravity',
            ownerId: 'google',
            label: 'Antigravity',
            badge: 'AG',
            colVal: 0xFF2563EB,
            kind: 'vendor',
            exes: const <String>[
              'Antigravity.exe',
              'Antigravity',
              'antigravity',
            ],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\Antigravity\\Antigravity.exe',
                    if (progFiles.isNotEmpty)
                      '$progFiles\\Antigravity\\Antigravity.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Antigravity')
                      : const <String>['/usr/bin/antigravity']),
            defaultExit: 'US',
          ),
          (
            id: 'cursor',
            ownerId: 'aiide',
            label: 'Cursor',
            badge: 'Cu',
            colVal: 0xFF4F46E5,
            kind: 'vendor',
            exes: const <String>['Cursor.exe', 'Cursor', 'cursor'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\cursor\\Cursor.exe',
                    if (progFiles.isNotEmpty) '$progFiles\\Cursor\\Cursor.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Cursor')
                      : const <String>['/usr/bin/cursor']),
            defaultExit: 'US',
          ),
          (
            id: 'windsurf',
            ownerId: 'aiide',
            label: 'Windsurf',
            badge: 'Ws',
            colVal: 0xFF0D9488,
            kind: 'vendor',
            exes: const <String>['Windsurf.exe', 'Windsurf', 'windsurf'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\Windsurf\\Windsurf.exe',
                    if (progFiles.isNotEmpty)
                      '$progFiles\\Windsurf\\Windsurf.exe',
                  ])
                : (Platform.isMacOS
                      ? macPaths('Windsurf')
                      : const <String>['/usr/bin/windsurf']),
            defaultExit: 'US',
          ),
          (
            id: 'trae',
            ownerId: 'aiide',
            label: 'Trae',
            badge: 'Tr',
            colVal: 0xFF059669,
            kind: 'vendor',
            exes: const <String>['Trae.exe', 'Trae', 'trae'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\Trae\\Trae.exe',
                  ])
                : (Platform.isMacOS ? macPaths('Trae') : const <String>[]),
            defaultExit: 'US',
          ),
          (
            id: 'chatgpt',
            ownerId: 'openai',
            label: 'ChatGPT',
            badge: 'OA',
            colVal: 0xFF059669,
            kind: 'vendor',
            exes: const <String>[
              'ChatGPT.exe',
              'ChatGPTDesktop.exe',
              'ChatGPT',
            ],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\ChatGPT\\ChatGPT.exe',
                  ])
                : (Platform.isMacOS ? macPaths('ChatGPT') : const <String>[]),
            defaultExit: 'US',
          ),
          (
            id: 'claude',
            ownerId: 'anthropic',
            label: 'Claude Desktop',
            badge: 'Cl',
            colVal: 0xFFD97706,
            kind: 'vendor',
            exes: const <String>['Claude.exe', 'claude.exe', 'Claude'],
            candidates: Platform.isWindows
                ? winPaths(<String>[
                    if (localApp.isNotEmpty)
                      '$localApp\\AnthropicClaude\\claude.exe',
                    if (localApp.isNotEmpty)
                      '$localApp\\Programs\\claude-desktop\\Claude.exe',
                  ])
                : (Platform.isMacOS ? macPaths('Claude') : const <String>[]),
            defaultExit: 'US',
          ),
        ];

    final out = <SplitLaunchTarget>[];
    final seenIds = <String>{};
    final seenPaths = <String>{};

    for (final spec in knownSpecs) {
      final matchedNodes = <OsProcNode>[
        for (final e in spec.exes) ...?(byExe[e.toLowerCase()]),
      ];
      String? resolvedPath;
      for (final n in matchedNodes) {
        if (n.path.trim().isNotEmpty) {
          final root = _normalizeDesktopAppRootPath(n.path);
          if (Platform.isMacOS && root.endsWith('.app')
              ? Directory(root).existsSync()
              : File(root).existsSync()) {
            resolvedPath = root;
            break;
          }
        }
      }
      resolvedPath ??= _firstExistingBinary(spec.candidates);
      if (resolvedPath == null) continue;
      final normResolved = resolvedPath.replaceAll('/', '\\').toLowerCase();
      if (!seenIds.add(spec.id) || !seenPaths.add(normResolved)) continue;
      final pids = <int>{
        for (final n in matchedNodes) n.pid,
        for (final n in byPath[normResolved] ?? const <OsProcNode>[]) n.pid,
      }.toList();
      final brw = spec.kind == 'browser'
          ? browserEnvs.where((b) => b.id == spec.ownerId).firstOrNull
          : null;
      final vnd = spec.kind == 'vendor'
          ? vendors.where((v) => v.id == spec.ownerId).firstOrNull
          : null;
      final exitCode = spec.kind == 'browser'
          ? (brw?.exit ?? spec.defaultExit)
          : (vnd?.defEx ??
                matchVendorProcess(spec.exes.first, resolvedPath)?.defEx ??
                spec.defaultExit);
      final targetEnabled = spec.kind == 'browser'
          ? (brw?.enabled ?? false)
          : (vnd?.enabled ?? true);
      out.add((
        id: spec.id,
        label: spec.label,
        badge: spec.badge,
        colVal: spec.colVal,
        kind: spec.kind,
        ownerId: spec.ownerId,
        enabled: targetEnabled,
        exe: pkg_path.basename(resolvedPath),
        path: resolvedPath,
        exitCode: exitCode,
        isRunning: pids.isNotEmpty,
        pids: pids,
      ));
    }

    for (final w in appRules) {
      if (w.exit == 'DIRECT' || _isUnsafePath(w.dir)) continue;
      final exeName = w.exe.trim();
      if (exeName.isEmpty) continue;
      final matched = byExe[exeName.toLowerCase()] ?? const <OsProcNode>[];
      String? p = matched.where((n) => n.path.isNotEmpty).firstOrNull?.path;
      if (p == null && w.dir.trim().isNotEmpty) {
        final cand = pkg_path.join(w.dir.trim(), exeName);
        if (File(cand).existsSync()) p = cand;
      }
      if (p == null || _isUnsafePath(p)) continue;
      final root = _normalizeDesktopAppRootPath(p);
      final norm = root.replaceAll('/', '\\').toLowerCase();
      if (!seenPaths.add(norm)) continue;
      final pids = <int>[for (final n in matched) n.pid];
      out.add((
        id: w.id,
        label: w.label.isNotEmpty ? w.label : exeName,
        badge: (exeName.length >= 2 ? exeName.substring(0, 2) : exeName)
            .toUpperCase(),
        colVal: 0xFF2563EB,
        kind: 'app',
        ownerId: w.id,
        enabled: true,
        exe: exeName,
        path: root,
        exitCode: w.exit,
        isRunning: pids.isNotEmpty,
        pids: pids,
      ));
    }
    return out;
  }

  static Future<String> isolatedBrowserProfileDir(String browserId) async {
    final safeId = browserId.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final dir = Directory(
      pkg_path.join(await appPath.homeDirPath, 'isolated_browsers', safeId),
    );
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  static Future<({bool ok, String msg})> launchSplitTarget(
    Ref ref,
    SplitLaunchTarget target, {
    bool restartIfRunning = false,
  }) async {
    if (_isUnsafePath(target.path)) {
      return (ok: false, msg: '无效的应用路径');
    }
    final isBundle = Platform.isMacOS && target.path.endsWith('.app');
    final exists = isBundle
        ? Directory(target.path).existsSync()
        : File(target.path).existsSync();
    if (!exists) {
      return (ok: false, msg: '未找到可执行文件：${target.path}');
    }
    if (!isRunning(ref)) {
      await setRunning(ref, true);
    }
    if (restartIfRunning && target.isRunning && target.pids.isNotEmpty) {
      final pidSet = target.pids.where((p) => p > 4).toSet();
      for (final pid in pidSet) {
        Process.killPid(pid);
      }
      for (var step = 0; step < 6 && pidSet.isNotEmpty; step++) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        final alive = await scanOsProcessTree();
        if (!alive.any((n) => pidSet.contains(n.pid))) break;
      }
    }
    final port = effectiveScopedPort(ref);
    String? profileDir;
    if (target.kind == 'browser') {
      profileDir = await isolatedBrowserProfileDir(target.id);
      if (SplitTunnelConfig.isFirefoxLikeApp(target.exe)) {
        await _writeFileAtomically(
          File(pkg_path.join(profileDir, 'user.js')),
          splitTunnel.buildFirefoxIsolatedUserJs(port),
        );
      }
    }
    final args = splitTunnel.buildScopedLaunchArgs(
      exeOrId: target.exe,
      port: port,
      isolatedProfileDir: profileDir,
    );
    final env = <String, String>{
      ...Platform.environment,
      ...splitTunnel.buildScopedProcessEnv(port: port),
    };
    try {
      final execTarget = isBundle
          ? _macAppExecutableOrBundle(target.path)
          : target.path;
      if (Platform.isMacOS && execTarget.endsWith('.app')) {
        await Process.start(
          'open',
          <String>[
            '-na',
            execTarget,
            if (args.isNotEmpty) ...<String>['--args', ...args],
          ],
          mode: ProcessStartMode.detached,
          environment: env,
        );
      } else {
        await Process.start(
          execTarget,
          args,
          mode: ProcessStartMode.detached,
          environment: env,
        );
      }
      final verb = target.kind == 'browser' ? '已打开隔离窗口' : '已按代理隔离启动';
      final msg = '$verb：${target.label} (127.0.0.1:$port · 内网直连)';
      showBannerMsg(msg, kind: 'success');
      return (ok: true, msg: msg);
    } catch (e) {
      final msg = '启动 ${target.label} 失败：$e';
      showBannerMsg(msg, kind: 'error');
      return (ok: false, msg: msg);
    }
  }

  static Future<({bool ok, String msg})> openScopedProxyTerminal(
    Ref ref,
  ) async {
    if (!isRunning(ref)) {
      await setRunning(ref, true);
    }
    final port = effectiveScopedPort(ref);
    final env = <String, String>{
      ...Platform.environment,
      ...splitTunnel.buildScopedProcessEnv(port: port),
    };
    try {
      if (Platform.isWindows) {
        final promptCmd = splitTunnel.buildPowerShellPromptCommand(port: port);
        await Process.start(
          'cmd.exe',
          <String>[
            '/c',
            'start',
            'BlueClash AI Proxy Terminal',
            'powershell.exe',
            '-NoExit',
            '-Command',
            promptCmd,
          ],
          mode: ProcessStartMode.detached,
          environment: env,
        );
      } else if (Platform.isMacOS) {
        final cmd =
            '${splitTunnel.buildCliEnvCommand(port: port, isWindows: false)}; clear; echo "BlueClash AI 隔离终端已就绪 -> 127.0.0.1:$port"';
        await Process.start(
          'osascript',
          <String>[
            '-e',
            'tell application "Terminal" to do script "${cmd.replaceAll('"', '\\"')}"',
            '-e',
            'tell application "Terminal" to activate',
          ],
          mode: ProcessStartMode.detached,
          environment: env,
        );
      } else {
        return (ok: false, msg: '已注入 127.0.0.1:$port 代理环境变量');
      }
      final msg = '已打开 AI 隔离终端 (127.0.0.1:$port · 内网自动直连)';
      showBannerMsg(msg, kind: 'success');
      return (ok: true, msg: msg);
    } catch (e) {
      final msg = '打开终端失败：$e';
      showBannerMsg(msg, kind: 'error');
      return (ok: false, msg: msg);
    }
  }

  static Future<bool> exportSplitLauncherShortcut(
    Ref ref,
    SplitLaunchTarget target,
  ) async {
    final port = effectiveScopedPort(ref);
    String? profileDir;
    if (target.kind == 'browser') {
      profileDir = await isolatedBrowserProfileDir(target.id);
      if (SplitTunnelConfig.isFirefoxLikeApp(target.exe)) {
        await _writeFileAtomically(
          File(pkg_path.join(profileDir, 'user.js')),
          splitTunnel.buildFirefoxIsolatedUserJs(port),
        );
      }
    }
    final script = splitTunnel.buildIsolatedLauncherScript(
      isWindows: Platform.isWindows,
      isMacOS: Platform.isMacOS,
      label: target.label,
      exePath: target.path,
      port: port,
      isolatedProfileDir: profileDir,
      wakeUri:
          'blueclash://install-config?url=${Uri.encodeComponent('https://bc.wakeup/start?mode=direct_start')}',
    );
    if (script.isEmpty) return false;
    final cleanLabel = target.label.replaceAll(
      RegExp('[^\\u4e00-\\u9fffA-Za-z0-9_-]'),
      '',
    );
    final ext = Platform.isWindows
        ? 'cmd'
        : (Platform.isMacOS ? 'command' : 'sh');
    final uri = await picker.saveFile(
      'BlueClash-隔离-${cleanLabel.isEmpty ? 'App' : cleanLabel}.$ext',
      Uint8List.fromList(utf8.encode(script)),
    );
    if (uri != null) {
      showBannerMsg('已导出桌面专属代理启动脚本（双击即可仅对该软件生效）', kind: 'success');
      return true;
    }
    return false;
  }

  static Future<({bool ok, String msg, SplitLaunchTarget? target})>
  pickAndRegisterSplitApp(Ref ref, {String exitCode = 'US'}) async {
    try {
      final picked = await FilePicker.pickFile(
        type: Platform.isWindows ? FileType.custom : FileType.any,
        allowedExtensions: Platform.isWindows
            ? const <String>['exe', 'cmd', 'bat']
            : null,
      );
      final rawPath = picked?.path?.trim() ?? '';
      if (rawPath.isEmpty) return (ok: false, msg: '', target: null);
      final p = _normalizeDesktopAppRootPath(rawPath);
      if (_isUnsafePath(p)) {
        return (ok: false, msg: '不支持的路径：$p', target: null);
      }
      final exe = pkg_path.basename(p);
      final label = pkg_path.basenameWithoutExtension(p);
      final dir = safeDir(p);
      final id = 'exe:${exe.toLowerCase()}';
      final next = <AppRuleEntry>[
        (id: id, label: label, exe: exe, dir: dir, pkg: '', exit: exitCode),
        for (final w in appRules)
          if (w.id != id && w.exe.toLowerCase() != exe.toLowerCase()) w,
      ];
      await saveAppRules(ref, next);
      final target = (
        id: id,
        label: label,
        badge: (label.length >= 2 ? label.substring(0, 2) : label)
            .toUpperCase(),
        colVal: 0xFF2563EB,
        kind: 'app',
        ownerId: id,
        enabled: true,
        exe: exe,
        path: p,
        exitCode: exitCode,
        isRunning: false,
        pids: const <int>[],
      );
      return (
        ok: true,
        msg: '已添加 $label → ${regLblOf(exitCode)}',
        target: target,
      );
    } catch (e) {
      return (ok: false, msg: '选择应用失败：$e', target: null);
    }
  }

  static const int maxQrBackupDecompressedBytes = 2 * 1024 * 1024;
  static final Map<String, List<List<bool>>> _qrMatrixCache =
      <String, List<List<bool>>>{};
  static int _qrSliceExpectedTot = 0;

  static const Set<String> _allowedBackupStateKeys = <String>{
    'simpleTakeover',
    'fbDir',
    'fbMode',
    'splitTunnel',
    'v129DefaultsApplied',
    'firstSubWizardDone',
    'wakeupEnabled',
    'wakeupActionMode',
    'wakeupAutoStop',
    'wakeupApps',
    'autoFo',
    'lkReg',
    'autoHeal',
    'autoCompanion',
    'ipOpen',
    'limitMs',
    'regCode',
    'stkNs',
    'drawers',
    'expV',
    'expA',
    'appRules',
    'companions',
    'browserEnvs',
    'customBrowsers',
    'vendors',
    'countryExtraRoutes',
    'countryRouteMode',
    'countrySubPref',
    'blacklistMasterEnabled',
    'blacklistResetEpoch',
    'blacklistRules',
    'mergeAllSubs',
    'disabledSubIds',
    'knownSubs',
    'autoWhoamiDaily',
    'uiSkin',
    'uiAmbient',
  };

  static List<int> decodeGzipBounded(
    List<int> compressed, {
    int maxBytes = maxQrBackupDecompressedBytes,
  }) {
    final out = BytesBuilder(copy: false);
    final sink = gzip.decoder.startChunkedConversion(
      _BoundedByteSink(out, maxBytes),
    );
    sink.add(compressed);
    sink.close();
    return out.takeBytes();
  }

  static bool isSafeSubscriptionImportUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme.toLowerCase() != 'https') return false;
    final host = uri.host.trim().toLowerCase();
    if (host.isEmpty || host == 'localhost' || host.endsWith('.local')) {
      return false;
    }
    final ip = InternetAddress.tryParse(host);
    if (ip != null) {
      if (ip.isLoopback || ip.isLinkLocal || ip.isMulticast) return false;
      final b = ip.rawAddress;
      if (b.length == 4) {
        if (b[0] == 10 ||
            b[0] == 127 ||
            (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
            (b[0] == 192 && b[1] == 168) ||
            (b[0] == 169 && b[1] == 254)) {
          return false;
        }
      }
    }
    return true;
  }

  static String portableSubKey({required String url, required String label}) {
    final u = url.trim();
    if (u.isNotEmpty) return 'u:$u';
    final l = label.trim();
    if (l.isNotEmpty) return 'l:$l';
    return '';
  }

  static Map<String, dynamic> buildBackupSubRefs({
    required List<({int id, String url, String label})> subs,
    required List<(int, String)> fallbackKnown,
    required int? primaryId,
    required Iterable<int> disabledIds,
    required Map<String, int> countryPref,
  }) {
    final idToKey = <int, String>{};
    for (final (id, lbl) in fallbackKnown) {
      final k = portableSubKey(url: '', label: lbl);
      if (k.isNotEmpty) idToKey[id] = k;
    }
    for (final s in subs) {
      final k = portableSubKey(url: s.url, label: s.label);
      if (k.isNotEmpty) idToKey[s.id] = k;
    }
    final pKey = primaryId != null ? (idToKey[primaryId] ?? '') : '';
    return <String, dynamic>{
      if (pKey.isNotEmpty) 'p': pKey,
      'd': <String>[
        for (final id in disabledIds)
          if ((idToKey[id] ?? '').isNotEmpty) idToKey[id]!,
      ],
      'c': <String, String>{
        for (final e in countryPref.entries)
          if ((idToKey[e.value] ?? '').isNotEmpty) e.key: idToKey[e.value]!,
      },
    };
  }

  static ({int? primaryId, Set<int> disabledIds, Map<String, int> countryPref})
  remapBackupSubRefs({
    required Map<dynamic, dynamic> subRefs,
    required List<({int id, String url, String label})> localSubs,
  }) {
    int? resolve(Object? rawKey) {
      final key = '${rawKey ?? ''}'.trim();
      if (key.startsWith('u:')) {
        final target = key.substring(2).trim();
        if (target.isEmpty) return null;
        return localSubs.where((s) => s.url.trim() == target).firstOrNull?.id;
      }
      if (key.startsWith('l:')) {
        final target = key.substring(2).trim();
        if (target.isEmpty) return null;
        return (localSubs
                    .where(
                      (s) => s.url.trim().isEmpty && s.label.trim() == target,
                    )
                    .firstOrNull ??
                localSubs.where((s) => s.label.trim() == target).firstOrNull)
            ?.id;
      }
      return null;
    }

    final primary = resolve(subRefs['p']);
    final disabled = <int>{};
    if (subRefs['d'] is List) {
      for (final item in subRefs['d'] as List) {
        final id = resolve(item);
        if (id != null) disabled.add(id);
      }
    }
    final pref = <String, int>{};
    if (subRefs['c'] is Map) {
      for (final e in (subRefs['c'] as Map).entries) {
        final rc = '${e.key}'.trim().toUpperCase();
        final id = resolve(e.value);
        if (rc.isNotEmpty && id != null) pref[rc] = id;
      }
    }
    return (primaryId: primary, disabledIds: disabled, countryPref: pref);
  }

  static Future<({String slimPayload, List<String> slices})>
  buildQrBackupBundle(Ref ref, {bool includeSecrets = false}) async {
    await savePrefs();
    final profs = ref.read(profilesProvider);
    final ntf = ref.read(profilesProvider.notifier);
    final subDescs = <({int id, String url, String label})>[];
    final subsJson = <Map<String, dynamic>>[
      for (final raw in profs)
        () {
          final p = ntf.labeled(raw);
          subDescs.add((id: p.id, url: p.url, label: p.realLabel));
          return <String, dynamic>{
            'l': p.realLabel,
            'u': p.url,
            't': p.type.name,
            if (includeSecrets && p.ageSecretKey.isNotEmpty)
              'k': p.ageSecretKey,
            'a': p.autoUpdate ? 1 : 0,
            'm': p.autoUpdateDuration.inMinutes,
          };
        }(),
    ];
    final subRefs = buildBackupSubRefs(
      subs: subDescs,
      fallbackKnown: knownSubs,
      primaryId: ref.read(currentProfileIdProvider),
      disabledIds: disabledSubIds,
      countryPref: countrySubPref,
    );
    final stateFile = await _stateFile();
    Map<String, dynamic> stMap = <String, dynamic>{};
    if (await stateFile.exists()) {
      try {
        final d = jsonDecode(await stateFile.readAsString());
        if (d is Map) stMap = Map<String, dynamic>.from(d);
      } catch (_) {}
    }
    final slimState = Map<String, dynamic>.from(stMap)
      ..remove('ipGeoCache')
      ..remove('nodeExitCache')
      ..remove('whoamiFpCache')
      ..remove('companions');
    final slimDoc = <String, dynamic>{
      'v': 129,
      'subs': subsJson,
      'subRefs': subRefs,
      'st': slimState,
    };
    final slimGz = gzip.encode(utf8.encode(jsonEncode(slimDoc)));
    final slimPayload = 'https://bc.qr/r#${base64UrlEncode(slimGz)}';

    final fullState = Map<String, dynamic>.from(stMap)
      ..remove('ipGeoCache')
      ..remove('nodeExitCache')
      ..remove('whoamiFpCache');
    final fullDoc = <String, dynamic>{
      'v': 129,
      'subs': subsJson,
      'subRefs': subRefs,
      'st': fullState,
    };
    final fullB64 = base64UrlEncode(
      gzip.encode(utf8.encode(jsonEncode(fullDoc))),
    );
    const chunkSz = 420;
    final rawChunks = <String>[];
    if (fullB64.length <= chunkSz && fullB64.length > 160) {
      final mid = fullB64.length ~/ 2;
      rawChunks.add(fullB64.substring(0, mid));
      rawChunks.add(fullB64.substring(mid));
    } else {
      for (var i = 0; i < fullB64.length; i += chunkSz) {
        final end = (i + chunkSz < fullB64.length)
            ? i + chunkSz
            : fullB64.length;
        rawChunks.add(fullB64.substring(i, end));
      }
    }
    if (rawChunks.isEmpty) rawChunks.add(fullB64);
    final tot = rawChunks.length;
    final slices = <String>[
      for (var i = 0; i < tot; i++)
        'https://bc.qr/s/${i + 1}-$tot#${rawChunks[i]}',
    ];
    return (slimPayload: slimPayload, slices: slices);
  }

  static bool qrFits(String data) => _BcQr.fits(data);

  static List<List<bool>> encodeQrMatrix(String data) {
    final cached = _qrMatrixCache[data];
    if (cached != null) return cached;
    final matrix = _BcQr.encode(data);
    if (_qrMatrixCache.length >= 8) {
      _qrMatrixCache.remove(_qrMatrixCache.keys.first);
    }
    _qrMatrixCache[data] = matrix;
    return matrix;
  }

  static Future<bool> saveQrPngFile(String qrData, String fullPayload) async {
    try {
      final png = _BcQr.toPng(qrData, embedFullPayload: fullPayload);
      final d = DateTime.now();
      final ts =
          '${d.year}${d.month.toString().padLeft(2, "0")}${d.day.toString().padLeft(2, "0")}-${d.hour.toString().padLeft(2, "0")}${d.minute.toString().padLeft(2, "0")}';
      final uri = await picker.saveFile('BlueClash-QR-$ts.png', png);
      if (uri != null) {
        showBannerMsg('备份二维码已保存', kind: 'success');
        return true;
      }
    } catch (e) {
      showBannerMsg('保存失败：$e', kind: 'error');
    }
    return false;
  }

  static Future<String?> scanQrRawFromCameraOrFile(
    BuildContext c, {
    required bool fromCamera,
  }) async {
    if (fromCamera && (Platform.isAndroid || Platform.isIOS)) {
      return BaseNavigator.push<String>(c, const ScanPage());
    }
    final pf = await picker.pickerFile();
    if (pf == null) return null;
    final bytes = await pf.readBytes();
    final embedded = _BcQr.extractPngText(bytes);
    if (embedded != null && embedded.trim().isNotEmpty) {
      return embedded.trim();
    }
    final pth = pf.path;
    if (pth != null && pth.isNotEmpty) {
      try {
        final cap = await MobileScannerPlatform.instance.analyzeImage(
          pth,
          formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
        );
        for (final bc in cap?.barcodes ?? const <Barcode>[]) {
          final rv = bc.rawValue?.trim() ?? '';
          if (rv.isNotEmpty) return rv;
        }
      } catch (_) {}
    }
    return null;
  }

  static ({
    bool complete,
    int gotSlices,
    int totalSlices,
    QrDecodedSummary? summary,
    String error,
  })
  parseQrBackupChunk(String rawInput, Map<int, String> sliceBuf) {
    final s = rawInput.trim();
    if (s.isEmpty) {
      return (
        complete: false,
        gotSlices: sliceBuf.length,
        totalSlices: 0,
        summary: null,
        error: '未识别到有效备份码',
      );
    }
    String b64 = '';
    if (s.startsWith('https://bc.qr/r#')) {
      b64 = s.substring('https://bc.qr/r#'.length).trim();
    } else if (s.startsWith('https://bc.qr/s/')) {
      final rest = s.substring('https://bc.qr/s/'.length);
      final hIdx = rest.indexOf('#');
      if (hIdx <= 0) {
        return (
          complete: false,
          gotSlices: sliceBuf.length,
          totalSlices: 0,
          summary: null,
          error: '分片格式无效',
        );
      }
      final head = rest.substring(0, hIdx).split('-');
      final idx = head.isNotEmpty ? (int.tryParse(head.first) ?? 0) : 0;
      final tot = head.length > 1 ? (int.tryParse(head[1]) ?? 0) : 0;
      if (idx <= 0 || tot <= 0 || tot > 64 || idx > tot) {
        return (
          complete: false,
          gotSlices: sliceBuf.length,
          totalSlices: 0,
          summary: null,
          error: '分片序号无效',
        );
      }
      if (sliceBuf.isNotEmpty && _qrSliceExpectedTot != tot) {
        sliceBuf.clear();
      }
      _qrSliceExpectedTot = tot;
      sliceBuf[idx] = rest.substring(hIdx + 1).trim();
      if (sliceBuf.length < tot) {
        return (
          complete: false,
          gotSlices: sliceBuf.length,
          totalSlices: tot,
          summary: null,
          error: '',
        );
      }
      final sb = StringBuffer();
      for (var i = 1; i <= tot; i++) {
        sb.write(sliceBuf[i] ?? '');
      }
      b64 = sb.toString();
      sliceBuf.clear();
      _qrSliceExpectedTot = 0;
    } else {
      return (
        complete: false,
        gotSlices: sliceBuf.length,
        totalSlices: 0,
        summary: null,
        error: '非 BlueClash 备份二维码',
      );
    }
    try {
      final norm = base64Url.normalize(b64);
      final decompressed = decodeGzipBounded(base64Url.decode(norm));
      final jsonStr = utf8.decode(decompressed, allowMalformed: true);
      final doc = jsonDecode(jsonStr);
      if (doc is! Map || doc['st'] is! Map) {
        return (
          complete: false,
          gotSlices: 0,
          totalSlices: 0,
          summary: null,
          error: '配置内容损坏',
        );
      }
      final subsCnt = (doc['subs'] is List) ? (doc['subs'] as List).length : 0;
      final st = doc['st'] as Map;
      final blCnt = (st['blacklistRules'] is List)
          ? (st['blacklistRules'] as List).length
          : 0;
      final wkCnt = (st['wakeupApps'] is List)
          ? (st['wakeupApps'] as List).length
          : 0;
      return (
        complete: true,
        gotSlices: 1,
        totalSlices: 1,
        summary: (rawJson: jsonStr, subs: subsCnt, bl: blCnt, wake: wkCnt),
        error: '',
      );
    } catch (e) {
      return (
        complete: false,
        gotSlices: 0,
        totalSlices: 0,
        summary: null,
        error: '解码失败：$e',
      );
    }
  }

  static Future<({bool ok, String msg})> applyDecodedQrBackup(
    Ref ref,
    String rawJson,
  ) async {
    try {
      final doc = jsonDecode(rawJson);
      if (doc is! Map || doc['st'] is! Map) {
        return (ok: false, msg: '无效的配置数据');
      }
      final rawSt = doc['st'] as Map;
      final stMap = <String, dynamic>{
        for (final entry in rawSt.entries)
          if (_allowedBackupStateKeys.contains('${entry.key}'))
            '${entry.key}': entry.value,
      };
      if (stMap['wakeupApps'] is List) {
        stMap['wakeupApps'] = <Map<String, dynamic>>[
          for (final item in stMap['wakeupApps'] as List)
            if (item is Map && !_isUnsafePath('${item['path'] ?? ''}'))
              Map<String, dynamic>.from(item),
        ];
      }
      final rawSubRefs = doc['subRefs'];
      if (rawSubRefs is Map) {
        stMap
          ..remove('disabledSubIds')
          ..remove('countrySubPref')
          ..remove('knownSubs');
      }
      stMap['v129DefaultsApplied'] = true;
      stMap['firstSubWizardDone'] = true;
      final f = await _stateFile();
      await _writeFileAtomically(f, jsonEncode(stMap));
      _loadCompleter = null;
      _lastDiskSig = '';
      await ensureLoaded();
      syncSplitTunnelToProviders(
        ref,
        onEnableTransition: splitTunnel.enabled,
        onDisableTransition: !splitTunnel.enabled,
        allowRunningAndroidUpdate: true,
      );
      await syncBlacklistKernelFile();
      if (doc['subs'] is List) {
        final existingUrls = <String>{
          for (final p in ref.read(profilesProvider))
            if (p.url.trim().isNotEmpty) p.url.trim(),
        };
        for (final item in doc['subs'] as List) {
          if (item is Map) {
            final u = '${item['u'] ?? ''}'.trim();
            final l = '${item['l'] ?? ''}'.trim();
            final k = '${item['k'] ?? ''}'.trim();
            if (isSafeSubscriptionImportUrl(u) && !existingUrls.contains(u)) {
              existingUrls.add(u);
              await importSubFromUrl(ref, url: u, label: l, ageKey: k);
            }
          }
        }
      }
      if (rawSubRefs is Map) {
        final profs = ref.read(profilesProvider);
        final ntf = ref.read(profilesProvider.notifier);
        final localSubs = <({int id, String url, String label})>[
          for (final raw in profs)
            () {
              final p = ntf.labeled(raw);
              return (id: p.id, url: p.url, label: p.realLabel);
            }(),
        ];
        final mapped = remapBackupSubRefs(
          subRefs: rawSubRefs,
          localSubs: localSubs,
        );
        disabledSubIds = mapped.disabledIds;
        if (mergeAllSubs &&
            localSubs.isNotEmpty &&
            localSubs.every((s) => disabledSubIds.contains(s.id))) {
          disabledSubIds.remove(mapped.primaryId ?? localSubs.first.id);
        }
        countrySubPref = mapped.countryPref;
        knownSubs = <(int, String)>[
          for (final s in localSubs)
            (s.id, s.label.trim().isNotEmpty ? s.label.trim() : '订阅 #${s.id}'),
        ];
        if (mapped.primaryId != null) {
          ref.read(currentProfileIdProvider.notifier).value = mapped.primaryId;
        }
        await savePrefs();
      }
      await refreshAllSubDiskStats(ref, force: true);
      await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);
      await requestApplyProfile(ref);
      const m = '二维码配置恢复完成';
      showBannerMsg(m, kind: 'success');
      return (ok: true, msg: m);
    } catch (e) {
      return (ok: false, msg: '恢复失败：$e');
    }
  }

  static const int maxCustomBgBytes = 20 * 1024 * 1024;

  static String? detectImageExtension(Uint8List bytes) {
    if (bytes.length < 12) return null;
    if (bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'png';
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8 && bytes[2] == 0xFF) {
      return 'jpg';
    }
    if (bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'webp';
    }
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) {
      return 'gif';
    }
    if (bytes[0] == 0x42 && bytes[1] == 0x4D) {
      return 'bmp';
    }
    return null;
  }

  static Future<void> _cleanupManagedCustomBgs(
    Directory dir, {
    String? keepPath,
  }) async {
    if (!dir.existsSync()) return;
    await for (final ent in dir.list()) {
      if (ent is! File) continue;
      final name = pkg_path.basename(ent.path);
      if (!name.startsWith('custom_bg_')) continue;
      if (keepPath != null && ent.path == keepPath) continue;
      try {
        await FileImage(ent).evict();
      } catch (_) {}
      try {
        await ent.delete();
      } catch (_) {}
    }
  }

  static Future<({bool ok, String msg})> installCustomBgBytes(
    Uint8List bytes, {
    Directory? homeOverride,
  }) async {
    if (bytes.isEmpty) return (ok: false, msg: '图片内容为空');
    if (bytes.length > maxCustomBgBytes) {
      return (ok: false, msg: '图片体积超过 20 MB 限制');
    }
    final ext = detectImageExtension(bytes);
    if (ext == null) {
      return (ok: false, msg: '仅支持 PNG / JPG / WebP / GIF / BMP 图片');
    }
    final dir = homeOverride ?? Directory(await appPath.homeDirPath);
    if (!dir.existsSync()) await dir.create(recursive: true);
    final ts = DateTime.now().millisecondsSinceEpoch;
    final dest = File(pkg_path.join(dir.path, 'custom_bg_$ts.$ext'));
    final tmp = File('${dest.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(dest.path);
    await _cleanupManagedCustomBgs(dir, keepPath: dest.path);
    BlueSkinController.instance.setCustomBg(dest.path);
    if (homeOverride == null) {
      await savePrefs();
    }
    return (ok: true, msg: '自定义背景图已应用');
  }

  static Future<({bool ok, String msg})> pickAndInstallCustomBg() async {
    try {
      Uint8List? bytes;
      if (Platform.isAndroid || Platform.isIOS) {
        final xFile = await ImagePicker().pickImage(
          source: ImageSource.gallery,
        );
        if (xFile == null) return (ok: false, msg: '');
        bytes = await xFile.readAsBytes();
      } else {
        final picked = await FilePicker.pickFile(type: FileType.image);
        if (picked == null) return (ok: false, msg: '');
        bytes = await picked.readAsBytes();
      }
      if (bytes.isEmpty) return (ok: false, msg: '无法读取所选图片');
      return await installCustomBgBytes(bytes);
    } catch (e) {
      return (ok: false, msg: '导入背景图失败：$e');
    }
  }

  static Future<void> clearCustomBg({Directory? homeOverride}) async {
    final prev = BlueSkinController.instance.customBgPath;
    if (prev != null && prev.isNotEmpty) {
      try {
        await FileImage(File(prev)).evict();
      } catch (_) {}
    }
    BlueSkinController.instance.clearCustomBg();
    final dir = homeOverride ?? Directory(await appPath.homeDirPath);
    await _cleanupManagedCustomBgs(dir);
    if (homeOverride == null) {
      await savePrefs();
    }
  }
}

class _BoundedByteSink implements Sink<List<int>> {
  _BoundedByteSink(this._builder, this._maxBytes);

  final BytesBuilder _builder;
  final int _maxBytes;

  @override
  void add(List<int> data) {
    if (_builder.length + data.length > _maxBytes) {
      throw FormatException(
        'Backup payload exceeds maximum allowed size ($_maxBytes bytes)',
      );
    }
    _builder.add(data);
  }

  @override
  void close() {}
}
