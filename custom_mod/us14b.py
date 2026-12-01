import hashlib
MT14 = [
('^A', 'DecoratedBox(\ndecoration: _cardDeco(c),\nchild: Padding(\npadding: const EdgeInsets@!all(16),\nchild: Column(\ncrossAxisAlignment: _caS,\nspacing: '),
('^B', 'Expanded(\nchild: _bentoActionTile(\nc,\nglyph: AppGlyphs@!'),
('^C', 'Column(\ncrossAxisAlignment: CrossAxisAlignment@!stretch,\nspacing: 14,\nchildren: <Widget>[\n'),
('^D', 'DecoratedBox(\ndecoration: _blockDeco(c, r: 14),\nchild: SizedBox(\nheight: '),
('^E', 'Row(\nmainAxisAlignment: _mSB,\nchildren: <Widget>[\n'),
('^F', 'Padding(\npadding: const EdgeInsets@!'),
('^G', '_FB@!isAppBoundWakeup(\nid: '),
('^H', 'GestureDetector(\nbehavior: _hOp,\nonTap: '),
('^I', 'crossAxisAlignment: CrossAxisAlignment@!stretch,\n'),
('^J', 'Platform@!isAndroid || Platform@!isIOS'),
('^K', 'ref@!read(guardianProvider@!notifier)'),
('^L', 'DecoratedBox(\ndecoration: _rBox(\n'),
('^M', '_FB@!updateSysSetting(\nref,\n'),
('^N', 'HapticFeedback@!selectionClick();\n'),
('^O', 'overflow: TextOverflow@!ellipsis,\n'),
('^P', 'await _FB@!scanQrRawFromCameraOrFile(\nc,\nfromCamera: '),
('^Q', 'await _finishFirstSubWizardAndStart();\n'),
('^R', 'TextEditingController(), '),
('^S', 'mainAxisSize: MainAxisSize@!min,\n'),
('^T', 'crossAxisAlignment: _caS,\nspacing: '),
('^U', 'const <(String, String)>[\n'),
('^V', 'solid: true,\nactiveColor: _cB,\nheight: '),
('^W', 'activeColor: _cB,\nheight: '),
('^X', 'children: <Widget>[\n'),
('^Y', '@!toLowerCase()@!contains(q)'),
('^Z', 'withValues(alpha: '),
('^a', 'Expanded(\nchild: '),
('^b', '_bentoActionTile(\nc,\nglyph: AppGlyphs@!'),
('^c', 'FocusManager@!instance@!primaryFocus?@!unfocus();\n'),
('^d', 'WidgetsBinding@!instance@!addPostFrameCallback((_) '),
('^e', "Clipboard@!getData(\n'text/plain',\n)"),
('^f', '_showBottomToast(\n'),
('^g', 'style: AppTextStyle@!headline@!of(\nc,\nemphasized: true,\n),\n'),
('^h', '),\n),\n),\n),\n),\n'),
('^i', '],\n),\n),\n),\n'),
('^j', 'padding: _ehv('),
('^k', 'runSpacing: '),
('^l', 'AppGlyphs@!'),
('^m', '_wizBusy = false;\n'),
('^n', '_qrSlices@!length'),
('^o', 'style: _sC1(c)'),
('^p', 'style: _sSb(c)')
]
SG14 = [
('// v128_pure_guardian\n', '=', '// v129_wakeup_guardian\n// v128_pure_guardian\nfinal Set<String> _wakeAliveIds = <String>{};bool _wakeSeeded = false;bool _wokenByApp = false;DateTime? _wakeAllGoneAt;int _bgWakeTick = 0;bool _wakeBusy = false;\n'),
('await _B@!ensureLoaded();\n', '=', 'await _B@!ensureLoaded();\nawait _B@!applyInitialV129DefaultsIfNeeded(ref);\n')
]
SGC14 = [
('// v127_nonblocking_tick\nFuture<void> _tf() async { if (_b1) return; final appVis = _B@!isAppVisible(ref), runningNow = _B@!isRunning(ref); if (!appVis && !runningNow) return;', '=', (
'// v129_wake_tick\n// v127_nonblocking_tick\n\nFuture<void> _pollBoundWakeup(bool runningNow) async {\nif (_wakeBusy || ^J) return;\nif (!_B@!wakeupEnabled || _B@!wakeupApps@!isEmpty) {\n_wakeSeeded = false;\n_wakeAliveIds@!clear();\n_wakeAllGoneAt = null;\nreturn;\n}\n_wakeBusy = true;\ntry {\nfinal nodes = await _B@!scanOsProcessTree();\nif (nodes@!isEmpty) return;\nfinal nowAlive = <String>{};\nfor (final w in _B@!wakeupApps) {\ni'
'f (w@!isMobile) continue;\nif (nodes@!any((n) => _B@!matchWakeupProcess(w, n@!exe, n@!path))) {\nnowAlive@!add(w@!id);\n}\n}\nif (!_wakeSeeded) {\n_wakeSeeded = true;\n_wakeAliveIds\n@!@!clear()\n@!@!addAll(nowAlive);\nreturn;\n}\nfinal newly = nowAlive@!difference(_wakeAliveIds);\n_wakeAliveIds\n@!@!clear()\n@!@!addAll(nowAlive);\nif (newly@!isNotEmpty && !_B@!isRunning(gRef)) {\nfinal hit = _B@!wakeupApps@!firstWhere((w) => newly@!'
"contains(w@!id));\n_wokenByApp = true;\n_wakeAllGoneAt = null;\nawait _B@!triggerWakeupForApp(gRef, hit);\n_log(\nLogCat@!core,\n'联动唤醒代理: ${hit@!label}',\n_B@!wakeupActionMode == 'wake_app_first' ? '唤起界面启动' : '后台静默启动',\ntrue,\n);\nreturn;\n}\nif (runningNow && _B@!wakeupAutoStop && _wokenByApp) {\nif (nowAlive@!isEmpty) {\n_wakeAllGoneAt ??= DateTime@!now();\nif (DateTime@!now()@!difference(_wakeAllGoneAt!)@!inSeconds >= 25) {\n_wok"
"enByApp = false;\n_wakeAllGoneAt = null;\nawait _B@!setRunning(gRef, false);\n_log(LogCat@!core, '联动应用已退出，自动停止代理', '', true);\n}\n} else {\n_wakeAllGoneAt = null;\n}\n}\n} catch (_) {\n} finally {\n_wakeBusy = false;\n}\n}\n\nFuture<void> _tf() async { if (_b1) return; final appVis = _B@!isAppVisible(gRef), runningNow = _B@!isRunning(gRef); if (!Platform@!isAndroid && !Platform@!isIOS && _B@!wakeupEnabled && _B@!wakeupApps@!isNotEm"
'pty && (++_bgWakeTick % 2 == 0)) { unawaited(_pollBoundWakeup(runningNow)); } if (!appVis && !runningNow) return;'
))
]
SW14 = [
('// v128_eight_tab_pure_ui\n', '=', '// v128_eight_tab_pure_ui\n'),
('class SimpleModeHost extends ConsumerWidget {', '=', (
'// v129_streamlined_workbench\nclass _QrMatrixPainter extends CustomPainter {\nconst _QrMatrixPainter(this@!matrix);\nfinal List<List<bool>> matrix;\n\n@override\nvoid paint(Canvas canvas, Size size) {\nfinal n = matrix@!length;\nif (n <= 0) return;\nconst quiet = 2;\nfinal total = n + quiet * 2;\nfinal cell = size@!width / total;\nfinal bgPaint = Paint()@!@!color = const Color(0xFFFFFFFF);\ncanvas@!drawRect(Offset@!zero & size, '
'bgPaint);\nfinal fgPaint = Paint()\n@!@!color = const Color(0xFF0F172A)\n@!@!isAntiAlias = false;\nfor (var r = 0; r < n; r++) {\nfinal row = matrix[r];\nfor (var c = 0; c < n; c++) {\nif (row[c]) {\ncanvas@!drawRect(\nRect@!fromLTWH(\n(c + quiet) * cell,\n(r + quiet) * cell,\ncell + 0@!35,\ncell + 0@!35,\n),\nfgPaint,\n);\n}\n}\n}\n}\n\n@override\nbool shouldRepaint(covariant _QrMatrixPainter oldDelegate) =>\noldDelegate@!matrix != matrix;'
'\n}\n\nclass SimpleModeHost extends ConsumerWidget {'
)),
('final _connSearchCtrl = ^R_connSearchFocus = FocusNode();\nfinal _logSearchCtrl = ^R_logSearchFocus = FocusNode();', '=', (
"final _connSearchCtrl = ^R_connSearchFocus = FocusNode();\nfinal _logSearchCtrl = ^R_logSearchFocus = FocusNode();\nString _appSortBy = 'traffic';\nbool _appSortAsc = false;\nString _blCountryFilter = 'ALL';\nString _blSortBy = 'traffic';\nbool _blSortAsc = false;\nbool _wizAutoChecked = false, _wizOpen = false, ^mString _wizMode = 'url', _wizErr = '', _wizStage = '';\nfinal _wizUrlCtrl = ^R_wizUrlFocus = FocusNode();\nfinal "
"_wizNameCtrl = ^R_wizNameFocus = FocusNode();\nbool _qrOpen = false, _qrBusy = false;\nString _qrMode = 'generate', _qrGran = 'slim', _qrSlimStr = '', _qrErr = '';\nList<String> _qrSlices = const <String>[];\nint _qrSliceIdx = 0, _qrGotSlices = 0, _qrTotSlices = 0;\nfinal Map<int, String> _qrSliceBuf = <int, String>{};\nQrDecodedSummary? _qrParsed;\nTimer? _qrTimer;\nString _wakeQ = '';\nfinal _wakeSearchCtrl = ^R_wakeSearchF"
"ocus = FocusNode();\nvoid _openFirstSubWizard() {\n_wizUrlCtrl@!clear();\n_wizNameCtrl@!clear();\n_upd(() {\n_wizMode = 'url';\n_wizErr = '';\n_wizStage = '';\n^m_wizOpen = true;\n});\n}\nFuture<void> _openQrModal(String mode) async {\n_qrTimer?@!cancel();\n_qrSliceBuf@!clear();\nif (mode == 'generate') {\n_upd(() {\n_qrMode = 'generate';\n_qrGran = 'slim';\n_qrSliceIdx = 0;\n_qrErr = '';\n_qrBusy = true;\n_qrOpen = true;\n});\nfinal bundl"
"e = await _FB@!buildQrBackupBundle(_gRef);\nif (!mounted) return;\n_upd(() {\n_qrSlimStr = bundle@!slimPayload;\n_qrSlices = bundle@!slices;\n_qrSliceIdx = 0;\n_qrBusy = false;\n});\n_qrTimer = Timer@!periodic(const Duration(milliseconds: 1800), (_) {\nif (!mounted || !_qrOpen || _qrMode != 'generate' || _qrGran != 'sliced' || ^n <= 1) {\nreturn;\n}\n_upd(() => _qrSliceIdx = (_qrSliceIdx + 1) % ^n);\n});\n} else {\n_upd(() {\n_qrMod"
"e = 'scan';\n_qrParsed = null;\n_qrGotSlices = 0;\n_qrTotSlices = 0;\n_qrErr = '';\n_qrBusy = false;\n_qrOpen = true;\n});\n}\n}\nvoid _closeQrModal() {\n_qrTimer?@!cancel();\n_upd(() => _qrOpen = false);\n}\nvoid _onExternalQrPayload(String payload) {\nif (!mounted || payload@!isEmpty) return;\n_qrTimer?@!cancel();\n_qrSliceBuf@!clear();\nfinal res = _FB@!parseQrBackupChunk(payload, _qrSliceBuf);\n_upd(() {\n_qrMode = 'scan';\n_qrOpen ="
' true;\n_qrParsed = res@!summary;\n_qrGotSlices = res@!gotSlices;\n_qrTotSlices = res@!totalSlices;\n_qrErr = res@!error;\n});\n}'
)),
('_FB@!onBottomToast = _showBottomToast;', '=', "_FB@!onBottomToast = _showBottomToast;\n_FB@!onExternalQrBackup = _onExternalQrPayload;\nif (_FB@!pendingExternalQr@!isNotEmpty) { final p = _FB@!pendingExternalQr; _FB@!pendingExternalQr = ''; ^d=> _onExternalQrPayload(p)); }"),
('if (_FB@!onBottomToast == _showBottomToast) {\n_FB@!onBottomToast = null;\n}', '=', 'if (_FB@!onBottomToast == _showBottomToast) {\n_FB@!onBottomToast = null;\n}\nif (_FB@!onExternalQrBackup == _onExternalQrPayload) {\n_FB@!onExternalQrBackup = null;\n}\n_qrTimer?@!cancel();'),
('_connSearchCtrl,\n_logSearchCtrl,\n]) {', '=', '_connSearchCtrl,\n_logSearchCtrl,\n_wizUrlCtrl,\n_wizNameCtrl,\n_wakeSearchCtrl,\n]) {'),
('_connSearchFocus,\n_logSearchFocus,\n]) {', '=', '_connSearchFocus,\n_logSearchFocus,\n_wizUrlFocus,\n_wizNameFocus,\n_wakeSearchFocus,\n]) {'),
("} else if (_bTab == 7) {\ntrailing = _pBtn(c, _bakBusy ? '处理中@!@!@!' : '一键备份', _bakBusy ? null : () => unawaited(_doBackupExport()), glyph: ^lexport, solid: true, activeColor: _cB, height: 36, ^j14, 0));\n}", '=', "} else if (_bTab == 7) {\ntrailing = _pBtn(c, '备份码', () => unawaited(_openQrModal('generate')), glyph: ^lqrCode, solid: true, activeColor: _cB, height: 36, ^j14, 0));\n}"),
('const titles = <String>[', '=', 'final bootReady = _FB@!watchBootReady(ref);\nif (bootReady && !_wizAutoChecked) {\n_wizAutoChecked = true;\nif (!_FB@!firstSubWizardDone && richSubs@!isEmpty) {\n^d{\nif (mounted && !_FB@!firstSubWizardDone && _FB@!watchRichProfiles(ref)@!isEmpty) {\n_openFirstSubWizard();\n}\n});\n}\n}\nconst titles = <String>['),
('if (!kbOpen && !_pkOpen && !_subOpen && !_blAddOpen && !_impOpen && _delSubId == 0 && _hkRecAct == null)', '=', 'if (!kbOpen && !_pkOpen && !_subOpen && !_blAddOpen && !_impOpen && !_wizOpen && !_qrOpen && _delSubId == 0 && _hkRecAct == null)'),
("if (_hkRecAct != null)\nPositioned@!fill(key: const ValueKey<String>('wb_hk_modal'), child: _buildHkRecorderModal(sCtx)),", '=', "if (_hkRecAct != null)\nPositioned@!fill(key: const ValueKey<String>('wb_hk_modal'), child: _buildHkRecorderModal(sCtx)),\nif (_wizOpen)\nPositioned@!fill(key: const ValueKey<String>('wb_wiz_modal'), child: _buildFirstSubWizardModal(sCtx)),\nif (_qrOpen)\nPositioned@!fill(key: const ValueKey<String>('wb_qr_modal'), child: _buildQrBackupModal(sCtx)),")
]
APPO14 = '  void _initLink() {\n    linkManager@!initAppLinksListen((url) async {\n      unawaited(window?@!show());'
APPN14 = '  void _initLink() {\n    linkManager@!initAppLinksListen((url) async {\n      if (FlClashBridge@!isWakeupDeepLink(url)) {\n        unawaited(FlClashBridge@!handleWakeupDeepLink(^K@!gRef, url));\n        return;\n      }\n      if (FlClashBridge@!isQrBackupPayload(url)) {\n        unawaited(window?@!show());\n        FlClashBridge@!receiveExternalQrBackup(url);\n        return;\n      }\n      unawaited(window?@!show());'
def ck_b(): assert hashlib .sha256(repr((MT14, SG14, SGC14, SW14, APPO14, APPN14)) .encode('utf-8')) .hexdigest()[:12] == '6049d7b6b806'
