import hashlib
FB14 = [
(
'// v128_pure_core_bridge\n',
'=',
"// v128_pure_core_bridge\n// v129_qr_wake_defaults\nimport 'package:fl_clash/common/window@!dart';\nimport 'package:fl_clash/plu"
"gins/app@!dart';\nimport 'package:mobile_scanner/mobile_scanner@!dart';\n"
),
(
'// v127_win_zero_stall_bridge\nclass FlClashBridge {',
'=',
'typedef WakeupAppItem = ({\n  String id,\n  String label,\n  String exe,\n  String path,\n  String pkg,\n  bool isMobile,\n});\ntyped'
'ef QrDecodedSummary = ({String rawJson, int subs, int bl, int wake});\n\nclass _BcQr {\n  static const List<(int, int, int, int,'
' int)> _vL = <(int, int, int, int, int)>[\n    (7, 1, 19, 0, 0),\n    (10, 1, 34, 0, 0),\n    (15, 1, 55, 0, 0),\n    (20, 1, 80,'
' 0, 0),\n    (26, 1, 108, 0, 0),\n    (18, 2, 68, 0, 0),\n    (20, 2, 78, 0, 0),\n    (24, 2, 97, 0, 0),\n    (30, 2, 116, 0, 0),\n'
'    (18, 2, 68, 2, 69),\n    (20, 4, 81, 0, 0),\n    (24, 2, 92, 2, 93),\n    (26, 4, 107, 0, 0),\n    (30, 3, 115, 1, 116),\n    '
'(22, 5, 87, 1, 88),\n    (24, 5, 98, 1, 99),\n    (28, 1, 107, 5, 108),\n    (30, 5, 120, 1, 121),\n    (28, 3, 113, 4, 114),\n'
'    (28, 3, 107, 5, 108),\n    (28, 4, 116, 4, 117),\n    (28, 2, 111, 7, 112),\n    (30, 4, 121, 5, 122),\n    (30, 6, 117, 4, '
'118),\n    (26, 8, 106, 4, 107),\n    (28, 10, 114, 2, 115),\n  ];\n  static const List<List<int>> _aln = <List<int>>[\n    <int>['
'],\n    <int>[6, 18],\n    <int>[6, 22],\n    <int>[6, 26],\n    <int>[6, 30],\n    <int>[6, 34],\n    <int>[6, 22, 38],\n    <int>['
'6, 24, 42],\n    <int>[6, 26, 46],\n    <int>[6, 28, 50],\n    <int>[6, 30, 54],\n    <int>[6, 32, 58],\n    <int>[6, 34, 62],\n'
'    <int>[6, 26, 46, 66],\n    <int>[6, 26, 48, 70],\n    <int>[6, 26, 50, 74],\n    <int>[6, 30, 54, 78],\n    <int>[6, 30, 56, '
'82],\n    <int>[6, 30, 58, 86],\n    <int>[6, 34, 62, 90],\n    <int>[6, 28, 50, 72, 94],\n    <int>[6, 26, 50, 74, 98],\n    <int'
'>[6, 30, 54, 78, 102],\n    <int>[6, 28, 54, 80, 106],\n    <int>[6, 32, 58, 84, 110],\n    <int>[6, 30, 58, 86, 114],\n  ];\n  st'
'atic Uint8List? _gfExp, _gfLog;\n  static Uint32List? _crcTbl;\n\n  static void _init() {\n    if (_gfExp != null) return;\n    fi'
'nal exp = Uint8List(512), log = Uint8List(256);\n    var x = 1;\n    for (var i = 0; i < 255; i++) {\n      exp[i] = x;\n      lo'
'g[x] = i;\n      x <<= 1;\n      if ((x & 0x100) != 0) x ^= 0x11D;\n    }\n    for (var i = 255; i < 512; i++) {\n      exp[i] = e'
'xp[i - 255];\n    }\n    _gfExp = exp;\n    _gfLog = log;\n    final ct = Uint32List(256);\n    for (var n = 0; n < 256; n++) {\n'
'      var c = n;\n      for (var k = 0; k < 8; k++) {\n        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);\n      }'
'\n      ct[n] = c;\n    }\n    _crcTbl = ct;\n  }\n\n  static int _mul(int a, int b) =>\n      (a == 0 || b == 0) ? 0 : _gfExp![_gfL'
'og![a] + _gfLog![b]];\n\n  static Uint8List _rs(Uint8List data, int ecLen) {\n    var gen = <int>[1];\n    for (var i = 0; i < ec'
'Len; i++) {\n      final nxt = List<int>@!filled(gen@!length + 1, 0);\n      final root = _gfExp![i];\n      for (var j = 0; j <'
' gen@!length; j++) {\n        nxt[j] ^= gen[j];\n        nxt[j + 1] ^= _mul(gen[j], root);\n      }\n      gen = nxt;\n    }\n    f'
'inal rem = Uint8List(ecLen);\n    for (final b in data) {\n      final f = b ^ rem[0];\n      for (var i = 0; i < ecLen - 1; i++'
') {\n        rem[i] = rem[i + 1];\n      }\n      rem[ecLen - 1] = 0;\n      if (f != 0) {\n        for (var i = 0; i < ecLen; i++'
') {\n          rem[i] ^= _mul(gen[i + 1], f);\n        }\n      }\n    }\n    return rem;\n  }\n\n  static List<List<bool>> encode(St'
'ring text) {\n    _init();\n    final raw = utf8@!encode(text);\n    var ver = 1;\n    while (ver <= _vL@!length) {\n      final s'
'p = _vL[ver - 1];\n      final capCw = sp@!$2 * sp@!$3 + sp@!$4 * sp@!$5;\n      final hdrBits = 4 + (ver <= 9 ? 8 : 16);\n'
'      if (hdrBits + raw@!length * 8 <= capCw * 8) break;\n      ver++;\n    }\n    if (ver > _vL@!length) ver = _vL@!length;\n'
'    final sp = _vL[ver - 1];\n    final ecLen = sp@!$1, g1B = sp@!$2, g1Cw = sp@!$3, g2B = sp@!$4, g2Cw = sp@!$5;\n    final to'
'talDataCw = g1B * g1Cw + g2B * g2Cw;\n    final bits = <int>[];\n    void push(int val, int len) {\n      for (var i = len - 1; '
'i >= 0; i--) {\n        bits@!add((val >> i) & 1);\n      }\n    }\n    final clipped = raw@!length * 8 + 4 + (ver <= 9 ? 8 : 16)'
' > totalDataCw * 8\n        ? raw@!sublist(0, totalDataCw - 3)\n        : raw;\n    push(4, 4);\n    push(clipped@!length, ver <='
' 9 ? 8 : 16);\n    for (final b in clipped) {\n      push(b, 8);\n    }\n    final remBits = totalDataCw * 8 - bits@!length;\n    '
'for (var i = 0; i < (remBits < 4 ? remBits : 4); i++) {\n      bits@!add(0);\n    }\n    while ((bits@!length & 7) != 0) {\n'
'      bits@!add(0);\n    }\n    final dataCw = Uint8List(totalDataCw);\n    final byteCnt = bits@!length >> 3;\n    for (var i = '
'0; i < byteCnt; i++) {\n      var v = 0;\n      for (var j = 0; j < 8; j++) {\n        v = (v << 1) | bits[(i << 3) + j];\n      '
'}\n      dataCw[i] = v;\n    }\n    for (var i = byteCnt; i < totalDataCw; i++) {\n      dataCw[i] = ((i - byteCnt) & 1) == 0 ? 0'
'xEC : 0x11;\n    }\n    final dBlocks = <Uint8List>[], eBlocks = <Uint8List>[];\n    var off = 0;\n    for (var i = 0; i < g1B + '
'g2B; i++) {\n      final len = i < g1B ? g1Cw : g2Cw;\n      final blk = dataCw@!sublist(off, off + len);\n      off += len;\n'
'      dBlocks@!add(blk);\n      eBlocks@!add(_rs(blk, ecLen));\n    }\n    final codewords = <int>[];\n    final maxDCw = g2B > 0'
' ? g2Cw : g1Cw;\n    for (var c = 0; c < maxDCw; c++) {\n      for (final blk in dBlocks) {\n        if (c < blk@!length) codewo'
'rds@!add(blk[c]);\n      }\n    }\n    for (var c = 0; c < ecLen; c++) {\n      for (final eb in eBlocks) {\n        codewords@!a'
'dd(eb[c]);\n      }\n    }\n    final sz = ver * 4 + 17;\n    final mod = List<List<bool>>@!generate(sz, (_) => List<bool>@!fille'
'd(sz, false));\n    final isFn = List<List<bool>>@!generate(sz, (_) => List<bool>@!filled(sz, false));\n    void setFn(int r, i'
'nt c, bool dark) {\n      if (r >= 0 && r < sz && c >= 0 && c < sz) {\n        mod[r][c] = dark;\n        isFn[r][c] = true;\n'
'      }\n    }\n    void drawFinder(int r0, int c0) {\n      for (var dy = -1; dy <= 7; dy++) {\n        for (var dx = -1; dx <= '
'7; dx++) {\n          final dark = dy >= 0 &&\n              dy <= 6 &&\n              dx >= 0 &&\n              dx <= 6 &&\n'
'              (dy == 0 ||\n                  dy == 6 ||\n                  dx == 0 ||\n                  dx == 6 ||\n'
'                  (dy >= 2 && dy <= 4 && dx >= 2 && dx <= 4));\n          setFn(r0 + dy, c0 + dx, dark);\n        }\n      }\n'
'    }\n    drawFinder(0, 0);\n    drawFinder(0, sz - 7);\n    drawFinder(sz - 7, 0);\n    for (var i = 8; i < sz - 8; i++) {\n'
'      setFn(6, i, (i & 1) == 0);\n      setFn(i, 6, (i & 1) == 0);\n    }\n    final ac = _aln[ver - 1];\n    for (var i = 0; i <'
' ac@!length; i++) {\n      for (var j = 0; j < ac@!length; j++) {\n        if ((i == 0 && j == 0) ||\n            (i == 0 && j '
'== ac@!length - 1) ||\n            (i == ac@!length - 1 && j == 0)) {\n          continue;\n        }\n        final cr = ac[i], '
'cc = ac[j];\n        for (var dy = -2; dy <= 2; dy++) {\n          for (var dx = -2; dx <= 2; dx++) {\n            final d = dy@'
'!abs() > dx@!abs() ? dy@!abs() : dx@!abs();\n            setFn(cr + dy, cc + dx, d != 1);\n          }\n        }\n      }\n    }\n'
'    for (var i = 0; i <= 8; i++) {\n      if (i != 6) {\n        if (!isFn[8][i]) setFn(8, i, false);\n        if (!isFn[i][8]) '
'setFn(i, 8, false);\n      }\n    }\n    for (var i = 0; i < 8; i++) {\n      setFn(8, sz - 1 - i, false);\n      setFn(sz - 1 - i'
', 8, false);\n    }\n    setFn(sz - 8, 8, true);\n    if (ver >= 7) {\n      var rem = ver;\n      for (var i = 0; i < 12; i++) {\n'
'        rem = (rem << 1) ^ (((rem >> 11) & 1) * 0x1F25);\n      }\n      final vBits = (ver << 12) | rem;\n      for (var i = 0;'
' i < 18; i++) {\n        final dark = ((vBits >> i) & 1) != 0;\n        final a = sz - 11 + (i % 3), b = i ~/ 3;\n        setFn('
'a, b, dark);\n        setFn(b, a, dark);\n      }\n    }\n    var bitIdx = 0;\n    final totalBits = codewords@!length * 8;\n    va'
'r upward = true;\n    for (var right = sz - 1; right >= 1; right -= 2) {\n      if (right == 6) right = 5;\n      for (var v = 0'
'; v < sz; v++) {\n        final r = upward ? (sz - 1 - v) : v;\n        for (var j = 0; j < 2; j++) {\n          final c = right'
' - j;\n          if (!isFn[r][c]) {\n            var dark = false;\n            if (bitIdx < totalBits) {\n              dark = '
'((codewords[bitIdx >> 3] >> (7 - (bitIdx & 7))) & 1) != 0;\n              bitIdx++;\n            }\n            mod[r][c] = dark'
';\n          }\n        }\n      }\n      upward = !upward;\n    }\n    void writeFmt(List<List<bool>> m, int mask) {\n      final d'
'ata = (1 << 3) | mask;\n      var rem = data;\n      for (var i = 0; i < 10; i++) {\n        rem = (rem << 1) ^ (((rem >> 9) & 1'
') * 0x537);\n      }\n      final bits15 = ((data << 10) | rem) ^ 0x5412;\n      bool b(int idx) => ((bits15 >> idx) & 1) != 0;\n'
'      for (var i = 0; i <= 5; i++) {\n        m[8][i] = b(14 - i);\n      }\n      m[8][7] = b(8);\n      m[8][8] = b(7);\n      m'
'[7][8] = b(6);\n      for (var i = 0; i <= 5; i++) {\n        m[5 - i][8] = b(5 - i);\n      }\n      for (var i = 0; i < 7; i++)'
' {\n        m[sz - 1 - i][8] = b(14 - i);\n      }\n      for (var i = 0; i < 8; i++) {\n        m[8][sz - 8 + i] = b(7 - i);\n'
'      }\n      m[sz - 8][8] = true;\n    }\n    bool maskBit(int mask, int r, int c) => switch (mask) {\n      0 => ((r + c) & 1)'
' == 0,\n      1 => (r & 1) == 0,\n      2 => c % 3 == 0,\n      3 => (r + c) % 3 == 0,\n      4 => (((r ~/ 2) + (c ~/ 3)) & 1) =='
' 0,\n      5 => ((r * c) & 1) + ((r * c) % 3) == 0,\n      6 => ((((r * c) & 1) + ((r * c) % 3)) & 1) == 0,\n      _ => ((((r + '
'c) & 1) + ((r * c) % 3)) & 1) == 0,\n    };\n    int penalty(List<List<bool>> m) {\n      var p = 0, darkCnt = 0;\n      for (var'
' r = 0; r < sz; r++) {\n        var runR = 1, runC = 1;\n        for (var c = 0; c < sz; c++) {\n          if (m[r][c]) darkCnt'
'++;\n          if (c > 0) {\n            if (m[r][c] == m[r][c - 1]) {\n              runR++;\n              if (runR == 5) {\n'
'                p += 3;\n              } else if (runR > 5) {\n                p++;\n              }\n            } else {\n'
'              runR = 1;\n            }\n            if (m[c][r] == m[c - 1][r]) {\n              runC++;\n              if (runC '
'== 5) {\n                p += 3;\n              } else if (runC > 5) {\n                p++;\n              }\n            } else '
'{\n              runC = 1;\n            }\n          }\n          if (r < sz - 1 && c < sz - 1) {\n            final v = m[r][c];\n'
'            if (v == m[r][c + 1] && v == m[r + 1][c] && v == m[r + 1][c + 1]) {\n              p += 3;\n            }\n'
'          }\n        }\n      }\n      final k = ((darkCnt * 20 - sz * sz * 10)@!abs()) ~/ (sz * sz);\n      return p + k * 10;\n'
'    }\n    var bestScore = 1 << 30;\n    List<List<bool>>? bestMat;\n    for (var mk = 0; mk < 8; mk++) {\n      final cand = Lis'
't<List<bool>>@!generate(\n        sz,\n        (r) => List<bool>@!generate(\n          sz,\n          (c) => isFn[r][c] ? mod[r]['
'c] : (mod[r][c] ^ maskBit(mk, r, c)),\n        ),\n      );\n      writeFmt(cand, mk);\n      final sc = penalty(cand);\n      if '
'(sc < bestScore) {\n        bestScore = sc;\n        bestMat = cand;\n      }\n    }\n    return bestMat!;\n  }\n\n  static int _crc3'
'2(List<int> bytes) {\n    _init();\n    final tbl = _crcTbl!;\n    var c = 0xFFFFFFFF;\n    for (final b in bytes) {\n      c = tb'
'l[(c ^ b) & 0xFF] ^ (c >>> 8);\n    }\n    return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;\n  }\n\n  static Uint8List toPng(\n    String qrPa'
'yload, {\n    String? embedFullPayload,\n    int scale = 6,\n    int quiet = 4,\n  }) {\n    final mat = encode(qrPayload);\n    fi'
'nal sz = mat@!length, imgSz = (sz + quiet * 2) * scale;\n    final raw = BytesBuilder(copy: false);\n    for (var y = 0; y < im'
'gSz; y++) {\n      raw@!addByte(0);\n      final mr = (y ~/ scale) - quiet;\n      final row = Uint8List(imgSz);\n      for (var '
'x = 0; x < imgSz; x++) {\n        final mc = (x ~/ scale) - quiet;\n        final dark = mr >= 0 && mr < sz && mc >= 0 && mc < '
'sz && mat[mr][mc];\n        row[x] = dark ? 0 : 255;\n      }\n      raw@!add(row);\n    }\n    final out = BytesBuilder(copy: fal'
'se);\n    out@!add(const <int>[0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);\n    void writeChunk(String type, List<int> da'
'ta) {\n      final tb = ascii@!encode(type);\n      final lenB = ByteData(4)@!@!setUint32(0, data@!length);\n      out@!add(lenB'
'@!buffer@!asUint8List());\n      out@!add(tb);\n      out@!add(data);\n      final crc = _crc32(<int>[@!@!@!tb, @!@!@!data]);\n'
'      final crcB = ByteData(4)@!@!setUint32(0, crc);\n      out@!add(crcB@!buffer@!asUint8List());\n    }\n    final ihdr = Byte'
'Data(13)\n      @!@!setUint32(0, imgSz)\n      @!@!setUint32(4, imgSz)\n      @!@!setUint8(8, 8)\n      @!@!setUint8(9, 0)\n      '
"@!@!setUint8(10, 0)\n      @!@!setUint8(11, 0)\n      @!@!setUint8(12, 0);\n    writeChunk('IHDR', ihdr@!buffer@!asUint8List());"
"\n    final txtPayload = embedFullPayload ?? qrPayload;\n    writeChunk(\n      'tEXt',\n      <int>[@!@!@!ascii@!encode('bcqr'),"
" 0, @!@!@!utf8@!encode(txtPayload)],\n    );\n    writeChunk('IDAT', zlib@!encode(raw@!takeBytes()));\n    writeChunk('IEND', co"
'nst <int>[]);\n    return out@!takeBytes();\n  }\n\n  static String? extractPngText(Uint8List png) {\n    if (png@!length < 24 || '
'png[0] != 0x89 || png[1] != 0x50) return null;\n    var off = 8;\n    while (off + 12 <= png@!length) {\n      final len =\n'
'          (png[off] << 24) |\n          (png[off + 1] << 16) |\n          (png[off + 2] << 8) |\n          png[off + 3];\n      i'
'f (len < 0 || off + 12 + len > png@!length) break;\n      final tp = String@!fromCharCodes(png@!sublist(off + 4, off + 8));\n'
"      if (tp == 'tEXt' && len > 5) {\n        final d = png@!sublist(off + 8, off + 8 + len);\n        if (d[0] == 0x62 &&\n"
'            d[1] == 0x63 &&\n            d[2] == 0x71 &&\n            d[3] == 0x72 &&\n            d[4] == 0) {\n          return'
' utf8@!decode(d@!sublist(5), allowMalformed: true);\n        }\n      }\n      off += 12 + len;\n    }\n    return null;\n  }\n}\n// '
'v127_win_zero_stall_bridge\nclass FlClashBridge {'
),
(
'static bool simpleTakeover = true;static bool fbDir = false;',
'=',
'static bool simpleTakeover = true;static bool fbDir = true;'
),
(
"simpleTakeover = true;fbDir = m['fbDir'] == true;",
'=',
"simpleTakeover = true;fbDir = m@!containsKey('fbDir') ? (m['fbDir'] == true) : true;v129DefaultsApplied = m['v129DefaultsAppl"
"ied'] == true;firstSubWizardDone = m['firstSubWizardDone'] == true;wakeupEnabled = m['wakeupEnabled'] != false;wakeupActionMo"
"de = '${m['wakeupActionMode'] ?? 'direct_start'}' == 'wake_app_first' ? 'wake_app_first' : 'direct_start';wakeupAutoStop = m["
"'wakeupAutoStop'] == true;if (m['wakeupApps'] is List) {final lw = <WakeupAppItem>[]; final swk = <String>{};for (final x in "
"m['wakeupApps'] as List) {if (x is Map) { final wid = '${x['id'] ?? ''}'@!trim(); if (wid@!isNotEmpty && swk@!add(wid)) {lw@!"
"add((id: wid, label: '${x['label'] ?? wid}', exe: '${x['exe'] ?? ''}', path: '${x['path'] ?? ''}', pkg: '${x['pkg'] ?? ''}', "
"isMobile: x['isMobile'] == true));}}}wakeupApps = lw;}"
),
(
"'simpleTakeover': simpleTakeover,'fbDir': fbDir,",
'=',
"'simpleTakeover': simpleTakeover,'fbDir': fbDir,'v129DefaultsApplied': v129DefaultsApplied,'firstSubWizardDone': firstSubWiza"
"rdDone,'wakeupEnabled': wakeupEnabled,'wakeupActionMode': wakeupActionMode,'wakeupAutoStop': wakeupAutoStop,'wakeupApps': <Ma"
"p<String, dynamic>>[for (final w in wakeupApps) <String, dynamic>{'id': w@!id, 'label': w@!label, 'exe': w@!exe, 'path': w@!p"
"ath, 'pkg': w@!pkg, 'isMobile': w@!isMobile}],"
),
(
'final agg = <String, ({String kind, String proc, int du, int dd, int tot})>{};',
'liveHostItems = items@!take(20)@!toList();',
'final agg = <String, ({String kind, String proc, int du, int dd, int tot, String cc, bool via})>{};\n    const skipHosts = <St'
"ring>{\n      'checkip@!amazonaws@!com',\n      'api@!ipify@!org',\n      'ipv4@!icanhazip@!com',\n      'v4@!ident@!me',\n      '"
"icanhazip@!com',\n      'ident@!me',\n      'api64@!ipify@!org',\n      'wtfismyip@!com',\n    };\n    for (final c in conns) {\n"
'      seenIds@!add(c@!id);\n      if (c@!chains@!any(isProbeGroup)) continue;\n      final prev = _blConnPrev[c@!id];\n      fin'
'al du = prev == null ? 0 : (c@!up >= prev@!$1 ? c@!up - prev@!$1 : 0);\n      final dd = prev == null ? 0 : (c@!down >= prev@!'
'$2 ? c@!down - prev@!$2 : 0);\n      _blConnPrev[c@!id] = (c@!up, c@!down);\n      final hostKey = c@!host@!isNotEmpty ? c@!hos'
't@!toLowerCase() : c@!ip;\n      if (hostKey@!isEmpty || skipHosts@!contains(hostKey)) continue;\n      if (c@!host@!isEmpty) {'
"\n        final a = InternetAddress@!tryParse(c@!ip);\n        if (a != null && _isPrivOrCf(a) && (c@!ip@!startsWith('127@!') "
"|| c@!ip@!startsWith('10@!') || c@!ip@!startsWith('192@!168@!'))) {\n          continue;\n        }\n      }\n      final kind = "
"c@!host@!isNotEmpty ? 'DOM' : 'IP';\n      final rawP = c@!proc@!trim()@!split(RegExp(r'[/\\\\]'))@!last;\n      final bp = rawP@"
"!contains(':') ? rawP@!split(':')@!first : rawP;\n      final pName = pkgMap[bp] ?? (rawP@!isNotEmpty ? rawP : 'System');\n"
"      final viaPx = !c@!chains@!contains('DIRECT');\n      final cc = _chainExitCountry(c@!chains, c@!ip);\n      final cur = a"
'gg[hostKey];\n      agg[hostKey] = (\n        kind: kind,\n        proc: cur?@!proc ?? pName,\n        du: (cur?@!du ?? 0) + du,\n'
'        dd: (cur?@!dd ?? 0) + dd,\n        tot: (cur?@!tot ?? 0) + c@!up + c@!down,\n        cc: cur?@!cc ?? cc,\n        via: c'
'ur?@!via ?? viaPx,\n      );\n    }\n    _blConnPrev@!removeWhere((id, _) => !seenIds@!contains(id));\n    for (final e in agg@!e'
'ntries) {\n      final bps = ((e@!value@!du + e@!value@!dd) * scale)@!round();\n      blRuntimeMeta[e@!key] = (country: e@!valu'
'e@!cc, viaProxy: e@!value@!via, liveBps: bps);\n    }\n    final items = <LiveHostItem>[\n      for (final e in agg@!entries)\n'
'        (\n          host: e@!key,\n          kind: e@!value@!kind,\n          proc: e@!value@!proc,\n          upBps: (e@!value@'
'!du * scale)@!round(),\n          downBps: (e@!value@!dd * scale)@!round(),\n        ),\n    ]@!@!sort((a, b) => (b@!upBps + b@!'
'downBps)@!compareTo(a@!upBps + a@!downBps));\n    liveHostItems = items@!take(24)@!toList();'
)
]
FB14_EXT = (
'\n  static bool v129DefaultsApplied = false;\n  static bool firstSubWizardDone = false;\n  static bool wakeupEnabled = true;\n  s'
"tatic String wakeupActionMode = 'direct_start';\n  static bool wakeupAutoStop = false;\n  static List<WakeupAppItem> wakeupApps"
" = const <WakeupAppItem>[];\n  static String wakeupLastEvent = '';\n  static String pendingExternalQr = '';\n  static void Funct"
'ion(String payload)? onExternalQrBackup;\n  static final Map<String, ({String country, bool viaProxy, int liveBps})>\n      blR'
'untimeMeta = <String, ({String country, bool viaProxy, int liveBps})>{};\n\n  static bool watchBootReady(WidgetRef ref) {\n    t'
'ry {\n      final inited = ref@!watch(initProvider);\n      final accepted = ref@!watch(\n        appSettingProvider@!select((s)'
' => s@!acceptedDisclaimerVersion),\n      );\n      return inited && accepted >= disclaimerVersion;\n    } catch (_) {\n      ret'
'urn false;\n    }\n  }\n\n  static Future<void> applyInitialV129DefaultsIfNeeded(Ref ref) async {\n    if (v129DefaultsApplied) re'
'turn;\n    v129DefaultsApplied = true;\n    fbDir = true;\n    try {\n      setSystemProxy(ref, true);\n    } catch (_) {}\n    try'
' {\n      setTunEnabled(ref, true);\n    } catch (_) {}\n    if (Platform@!isAndroid) {\n      try {\n        ref@!read(vpnSetting'
'Provider@!notifier)@!update(\n              (s) => s@!copyWith(\n                enable: true,\n                systemProxy: tru'
'e,\n                allowBypass: true,\n              ),\n            );\n      } catch (_) {}\n    }\n    await savePrefs();\n  }\n\n'
'  static Future<void> markFirstSubWizardDone() async {\n    firstSubWizardDone = true;\n    await savePrefs();\n  }\n\n  static St'
"ring _chainExitCountry(List<String> chains, String dstIp) {\n    if (chains@!contains('DIRECT')) return 'DIRECT';\n    for (fin"
"al ch in chains) {\n      if (ch@!startsWith('🎯 极简-国白-')) {\n        return ch@!substring('🎯 极简-国白-'@!length)@!trim();\n      }\n"
"      if (ch@!startsWith('🎯 极简-') &&\n          ch != hubGroup &&\n          !ch@!startsWith('🎯 极简-自定-') &&\n          !isProbeG"
"roup(ch)) {\n        return ch@!substring('🎯 极简-'@!length)@!trim();\n      }\n    }\n    if (chains@!isNotEmpty) {\n      final le"
'af = chains@!first;\n      if (!builtInOutbounds@!contains(leaf@!toUpperCase()) && !isManagedGroup(leaf)) {\n        final rc ='
" resolveReg(leaf, '', resolvedNodeIpCache[leaf] ?? '')@!$1;\n        if (rc@!isNotEmpty && rc != 'OTHER') return rc;\n      }\n"
"    }\n    final ipCc = lookupIpSync(dstIp);\n    if (ipCc@!length == 2 && ipCc != 'CN' && ipCc != 'ANYCAST') return ipCc;\n    "
"return regCode@!isNotEmpty ? regCode : 'US';\n  }\n\n  static ({String country, bool viaProxy, int liveBps}) liveHostMetaOf(Stri"
'ng host) {\n    final k = host@!trim()@!toLowerCase();\n    final hit = blRuntimeMeta[k];\n    if (hit != null) return hit;\n    '
"final ipCc = lookupIpSync(k);\n    final via = !fbDir;\n    final cc = via\n        ? ((ipCc@!length == 2 && ipCc != 'ANYCAST') "
"? ipCc : regCode)\n        : 'DIRECT';\n    return (country: cc, viaProxy: via, liveBps: 0);\n  }\n\n  static ({String country, b"
'ool viaProxy, int liveBps}) blRuleMetaOf(BlacklistRule r) {\n    final bare = r@!target@!trim()@!toLowerCase()@!replaceFirst(R'
"egExp(r'^\\*\\@!'), '');\n    final directHit = blRuntimeMeta[bare];\n    if (directHit != null) return directHit;\n    for (final"
' e in blRuntimeMeta@!entries) {\n      if (matchConnWithBlacklist(r, e@!key, e@!key)) {\n        return e@!value;\n      }\n    }'
"\n    if (r@!kind == 'IP' || r@!kind == 'CIDR') {\n      final ipOnly = bare@!split('/')@!first;\n      final cc = lookupIpSync("
"ipOnly);\n      if (cc@!length == 2 && cc != 'ANYCAST') {\n        return (\n          country: fbDir ? 'DIRECT' : cc,\n"
'          viaProxy: !fbDir,\n          liveBps: r@!hits * 128,\n        );\n      }\n    }\n    for (final v in vendors) {\n      i'
'f (!v@!enabled) continue;\n      for (final sl in v@!subs) {\n        for (final d in sl@!domains) {\n          final cd = d@!to'
"LowerCase();\n          if (bare == cd || bare@!endsWith('@!$cd')) {\n            final ex = sl@!exit == 'DIRECT'\n"
"                ? 'DIRECT'\n                : (sl@!exit == 'FOLLOW' ? regCode : sl@!exit);\n            return (\n              "
"country: ex,\n              viaProxy: ex != 'DIRECT',\n              liveBps: r@!hits * 128,\n            );\n          }\n"
"        }\n      }\n    }\n    return (\n      country: fbDir ? 'DIRECT' : regCode,\n      viaProxy: !fbDir,\n      liveBps: r@!hit"
"s * 128,\n    );\n  }\n\n  static bool isAppBoundWakeup({\n    String id = '',\n    String exe = '',\n    String path = '',\n    Stri"
"ng pkg = '',\n  }) {\n    for (final w in wakeupApps) {\n      if (id@!isNotEmpty && w@!id == id) return true;\n      if (matchWa"
'keupProcess(w, exe, path, pkg)) return true;\n    }\n    return false;\n  }\n\n  static bool matchWakeupProcess(\n    WakeupAppItem'
" w,\n    String exe,\n    String path, [\n    String pkg = '',\n  ]) {\n    if (w@!pkg@!isNotEmpty && pkg@!isNotEmpty) {\n      if "
"(w@!pkg@!toLowerCase() == pkg@!toLowerCase()) return true;\n    }\n    final dir = w@!path@!isNotEmpty ? safeDir(w@!path) : '';"
'\n    return matchSpecFields(\n      rulePkg: w@!pkg,\n      ruleExe: w@!exe,\n      ruleDir: dir,\n      proc: exe,\n      path: p'
'ath,\n      pkg: pkg,\n    );\n  }\n\n  static Future<bool> toggleWakeupApp(WakeupAppItem item) async {\n    final exists = isAppBo'
'undWakeup(\n      id: item@!id,\n      exe: item@!exe,\n      path: item@!path,\n      pkg: item@!pkg,\n    );\n    if (exists) {\n'
'      wakeupApps = wakeupApps\n          @!where(\n            (w) =>\n                w@!id != item@!id &&\n                !mat'
'chWakeupProcess(w, item@!exe, item@!path, item@!pkg),\n          )\n          @!toList();\n    } else {\n      wakeupApps = <Wake'
'upAppItem>[item, @!@!@!wakeupApps];\n    }\n    await savePrefs();\n    return !exists;\n  }\n\n  static bool isWakeupDeepLink(Stri'
"ng url) =>\n      url@!trim()@!startsWith('https://bc@!wakeup/');\n\n  static bool isQrBackupPayload(String url) {\n    final s ="
" url@!trim();\n    return s@!startsWith('https://bc@!qr/r#') || s@!startsWith('https://bc@!qr/s/');\n  }\n\n  static void receive"
'ExternalQrBackup(String payload) {\n    pendingExternalQr = payload@!trim();\n    final cb = onExternalQrBackup;\n    if (cb != '
'null) {\n      cb(pendingExternalQr);\n    }\n  }\n\n  static Future<void> triggerWakeupForApp(Ref ref, WakeupAppItem item) async '
"{\n    wakeupLastEvent = '${item@!label} · ${nowShortStr()}';\n    if (wakeupActionMode == 'wake_app_first') {\n      unawaited("
'window?@!show());\n    }\n    if (!isRunning(ref)) {\n      await setRunning(ref, true);\n    }\n    showBannerMsg(\n      wakeupAc'
"tionMode == 'wake_app_first'\n          ? '已唤起并开启代理 · ${item@!label}'\n          : '已静默开启代理 · ${item@!label}',\n      kind: 'su"
"ccess',\n    );\n  }\n\n  static Future<void> requestAndroidAppsPerm() async { try { await app?@!requestInstalledAppsPermission()"
'; } catch (_) {} }\n\n  static Future<void> handleWakeupDeepLink(Ref ref, String url) async {\n    try {\n      final uri = Uri@!'
"parse(url@!trim());\n      final mode = uri@!queryParameters['mode'] ?? wakeupActionMode;\n      final label = uri@!queryParame"
"ters['label'] ?? '联动应用';\n      final launchTarget = uri@!queryParameters['target'] ?? '';\n      wakeupLastEvent = '$label · $"
"{nowShortStr()}';\n      if (mode == 'wake_app_first') {\n        unawaited(window?@!show());\n      }\n      if (!isRunning(ref"
")) {\n        await setRunning(ref, true);\n      }\n      if (mode != 'wake_app_first' && Platform@!isAndroid) {\n        unawai"
'ted(app?@!moveTaskToBack());\n      }\n      if (launchTarget@!isNotEmpty &&\n          (Platform@!isWindows || Platform@!isMacO'
'S || Platform@!isLinux)) {\n        try {\n          if (File(launchTarget)@!existsSync()) {\n            await Process@!start(\n'
'              launchTarget,\n              const <String>[],\n              mode: ProcessStartMode@!detached,\n            );\n'
"          } else if (Platform@!isMacOS && Directory(launchTarget)@!existsSync()) {\n            await Process@!start('open', <"
"String>['-a', launchTarget]);\n          }\n        } catch (_) {}\n      }\n      showBannerMsg('联动代理已就绪 · $label', kind: 'succe"
"ss');\n    } catch (_) {}\n  }\n\n  static String buildWakeupUriForApp([WakeupAppItem? item]) {\n    final qp = <String, String>{\n"
"      'mode': wakeupActionMode,\n      if (item != null && item@!label@!isNotEmpty) 'label': item@!label,\n      if (item != nu"
"ll && item@!pkg@!isNotEmpty) 'pkg': item@!pkg,\n      if (item != null && item@!path@!isNotEmpty) 'target': item@!path,\n    };"
"\n    final inner = Uri@!https('bc@!wakeup', '/start', qp)@!toString();\n    return 'flclash://install-config?url=${Uri@!encode"
"Component(inner)}';\n  }\n\n  static Future<bool> exportDesktopWakeupShortcuts() async {\n    final deskApps = wakeupApps@!where"
'((w) => !w@!isMobile)@!toList();\n    final first = deskApps@!isNotEmpty ? deskApps@!first : null;\n    final wakeUri = buildWa'
"keupUriForApp(first);\n    final appLbl = first?@!label@!replaceAll(RegExp('[^\\\\u4e00-\\\\u9fffA-Za-z0-9_-]'), '') ?? 'App';\n"
"    if (Platform@!isWindows) {\n      final lines = <String>[\n        '@echo off',\n        'chcp 65001 >nul',\n        'start "
'"" "$wakeUri"\',\n        if (first != null && first@!path@!isNotEmpty) @!@!@!<String>[\n          \'timeout /t 1 /nobreak >nul\','
'\n          \'start "" "${first@!path}"\',\n        ],\n      ];\n      final uri = await picker@!saveFile(\n        \'BlueClash-联动-$'
"appLbl@!cmd',\n        Uint8List@!fromList(utf8@!encode(lines@!join('\\r\\n'))),\n      );\n      if (uri != null) {\n        showB"
"annerMsg('已生成桌面联动快捷脚本', kind: 'success');\n        return true;\n      }\n      return false;\n    }\n    final ext = Platform@!is"
"MacOS ? 'command' : 'sh';\n    final openCmd = Platform@!isMacOS ? 'open' : 'xdg-open';\n    final lines = <String>[\n      '#!/"
'bin/sh\',\n      \'$openCmd "$wakeUri" >/dev/null 2>&1 &\',\n      if (first != null && first@!path@!isNotEmpty) @!@!@!<String>[\n'
'        \'sleep 1\',\n        Platform@!isMacOS && first@!path@!endsWith(\'@!app\')\n            ? \'open -a "${first@!path}" &\'\n'
'            : \'"${first@!path}" >/dev/null 2>&1 &\',\n      ],\n    ];\n    final uri = await picker@!saveFile(\n      \'BlueClash-'
"联动-$appLbl@!$ext',\n      Uint8List@!fromList(utf8@!encode(lines@!join('\\n'))),\n    );\n    if (uri != null) {\n      showBanner"
"Msg('已生成桌面联动脚本', kind: 'success');\n      return true;\n    }\n    return false;\n  }\n\n  static Future<void> copyAndroidWakeupLin"
'k([WakeupAppItem? item]) async {\n    final target = item ?? wakeupApps@!where((w) => w@!isMobile)@!firstOrNull;\n    final lin'
"k = buildWakeupUriForApp(target);\n    await Clipboard@!setData(ClipboardData(text: link));\n    showBannerMsg('已复制联动唤醒链接', kin"
"d: 'success');\n  }\n\n  static Future<({String slimPayload, List<String> slices})> buildQrBackupBundle(\n    Ref ref,\n  ) async "
'{\n    await savePrefs();\n    final profs = ref@!read(profilesProvider);\n    final ntf = ref@!read(profilesProvider@!notifier)'
';\n    final subsJson = <Map<String, dynamic>>[\n      for (final raw in profs)\n        () {\n          final p = ntf@!labeled(r'
"aw);\n          return <String, dynamic>{\n            'l': p@!realLabel,\n            'u': p@!url,\n            't': p@!type@!na"
"me,\n            if (p@!ageSecretKey@!isNotEmpty) 'k': p@!ageSecretKey,\n            'a': p@!autoUpdate ? 1 : 0,\n            'm"
"': p@!autoUpdateDuration@!inMinutes,\n          };\n        }(),\n    ];\n    final stateFile = await _stateFile();\n    Map<Strin"
'g, dynamic> stMap = <String, dynamic>{};\n    if (await stateFile@!exists()) {\n      try {\n        final d = jsonDecode(await '
'stateFile@!readAsString());\n        if (d is Map) stMap = Map<String, dynamic>@!from(d);\n      } catch (_) {}\n    }\n    final'
" slimState = Map<String, dynamic>@!from(stMap)\n      @!@!remove('ipGeoCache')\n      @!@!remove('nodeExitCache')\n      @!@!rem"
"ove('whoamiFpCache')\n      @!@!remove('companions');\n    final slimDoc = <String, dynamic>{\n      'v': 129,\n      'subs': sub"
"sJson,\n      'st': slimState,\n    };\n    final slimGz = gzip@!encode(utf8@!encode(jsonEncode(slimDoc)));\n    final slimPayloa"
"d = 'https://bc@!qr/r#${base64UrlEncode(slimGz)}';\n\n    final fullState = Map<String, dynamic>@!from(stMap)\n      @!@!remove("
"'ipGeoCache')\n      @!@!remove('nodeExitCache')\n      @!@!remove('whoamiFpCache');\n    final fullDoc = <String, dynamic>{\n"
"      'v': 129,\n      'subs': subsJson,\n      'st': fullState,\n    };\n    final fullB64 = base64UrlEncode(gzip@!encode(utf8@!"
'encode(jsonEncode(fullDoc))));\n    const chunkSz = 420;\n    final rawChunks = <String>[];\n    if (fullB64@!length <= chunkSz '
'&& fullB64@!length > 160) {\n      final mid = fullB64@!length ~/ 2;\n      rawChunks@!add(fullB64@!substring(0, mid));\n      r'
'awChunks@!add(fullB64@!substring(mid));\n    } else {\n      for (var i = 0; i < fullB64@!length; i += chunkSz) {\n        final'
' end = (i + chunkSz < fullB64@!length) ? i + chunkSz : fullB64@!length;\n        rawChunks@!add(fullB64@!substring(i, end));\n'
'      }\n    }\n    if (rawChunks@!isEmpty) rawChunks@!add(fullB64);\n    final tot = rawChunks@!length;\n    final slices = <Str'
"ing>[\n      for (var i = 0; i < tot; i++) 'https://bc@!qr/s/${i + 1}-$tot#${rawChunks[i]}',\n    ];\n    return (slimPayload: s"
'limPayload, slices: slices);\n  }\n\n  static List<List<bool>> encodeQrMatrix(String data) => _BcQr@!encode(data);\n\n  static Fut'
'ure<bool> saveQrPngFile(String qrData, String fullPayload) async {\n    try {\n      final png = _BcQr@!toPng(qrData, embedFull'
"Payload: fullPayload);\n      final d = DateTime@!now();\n      final ts =\n          '${d@!year}${d@!month@!toString()@!padLeft"
'(2, "0")}${d@!day@!toString()@!padLeft(2, "0")}-${d@!hour@!toString()@!padLeft(2, "0")}${d@!minute@!toString()@!padLeft(2, "0'
'")}\';\n      final uri = await picker@!saveFile(\'BlueClash-QR-$ts@!png\', png);\n      if (uri != null) {\n        showBannerMsg('
"'备份二维码已保存', kind: 'success');\n        return true;\n      }\n    } catch (e) {\n      showBannerMsg('保存失败：$e', kind: 'error');\n"
'    }\n    return false;\n  }\n\n  static Future<String?> scanQrRawFromCameraOrFile(\n    BuildContext c, {\n    required bool from'
'Camera,\n  }) async {\n    if (fromCamera && (Platform@!isAndroid || Platform@!isIOS)) {\n      return BaseNavigator@!push<Strin'
'g>(c, const ScanPage());\n    }\n    final pf = await picker@!pickerFile();\n    if (pf == null) return null;\n    final bytes = '
'await pf@!readBytes();\n    final embedded = _BcQr@!extractPngText(bytes);\n    if (embedded != null && embedded@!trim()@!isNot'
'Empty) {\n      return embedded@!trim();\n    }\n    final pth = pf@!path;\n    if (pth != null && pth@!isNotEmpty) {\n      try {'
'\n        final cap = await MobileScannerPlatform@!instance@!analyzeImage(\n          pth,\n          formats: const <BarcodeFor'
'mat>[BarcodeFormat@!qrCode],\n        );\n        for (final bc in cap?@!barcodes ?? const <Barcode>[]) {\n          final rv = '
"bc@!rawValue?@!trim() ?? '';\n          if (rv@!isNotEmpty) return rv;\n        }\n      } catch (_) {}\n    }\n    return null;\n"
'  }\n\n  static ({\n    bool complete,\n    int gotSlices,\n    int totalSlices,\n    QrDecodedSummary? summary,\n    String error,\n'
'  }) parseQrBackupChunk(String rawInput, Map<int, String> sliceBuf) {\n    final s = rawInput@!trim();\n    if (s@!isEmpty) {\n'
'      return (\n        complete: false,\n        gotSlices: sliceBuf@!length,\n        totalSlices: 0,\n        summary: null,\n'
"        error: '未识别到有效备份码',\n      );\n    }\n    String b64 = '';\n    if (s@!startsWith('https://bc@!qr/r#')) {\n      b64 = s@!"
"substring('https://bc@!qr/r#'@!length)@!trim();\n    } else if (s@!startsWith('https://bc@!qr/s/')) {\n      final rest = s@!su"
"bstring('https://bc@!qr/s/'@!length);\n      final hIdx = rest@!indexOf('#');\n      if (hIdx <= 0) {\n        return (\n"
'          complete: false,\n          gotSlices: sliceBuf@!length,\n          totalSlices: 0,\n          summary: null,\n'
"          error: '分片格式无效',\n        );\n      }\n      final head = rest@!substring(0, hIdx)@!split('-');\n      final idx = head"
'@!isNotEmpty ? (int@!tryParse(head@!first) ?? 0) : 0;\n      final tot = head@!length > 1 ? (int@!tryParse(head[1]) ?? 0) : 0;'
'\n      if (idx <= 0 || tot <= 0 || idx > tot) {\n        return (\n          complete: false,\n          gotSlices: sliceBuf@!le'
"ngth,\n          totalSlices: 0,\n          summary: null,\n          error: '分片序号无效',\n        );\n      }\n      sliceBuf[idx] = "
'rest@!substring(hIdx + 1)@!trim();\n      if (sliceBuf@!length < tot) {\n        return (\n          complete: false,\n          '
"gotSlices: sliceBuf@!length,\n          totalSlices: tot,\n          summary: null,\n          error: '',\n        );\n      }\n"
"      final sb = StringBuffer();\n      for (var i = 1; i <= tot; i++) {\n        sb@!write(sliceBuf[i] ?? '');\n      }\n      b"
'64 = sb@!toString();\n    } else {\n      return (\n        complete: false,\n        gotSlices: sliceBuf@!length,\n        totalS'
"lices: 0,\n        summary: null,\n        error: '非 BlueClash 备份二维码',\n      );\n    }\n    try {\n      final norm = base64Url@!n"
'ormalize(b64);\n      final jsonStr = utf8@!decode(\n        gzip@!decode(base64Url@!decode(norm)),\n        allowMalformed: tru'
"e,\n      );\n      final doc = jsonDecode(jsonStr);\n      if (doc is! Map || doc['st'] is! Map) {\n        return (\n          c"
"omplete: false,\n          gotSlices: 0,\n          totalSlices: 0,\n          summary: null,\n          error: '配置内容损坏',\n"
"        );\n      }\n      final subsCnt = (doc['subs'] is List) ? (doc['subs'] as List)@!length : 0;\n      final st = doc['st'"
"] as Map;\n      final blCnt =\n          (st['blacklistRules'] is List) ? (st['blacklistRules'] as List)@!length : 0;\n      fi"
"nal wkCnt =\n          (st['wakeupApps'] is List) ? (st['wakeupApps'] as List)@!length : 0;\n      return (\n        complete: t"
'rue,\n        gotSlices: 1,\n        totalSlices: 1,\n        summary: (rawJson: jsonStr, subs: subsCnt, bl: blCnt, wake: wkCnt)'
",\n        error: '',\n      );\n    } catch (e) {\n      return (\n        complete: false,\n        gotSlices: 0,\n        totalSl"
"ices: 0,\n        summary: null,\n        error: '解码失败：$e',\n      );\n    }\n  }\n\n  static Future<({bool ok, String msg})> applyD"
'ecodedQrBackup(\n    Ref ref,\n    String rawJson,\n  ) async {\n    try {\n      final doc = jsonDecode(rawJson);\n      if (doc i'
"s! Map || doc['st'] is! Map) {\n        return (ok: false, msg: '无效的配置数据');\n      }\n      final stMap = Map<String, dynamic>@!"
"from(doc['st'] as Map);\n      stMap['v129DefaultsApplied'] = true;\n      stMap['firstSubWizardDone'] = true;\n      final f = "
'await _stateFile();\n      await f@!parent@!create(recursive: true);\n      await f@!writeAsString(jsonEncode(stMap));\n      _l'
"oadCompleter = null;\n      _lastDiskSig = '';\n      await ensureLoaded();\n      await syncBlacklistKernelFile();\n      if (doc"
"['subs'] is List) {\n        final existingUrls = <String>{\n          for (final p in ref@!read(profilesProvider))\n"
"            if (p@!url@!trim()@!isNotEmpty) p@!url@!trim(),\n        };\n        for (final item in doc['subs'] as List) {\n"
"          if (item is Map) {\n            final u = '${item['u'] ?? ''}'@!trim();\n            final l = '${item['l'] ?? ''}'@!"
"trim();\n            final k = '${item['k'] ?? ''}'@!trim();\n            if (u@!startsWith('http') && !existingUrls@!contains("
'u)) {\n              existingUrls@!add(u);\n              await importSubFromUrl(ref, url: u, label: l, ageKey: k);\n'
'            }\n          }\n        }\n      }\n      await refreshAllSubDiskStats(ref, force: true);\n      await syncProfileNode'
"sFromDisk(ref, force: true, forceDiskReload: true);\n      await requestApplyProfile(ref);\n      const m = '二维码配置恢复完成';\n      "
"showBannerMsg(m, kind: 'success');\n      return (ok: true, msg: m);\n    } catch (e) {\n      return (ok: false, msg: '恢复失败：$e'"
');\n    }\n  }\n'
)
def ck_a(): assert hashlib .sha256(repr((FB14, FB14_EXT)) .encode('utf-8')) .hexdigest()[:12] == 'ea59940864bf'
