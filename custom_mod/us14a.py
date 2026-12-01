import hashlib
FB14 = [
(
'// v128_pure_core_bridge\n',
'=',
"// v128_pure_core_bridge\n// v129_qr_wake_defaults\nimport 'package:fl_clash/common/window@!dart';import 'package:fl_clash/plugins/app@!dart';import 'package:mobile_sc"
"anner/mobile_scanner@!dart';\n"
),
(
'// v127_win_zero_stall_bridge\nclass FlClashBridge {',
'=',
'typedef WakeupAppItem = ({String id,String label,String exe,String path,String pkg,bool isMobile,});\ntypedef QrDecodedSummary = ({String rawJson, int subs, int bl, i'
'nt wake});class _BcQr {\nstatic const List<(int, int, int, int, int)> _vL = <(int, int, int, int, int)>[(7, 1, 19, 0, 0),(10, 1, 34, 0, 0),(15, 1, 55, 0, 0),(20, 1, 8'
'0, 0, 0),\n(26, 1, 108, 0, 0),(18, 2, 68, 0, 0),(20, 2, 78, 0, 0),(24, 2, 97, 0, 0),(30, 2, 116, 0, 0),(18, 2, 68, 2, 69),(20, 4, 81, 0, 0),(24, 2, 92, 2, 93),\n(26, 4'
', 107, 0, 0),(30, 3, 115, 1, 116),(22, 5, 87, 1, 88),(24, 5, 98, 1, 99),(28, 1, 107, 5, 108),(30, 5, 120, 1, 121),(28, 3, 113, 4, 114),\n(28, 3, 107, 5, 108),(28, 4, '
'116, 4, 117),(28, 2, 111, 7, 112),(30, 4, 121, 5, 122),(30, 6, 117, 4, 118),(26, 8, 106, 4, 107),(28, 10, 114, 2, 115),];\nstatic const List<List<int>> _aln = <List<i'
'nt>>[<int>[],<int>[6, 18],<int>[6, 22],<int>[6, 26],<int>[6, 30],<int>[6, 34],<int>[6, 22, 38],<int>[6, 24, 42],\n<int>[6, 26, 46],<int>[6, 28, 50],<int>[6, 30, 54],<'
'int>[6, 32, 58],<int>[6, 34, 62],<int>[6, 26, 46, 66],<int>[6, 26, 48, 70],<int>[6, 26, 50, 74],\n<int>[6, 30, 54, 78],<int>[6, 30, 56, 82],<int>[6, 30, 58, 86],<int>'
'[6, 34, 62, 90],<int>[6, 28, 50, 72, 94],<int>[6, 26, 50, 74, 98],<int>[6, 30, 54, 78, 102],\n<int>[6, 28, 54, 80, 106],<int>[6, 32, 58, 84, 110],<int>[6, 30, 58, 86,'
' 114],];static Uint8List? _gfExp, _gfLog;static Uint32List? _crcTbl;\nstatic void _init() {if (_gfExp != null) return;final exp = Uint8List(512), log = Uint8List(256)'
';var x = 1;for (var i = 0; i < 255; i++) {exp[i] = x;log[x] = i;\nx <<= 1;if ((x & 0x100) != 0) x ^= 0x11D;} for (var i = 255; i < 512; i++) {exp[i] = exp[i - 255];} '
'_gfExp = exp;_gfLog = log;final ct = Uint32List(256);\nfor (var n = 0; n < 256; n++) {var c = n;for (var k = 0; k < 8; k++) {c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1'
')) : (c >>> 1);} ct[n] = c;} _crcTbl = ct;}\nstatic int _mul(int a, int b) => (a == 0 || b == 0) ? 0 : _gfExp![_gfLog![a] + _gfLog![b]];static Uint8List _rs(Uint8List'
' data, int ecLen) {var gen = <int>[1];\nfor (var i = 0; i < ecLen; i++) {final nxt = List<int>@!filled(gen@!length + 1, 0);final root = _gfExp![i];for (var j = 0; j <'
' gen@!length; j++) {nxt[j] ^= gen[j];\nnxt[j + 1] ^= _mul(gen[j], root);} gen = nxt;} final rem = Uint8List(ecLen);for (final b in data) {final f = b ^ rem[0];for (va'
'r i = 0; i < ecLen - 1; i++) {\nrem[i] = rem[i + 1];} rem[ecLen - 1] = 0;if (f != 0) {for (var i = 0; i < ecLen; i++) {rem[i] ^= _mul(gen[i + 1], f);}}} return rem;}\n'
'static List<List<bool>> encode(String text) {_init();final raw = utf8@!encode(text);var ver = 1;while (ver <= _vL@!length) {final sp = _vL[ver - 1];\nfinal capCw = sp'
'@!$2 * sp@!$3 + sp@!$4 * sp@!$5;final hdrBits = 4 + (ver <= 9 ? 8 : 16);if (hdrBits + raw@!length * 8 <= capCw * 8) break;ver++;}\nif (ver > _vL@!length) ver = _vL@!l'
'ength;final sp = _vL[ver - 1];final ecLen = sp@!$1, g1B = sp@!$2, g1Cw = sp@!$3, g2B = sp@!$4, g2Cw = sp@!$5;\nfinal totalDataCw = g1B * g1Cw + g2B * g2Cw;final bits '
'= <int>[];void push(int val, int len) {for (var i = len - 1; i >= 0; i--) {bits@!add((val >> i) & 1);}}\nfinal clipped = raw@!length * 8 + 4 + (ver <= 9 ? 8 : 16) > t'
'otalDataCw * 8 ? raw@!sublist(0, totalDataCw - 3): raw;push(4, 4);\npush(clipped@!length, ver <= 9 ? 8 : 16);for (final b in clipped) {push(b, 8);} final remBits = to'
'talDataCw * 8 - bits@!length;\nfor (var i = 0; i < (remBits < 4 ? remBits : 4); i++) {bits@!add(0);} while ((bits@!length & 7) != 0) {bits@!add(0);} final dataCw = Ui'
'nt8List(totalDataCw);\nfinal byteCnt = bits@!length >> 3;for (var i = 0; i < byteCnt; i++) {var v = 0;for (var j = 0; j < 8; j++) {v = (v << 1) | bits[(i << 3) + j];}'
' dataCw[i] = v;}\nfor (var i = byteCnt; i < totalDataCw; i++) {dataCw[i] = ((i - byteCnt) & 1) == 0 ? 0xEC : 0x11;} final dBlocks = <Uint8List>[], eBlocks = <Uint8Lis'
't>[];\nvar off = 0;for (var i = 0; i < g1B + g2B; i++) {final len = i < g1B ? g1Cw : g2Cw;final blk = dataCw@!sublist(off, off + len);off += len;dBlocks@!add(blk);\neB'
'locks@!add(_rs(blk, ecLen));} final codewords = <int>[];final maxDCw = g2B > 0 ? g2Cw : g1Cw;for (var c = 0; c < maxDCw; c++) {for (final blk in dBlocks) {\nif (c < b'
'lk@!length) codewords@!add(blk[c]);}} for (var c = 0; c < ecLen; c++) {for (final eb in eBlocks) {codewords@!add(eb[c]);}} final sz = ver * 4 + 17;\nfinal mod = List<'
'List<bool>>@!generate(sz, (_) => List<bool>@!filled(sz, false));final isFn = List<List<bool>>@!generate(sz, (_) => List<bool>@!filled(sz, false));\nvoid setFn(int r, '
'int c, bool dark) {if (r >= 0 && r < sz && c >= 0 && c < sz) {mod[r][c] = dark;isFn[r][c] = true;}} void drawFinder(int r0, int c0) {\nfor (var dy = -1; dy <= 7; dy++'
') {for (var dx = -1; dx <= 7; dx++) {final dark = dy >= 0 && dy <= 6 && dx >= 0 && dx <= 6 && (dy == 0 || dy == 6 || dx == 0 ||\ndx == 6 || (dy >= 2 && dy <= 4 && dx '
'>= 2 && dx <= 4));setFn(r0 + dy, c0 + dx, dark);}}} drawFinder(0, 0);drawFinder(0, sz - 7);drawFinder(sz - 7, 0);\nfor (var i = 8; i < sz - 8; i++) {setFn(6, i, (i & '
'1) == 0);setFn(i, 6, (i & 1) == 0);} final ac = _aln[ver - 1];for (var i = 0; i < ac@!length; i++) {\nfor (var j = 0; j < ac@!length; j++) {if ((i == 0 && j == 0) || '
'(i == 0 && j == ac@!length - 1) || (i == ac@!length - 1 && j == 0)) {continue;}\nfinal cr = ac[i], cc = ac[j];for (var dy = -2; dy <= 2; dy++) {for (var dx = -2; dx <'
'= 2; dx++) {final d = dy@!abs() > dx@!abs() ? dy@!abs() : dx@!abs();\nsetFn(cr + dy, cc + dx, d != 1);}}}} for (var i = 0; i <= 8; i++) {if (i != 6) {if (!isFn[8][i])'
' setFn(8, i, false);if (!isFn[i][8]) setFn(i, 8, false);}}\nfor (var i = 0; i < 8; i++) {setFn(8, sz - 1 - i, false);setFn(sz - 1 - i, 8, false);} setFn(sz - 8, 8, tr'
'ue);if (ver >= 7) {var rem = ver;\nfor (var i = 0; i < 12; i++) {rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25);} final vBits = (ver << 12) | rem;for (var i = 0; i <'
' 18; i++) {\nfinal dark = ((vBits >> i) & 1) != 0;final a = sz - 11 + (i % 3), b = i ~/ 3;setFn(a, b, dark);setFn(b, a, dark);}} var bitIdx = 0;\nfinal totalBits = cod'
'ewords@!length * 8;var upward = true;for (var right = sz - 1; right >= 1; right -= 2) {if (right == 6) right = 5;\nfor (var v = 0; v < sz; v++) {final r = upward ? (s'
'z - 1 - v) : v;for (var j = 0; j < 2; j++) {final c = right - j;if (!isFn[r][c]) {var dark = false;\nif (bitIdx < totalBits) {dark = ((codewords[bitIdx >> 3] >> (7 - '
'(bitIdx & 7))) & 1) != 0;bitIdx++;} mod[r][c] = dark;}}} upward = !upward;}\nvoid writeFmt(List<List<bool>> m, int mask) {final data = (1 << 3) | mask;var rem = data;'
'for (var i = 0; i < 10; i++) {\nrem = (rem << 1) ^ (((rem >> 9) & 1) * 0x537);} final bits15 = ((data << 10) | rem) ^ 0x5412;bool b(int idx) => ((bits15 >> idx) & 1) '
'!= 0;\nfor (var i = 0; i <= 5; i++) {m[8][i] = b(14 - i);} m[8][7] = b(8);m[8][8] = b(7);m[7][8] = b(6);for (var i = 0; i <= 5; i++) {m[5 - i][8] = b(5 - i);}\nfor (va'
'r i = 0; i < 7; i++) {m[sz - 1 - i][8] = b(14 - i);} for (var i = 0; i < 8; i++) {m[8][sz - 8 + i] = b(7 - i);} m[sz - 8][8] = true;}\nbool maskBit(int mask, int r, i'
'nt c) => switch (mask) {0 => ((r + c) & 1) == 0,1 => (r & 1) == 0,2 => c % 3 == 0,3 => (r + c) % 3 == 0,\n4 => (((r ~/ 2) + (c ~/ 3)) & 1) == 0,5 => ((r * c) & 1) + '
'((r * c) % 3) == 0,6 => ((((r * c) & 1) + ((r * c) % 3)) & 1) == 0,\n_ => ((((r + c) & 1) + ((r * c) % 3)) & 1) == 0,};int penalty(List<List<bool>> m) {var p = 0, dar'
'kCnt = 0;for (var r = 0; r < sz; r++) {var runR = 1, runC = 1;\nfor (var c = 0; c < sz; c++) {if (m[r][c]) darkCnt++;if (c > 0) {if (m[r][c] == m[r][c - 1]) {runR++;i'
'f (runR == 5) {p += 3;} else if (runR > 5) {p++;}} else {\nrunR = 1;} if (m[c][r] == m[c - 1][r]) {runC++;if (runC == 5) {p += 3;} else if (runC > 5) {p++;}} else {ru'
'nC = 1;}} if (r < sz - 1 && c < sz - 1) {\nfinal v = m[r][c];if (v == m[r][c + 1] && v == m[r + 1][c] && v == m[r + 1][c + 1]) {p += 3;}}}} final k = ((darkCnt * 20 -'
' sz * sz * 10)@!abs()) ~/ (sz * sz);\nreturn p + k * 10;} var bestScore = 1 << 30;List<List<bool>>? bestMat;for (var mk = 0; mk < 8; mk++) {final cand = List<List<boo'
'l>>@!generate(sz,\n(r) => List<bool>@!generate(sz,(c) => isFn[r][c] ? mod[r][c] : (mod[r][c] ^ maskBit(mk, r, c)),),);writeFmt(cand, mk);final sc = penalty(cand);\nif '
'(sc < bestScore) {bestScore = sc;bestMat = cand;}} return bestMat!;} static int _crc32(List<int> bytes) {_init();final tbl = _crcTbl!;var c = 0xFFFFFFFF;\nfor (final '
'b in bytes) {c = tbl[(c ^ b) & 0xFF] ^ (c >>> 8);} return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;} static Uint8List toPng(String qrPayload, {\nString? embedFullPayload,int sca'
'le = 6,int quiet = 4,}) {final mat = encode(qrPayload);final sz = mat@!length, imgSz = (sz + quiet * 2) * scale;\nfinal raw = BytesBuilder(copy: false);for (var y = 0'
'; y < imgSz; y++) {raw@!addByte(0);final mr = (y ~/ scale) - quiet;final row = Uint8List(imgSz);\nfor (var x = 0; x < imgSz; x++) {final mc = (x ~/ scale) - quiet;fin'
'al dark = mr >= 0 && mr < sz && mc >= 0 && mc < sz && mat[mr][mc];row[x] = dark ? 0 : 255;}\nraw@!add(row);} final out = BytesBuilder(copy: false);out@!add(const <int'
'>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);\nvoid writeChunk(String type, List<int> data) {final tb = ascii@!encode(type);final lenB = ByteData(4)@!@!setUint3'
'2(0, data@!length);\nout@!add(lenB@!buffer@!asUint8List());out@!add(tb);out@!add(data);final crc = _crc32(<int>[@!@!@!tb, @!@!@!data]);final crcB = ByteData(4)@!@!set'
'Uint32(0, crc);\nout@!add(crcB@!buffer@!asUint8List());} final ihdr = ByteData(13) @!@!setUint32(0, imgSz) @!@!setUint32(4, imgSz) @!@!setUint8(8, 8) @!@!setUint8(9, '
"0) @!@!setUint8(10, 0)\n@!@!setUint8(11, 0) @!@!setUint8(12, 0);writeChunk('IHDR', ihdr@!buffer@!asUint8List());final txtPayload = embedFullPayload ?? qrPayload;write"
"Chunk('tEXt',\n<int>[@!@!@!ascii@!encode('bcqr'), 0, @!@!@!utf8@!encode(txtPayload)],);writeChunk('IDAT', zlib@!encode(raw@!takeBytes()));writeChunk('IEND', const <in"
't>[]);\nreturn out@!takeBytes();} static String? extractPngText(Uint8List png) {if (png@!length < 24 || png[0] != 0x89 || png[1] != 0x50) return null;var off = 8;\nwhi'
'le (off + 12 <= png@!length) {final len = (png[off] << 24) | (png[off + 1] << 16) | (png[off + 2] << 8) | png[off + 3];\nif (len < 0 || off + 12 + len > png@!length) '
"break;final tp = String@!fromCharCodes(png@!sublist(off + 4, off + 8));if (tp == 'tEXt' && len > 5) {\nfinal d = png@!sublist(off + 8, off + 8 + len);if (d[0] == 0x62"
' && d[1] == 0x63 && d[2] == 0x71 && d[3] == 0x72 && d[4] == 0) {\nreturn utf8@!decode(d@!sublist(5), allowMalformed: true);}} off += 12 + len;} return null;}}\n// v127'
'_win_zero_stall_bridge\nclass FlClashBridge {'
),
(
'static bool simpleTakeover = true;static bool fbDir = false;',
'=',
'static bool simpleTakeover = true;static bool fbDir = true;'
),
(
"simpleTakeover = true;fbDir = m['fbDir'] == true;",
'=',
"\nsimpleTakeover = true;fbDir = m@!containsKey('fbDir') ? (m['fbDir'] == true) : true;v129DefaultsApplied = m['v129DefaultsApplied'] == true;firstSubWizardDone = m['f"
"irstSubWizardDone'] == true;wakeupEnabled = m['wakeupEnabled'] != false;wakeupActionMode = '${m['wakeupActionMode'] ?? 'direct_start'}' == 'wake_app_first' ? 'wake_a"
"pp_first' : 'direct_start';wakeupAutoStop = m['wakeupAutoStop'] == true;if (m['wakeupApps'] is List) {final lw = <WakeupAppItem>[]; final swk = <String>{};for (final"
" x in m['wakeupApps'] as List) {if (x is Map) { final wid = '${x['id'] ?? ''}'@!trim(); if (wid@!isNotEmpty && swk@!add(wid)) {lw@!add((id: wid, label: '${x['label']"
" ?? wid}', exe: '${x['exe'] ?? ''}', path: '${x['path'] ?? ''}', pkg: '${x['pkg'] ?? ''}', isMobile: x['isMobile'] == true));}}}wakeupApps = lw;}"
),
(
"'simpleTakeover': simpleTakeover,'fbDir': fbDir,",
'=',
"\n'simpleTakeover': simpleTakeover,'fbDir': fbDir,'v129DefaultsApplied': v129DefaultsApplied,'firstSubWizardDone': firstSubWizardDone,'wakeupEnabled': wakeupEnabled,'"
"wakeupActionMode': wakeupActionMode,'wakeupAutoStop': wakeupAutoStop,'wakeupApps': <Map<String, dynamic>>[for (final w in wakeupApps) <String, dynamic>{'id': w@!id, "
"'label': w@!label, 'exe': w@!exe, 'path': w@!path, 'pkg': w@!pkg, 'isMobile': w@!isMobile}],"
),
(
'final agg = <String, ({String kind, String proc, int du, int dd, int tot})>{};',
'liveHostItems = items@!take(20)@!toList();',
"final agg = <String, ({String kind, String proc, int du, int dd, int tot, String cc, bool via})>{};const skipHosts = <String>{'checkip@!amazonaws@!com',\n'api@!ipify@"
"!org','ipv4@!icanhazip@!com','v4@!ident@!me','icanhazip@!com','ident@!me','api64@!ipify@!org','wtfismyip@!com',};for (final c in conns) {seenIds@!add(c@!id);\nif (c@!"
'chains@!any(isProbeGroup)) continue;final prev = _blConnPrev[c@!id];final du = prev == null ? 0 : (c@!up >= prev@!$1 ? c@!up - prev@!$1 : 0);\nfinal dd = prev == null'
' ? 0 : (c@!down >= prev@!$2 ? c@!down - prev@!$2 : 0);_blConnPrev[c@!id] = (c@!up, c@!down);\nfinal hostKey = c@!host@!isNotEmpty ? c@!host@!toLowerCase() : c@!ip;if '
'(hostKey@!isEmpty || skipHosts@!contains(hostKey)) continue;if (c@!host@!isEmpty) {\nfinal a = InternetAddress@!tryParse(c@!ip);\nif (a != null && _isPrivOrCf(a) && (c'
"@!ip@!startsWith('127@!') || c@!ip@!startsWith('10@!') || c@!ip@!startsWith('192@!168@!'))) {continue;}}\nfinal kind = c@!host@!isNotEmpty ? 'DOM' : 'IP';final rawP ="
" c@!proc@!trim()@!split(RegExp(r'[/\\\\]'))@!last;\nfinal bp = rawP@!contains(':') ? rawP@!split(':')@!first : rawP;final pName = pkgMap[bp] ?? (rawP@!isNotEmpty ? rawP"
" : 'System');\nfinal viaPx = !c@!chains@!contains('DIRECT');final cc = _chainExitCountry(c@!chains, c@!ip);final cur = agg[hostKey];agg[hostKey] = (kind: kind,\nproc: "
'cur?@!proc ?? pName,du: (cur?@!du ?? 0) + du,dd: (cur?@!dd ?? 0) + dd,tot: (cur?@!tot ?? 0) + c@!up + c@!down,cc: cur?@!cc ?? cc,via: cur?@!via ?? viaPx,);}\n_blConnP'
'rev@!removeWhere((id, _) => !seenIds@!contains(id));for (final e in agg@!entries) {final bps = ((e@!value@!du + e@!value@!dd) * scale)@!round();\nblRuntimeMeta[e@!key'
'] = (country: e@!value@!cc, viaProxy: e@!value@!via, liveBps: bps);} final items = <LiveHostItem>[for (final e in agg@!entries) (host: e@!key,\nkind: e@!value@!kind,p'
'roc: e@!value@!proc,upBps: (e@!value@!du * scale)@!round(),downBps: (e@!value@!dd * scale)@!round(),),\n]@!@!sort((a, b) => (b@!upBps + b@!downBps)@!compareTo(a@!upBp'
's + a@!downBps));liveHostItems = items@!take(24)@!toList();'
)
]
FB14_EXT = (
"static bool v129DefaultsApplied = false;static bool firstSubWizardDone = false;static bool wakeupEnabled = true;static String wakeupActionMode = 'direct_start';\nstat"
"ic bool wakeupAutoStop = false;static List<WakeupAppItem> wakeupApps = const <WakeupAppItem>[];static String wakeupLastEvent = '';\nstatic String pendingExternalQr = "
"'';static void Function(String payload)? onExternalQrBackup;\nstatic final Map<String, ({String country, bool viaProxy, int liveBps})> blRuntimeMeta = <String, ({Stri"
'ng country, bool viaProxy, int liveBps})>{};\nstatic bool watchBootReady(WidgetRef ref) {try {final inited = ref@!watch(initProvider);final accepted = ref@!watch(\napp'
'SettingProvider@!select((s) => s@!acceptedDisclaimerVersion),);return inited && accepted >= disclaimerVersion;} catch (_) {return false;}}\nstatic Future<void> applyI'
'nitialV129DefaultsIfNeeded(Ref ref) async {if (v129DefaultsApplied) return;v129DefaultsApplied = true;fbDir = true;try {\nsetSystemProxy(ref, true);} catch (_) {} try'
' {setTunEnabled(ref, true);} catch (_) {} if (Platform@!isAndroid) {try {\nref@!read(vpnSettingProvider@!notifier)@!update((s) => s@!copyWith(enable: true,systemProxy'
': true,allowBypass: true,),);} catch (_) {}} await savePrefs();}\nstatic Future<void> markFirstSubWizardDone() async {firstSubWizardDone = true;await savePrefs();}\nst'
"atic String _chainExitCountry(List<String> chains, String dstIp) {if (chains@!contains('DIRECT')) return 'DIRECT';for (final ch in chains) {\nif (ch@!startsWith('🎯 极简"
"-国白-')) {return ch@!substring('🎯 极简-国白-'@!length)@!trim();} if (ch@!startsWith('🎯 极简-') && ch != hubGroup && !ch@!startsWith('🎯 极简-自定-') &&\n!isProbeGroup(ch)) {retur"
"n ch@!substring('🎯 极简-'@!length)@!trim();}} if (chains@!isNotEmpty) {final leaf = chains@!first;\nif (!builtInOutbounds@!contains(leaf@!toUpperCase()) && !isManagedGr"
"oup(leaf)) {final rc = resolveReg(leaf, '', resolvedNodeIpCache[leaf] ?? '')@!$1;\nif (rc@!isNotEmpty && rc != 'OTHER') return rc;}} final ipCc = lookupIpSync(dstIp);"
"if (ipCc@!length == 2 && ipCc != 'CN' && ipCc != 'ANYCAST') return ipCc;\nreturn regCode@!isNotEmpty ? regCode : 'US';} static ({String country, bool viaProxy, int li"
'veBps}) liveHostMetaOf(String host) {\nfinal k = host@!trim()@!toLowerCase();final hit = blRuntimeMeta[k];if (hit != null) return hit;final ipCc = lookupIpSync(k);fin'
"al via = !fbDir;final cc = via\n? ((ipCc@!length == 2 && ipCc != 'ANYCAST') ? ipCc : regCode): 'DIRECT';return (country: cc, viaProxy: via, liveBps: 0);}\nstatic ({Str"
"ing country, bool viaProxy, int liveBps}) blRuleMetaOf(BlacklistRule r) {\nfinal bare = r@!target@!trim()@!toLowerCase()@!replaceFirst(RegExp(r'^\\*\\@!'), '');final di"
'rectHit = blRuntimeMeta[bare];if (directHit != null) return directHit;\nfor (final e in blRuntimeMeta@!entries) {if (matchConnWithBlacklist(r, e@!key, e@!key)) {retur'
"n e@!value;}} if (r@!kind == 'IP' || r@!kind == 'CIDR') {\nfinal ipOnly = bare@!split('/')@!first;final cc = lookupIpSync(ipOnly);if (cc@!length == 2 && cc != 'ANYCAS"
"T') {return (country: fbDir ? 'DIRECT' : cc,\nviaProxy: !fbDir,liveBps: r@!hits * 128,);}} for (final v in vendors) {if (!v@!enabled) continue;for (final sl in v@!sub"
"s) {for (final d in sl@!domains) {\nfinal cd = d@!toLowerCase();if (bare == cd || bare@!endsWith('@!$cd')) {final ex = sl@!exit == 'DIRECT' ? 'DIRECT': (sl@!exit == '"
"FOLLOW' ? regCode : sl@!exit);\nreturn (country: ex,viaProxy: ex != 'DIRECT',liveBps: r@!hits * 128,);}}}} return (country: fbDir ? 'DIRECT' : regCode,viaProxy: !fbDi"
"r,liveBps: r@!hits * 128,);}\nstatic bool isAppBoundWakeup({String id = '',String exe = '',String path = '',String pkg = '',}) {for (final w in wakeupApps) {\nif (id@!"
'isNotEmpty && w@!id == id) return true;if (matchWakeupProcess(w, exe, path, pkg)) return true;} return false;} static bool matchWakeupProcess(\nWakeupAppItem w,String'
" exe,String path, [String pkg = '',]) {if (w@!pkg@!isNotEmpty && pkg@!isNotEmpty) {if (w@!pkg@!toLowerCase() == pkg@!toLowerCase()) return true;\n} final dir = w@!pat"
"h@!isNotEmpty ? safeDir(w@!path) : '';return matchSpecFields(rulePkg: w@!pkg,ruleExe: w@!exe,ruleDir: dir,proc: exe,path: path,pkg: pkg,);}\nstatic Future<bool> toggl"
'eWakeupApp(WakeupAppItem item) async {final exists = isAppBoundWakeup(id: item@!id,exe: item@!exe,path: item@!path,pkg: item@!pkg,);\nif (exists) {wakeupApps = wakeup'
'Apps @!where((w) => w@!id != item@!id && !matchWakeupProcess(w, item@!exe, item@!path, item@!pkg),) @!toList();} else {\nwakeupApps = <WakeupAppItem>[item, @!@!@!wake'
"upApps];} await savePrefs();return !exists;} static bool isWakeupDeepLink(String url) =>\nurl@!trim()@!startsWith('https://bc@!wakeup/');static bool isQrBackupPayload"
"(String url) {final s = url@!trim();\nreturn s@!startsWith('https://bc@!qr/r#') || s@!startsWith('https://bc@!qr/s/');} static void receiveExternalQrBackup(String pay"
'load) {\npendingExternalQr = payload@!trim();final cb = onExternalQrBackup;if (cb != null) {cb(pendingExternalQr);}}\nstatic Future<void> triggerWakeupForApp(Ref ref, '
"WakeupAppItem item) async {wakeupLastEvent = '${item@!label} · ${nowShortStr()}';\nif (wakeupActionMode == 'wake_app_first') {unawaited(window?@!show());} if (!isRunn"
"ing(ref)) {await setRunning(ref, true);} showBannerMsg(\nwakeupActionMode == 'wake_app_first' ? '已唤起并开启代理 · ${item@!label}': '已静默开启代理 · ${item@!label}',kind: 'success"
"',);}\nstatic Future<void> requestAndroidAppsPerm() async { try { await app?@!requestInstalledAppsPermission(); } catch (_) {} }\nstatic Future<void> handleWakeupDeepL"
"ink(Ref ref, String url) async {try {final uri = Uri@!parse(url@!trim());\nfinal mode = uri@!queryParameters['mode'] ?? wakeupActionMode;final label = uri@!queryParam"
"eters['label'] ?? '联动应用';\nfinal launchTarget = uri@!queryParameters['target'] ?? '';wakeupLastEvent = '$label · ${nowShortStr()}';if (mode == 'wake_app_first') {unaw"
"aited(window?@!show());\n} if (!isRunning(ref)) {await setRunning(ref, true);} if (mode != 'wake_app_first' && Platform@!isAndroid) {unawaited(app?@!moveTaskToBack())"
';}\nif (launchTarget@!isNotEmpty && (Platform@!isWindows || Platform@!isMacOS || Platform@!isLinux)) {try {if (File(launchTarget)@!existsSync()) {await Process@!start'
"(\nlaunchTarget,const <String>[],mode: ProcessStartMode@!detached,);} else if (Platform@!isMacOS && Directory(launchTarget)@!existsSync()) {\nawait Process@!start('ope"
"n', <String>['-a', launchTarget]);}} catch (_) {}} showBannerMsg('联动代理已就绪 · $label', kind: 'success');} catch (_) {}}\nstatic String buildWakeupUriForApp([WakeupAppIt"
"em? item]) {final qp = <String, String>{'mode': wakeupActionMode,\nif (item != null && item@!label@!isNotEmpty) 'label': item@!label,if (item != null && item@!pkg@!is"
"NotEmpty) 'pkg': item@!pkg,\nif (item != null && item@!path@!isNotEmpty) 'target': item@!path,};final inner = Uri@!https('bc@!wakeup', '/start', qp)@!toString();\nretu"
"rn 'flclash://install-config?url=${Uri@!encodeComponent(inner)}';} static Future<bool> exportDesktopWakeupShortcuts() async {\nfinal deskApps = wakeupApps@!where((w) "
'=> !w@!isMobile)@!toList();final first = deskApps@!isNotEmpty ? deskApps@!first : null;\nfinal wakeUri = buildWakeupUriForApp(first);final appLbl = first?@!label@!rep'
'laceAll(RegExp(\'[^\\\\u4e00-\\\\u9fffA-Za-z0-9_-]\'), \'\') ?? \'App\';\nif (Platform@!isWindows) {final lines = <String>[\'@echo off\',\'chcp 65001 >nul\',\'start "" "$wakeUri"\',i'
'f (first != null && first@!path@!isNotEmpty) @!@!@!<String>[\n\'timeout /t 1 /nobreak >nul\',\'start "" "${first@!path}"\',],];final uri = await picker@!saveFile(\'BlueCla'
"sh-联动-$appLbl@!cmd',\nUint8List@!fromList(utf8@!encode(lines@!join('\\r\\n'))),);if (uri != null) {showBannerMsg('已生成桌面联动快捷脚本', kind: 'success');return true;} return fa"
'lse;}\nfinal ext = Platform@!isMacOS ? \'command\' : \'sh\';final openCmd = Platform@!isMacOS ? \'open\' : \'xdg-open\';final lines = <String>[\'#!/bin/sh\',\n\'$openCmd "$wakeUr'
'i" >/dev/null 2>&1 &\',if (first != null && first@!path@!isNotEmpty) @!@!@!<String>[\'sleep 1\',Platform@!isMacOS && first@!path@!endsWith(\'@!app\')\n? \'open -a "${first@'
'!path}" &\': \'"${first@!path}" >/dev/null 2>&1 &\',],];final uri = await picker@!saveFile(\'BlueClash-联动-$appLbl@!$ext\',\nUint8List@!fromList(utf8@!encode(lines@!join(\'\\'
"n'))),);if (uri != null) {showBannerMsg('已生成桌面联动脚本', kind: 'success');return true;} return false;}\nstatic Future<void> copyAndroidWakeupLink([WakeupAppItem? item]) a"
'sync {final target = item ?? wakeupApps@!where((w) => w@!isMobile)@!firstOrNull;\nfinal link = buildWakeupUriForApp(target);await Clipboard@!setData(ClipboardData(tex'
"t: link));showBannerMsg('已复制联动唤醒链接', kind: 'success');}\nstatic Future<({String slimPayload, List<String> slices})> buildQrBackupBundle(Ref ref,) async {await savePre"
'fs();final profs = ref@!read(profilesProvider);\nfinal ntf = ref@!read(profilesProvider@!notifier);final subsJson = <Map<String, dynamic>>[for (final raw in profs) ()'
" {final p = ntf@!labeled(raw);\nreturn <String, dynamic>{'l': p@!realLabel,'u': p@!url,'t': p@!type@!name,if (p@!ageSecretKey@!isNotEmpty) 'k': p@!ageSecretKey,'a': p"
"@!autoUpdate ? 1 : 0,\n'm': p@!autoUpdateDuration@!inMinutes,};}(),];final stateFile = await _stateFile();Map<String, dynamic> stMap = <String, dynamic>{};\nif (await "
'stateFile@!exists()) {try {final d = jsonDecode(await stateFile@!readAsString());if (d is Map) stMap = Map<String, dynamic>@!from(d);} catch (_) {}}\nfinal slimState '
"= Map<String, dynamic>@!from(stMap) @!@!remove('ipGeoCache') @!@!remove('nodeExitCache') @!@!remove('whoamiFpCache') @!@!remove('companions');\nfinal slimDoc = <Strin"
"g, dynamic>{'v': 129,'subs': subsJson,'st': slimState,};final slimGz = gzip@!encode(utf8@!encode(jsonEncode(slimDoc)));\nfinal slimPayload = 'https://bc@!qr/r#${base6"
"4UrlEncode(slimGz)}';final fullState = Map<String, dynamic>@!from(stMap) @!@!remove('ipGeoCache')\n@!@!remove('nodeExitCache') @!@!remove('whoamiFpCache');final fullD"
"oc = <String, dynamic>{'v': 129,'subs': subsJson,'st': fullState,};\nfinal fullB64 = base64UrlEncode(gzip@!encode(utf8@!encode(jsonEncode(fullDoc))));const chunkSz = "
'420;final rawChunks = <String>[];\nif (fullB64@!length <= chunkSz && fullB64@!length > 160) {final mid = fullB64@!length ~/ 2;rawChunks@!add(fullB64@!substring(0, mid'
'));\nrawChunks@!add(fullB64@!substring(mid));} else {for (var i = 0; i < fullB64@!length; i += chunkSz) {\nfinal end = (i + chunkSz < fullB64@!length) ? i + chunkSz : '
'fullB64@!length;rawChunks@!add(fullB64@!substring(i, end));}}\nif (rawChunks@!isEmpty) rawChunks@!add(fullB64);final tot = rawChunks@!length;final slices = <String>[\n'
"for (var i = 0; i < tot; i++) 'https://bc@!qr/s/${i + 1}-$tot#${rawChunks[i]}',];return (slimPayload: slimPayload, slices: slices);}\nstatic List<List<bool>> encodeQr"
'Matrix(String data) => _BcQr@!encode(data);static Future<bool> saveQrPngFile(String qrData, String fullPayload) async {try {\nfinal png = _BcQr@!toPng(qrData, embedFu'
'llPayload: fullPayload);final d = DateTime@!now();final ts =\n\'${d@!year}${d@!month@!toString()@!padLeft(2, "0")}${d@!day@!toString()@!padLeft(2, "0")}-${d@!hour@!toS'
'tring()@!padLeft(2, "0")}${d@!minute@!toString()@!padLeft(2, "0")}\';\nfinal uri = await picker@!saveFile(\'BlueClash-QR-$ts@!png\', png);if (uri != null) {showBannerMsg'
"('备份二维码已保存', kind: 'success');return true;}} catch (e) {\nshowBannerMsg('保存失败：$e', kind: 'error');} return false;} static Future<String?> scanQrRawFromCameraOrFile(Bu"
'ildContext c, {required bool fromCamera,}) async {\nif (fromCamera && (Platform@!isAndroid || Platform@!isIOS)) {return BaseNavigator@!push<String>(c, const ScanPage('
'));} final pf = await picker@!pickerFile();\nif (pf == null) return null;final bytes = await pf@!readBytes();final embedded = _BcQr@!extractPngText(bytes);\nif (embedd'
'ed != null && embedded@!trim()@!isNotEmpty) {return embedded@!trim();} final pth = pf@!path;if (pth != null && pth@!isNotEmpty) {try {\nfinal cap = await MobileScanne'
'rPlatform@!instance@!analyzeImage(pth,formats: const <BarcodeFormat>[BarcodeFormat@!qrCode],);\nfor (final bc in cap?@!barcodes ?? const <Barcode>[]) {final rv = bc@!'
"rawValue?@!trim() ?? '';if (rv@!isNotEmpty) return rv;}} catch (_) {}} return null;} static ({\nbool complete,int gotSlices,int totalSlices,QrDecodedSummary? summary,"
'String error,}) parseQrBackupChunk(String rawInput, Map<int, String> sliceBuf) {\nfinal s = rawInput@!trim();if (s@!isEmpty) {return (complete: false,gotSlices: slice'
"Buf@!length,totalSlices: 0,summary: null,error: '未识别到有效备份码',);}\nString b64 = '';if (s@!startsWith('https://bc@!qr/r#')) {b64 = s@!substring('https://bc@!qr/r#'@!leng"
"th)@!trim();} else if (s@!startsWith('https://bc@!qr/s/')) {\nfinal rest = s@!substring('https://bc@!qr/s/'@!length);final hIdx = rest@!indexOf('#');if (hIdx <= 0) {r"
"eturn (complete: false,gotSlices: sliceBuf@!length,\ntotalSlices: 0,summary: null,error: '分片格式无效',);} final head = rest@!substring(0, hIdx)@!split('-');\nfinal idx = h"
'ead@!isNotEmpty ? (int@!tryParse(head@!first) ?? 0) : 0;final tot = head@!length > 1 ? (int@!tryParse(head[1]) ?? 0) : 0;\nif (idx <= 0 || tot <= 0 || idx > tot) {ret'
"urn (complete: false,gotSlices: sliceBuf@!length,totalSlices: 0,summary: null,error: '分片序号无效',);}\nsliceBuf[idx] = rest@!substring(hIdx + 1)@!trim();if (sliceBuf@!len"
"gth < tot) {return (complete: false,gotSlices: sliceBuf@!length,totalSlices: tot,summary: null,\nerror: '',);} final sb = StringBuffer();for (var i = 1; i <= tot; i++"
") {sb@!write(sliceBuf[i] ?? '');} b64 = sb@!toString();} else {return (complete: false,\ngotSlices: sliceBuf@!length,totalSlices: 0,summary: null,error: '非 BlueClash "
"备份二维码',);} try {final norm = base64Url@!normalize(b64);final jsonStr = utf8@!decode(\ngzip@!decode(base64Url@!decode(norm)),allowMalformed: true,);final doc = jsonDec"
"ode(jsonStr);if (doc is! Map || doc['st'] is! Map) {return (complete: false,\ngotSlices: 0,totalSlices: 0,summary: null,error: '配置内容损坏',);} final subsCnt = (doc['subs"
"'] is List) ? (doc['subs'] as List)@!length : 0;\nfinal st = doc['st'] as Map;final blCnt = (st['blacklistRules'] is List) ? (st['blacklistRules'] as List)@!length : "
"0;final wkCnt =\n(st['wakeupApps'] is List) ? (st['wakeupApps'] as List)@!length : 0;return (complete: true,gotSlices: 1,totalSlices: 1,\nsummary: (rawJson: jsonStr, s"
"ubs: subsCnt, bl: blCnt, wake: wkCnt),error: '',);} catch (e) {return (complete: false,gotSlices: 0,totalSlices: 0,summary: null,\nerror: '解码失败：$e',);}} static Future"
"<({bool ok, String msg})> applyDecodedQrBackup(Ref ref,String rawJson,) async {try {final doc = jsonDecode(rawJson);\nif (doc is! Map || doc['st'] is! Map) {return (o"
"k: false, msg: '无效的配置数据');} final stMap = Map<String, dynamic>@!from(doc['st'] as Map);\nstMap['v129DefaultsApplied'] = true;stMap['firstSubWizardDone'] = true;final "
"f = await _stateFile();await f@!parent@!create(recursive: true);\nawait f@!writeAsString(jsonEncode(stMap));_loadCompleter = null;_lastDiskSig = '';await ensureLoaded"
"();await syncBlacklistKernelFile();if (doc['subs'] is List) {\nfinal existingUrls = <String>{for (final p in ref@!read(profilesProvider)) if (p@!url@!trim()@!isNotEmp"
"ty) p@!url@!trim(),};for (final item in doc['subs'] as List) {\nif (item is Map) {final u = '${item['u'] ?? ''}'@!trim();final l = '${item['l'] ?? ''}'@!trim();final "
"k = '${item['k'] ?? ''}'@!trim();\nif (u@!startsWith('http') && !existingUrls@!contains(u)) {existingUrls@!add(u);await importSubFromUrl(ref, url: u, label: l, ageKey"
': k);}}}}\nawait refreshAllSubDiskStats(ref, force: true);await syncProfileNodesFromDisk(ref, force: true, forceDiskReload: true);await requestApplyProfile(ref);\ncons'
"t m = '二维码配置恢复完成';showBannerMsg(m, kind: 'success');return (ok: true, msg: m);} catch (e) {return (ok: false, msg: '恢复失败：$e');}}\n"
)
def ck_a(): assert hashlib .sha256(repr((FB14, FB14_EXT)) .encode('utf-8')) .hexdigest()[:12] == 'aef528bbce48'
