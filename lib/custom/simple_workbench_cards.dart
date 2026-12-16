part of 'simple_workbench.dart';

extension _WorkbenchPagesExt on _SimpleWorkbenchState {
  Widget _rcptBanner(BuildContext c, List<SubRichItem> richSubs) {
    if (!_rcptVis || _rcptTitle.isEmpty) return const SizedBox.shrink();
    final dk = _isDk(c);
    final accent = switch (_rcptKind) {
      'success' => _cP,
      'warn' => _cW,
      'error' => _cR,
      _ => _cB,
    };
    final retryItem = _rcptRetryId > 0
        ? richSubs.where((x) => x.id == _rcptRetryId).firstOrNull
        : null;
    // v128_sub_del_and_settings
    // v127_skia_smooth_cards
    return DecoratedBox(
      decoration: _rBox(
        _skToastBg(c, dk ? const Color(0xF5181F2E) : const Color(0xFAFFFFFF)),
        22,
        role: SkinRole.card,
        border: accent.withValues(alpha: 0.45),
        borderWidth: 1.1,
        shadows: _e2Shadows(c),
      ),
      child: Padding(
        padding: _ehv(14, 11),
        child: Row(
          spacing: 10,
          children: <Widget>[
            DecoratedBox(
              decoration: _rBox(accent.withValues(alpha: dk ? 0.22 : 0.14), 10),
              child: SizedBox.square(
                dimension: 28,
                child: Center(
                  child: GlyphIcon(AppGlyphs.warning, size: 15, color: accent),
                ),
              ),
            ),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: _caS,
                spacing: 2,
                children: <Widget>[
                  Text(
                    _rcptTitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _sC1(c).copyWith(color: _fg(c)),
                  ),
                  if (_rcptDetail.isNotEmpty)
                    _txt(c, _rcptDetail, cap: true, maxLines: 2),
                ],
              ),
            ),
            if (_rcptRetryId > 0)
              _pBtn(
                c,
                '重试',
                () => unawaited(_doSyncOne(_rcptRetryId)),
                solid: true,
                activeColor: _cW,
                height: 30,
              ),
            if (retryItem != null)
              _pBtn(
                c,
                '配置',
                () {
                  _upd(() => _rcptVis = false);
                  unawaited(_openSubModal(retryItem, 'edit'));
                },
                solid: true,
                activeColor: _cB,
                height: 30,
              ),
            _iconBtn(
              c,
              AppGlyphs.close,
              () => _upd(() => _rcptVis = false),
              size: 30,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewPage(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
    bool run,
    bool sysPx,
    bool tunOn,
    bool isDesktop,
  ) {
    final updBanner = _updateOverviewBanner(c);
    if (isDesktop) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: <Widget>[
          updBanner,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: <Widget>[
              Expanded(
                child: RepaintBoundary(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 400),
                    child: _statusCard(c, st, richSubs, run, sysPx, tunOn),
                  ),
                ),
              ),
              Expanded(
                child: RepaintBoundary(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 400),
                    child: _fallbackAndWhoamiCard(c, st, richSubs),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        updBanner,
        RepaintBoundary(child: _statusCard(c, st, richSubs, run, sysPx, tunOn)),
        RepaintBoundary(child: _fallbackAndWhoamiCard(c, st, richSubs)),
      ],
    );
  }

  Widget _statusCard(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
    bool run,
    bool sysPx,
    bool tunOn,
  ) {
    final ntf = ref.read(guardianProvider.notifier), dk = _isDk(c);
    final probeStr = !run
        ? '未连接'
        : (st.ms < 0 ? '超时' : (st.ms == 0 ? '待测速' : '${st.ms} ms'));
    final probeCol = !run
        ? _cN
        : (st.ms < 0 ? _cR : (st.ms == 0 ? _cW : (st.ms < 260 ? _cP : _cW)));
    final meta = st.meta;
    final curIp = (meta != null && meta.ip.isNotEmpty)
        ? meta.ip
        : ((meta != null && meta.raw.isNotEmpty)
              ? meta.raw
              : (st.node.isEmpty ? '待选节点' : st.node));
    final enabledSubs = st.mergeSubs
        ? <SubRichItem>[
            for (final s in richSubs)
              if (!st.disabledSubs.contains(s.id)) s,
          ]
        : <SubRichItem>[
            if (richSubs.isNotEmpty)
              richSubs.where((s) => s.selected).firstOrNull ?? richSubs.first,
          ];
    final prefSubId = !st.fbDir ? _FB.activePrefSubIdOf(st.reg) : 0;
    final prefSubLbl = prefSubId > 0
        ? (richSubs.where((s) => s.id == prefSubId).firstOrNull?.label ??
              _FB.activePrefSubLabelOf(st.reg))
        : '';
    Widget subBentoTile(SubRichItem s) {
      final hasQuota = s.totalBytes > 0;
      final ratio = hasQuota
          ? (s.usedBytes / s.totalBytes).clamp(0.0, 1.0)
          : 0.0;
      return ElasticPress(
        child: GestureDetector(
          behavior: _hOp,
          onTap: () => _selectTab(1),
          child: DecoratedBox(
            decoration: _blockDeco(c, r: 16),
            child: SizedBox(
              height: hasQuota ? 56 : 50,
              child: Padding(
                padding: _ehv(11, 6),
                child: Column(
                  mainAxisAlignment: _mC,
                  crossAxisAlignment: _caS,
                  spacing: 4,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      spacing: 6,
                      children: <Widget>[
                        Expanded(
                          child: Row(
                            spacing: 6,
                            children: <Widget>[
                              DecoratedBox(
                                decoration: _rBox(_cP, 99),
                                child: const SizedBox.square(dimension: 6.5),
                              ),
                              Expanded(
                                child: Text(
                                  s.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _sC1(c),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${s.nodes}节点',
                          maxLines: 1,
                          style: _sC2(c, b: false).copyWith(color: _mu(c)),
                        ),
                      ],
                    ),
                    if (hasQuota)
                      ClipRSuperellipse(
                        borderRadius: BorderRadius.circular(99),
                        child: DecoratedBox(
                          decoration: _rBox(
                            _fg(c).withValues(alpha: dk ? 0.09 : 0.07),
                            99,
                          ),
                          child: SizedBox(
                            height: 3.5,
                            width: double.infinity,
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: ratio,
                              child: DecoratedBox(
                                decoration: _rBox(ratio > 0.85 ? _cW : _cD, 99),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final subCols = enabledSubs.length <= 1
        ? 1
        : (enabledSubs.length == 2 ? 2 : 3);
    final subRows = <Widget>[];
    for (var i = 0; i < enabledSubs.length; i += subCols) {
      final chunk = enabledSubs.skip(i).take(subCols).toList();
      subRows.add(
        Row(
          spacing: 8,
          children: <Widget>[
            for (final item in chunk) Expanded(child: subBentoTile(item)),
            for (var k = chunk.length; k < subCols; k++)
              const Expanded(child: SizedBox()),
          ],
        ),
      );
    }
    Future<void> triggerSpeedProbe() async {
      await ntf.chkNow();
      if (!mounted) return;
      final s2 = ref.read(guardianProvider);
      final msStr = s2.ms > 0 ? '${s2.ms} ms' : '超时';
      _showBottomToast(
        '${_cleanRegName(s2.reg)} · $msStr',
        s2.ms > 0 ? 'success' : 'warn',
      );
    }

    final statusCol = _busy ? _cW : (run ? _cP : _cN);
    return DecoratedBox(
      decoration: _cardDeco(
        c,
        border: run ? _cD.withValues(alpha: dk ? 0.20 : 0.15) : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          mainAxisAlignment: _mSB,
          crossAxisAlignment: _caS,
          spacing: 14,
          children: <Widget>[
            Column(
              crossAxisAlignment: _caS,
              spacing: 14,
              children: <Widget>[
                Row(
                  crossAxisAlignment: _caC,
                  spacing: 10,
                  children: <Widget>[
                    Expanded(
                      child: Column(
                        crossAxisAlignment: _caS,
                        spacing: 11,
                        children: <Widget>[
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: _wC,
                            children: <Widget>[
                              if (_busy || !run)
                                _badge(
                                  c,
                                  _busy
                                      ? (_startStage.isNotEmpty
                                            ? _startStage
                                            : '切换中')
                                      : '已停止',
                                  statusCol,
                                  dot: true,
                                )
                              else
                                Consumer(
                                  builder: (uCtx, uRef, _) {
                                    final sec = uRef.watch(
                                      guardianProvider.select((s) => s.runSec),
                                    );
                                    return _badge(
                                      uCtx,
                                      '运行中 · ${fmtDur(sec)}',
                                      statusCol,
                                      dot: true,
                                    );
                                  },
                                ),
                              if (_FB.cfgProxyNodes.isNotEmpty)
                                _badge(
                                  c,
                                  '${_FB.cfgProxyNodes.length} 节点',
                                  _cB,
                                ),
                              if (run) _badge(c, probeStr, probeCol),
                            ],
                          ),
                          Row(
                            spacing: 10,
                            children: <Widget>[
                              ElasticPress(
                                child: GestureDetector(
                                  behavior: _hOp,
                                  onTap: st.busy ? null : triggerSpeedProbe,
                                  child: DecoratedBox(
                                    decoration: _rBox(
                                      st.fbDir
                                          ? _blockBg(c)
                                          : _cD.withValues(
                                              alpha: dk ? 0.18 : 0.11,
                                            ),
                                      15,
                                      border: st.fbDir
                                          ? _fg(c).withValues(alpha: 0.10)
                                          : _cD.withValues(alpha: 0.34),
                                    ),
                                    child: SizedBox.square(
                                      dimension: 46,
                                      child: Center(
                                        child: st.busy
                                            ? _SpinningGlyph(
                                                glyph: AppGlyphs.sync,
                                                size: 18,
                                                color: _cD,
                                                spinning: true,
                                              )
                                            : Text(
                                                st.fbDir ? '直连' : st.reg,
                                                style: _sC1(c).copyWith(
                                                  color: st.fbDir
                                                      ? _fg(c)
                                                      : _cD,
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: _caS,
                                  spacing: 2,
                                  children: <Widget>[
                                    AnimatedSwitcher(
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      child: Align(
                                        key: ValueKey<String>(
                                          _startStage.isNotEmpty
                                              ? _startStage
                                              : curIp,
                                        ),
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          _startStage.isNotEmpty
                                              ? _startStage
                                              : curIp,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTextStyle.title3
                                              .of(c, emphasized: true)
                                              .copyWith(
                                                fontFeatures: const <FontFeature>[
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 2,
                                      crossAxisAlignment: _wC,
                                      children: <Widget>[
                                        _txt(
                                          c,
                                          _FB.splitTunnel.enabled
                                              ? '内网穿透 · 仅白名单'
                                              : switch (st.fbMode) {
                                                  FallbackMode.direct =>
                                                    '全局直连兜底',
                                                  FallbackMode.overseas =>
                                                    '海外代理 · ${_cleanRegName(st.reg)}',
                                                  FallbackMode.proxy =>
                                                    '默认出口 · ${_cleanRegName(st.reg)}',
                                                },
                                          cap: true,
                                          b: true,
                                        ),
                                        if (prefSubLbl.isNotEmpty)
                                          _txt(
                                            c,
                                            prefSubLbl,
                                            cap: true,
                                            b: true,
                                            col: dk ? _cD : _cB,
                                            maxLines: 1,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _LivingPowerOrb(
                      running: run,
                      busy: _busy,
                      dark: dk,
                      onTap: () => _toggleRun(run),
                    ),
                  ],
                ),
                Consumer(
                  builder: (tCtx, tRef, _) {
                    final rtTraffic = _FB.watchRealtimeTraffic(tRef);
                    final gTr = tRef.watch(
                      guardianProvider.select(
                        (s) => (s.upR, s.dnR, s.pxB, s.drB),
                      ),
                    );
                    final effUpSpeed =
                        rtTraffic.upSpeed > 0 || rtTraffic.upHist.isNotEmpty
                        ? (rtTraffic.upSpeed > 0 ? rtTraffic.upSpeed : gTr.$1)
                        : gTr.$1;
                    final effDnSpeed =
                        rtTraffic.downSpeed > 0 || rtTraffic.downHist.isNotEmpty
                        ? (rtTraffic.downSpeed > 0
                              ? rtTraffic.downSpeed
                              : gTr.$2)
                        : gTr.$2;
                    final effUpTotal = rtTraffic.upTotal > 0
                        ? rtTraffic.upTotal
                        : gTr.$3;
                    final effDnTotal = rtTraffic.downTotal > 0
                        ? rtTraffic.downTotal
                        : gTr.$4;
                    return Row(
                      spacing: 10,
                      children: <Widget>[
                        _LiveTrafficCard(
                          isUpload: true,
                          speedBps: effUpSpeed,
                          totalBytes: effUpTotal,
                          history: rtTraffic.upHist,
                          revision: rtTraffic.revision,
                          running: run,
                        ),
                        _LiveTrafficCard(
                          isUpload: false,
                          speedBps: effDnSpeed,
                          totalBytes: effDnTotal,
                          history: rtTraffic.downHist,
                          revision: rtTraffic.revision,
                          running: run,
                        ),
                      ],
                    );
                  },
                ),
                Column(
                  crossAxisAlignment: _caS,
                  spacing: 8,
                  children: <Widget>[
                    Row(
                      mainAxisAlignment: _mSB,
                      children: <Widget>[
                        _txt(
                          c,
                          st.mergeSubs
                              ? '混用订阅 (${enabledSubs.length})'
                              : '当前单选订阅',
                          cap: true,
                          b: true,
                        ),
                        ElasticPress(
                          child: GestureDetector(
                            behavior: _hOp,
                            onTap: () => _selectTab(1),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 2,
                                children: <Widget>[
                                  Text(
                                    '管理',
                                    style: _sC1(
                                      c,
                                    ).copyWith(color: dk ? _cD : _cB),
                                  ),
                                  GlyphIcon(
                                    AppGlyphs.chevronForward,
                                    size: 14,
                                    color: dk ? _cD : _cB,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (enabledSubs.isEmpty)
                      _bentoActionTile(
                        c,
                        glyph: AppGlyphs.add,
                        label: '前往导入或启用订阅',
                        onTap: () => _selectTab(1),
                        active: true,
                        height: 46,
                      )
                    else
                      ...subRows,
                  ],
                ),
              ],
            ),
            Row(
              spacing: 8,
              children: Platform.isAndroid
                  ? <Widget>[
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.bolt,
                          label: st.busy ? '测速中' : '测速',
                          onTap: st.busy ? null : triggerSpeedProbe,
                          activeColor: _cD,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.sync,
                          label: _syncingAll ? '同步中' : '更新订阅',
                          onTap: _syncingAll ? null : _doSyncAll,
                          active: _syncingAll,
                          activeColor: _cB,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.appsList,
                          label: '分配应用',
                          onTap: () => _openCountryPicker(st, st.reg),
                          activeColor: _cV,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.broom,
                          label: '清零',
                          onTap: () {
                            ntf.rstTrf();
                            _FB.clearRealtimeTraffic(_gRef);
                            _showBottomToast('流量与波形已清零', 'success');
                          },
                          activeColor: _cN,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                    ]
                  : <Widget>[
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.vpn,
                          label: 'TUN',
                          onTap: () {
                            if (_FB.splitTunnel.usesDesktopPortOnly && !tunOn) {
                              ntf.setTun(true);
                              return;
                            }
                            ntf.setTun(!tunOn);
                            _showBottomToast(
                              !tunOn ? 'TUN 网卡接管已开启' : 'TUN 网卡接管已关闭',
                              !tunOn ? 'success' : 'info',
                            );
                          },
                          active: tunOn && !_FB.splitTunnel.usesDesktopPortOnly,
                          activeColor: _cP,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.shuffle,
                          label: '系统代理',
                          onTap: () {
                            if (_FB.splitTunnel.usesDesktopPortOnly && !sysPx) {
                              ntf.setSysProxy(true);
                              return;
                            }
                            ntf.setSysProxy(!sysPx);
                            _showBottomToast(
                              !sysPx ? '系统代理已开启' : '系统代理已关闭',
                              !sysPx ? 'success' : 'info',
                            );
                          },
                          active: sysPx && !_FB.splitTunnel.usesDesktopPortOnly,
                          activeColor: _cD,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.bolt,
                          label: st.busy ? '测速中' : '测速',
                          onTap: st.busy ? null : triggerSpeedProbe,
                          activeColor: _cD,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                      Expanded(
                        child: _bentoActionTile(
                          c,
                          glyph: AppGlyphs.broom,
                          label: '清零',
                          onTap: () {
                            ntf.rstTrf();
                            _FB.clearRealtimeTraffic(_gRef);
                            _showBottomToast('流量与波形已清零', 'success');
                          },
                          activeColor: _cN,
                          stacked: true,
                          height: 58,
                        ),
                      ),
                    ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackAndWhoamiCard(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    final isDirect = st.fbDir;
    final gridRows = <Widget>[];
    if (!isDirect && st.regs.isNotEmpty) {
      final items = st.regs;
      for (var i = 0; i < items.length; i += 3) {
        final chunk = items.skip(i).take(3).toList();
        gridRows.add(
          Row(
            spacing: 8,
            children: <Widget>[
              for (final r in chunk)
                Expanded(
                  child: () {
                    final sel = r.code == st.reg;
                    final hasPref = _FB.activePrefSubIdOf(r.code) > 0;
                    return ElasticPress(
                      child: GestureDetector(
                        behavior: _hOp,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          unawaited(ntf.selReg(r.code));
                        },
                        child: DecoratedBox(
                          decoration: _rBox(
                            sel ? _cB : _blockBg(c),
                            18,
                            gradient: sel ? _gPri : null,
                            border: sel
                                ? null
                                : (hasPref
                                      ? _cD.withValues(alpha: 0.36)
                                      : _fg(
                                          c,
                                        ).withValues(alpha: dk ? 0.07 : 0.05)),
                            shadows: sel
                                ? <BoxShadow>[
                                    BoxShadow(
                                      color: _cB.withValues(alpha: 0.26),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: SizedBox(
                            height: 62,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Column(
                                mainAxisAlignment: _mSB,
                                crossAxisAlignment: _caS,
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment: _mSB,
                                    children: <Widget>[
                                      _isoTag(c, r.code, selected: sel),
                                      if (hasPref)
                                        GlyphIcon(
                                          AppGlyphs.target,
                                          size: 13.5,
                                          color: sel ? _cWht : _cD,
                                        )
                                      else if (sel)
                                        GlyphIcon(
                                          AppGlyphs.check,
                                          size: 13.5,
                                          color: _cWht,
                                        ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisAlignment: _mSB,
                                    children: <Widget>[
                                      Flexible(
                                        child: Text(
                                          _cleanRegName(r.code),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _sC1(c).copyWith(
                                            color: sel ? _cWht : _fg(c),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        r.bestMs > 0
                                            ? '${r.bestMs}ms'
                                            : '${r.nodes.length}',
                                        style: _sC2(c).copyWith(
                                          color: sel
                                              ? _cWht.withValues(alpha: 0.90)
                                              : (r.bestMs > 0 ? _cP : _mu(c)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }(),
                ),
              for (var k = chunk.length; k < 3; k++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }
    return DecoratedBox(
      decoration: _cardDeco(c),
      child: Padding(
        padding: const EdgeInsets.all(17),
        child: Column(
          mainAxisAlignment: _mSB,
          crossAxisAlignment: _caS,
          spacing: 14,
          children: <Widget>[
            Column(
              crossAxisAlignment: _caS,
              spacing: 13,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  spacing: 8,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: <Widget>[
                        DecoratedBox(
                          decoration: _rBox(
                            (_FB.splitTunnel.enabled ? _cP : _cD).withValues(
                              alpha: dk ? 0.16 : 0.10,
                            ),
                            10,
                          ),
                          child: SizedBox.square(
                            dimension: 28,
                            child: Center(
                              child: GlyphIcon(
                                _FB.splitTunnel.enabled
                                    ? AppGlyphs.split
                                    : AppGlyphs.proxies,
                                size: 15.5,
                                color: _FB.splitTunnel.enabled
                                    ? _cP
                                    : (dk ? _cD : _cB),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          _FB.splitTunnel.enabled ? '内网穿透模式' : '默认出口',
                          style: _sSb(c),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: <Widget>[
                        if (_FB.splitTunnel.enabled)
                          GestureDetector(
                            behavior: _hOp,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              _upd(() {
                                _prevTab = _bTab;
                                _bTab = 7;
                                _setSect = 'sys';
                              });
                            },
                            child: _badge(c, '仅白名单 · 其余不代理', _cP, dot: true),
                          )
                        else
                          _badge(
                            c,
                            switch (st.fbMode) {
                              FallbackMode.direct => '全局直连',
                              FallbackMode.overseas => '海外代理 · ${st.reg}',
                              FallbackMode.proxy =>
                                '${st.reg} · ${_cleanRegName(st.reg)}',
                            },
                            isDirect ? _cN : _cB,
                            dot: true,
                          ),
                      ],
                    ),
                  ],
                ),
                () {
                  final ptCfg = _FB.splitTunnel;
                  final ptOn = ptCfg.enabled;
                  final brwCnt = st.browserEnvs.where((b) => b.enabled).length;
                  final aiCnt = _aiVendors(st).where((v) => v.enabled).length;
                  final appCnt = st.appRules
                      .where((w) => w.exit != 'DIRECT')
                      .length;
                  final scopedPort = _FB.effectiveScopedPort(_gRef);
                  final quickTargets = _splitTargets
                      .where((t) => t.enabled || t.isRunning)
                      .take(3)
                      .toList();
                  return DecoratedBox(
                    decoration: _rBox(
                      ptOn
                          ? _cP.withValues(alpha: dk ? 0.14 : 0.08)
                          : _blockBg(c),
                      16,
                      border: ptOn
                          ? _cP.withValues(alpha: 0.42)
                          : _fg(c).withValues(alpha: dk ? 0.08 : 0.06),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: _caS,
                        spacing: 9,
                        children: <Widget>[
                          Row(
                            spacing: 10,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: _caS,
                                  spacing: 2,
                                  children: <Widget>[
                                    Text(
                                      ptOn
                                          ? '专用内网穿透（iOA / 企业内网安全）'
                                          : '切换为专用内网穿透模式',
                                      style: _sC1(
                                        c,
                                      ).copyWith(color: ptOn ? _cP : _fg(c)),
                                    ),
                                    _txt(
                                      c,
                                      ptOn
                                          ? (Platform.isAndroid
                                                ? (ptCfg.androidAppMode ==
                                                          SplitTunnelAndroidAppMode
                                                              .proxyOnly
                                                      ? '无 VPN 纯端口 127.0.0.1:$scopedPort · 其余应用完全不代理'
                                                      : '仅已启用的浏览器、AI 与指定应用进 VPN，其余直通')
                                                : 'TUN/系统代理均已关 · 仅下方 3 类白名单走 127.0.0.1:$scopedPort')
                                          : '只让浏览器、AI 项目和指定软件穿透，其余完全不代理（防断网）',
                                      cap: true,
                                    ),
                                  ],
                                ),
                              ),
                              _sw(ptOn, _cP, () {
                                HapticFeedback.selectionClick();
                                final nextOn = !ptOn;
                                final nextCfg = ptCfg.copyWith(
                                  enabled: nextOn,
                                  transportMode: (!Platform.isAndroid && nextOn)
                                      ? SplitTunnelTransportMode.portOnly
                                      : ptCfg.transportMode,
                                  androidAppMode:
                                      (Platform.isAndroid &&
                                          nextOn &&
                                          ptCfg.androidAppMode ==
                                              SplitTunnelAndroidAppMode
                                                  .excludeDirect)
                                      ? SplitTunnelAndroidAppMode.aiOnly
                                      : ptCfg.androidAppMode,
                                );
                                unawaited(
                                  _applySplitTunnel(
                                    nextCfg,
                                    onEnableTransition: nextOn,
                                    onDisableTransition: !nextOn,
                                    toast: nextOn
                                        ? '已开启「内网穿透模式」：仅白名单软件走代理，其余全直连'
                                        : '已关闭内网穿透模式',
                                    toastKind: nextOn ? 'success' : 'info',
                                  ),
                                );
                              }),
                            ],
                          ),
                          if (ptOn) ...<Widget>[
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: <Widget>[
                                GestureDetector(
                                  behavior: _hOp,
                                  onTap: () => _selectTab(4),
                                  child: _badge(c, '浏览器 $brwCnt 款', _cD),
                                ),
                                GestureDetector(
                                  behavior: _hOp,
                                  onTap: () => _selectTab(3),
                                  child: _badge(c, 'AI 项目 $aiCnt 类', _cB),
                                ),
                                GestureDetector(
                                  behavior: _hOp,
                                  onTap: () {
                                    HapticFeedback.selectionClick();
                                    _upd(() {
                                      _prevTab = _bTab;
                                      _bTab = 7;
                                      _setSect = 'sys';
                                    });
                                    unawaited(_refreshSplitTargets());
                                  },
                                  child: _badge(
                                    c,
                                    '指定软件 $appCnt 个',
                                    appCnt > 0 ? _cP : _cN,
                                  ),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: <Widget>[
                                if (!Platform.isAndroid && !Platform.isIOS)
                                  _pBtn(
                                    c,
                                    '打开 AI 隔离终端',
                                    () => unawaited(
                                      _FB.openScopedProxyTerminal(_gRef),
                                    ),
                                    glyph: AppGlyphs.code,
                                    solid: true,
                                    activeColor: _cP,
                                    height: 30,
                                    padding: _ehv(10, 0),
                                  ),
                                for (final qt in quickTargets)
                                  _pBtn(
                                    c,
                                    qt.kind == 'browser'
                                        ? qt.label
                                        : (qt.isRunning
                                              ? '重启接入 ${qt.label}'
                                              : '启动 ${qt.label}'),
                                    () => unawaited(
                                      _launchSplitApp(
                                        qt,
                                        restartIfRunning:
                                            qt.kind != 'browser' &&
                                            qt.isRunning,
                                      ),
                                    ),
                                    glyph: AppGlyphs.openExternal,
                                    height: 30,
                                    padding: _ehv(10, 0),
                                  ),
                                _pBtn(
                                  c,
                                  '配置穿透清单',
                                  () {
                                    HapticFeedback.selectionClick();
                                    _upd(() {
                                      _prevTab = _bTab;
                                      _bTab = 7;
                                      _setSect = 'sys';
                                    });
                                    unawaited(_refreshSplitTargets());
                                  },
                                  glyph: AppGlyphs.sliders,
                                  active: true,
                                  activeColor: _cB,
                                  height: 30,
                                  padding: _ehv(10, 0),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                }(),
                if (!_FB.splitTunnel.enabled) ...<Widget>[
                  _SlidingModeSwitch(
                    mode: st.fbMode,
                    onSelect: (m) => unawaited(ntf.setFbMode(m)),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: isDirect
                          ? DecoratedBox(
                              key: const ValueKey<String>('mode_direct'),
                              decoration: _blockDeco(c, r: 20),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  spacing: 12,
                                  children: <Widget>[
                                    DecoratedBox(
                                      decoration: _rBox(
                                        _cD.withValues(alpha: dk ? 0.16 : 0.10),
                                        14,
                                      ),
                                      child: SizedBox.square(
                                        dimension: 44,
                                        child: Center(
                                          child: GlyphIcon(
                                            AppGlyphs.verified,
                                            size: 22,
                                            color: dk ? _cD : _cB,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: _caS,
                                        spacing: 3,
                                        children: <Widget>[
                                          Text('默认流量直连', style: _sSb(c)),
                                          _txt(
                                            c,
                                            '国家白名单、AI 厂商与锁定浏览器仍走指定出口',
                                            cap: true,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Column(
                              key: ValueKey<String>('mode_${st.fbMode.name}'),
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 10,
                              children: <Widget>[
                                if (st.fbMode == FallbackMode.overseas)
                                  DecoratedBox(
                                    decoration: _blockDeco(c, r: 18),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        spacing: 10,
                                        children: <Widget>[
                                          DecoratedBox(
                                            decoration: _rBox(
                                              _cB.withValues(
                                                alpha: dk ? 0.18 : 0.11,
                                              ),
                                              12,
                                            ),
                                            child: SizedBox.square(
                                              dimension: 38,
                                              child: Center(
                                                child: GlyphIcon(
                                                  AppGlyphs.language,
                                                  size: 19,
                                                  color: dk ? _cD : _cB,
                                                ),
                                              ),
                                            ),
                                          ),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: _caS,
                                              spacing: 2,
                                              children: <Widget>[
                                                Text(
                                                  '仅非中国大陆走代理出口',
                                                  style: _sC1(c),
                                                ),
                                                _txt(
                                                  c,
                                                  '中国大陆与局域网保持直连，海外请求走下方所选出口（${_cleanRegName(st.reg)}）',
                                                  cap: true,
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (gridRows.isEmpty)
                                  DecoratedBox(
                                    decoration: _blockDeco(c, r: 20),
                                    child: SizedBox(
                                      height: 72,
                                      width: double.infinity,
                                      child: Center(
                                        child: _txt(c, '暂无可用国家节点', cap: true),
                                      ),
                                    ),
                                  )
                                else
                                  Column(spacing: 8, children: gridRows),
                              ],
                            ),
                    ),
                  ),
                ],
              ],
            ),
            Row(
              spacing: 8,
              children: <Widget>[
                Expanded(
                  child: _bentoActionTile(
                    c,
                    glyph: AppGlyphs.locate,
                    label: st.whoamiRun
                        ? '校准 ${st.whoamiDone}/${st.whoamiTotal}'
                        : 'WhoAmI${st.whoamiCnt > 0 ? " · ${st.whoamiCnt}" : ""}',
                    onTap: st.whoamiRun
                        ? null
                        : () => unawaited(ntf.runWhoAmINow()),
                    active: !st.whoamiRun,
                    activeColor: dk ? _cD : _cB,
                    height: 50,
                  ),
                ),
                Expanded(
                  child: _bentoActionTile(
                    c,
                    glyph: AppGlyphs.clock,
                    label: st.autoWhoami ? '每日自动' : '手动校准',
                    onTap: () {
                      ntf.setAutoWhoami(!st.autoWhoami);
                      _showBottomToast(
                        !st.autoWhoami ? '已开启每日自动校准' : '已切换为手动校准',
                        !st.autoWhoami ? 'success' : 'info',
                      );
                    },
                    active: st.autoWhoami,
                    activeColor: _cP,
                    height: 50,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _fmtAgo(int ms) {
    if (ms <= 0) return '未同步';
    final diff = DateTime.now().millisecondsSinceEpoch - ms;
    if (diff < 60000) return '刚刚';
    final m = diff ~/ 60000;
    if (m < 60) return '$m分前';
    final h = m ~/ 60;
    if (h < 24) return '$h小时前';
    return '${h ~/ 24}天前';
  }

  Widget _buildSubsPage(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
    bool run,
    bool isDesktop,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    var totUsed = 0, totQuota = 0;
    for (final s in richSubs) {
      if (s.totalBytes > 0) {
        totUsed += s.usedBytes;
        totQuota += s.totalBytes;
      }
    }
    final allIds = <int>[for (final s in richSubs) s.id];
    final allRegCodes = _cfgRegs(st);
    final subMap = <int, SubRichItem>{for (final s in richSubs) s.id: s};
    final regNodeMap = <String, int>{
      for (final r in st.regs) r.code: r.nodes.length,
    };
    final boundCodes = <String>[
      for (final rc in allRegCodes)
        if ((st.countrySubPref[rc] ?? 0) > 0 &&
            subMap.containsKey(st.countrySubPref[rc]))
          rc,
    ];
    final unboundCodes = <String>[
      for (final rc in allRegCodes)
        if (!boundCodes.contains(rc)) rc,
    ];
    final prioCols = isDesktop ? 4 : 2;
    final prioRows = <Widget>[];
    for (var i = 0; i < boundCodes.length; i += prioCols) {
      final chunk = boundCodes.skip(i).take(prioCols).toList();
      prioRows.add(
        Row(
          spacing: 8,
          children: <Widget>[
            for (final rc in chunk)
              Expanded(
                child: () {
                  final owner = subMap[st.countrySubPref[rc]]!;
                  final editing = _prioEditRc == rc;
                  return ElasticPress(
                    child: DecoratedBox(
                      decoration: _rBox(
                        editing ? _cB : _blockBg(c),
                        18,
                        gradient: editing ? _gPri : null,
                        border: editing
                            ? null
                            : _fg(c).withValues(alpha: dk ? 0.08 : 0.06),
                      ),
                      child: SizedBox(
                        height: 56,
                        child: Padding(
                          padding: _ehv(11, 7),
                          child: Row(
                            spacing: 6,
                            children: <Widget>[
                              Expanded(
                                child: GestureDetector(
                                  behavior: _hOp,
                                  onTap: () => _upd(
                                    () => _prioEditRc = editing ? '' : rc,
                                  ),
                                  child: Column(
                                    mainAxisAlignment: _mSB,
                                    crossAxisAlignment: _caS,
                                    children: <Widget>[
                                      Row(
                                        spacing: 6,
                                        children: <Widget>[
                                          _isoTag(c, rc, selected: editing),
                                          Flexible(
                                            child: Text(
                                              _cleanRegName(rc),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _sC1(c).copyWith(
                                                color: editing ? _cWht : _fg(c),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        owner.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _sC2(c).copyWith(
                                          color: editing
                                              ? _cWht.withValues(alpha: 0.90)
                                              : (dk ? _cD : _cB),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              GestureDetector(
                                behavior: _hOp,
                                onTap: () {
                                  if (_prioEditRc == rc) {
                                    _upd(() => _prioEditRc = '');
                                  }
                                  unawaited(ntf.setCountrySubPref(rc, 0));
                                  _showBottomToast(
                                    '已解除「${_cleanRegName(rc)}」优先绑定',
                                    'info',
                                  );
                                },
                                child: Padding(
                                  padding: _ehv(4, 4),
                                  child: GlyphIcon(
                                    AppGlyphs.close,
                                    size: 14,
                                    color: editing ? _cWht : _cR,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
              ),
            for (var k = chunk.length; k < prioCols; k++)
              const Expanded(child: SizedBox()),
          ],
        ),
      );
    }
    final addCols = isDesktop ? 5 : 3;
    final addRows = <Widget>[];
    if (_prioAddOpen && unboundCodes.isNotEmpty) {
      for (var i = 0; i < unboundCodes.length; i += addCols) {
        final chunk = unboundCodes.skip(i).take(addCols).toList();
        addRows.add(
          Row(
            spacing: 8,
            children: <Widget>[
              for (final rc in chunk)
                Expanded(
                  child: _countryPickerTile(
                    c,
                    code: rc,
                    metaText: (regNodeMap[rc] ?? 0) > 0
                        ? '${regNodeMap[rc]}节点'
                        : '+',
                    selected: _prioEditRc == rc,
                    onTap: () => _upd(() {
                      _prioEditRc = rc;
                      _prioAddOpen = false;
                    }),
                  ),
                ),
              for (var k = chunk.length; k < addCols; k++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }
    final anySubExpanded = richSubs.any((s) => _expandedSubIds.contains(s.id));
    final rawMixCnt = richSubs
        .where((s) => !st.disabledSubs.contains(s.id))
        .length;
    final mixCheckedCnt = richSubs.isEmpty
        ? 0
        : (rawMixCnt == 0 ? 1 : rawMixCnt);
    final mixCols = (isDesktop && richSubs.length >= 2) ? 2 : 1;
    final mixMemberRows = <Widget>[];
    for (var i = 0; i < richSubs.length; i += mixCols) {
      final chunk = richSubs.skip(i).take(mixCols).toList();
      mixMemberRows.add(
        Row(
          spacing: 8,
          children: <Widget>[
            for (final ms in chunk)
              Expanded(
                child: () {
                  final inMix = !st.disabledSubs.contains(ms.id);
                  Future<void> toggleMixItem() async {
                    final ok = await ntf.togSubPoolMember(ms.id, allIds);
                    if (!mounted) return;
                    if (!ok) {
                      _showBottomToast('混用池至少需保留 1 个勾选订阅', 'warn');
                      return;
                    }
                    final sNow = ref.read(guardianProvider);
                    final nowIn = !sNow.disabledSubs.contains(ms.id);
                    if (sNow.mergeSubs) {
                      _showBottomToast(
                        nowIn ? '已加入混用：「${ms.label}」' : '已移出混用：「${ms.label}」',
                        'success',
                      );
                    } else {
                      _showBottomToast(
                        nowIn
                            ? '已勾选「${ms.label}」（点选上方「混用订阅」圆点生效）'
                            : '已取消混用勾选：「${ms.label}」',
                        'info',
                      );
                    }
                  }

                  return ElasticPress(
                    child: GestureDetector(
                      behavior: _hOp,
                      onTap: () => unawaited(toggleMixItem()),
                      child: DecoratedBox(
                        decoration: _rBox(
                          inMix ? _blockBg(c) : _subBg(c),
                          16,
                          border: inMix
                              ? _cB.withValues(alpha: dk ? 0.34 : 0.24)
                              : _fg(c).withValues(alpha: dk ? 0.07 : 0.05),
                        ),
                        child: SizedBox(
                          height: 48,
                          child: Padding(
                            padding: _ehv(12, 0),
                            child: Row(
                              mainAxisAlignment: _mSB,
                              spacing: 8,
                              children: <Widget>[
                                Expanded(
                                  child: Row(
                                    spacing: 9,
                                    children: <Widget>[
                                      _frontCheck(
                                        c,
                                        inMix,
                                        () => unawaited(toggleMixItem()),
                                      ),
                                      Flexible(
                                        child: Text(
                                          ms.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _sC1(c).copyWith(
                                            color: inMix ? _fg(c) : _mu(c),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 6,
                                  children: <Widget>[
                                    _badge(
                                      c,
                                      '${ms.nodes}节点',
                                      inMix ? _cB : _cN,
                                    ),
                                    GestureDetector(
                                      behavior: _hOp,
                                      onTap: () =>
                                          _askDeleteSub(ms.id, ms.label),
                                      child: DecoratedBox(
                                        decoration: _rBox(
                                          _cR.withValues(
                                            alpha: dk ? 0.14 : 0.09,
                                          ),
                                          8,
                                        ),
                                        child: SizedBox.square(
                                          dimension: 24,
                                          child: Center(
                                            child: GlyphIcon(
                                              AppGlyphs.close,
                                              size: 13,
                                              color: _cR,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }(),
              ),
            for (var pad = chunk.length; pad < mixCols; pad++)
              const Expanded(child: SizedBox()),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(
            c,
            border: st.mergeSubs
                ? _cD.withValues(alpha: dk ? 0.34 : 0.26)
                : null,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: _collapseHybrid ? 13 : 16,
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 230),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: _caS,
                spacing: 13,
                children: <Widget>[
                  GestureDetector(
                    behavior: _hOp,
                    onTap: () => _upd(() => _collapseHybrid = !_collapseHybrid),
                    child: Row(
                      mainAxisAlignment: _mSB,
                      spacing: 10,
                      children: <Widget>[
                        Expanded(
                          child: Row(
                            spacing: 10,
                            children: <Widget>[
                              _frontRadio(c, st.mergeSubs, () async {
                                if (richSubs.isEmpty) {
                                  _showBottomToast('请先导入至少一个订阅', 'warn');
                                  return;
                                }
                                if (!st.mergeSubs) {
                                  await ntf.selectHybridMode(allIds);
                                  if (!mounted) return;
                                  final sNow = ref.read(guardianProvider);
                                  final cnt = richSubs
                                      .where(
                                        (s) =>
                                            !sNow.disabledSubs.contains(s.id),
                                      )
                                      .length;
                                  _showBottomToast(
                                    '已单选启用「混用订阅」（合并 $cnt 项 · ${_FB.cfgProxyNodes.length} 节点）',
                                    'success',
                                  );
                                } else {
                                  if (_collapseHybrid)
                                    _upd(() => _collapseHybrid = false);
                                  _showBottomToast(
                                    '当前已单选「混用订阅」，可在下方多选勾选参与混用的订阅',
                                    'info',
                                  );
                                }
                              }),
                              Text('混用订阅', style: _sSb(c)),
                              Flexible(
                                child: _badge(
                                  c,
                                  st.mergeSubs
                                      ? '使用中 · $mixCheckedCnt/${richSubs.length}项 · ${_FB.cfgProxyNodes.length}节点'
                                      : '已勾选 $mixCheckedCnt/${richSubs.length}项',
                                  st.mergeSubs ? _cP : _cN,
                                  dot: st.mergeSubs,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: <Widget>[
                            _iconBtn(
                              c,
                              AppGlyphs.sync,
                              _syncingAll ? null : _doSyncAll,
                              active: _syncingAll,
                              activeColor: _cD,
                            ),
                            _iconBtn(
                              c,
                              _collapseHybrid
                                  ? AppGlyphs.chevronDown
                                  : AppGlyphs.chevronUp,
                              () => _upd(
                                () => _collapseHybrid = !_collapseHybrid,
                              ),
                              active: !_collapseHybrid,
                              activeColor: _cD,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_collapseHybrid)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: _fg(c).withValues(alpha: dk ? 0.07 : 0.06),
                          ),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 13),
                        child: Column(
                          crossAxisAlignment: _caS,
                          spacing: 11,
                          children: <Widget>[
                            if (richSubs.isNotEmpty) ...<Widget>[
                              Row(
                                mainAxisAlignment: _mSB,
                                children: <Widget>[
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 6,
                                    children: <Widget>[
                                      GlyphIcon(
                                        AppGlyphs.layers,
                                        size: 15,
                                        color: dk ? _cD : _cB,
                                      ),
                                      Text(
                                        '参与混用的订阅',
                                        style: _sC1(
                                          c,
                                        ).copyWith(color: dk ? _cD : _cB),
                                      ),
                                      _badge(c, '多选勾选', _cB),
                                    ],
                                  ),
                                  if (mixCheckedCnt < richSubs.length)
                                    _pBtn(
                                      c,
                                      '全选',
                                      () async {
                                        await ntf.checkAllSubsInPool();
                                        if (mounted)
                                          _showBottomToast(
                                            '已全选全部订阅参与混用',
                                            'success',
                                          );
                                      },
                                      height: 28,
                                      padding: _ehv(10, 0),
                                    ),
                                ],
                              ),
                              Column(spacing: 8, children: mixMemberRows),
                            ],
                            if (st.mergeSubs &&
                                richSubs.isNotEmpty) ...<Widget>[
                              Row(
                                mainAxisAlignment: _mSB,
                                children: <Widget>[
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 6,
                                    children: <Widget>[
                                      GlyphIcon(
                                        AppGlyphs.target,
                                        size: 15,
                                        color: dk ? _cD : _cB,
                                      ),
                                      Text(
                                        '国家优先',
                                        style: _sC1(
                                          c,
                                        ).copyWith(color: dk ? _cD : _cB),
                                      ),
                                      if (totQuota > 0)
                                        _badge(
                                          c,
                                          '${fmtBytes(totUsed)} / ${fmtBytes(totQuota)}',
                                          _cN,
                                        ),
                                    ],
                                  ),
                                  if (unboundCodes.isNotEmpty)
                                    _pBtn(
                                      c,
                                      _prioAddOpen ? '收起' : '添加国家',
                                      () => _upd(
                                        () => _prioAddOpen = !_prioAddOpen,
                                      ),
                                      glyph: _prioAddOpen
                                          ? null
                                          : AppGlyphs.add,
                                      solid: !_prioAddOpen,
                                      height: 30,
                                    ),
                                ],
                              ),
                              if (boundCodes.isEmpty &&
                                  !_prioAddOpen &&
                                  _prioEditRc.isEmpty)
                                DecoratedBox(
                                  decoration: _blockDeco(c, r: 14),
                                  child: Padding(
                                    padding: _ehv(12, 9),
                                    child: _txt(c, '未指定国家优先', cap: true),
                                  ),
                                )
                              else
                                ...prioRows,
                              if (_prioAddOpen && addRows.isNotEmpty)
                                DecoratedBox(
                                  decoration: _rBox(
                                    _subBg(c),
                                    20,
                                    border: _fg(
                                      c,
                                    ).withValues(alpha: dk ? 0.07 : 0.05),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Column(
                                      spacing: 8,
                                      children: addRows,
                                    ),
                                  ),
                                ),
                              if (_prioEditRc.isNotEmpty)
                                DecoratedBox(
                                  decoration: _rBox(
                                    _subBg(c),
                                    20,
                                    border: _cD.withValues(alpha: 0.32),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(11),
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 8,
                                      children: <Widget>[
                                        Row(
                                          mainAxisAlignment: _mSB,
                                          children: <Widget>[
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              spacing: 6,
                                              children: <Widget>[
                                                _isoTag(c, _prioEditRc),
                                                Text(
                                                  '选择「${_cleanRegName(_prioEditRc)}」优先订阅',
                                                  style: _sC1(c),
                                                ),
                                              ],
                                            ),
                                            GestureDetector(
                                              behavior: _hOp,
                                              onTap: () =>
                                                  _upd(() => _prioEditRc = ''),
                                              child: Text(
                                                '收起',
                                                style: _sC1(
                                                  c,
                                                ).copyWith(color: _mu(c)),
                                              ),
                                            ),
                                          ],
                                        ),
                                        for (final s in richSubs)
                                          () {
                                            final curBound =
                                                st.countrySubPref[_prioEditRc] ==
                                                s.id;
                                            final rcCnt =
                                                _FB.subRegNodeCounts[s
                                                    .id]?[_prioEditRc] ??
                                                0;
                                            return ElasticPress(
                                              child: GestureDetector(
                                                behavior: _hOp,
                                                onTap: () {
                                                  final rc = _prioEditRc;
                                                  _upd(() => _prioEditRc = '');
                                                  unawaited(
                                                    ntf.setCountrySubPref(
                                                      rc,
                                                      curBound ? 0 : s.id,
                                                    ),
                                                  );
                                                  _showBottomToast(
                                                    curBound
                                                        ? '已解除「${_cleanRegName(rc)}」优先绑定'
                                                        : '${_cleanRegName(rc)} → 优先走「${s.label}」',
                                                    'success',
                                                  );
                                                },
                                                child: DecoratedBox(
                                                  decoration: _rBox(
                                                    curBound
                                                        ? _cB
                                                        : _blockBg(c),
                                                    14,
                                                    gradient: curBound
                                                        ? _gPri
                                                        : null,
                                                  ),
                                                  child: SizedBox(
                                                    height: 44,
                                                    child: Padding(
                                                      padding: _ehv(12, 0),
                                                      child: Row(
                                                        mainAxisAlignment: _mSB,
                                                        spacing: 8,
                                                        children: <Widget>[
                                                          Expanded(
                                                            child: Row(
                                                              spacing: 8,
                                                              children: <Widget>[
                                                                if (curBound)
                                                                  GlyphIcon(
                                                                    AppGlyphs
                                                                        .check,
                                                                    size: 14,
                                                                    color:
                                                                        _cWht,
                                                                  ),
                                                                Flexible(
                                                                  child: Text(
                                                                    s.label,
                                                                    maxLines: 1,
                                                                    overflow:
                                                                        TextOverflow
                                                                            .ellipsis,
                                                                    style: _sC1(c).copyWith(
                                                                      color:
                                                                          curBound
                                                                          ? _cWht
                                                                          : _fg(
                                                                              c,
                                                                            ),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                          Text(
                                                            rcCnt > 0
                                                                ? '$rcCnt 节点'
                                                                : '无该国节点',
                                                            style:
                                                                _sC2(
                                                                  c,
                                                                  b: false,
                                                                ).copyWith(
                                                                  color:
                                                                      curBound
                                                                      ? _cWht.withValues(
                                                                          alpha:
                                                                              0.88,
                                                                        )
                                                                      : _mu(c),
                                                                ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            );
                                          }(),
                                      ],
                                    ),
                                  ),
                                ),
                            ] else
                              DecoratedBox(
                                decoration: _blockDeco(c, r: 14),
                                child: Padding(
                                  padding: _ehv(12, 9),
                                  child: _txt(
                                    c,
                                    '当前为单独订阅模式（点选上方「混用订阅」圆点即可启用上方已勾选的混用池）',
                                    cap: true,
                                  ),
                                ),
                              ),
                            _bentoActionTile(
                              c,
                              glyph: AppGlyphs.sync,
                              label: _syncingAll ? '正在同步全部订阅...' : '全部更新',
                              onTap: _syncingAll ? null : _doSyncAll,
                              solid: true,
                              height: 44,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        if (richSubs.isEmpty)
          DecoratedBox(
            decoration: _cardDeco(c),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                spacing: 12,
                children: <Widget>[
                  Text('暂无订阅', style: _sSb(c)),
                  _pBtn(
                    c,
                    '导入订阅',
                    _openImportModal,
                    glyph: AppGlyphs.add,
                    solid: true,
                    height: 38,
                  ),
                ],
              ),
            ),
          )
        else ...<Widget>[
          Padding(
            padding: _ehv(4, 0),
            child: Row(
              mainAxisAlignment: _mSB,
              children: <Widget>[
                GestureDetector(
                  behavior: _hOp,
                  onTap: () =>
                      _upd(() => _collapseSingleSubs = !_collapseSingleSubs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: <Widget>[
                      GlyphIcon(
                        _collapseSingleSubs
                            ? AppGlyphs.chevronForward
                            : AppGlyphs.chevronDown,
                        size: 14,
                        color: _mu(c),
                      ),
                      Text(
                        '单独订阅 (${richSubs.length})',
                        style: _sC1(c).copyWith(color: _mu(c)),
                      ),
                      _badge(c, '单选互斥', _cN),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 14,
                  children: <Widget>[
                    if (!_collapseSingleSubs)
                      GestureDetector(
                        behavior: _hOp,
                        onTap: () => _upd(() {
                          if (anySubExpanded) {
                            _expandedSubIds.clear();
                          } else {
                            for (final s in richSubs) {
                              _expandedSubIds.add(s.id);
                            }
                          }
                        }),
                        child: Text(
                          anySubExpanded ? '收纳详情' : '展开详情',
                          style: _sC1(c).copyWith(color: dk ? _cD : _cB),
                        ),
                      ),
                    GestureDetector(
                      behavior: _hOp,
                      onTap: () => _upd(
                        () => _collapseSingleSubs = !_collapseSingleSubs,
                      ),
                      child: Text(
                        _collapseSingleSubs ? '展开列表' : '收纳列表',
                        style: _sC1(c).copyWith(color: _mu(c)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 230),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _collapseSingleSubs
                ? const SizedBox(width: double.infinity)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: <Widget>[
                      for (var idx = 0; idx < richSubs.length; idx++)
                        _subItemCard(
                          c,
                          st,
                          richSubs[idx],
                          idx,
                          richSubs.length,
                          allIds,
                          allRegCodes,
                          isDesktop,
                        ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  Widget _subItemCard(
    BuildContext c,
    GuardianState st,
    SubRichItem s,
    int idx,
    int totalLen,
    List<int> allIds,
    List<String> allRegCodes,
    bool isDesktop,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    final isActive = !st.mergeSubs && s.selected;
    final isExpanded = _expandedSubIds.contains(s.id);
    final ratio = s.totalBytes > 0
        ? (s.usedBytes / s.totalBytes).clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final expDt = s.expireSec > 0
        ? DateTime.fromMillisecondsSinceEpoch(s.expireSec * 1000)
        : null;
    final daysLeft = expDt != null
        ? math.max(0, expDt.difference(DateTime.now()).inDays)
        : -1;
    final nearLim = ratio >= 0.80 || (daysLeft >= 0 && daysLeft <= 7);
    final expStr = expDt != null ? '剩 $daysLeft 天' : '长期';
    final myCountries = <String>[
      for (final rc in allRegCodes)
        if (st.countrySubPref[rc] == s.id) rc,
    ];
    final bindOpen = _bindPopSubId == s.id;
    final popCols = isDesktop ? 5 : 3;
    final popRows = <Widget>[];
    if (bindOpen && allRegCodes.isNotEmpty) {
      for (var i = 0; i < allRegCodes.length; i += popCols) {
        final chunk = allRegCodes.skip(i).take(popCols).toList();
        popRows.add(
          Row(
            spacing: 8,
            children: <Widget>[
              for (final rc in chunk)
                Expanded(
                  child: () {
                    final isMine = st.countrySubPref[rc] == s.id;
                    final cCnt = _FB.subRegNodeCounts[s.id]?[rc] ?? 0;
                    return _countryPickerTile(
                      c,
                      code: rc,
                      metaText: cCnt > 0 ? '$cCnt节点' : '',
                      selected: isMine,
                      onTap: () {
                        unawaited(ntf.setCountrySubPref(rc, isMine ? 0 : s.id));
                        _showBottomToast(
                          isMine
                              ? '已解除「${_cleanRegName(rc)}」优先绑定'
                              : '${_cleanRegName(rc)} → 优先走「${s.label}」',
                          'success',
                        );
                      },
                    );
                  }(),
                ),
              for (var k = chunk.length; k < popCols; k++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }
    Future<void> onToggleSub() async {
      await ntf.selectSingleSub(s.id);
      if (mounted) {
        _showBottomToast('已单选启用「${s.label}」（仅使用该订阅 ${s.nodes} 节点）', 'success');
      }
    }

    void toggleExpand() {
      _upd(() {
        if (!_expandedSubIds.remove(s.id)) {
          _expandedSubIds.add(s.id);
        }
      });
    }

    return Opacity(
      opacity: isActive ? 1.0 : 0.76,
      child: DecoratedBox(
        decoration: _cardDeco(
          c,
          border: isActive ? _cD.withValues(alpha: dk ? 0.30 : 0.24) : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: isExpanded ? 15 : 13,
          ),
          child: AnimatedSize(
            duration: const Duration(milliseconds: 230),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 12,
              children: <Widget>[
                GestureDetector(
                  behavior: _hOp,
                  onTap: toggleExpand,
                  child: Row(
                    mainAxisAlignment: _mSB,
                    spacing: 10,
                    children: <Widget>[
                      Expanded(
                        child: Row(
                          spacing: 10,
                          children: <Widget>[
                            _frontRadio(
                              c,
                              isActive,
                              () => unawaited(onToggleSub()),
                            ),
                            Flexible(
                              child: Text(
                                s.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: _sSb(c),
                              ),
                            ),
                            _badge(
                              c,
                              isActive
                                  ? '使用中 · ${s.nodes}节点'
                                  : (!isExpanded && s.totalBytes > 0
                                        ? '${s.nodes}节点 · $pct%'
                                        : '${s.nodes}节点'),
                              isActive
                                  ? _cP
                                  : (nearLim && !isExpanded ? _cW : _cN),
                              dot: isActive,
                            ),
                          ],
                        ),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: <Widget>[
                          if (!isExpanded && myCountries.isNotEmpty)
                            _badge(c, myCountries.take(2).join('/'), _cD),
                          _iconBtn(
                            c,
                            AppGlyphs.sync,
                            s.updating
                                ? null
                                : () => unawaited(_doSyncOne(s.id)),
                            active: s.updating,
                            activeColor: _cD,
                          ),
                          _iconBtn(
                            c,
                            isExpanded
                                ? AppGlyphs.chevronUp
                                : AppGlyphs.chevronDown,
                            toggleExpand,
                            active: isExpanded,
                            activeColor: _cD,
                          ),
                          _iconBtn(
                            c,
                            AppGlyphs.close,
                            () => _askDeleteSub(s.id, s.label),
                            activeColor: _cR,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (isExpanded)
                  DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(
                          color: _fg(c).withValues(alpha: dk ? 0.07 : 0.06),
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: _caS,
                        spacing: 11,
                        children: <Widget>[
                          if (s.totalBytes > 0) ...<Widget>[
                            Row(
                              mainAxisAlignment: _mSB,
                              children: <Widget>[
                                _txt(
                                  c,
                                  '${fmtBytes(s.usedBytes)} / ${fmtBytes(s.totalBytes)} ($pct%)',
                                  cap: true,
                                  b: true,
                                ),
                                _txt(
                                  c,
                                  '$expStr · ${_fmtAgo(s.lastUpdateMs)}',
                                  cap: true,
                                  b: nearLim,
                                  col: nearLim ? _cW : null,
                                ),
                              ],
                            ),
                            ClipRSuperellipse(
                              borderRadius: BorderRadius.circular(99),
                              child: SizedBox(
                                height: 6,
                                width: double.infinity,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(color: _subBg(c)),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: FractionallySizedBox(
                                      widthFactor: ratio,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          gradient: nearLim ? null : _gPri,
                                          color: nearLim ? _cW : null,
                                        ),
                                        child: const SizedBox(height: 6),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ] else
                            _txt(
                              c,
                              '${s.fileName} · ${_fmtAgo(s.lastUpdateMs)}',
                              cap: true,
                            ),
                          Row(
                            mainAxisAlignment: _mSB,
                            spacing: 8,
                            children: <Widget>[
                              if (st.mergeSubs && allRegCodes.isNotEmpty)
                                Expanded(
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    crossAxisAlignment: _wC,
                                    children: <Widget>[
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        spacing: 4,
                                        children: <Widget>[
                                          GlyphIcon(
                                            AppGlyphs.target,
                                            size: 13.5,
                                            color: dk ? _cD : _cB,
                                          ),
                                          Text(
                                            '国家优先',
                                            style: _sC1(
                                              c,
                                            ).copyWith(color: dk ? _cD : _cB),
                                          ),
                                        ],
                                      ),
                                      for (final rc in myCountries)
                                        DecoratedBox(
                                          decoration: _rBox(
                                            _cD.withValues(
                                              alpha: dk ? 0.16 : 0.10,
                                            ),
                                            10,
                                            border: _cD.withValues(alpha: 0.32),
                                          ),
                                          child: SizedBox(
                                            height: 27,
                                            child: Padding(
                                              padding: _ehv(8, 0),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                spacing: 5,
                                                children: <Widget>[
                                                  _isoTag(c, rc),
                                                  Text(
                                                    _cleanRegName(rc),
                                                    style: _sC1(c),
                                                  ),
                                                  GestureDetector(
                                                    behavior: _hOp,
                                                    onTap: () {
                                                      unawaited(
                                                        ntf.setCountrySubPref(
                                                          rc,
                                                          0,
                                                        ),
                                                      );
                                                      _showBottomToast(
                                                        '已解除「${_cleanRegName(rc)}」优先绑定',
                                                        'info',
                                                      );
                                                    },
                                                    child: GlyphIcon(
                                                      AppGlyphs.close,
                                                      size: 12,
                                                      color: _cR,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      _pBtn(
                                        c,
                                        bindOpen ? '收起' : '绑定国家',
                                        () => _upd(
                                          () => _bindPopSubId = bindOpen
                                              ? 0
                                              : s.id,
                                        ),
                                        glyph: bindOpen ? null : AppGlyphs.add,
                                        solid: bindOpen,
                                        height: 28,
                                        radius: 10,
                                      ),
                                    ],
                                  ),
                                )
                              else
                                const Spacer(),
                              if (totalLen > 1)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 6,
                                  children: <Widget>[
                                    _iconBtn(
                                      c,
                                      AppGlyphs.arrowUp,
                                      idx <= 0
                                          ? null
                                          : () => unawaited(
                                              _FB.reorderSub(_gRef, s.id, -1),
                                            ),
                                      size: 32,
                                    ),
                                    _iconBtn(
                                      c,
                                      AppGlyphs.arrowDown,
                                      idx >= totalLen - 1
                                          ? null
                                          : () => unawaited(
                                              _FB.reorderSub(_gRef, s.id, 1),
                                            ),
                                      size: 32,
                                    ),
                                  ],
                                ),
                            ],
                          ),
                          if (bindOpen && popRows.isNotEmpty)
                            DecoratedBox(
                              decoration: _rBox(
                                _subBg(c),
                                18,
                                border: _fg(
                                  c,
                                ).withValues(alpha: dk ? 0.07 : 0.05),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Column(spacing: 8, children: popRows),
                              ),
                            ),
                          Row(
                            spacing: 8,
                            children: <Widget>[
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.sync,
                                  label: s.updating ? '同步中...' : '立即更新',
                                  onTap: s.updating
                                      ? null
                                      : () => unawaited(_doSyncOne(s.id)),
                                  height: 44,
                                ),
                              ),
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.sliders,
                                  label: '编辑与覆写',
                                  onTap: () =>
                                      unawaited(_openSubModal(s, 'edit')),
                                  solid: true,
                                  height: 44,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSubEditModal(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
    bool run,
  ) {
    final cur =
        richSubs.where((x) => x.id == _subId).firstOrNull ??
        (richSubs.isNotEmpty ? richSubs.first : null);
    if (cur == null) return const SizedBox.shrink();
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    final kbB = MediaQuery.viewInsetsOf(c).bottom;
    final isUrl = cur.typeKind == 'url';
    final ratio = cur.totalBytes > 0
        ? (cur.usedBytes / cur.totalBytes).clamp(0.0, 1.0)
        : 0.0;
    final pct = (ratio * 100).round();
    final expDt = cur.expireSec > 0
        ? DateTime.fromMillisecondsSinceEpoch(cur.expireSec * 1000)
        : null;
    final daysLeft = expDt != null
        ? math.max(0, expDt.difference(DateTime.now()).inDays)
        : -1;
    final allRegs = _cfgRegs(st);
    final isWideModal = MediaQuery.sizeOf(c).width >= 680;
    final regCols = isWideModal ? 5 : 3;
    final regPickerRows = <Widget>[];
    for (var i = 0; i < allRegs.length; i += regCols) {
      final chunk = allRegs.skip(i).take(regCols).toList();
      regPickerRows.add(
        Row(
          spacing: 8,
          children: <Widget>[
            for (final rc in chunk)
              Expanded(
                child: () {
                  final mine = st.countrySubPref[rc] == cur.id;
                  final cCnt = _FB.subRegNodeCounts[cur.id]?[rc] ?? 0;
                  return _countryPickerTile(
                    c,
                    code: rc,
                    metaText: cCnt > 0 ? '$cCnt节点' : '',
                    selected: mine,
                    onTap: () =>
                        unawaited(ntf.setCountrySubPref(rc, mine ? 0 : cur.id)),
                  );
                }(),
              ),
            for (var k = chunk.length; k < regCols; k++)
              const Expanded(child: SizedBox()),
          ],
        ),
      );
    }
    Widget tabBtn(String id, Glyph glyph, String lbl) {
      final sel = _subTab == id;
      return Expanded(
        child: _bentoActionTile(
          c,
          glyph: glyph,
          label: lbl,
          onTap: () => _upd(() {
            _subTab = id;
            _subConfirmDel = false;
            _subErr = '';
          }),
          solid: sel,
          height: 38,
          customRadius: BorderRadius.circular(14),
        ),
      );
    }

    Widget statBox(String lbl, String val) => Expanded(
      child: DecoratedBox(
        decoration: _blockDeco(c, r: 18),
        child: SizedBox(
          height: 70,
          child: Padding(
            padding: _ehv(12, 10),
            child: Column(
              mainAxisAlignment: _mSB,
              crossAxisAlignment: _caS,
              children: <Widget>[
                _txt(c, lbl, cap: true, maxLines: 1),
                Text(
                  val,
                  style: AppTextStyle.headline
                      .of(c, emphasized: true)
                      .copyWith(
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              _upd(() => _subOpen = false);
            },
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(12, 12, 12, math.max(12.0, kbB + 8)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580, maxHeight: 670),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(28),
                child: Surface(
                  color: _cardBg(c),
                  child: DecoratedBox(
                    decoration: _rBox(
                      _cardBg(c),
                      28,
                      border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                      shadows: _e2Shadows(c),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
                          child: Row(
                            mainAxisAlignment: _mSB,
                            spacing: 8,
                            children: <Widget>[
                              Expanded(
                                child: Row(
                                  spacing: 8,
                                  children: <Widget>[
                                    DecoratedBox(
                                      decoration: _rBox(
                                        _cD.withValues(alpha: dk ? 0.16 : 0.10),
                                        10,
                                      ),
                                      child: SizedBox.square(
                                        dimension: 30,
                                        child: Center(
                                          child: GlyphIcon(
                                            AppGlyphs.profiles,
                                            size: 16,
                                            color: dk ? _cD : _cB,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Flexible(
                                      child: Text(
                                        cur.label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyle.headline.of(
                                          c,
                                          emphasized: true,
                                        ),
                                      ),
                                    ),
                                    _badge(
                                      c,
                                      isUrl
                                          ? 'URL'
                                          : (cur.typeKind == 'custom'
                                                ? '自定义'
                                                : 'YAML'),
                                      isUrl ? _cB : _cV,
                                    ),
                                  ],
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 6,
                                children: <Widget>[
                                  _iconBtn(
                                    c,
                                    AppGlyphs.sync,
                                    cur.updating
                                        ? null
                                        : () => unawaited(_doSyncOne(cur.id)),
                                    active: true,
                                    activeColor: _cD,
                                  ),
                                  _iconBtn(c, AppGlyphs.close, () {
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    _upd(() => _subOpen = false);
                                  }),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                          child: DecoratedBox(
                            decoration: _blockDeco(c, r: 16),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: Row(
                                spacing: 4,
                                children: <Widget>[
                                  tabBtn('edit', AppGlyphs.sliders, '基本设置'),
                                  tabBtn('detail', AppGlyphs.layers, '套餐统计'),
                                  tabBtn('extend', AppGlyphs.code, '源码覆写'),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 13,
                              children: <Widget>[
                                if (_subErr.isNotEmpty)
                                  DecoratedBox(
                                    decoration: _rBox(
                                      _cR.withValues(alpha: 0.14),
                                      14,
                                      border: _cR.withValues(alpha: 0.36),
                                    ),
                                    child: Padding(
                                      padding: _ehv(12, 9),
                                      child: Row(
                                        spacing: 8,
                                        children: <Widget>[
                                          GlyphIcon(
                                            AppGlyphs.warning,
                                            size: 15,
                                            color: _cR,
                                          ),
                                          Expanded(
                                            child: Text(
                                              _subErr,
                                              style: _sC1(
                                                c,
                                              ).copyWith(color: _cR),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                if (_subTab == 'edit') ...<Widget>[
                                  Column(
                                    crossAxisAlignment: _caS,
                                    spacing: 6,
                                    children: <Widget>[
                                      Text('订阅名称', style: _sC1(c)),
                                      _inp(
                                        c,
                                        _subNameCtrl,
                                        _subNameFocus,
                                        '输入显示名称',
                                        _subNameCtrl.text,
                                        (_) => _upd(() => _subErr = ''),
                                      ),
                                    ],
                                  ),
                                  if (isUrl) ...<Widget>[
                                    Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 6,
                                      children: <Widget>[
                                        Row(
                                          mainAxisAlignment: _mSB,
                                          children: <Widget>[
                                            Text('订阅地址 (URL)', style: _sC1(c)),
                                            Row(
                                              spacing: 12,
                                              children: <Widget>[
                                                GestureDetector(
                                                  behavior: _hOp,
                                                  onTap: () {
                                                    Clipboard.setData(
                                                      ClipboardData(
                                                        text: _subUrlCtrl.text
                                                            .trim(),
                                                      ),
                                                    );
                                                    _showBottomToast(
                                                      '已复制订阅链接',
                                                      'success',
                                                    );
                                                  },
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    spacing: 4,
                                                    children: <Widget>[
                                                      GlyphIcon(
                                                        AppGlyphs.copy,
                                                        size: 13,
                                                        color: dk ? _cD : _cB,
                                                      ),
                                                      Text(
                                                        '复制',
                                                        style: _sC1(c).copyWith(
                                                          color: dk ? _cD : _cB,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                GestureDetector(
                                                  behavior: _hOp,
                                                  onTap: () => _upd(
                                                    () => _subShowQr =
                                                        !_subShowQr,
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    spacing: 4,
                                                    children: <Widget>[
                                                      GlyphIcon(
                                                        AppGlyphs.qrCode,
                                                        size: 13,
                                                        color: dk ? _cD : _cB,
                                                      ),
                                                      Text(
                                                        _subShowQr
                                                            ? '收起二维码'
                                                            : '二维码',
                                                        style: _sC1(c).copyWith(
                                                          color: dk ? _cD : _cB,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                        _inp(
                                          c,
                                          _subUrlCtrl,
                                          _subUrlFocus,
                                          'https://...',
                                          _subUrlCtrl.text,
                                          (_) => _upd(() => _subErr = ''),
                                        ),
                                        if (_subShowQr &&
                                            _subUrlCtrl.text.trim().isNotEmpty)
                                          DecoratedBox(
                                            decoration: _blockDeco(c, r: 18),
                                            child: Padding(
                                              padding: const EdgeInsets.all(12),
                                              child: Row(
                                                spacing: 12,
                                                children: <Widget>[
                                                  ClipRSuperellipse(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    child: ColoredBox(
                                                      color: _cWht,
                                                      child: Padding(
                                                        padding:
                                                            const EdgeInsets.all(
                                                              6,
                                                            ),
                                                        child: QrCodeView(
                                                          data: _subUrlCtrl.text
                                                              .trim(),
                                                          size: 84,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment: _caS,
                                                      spacing: 8,
                                                      children: <Widget>[
                                                        _txt(
                                                          c,
                                                          _subUrlCtrl.text
                                                              .trim(),
                                                          cap: true,
                                                          maxLines: 3,
                                                        ),
                                                        _pBtn(
                                                          c,
                                                          '全屏二维码',
                                                          () => _FB.showSubQr(
                                                            _subNameCtrl.text
                                                                .trim(),
                                                            _subUrlCtrl.text
                                                                .trim(),
                                                          ),
                                                          glyph:
                                                              AppGlyphs.qrCode,
                                                          height: 32,
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    DecoratedBox(
                                      decoration: _blockDeco(c, r: 18),
                                      child: Padding(
                                        padding: const EdgeInsets.all(13),
                                        child: Column(
                                          crossAxisAlignment: _caS,
                                          spacing: 10,
                                          children: <Widget>[
                                            Row(
                                              mainAxisAlignment: _mSB,
                                              children: <Widget>[
                                                Text('自动定时更新', style: _sC1(c)),
                                                _sw(
                                                  _subAuto,
                                                  _cP,
                                                  () => _upd(
                                                    () => _subAuto = !_subAuto,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            if (_subAuto)
                                              Row(
                                                mainAxisAlignment: _mSB,
                                                children: <Widget>[
                                                  _txt(
                                                    c,
                                                    '更新间隔（分钟）',
                                                    cap: true,
                                                  ),
                                                  SizedBox(
                                                    width: 108,
                                                    child: _inp(
                                                      c,
                                                      _subIntCtrl,
                                                      _subIntFocus,
                                                      '180',
                                                      _subIntCtrl.text,
                                                      (_) => _upd(
                                                        () => _subErr = '',
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ] else
                                    DecoratedBox(
                                      decoration: _blockDeco(c, r: 18),
                                      child: Padding(
                                        padding: const EdgeInsets.all(13),
                                        child: Row(
                                          mainAxisAlignment: _mSB,
                                          children: <Widget>[
                                            Flexible(
                                              child: Text(
                                                cur.fileName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: _sC1(c),
                                              ),
                                            ),
                                            _pBtn(
                                              c,
                                              '编辑源码',
                                              () => _upd(
                                                () => _subTab = 'extend',
                                              ),
                                              glyph: AppGlyphs.code,
                                              solid: true,
                                              height: 32,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  if (st.mergeSubs && allRegs.isNotEmpty)
                                    DecoratedBox(
                                      decoration: _blockDeco(c, r: 18),
                                      child: Padding(
                                        padding: const EdgeInsets.all(13),
                                        child: Column(
                                          crossAxisAlignment: _caS,
                                          spacing: 10,
                                          children: <Widget>[
                                            Row(
                                              spacing: 6,
                                              children: <Widget>[
                                                GlyphIcon(
                                                  AppGlyphs.target,
                                                  size: 14,
                                                  color: dk ? _cD : _cB,
                                                ),
                                                Text(
                                                  '优先代理国家',
                                                  style: _sC1(c).copyWith(
                                                    color: dk ? _cD : _cB,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            ...regPickerRows,
                                          ],
                                        ),
                                      ),
                                    ),
                                  Column(
                                    crossAxisAlignment: _caS,
                                    spacing: 6,
                                    children: <Widget>[
                                      Text('Age 私钥（选填）', style: _sC1(c)),
                                      _inp(
                                        c,
                                        _subAgeCtrl,
                                        _subAgeFocus,
                                        'AGE-SECRET-KEY-1...',
                                        _subAgeCtrl.text,
                                        (_) => _upd(() {}),
                                      ),
                                    ],
                                  ),
                                ] else if (_subTab == 'detail') ...<Widget>[
                                  Row(
                                    spacing: 8,
                                    children: <Widget>[
                                      statBox('代理组', '${cur.groups}'),
                                      statBox('可用节点', '${cur.nodes}'),
                                    ],
                                  ),
                                  Row(
                                    spacing: 8,
                                    children: <Widget>[
                                      statBox('分流规则', '${cur.rules}'),
                                      statBox('Provider', '${cur.providers}'),
                                    ],
                                  ),
                                  if (cur.totalBytes > 0)
                                    DecoratedBox(
                                      decoration: _blockDeco(c, r: 18),
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment: _caS,
                                          spacing: 8,
                                          children: <Widget>[
                                            Row(
                                              mainAxisAlignment: _mSB,
                                              children: <Widget>[
                                                Text('套餐流量', style: _sC1(c)),
                                                Text(
                                                  '${fmtBytes(cur.usedBytes)} / ${fmtBytes(cur.totalBytes)} ($pct%)',
                                                  style: _sC1(c),
                                                ),
                                              ],
                                            ),
                                            ClipRSuperellipse(
                                              borderRadius:
                                                  BorderRadius.circular(99),
                                              child: SizedBox(
                                                height: 6,
                                                width: double.infinity,
                                                child: DecoratedBox(
                                                  decoration: BoxDecoration(
                                                    color: _subBg(c),
                                                  ),
                                                  child: Align(
                                                    alignment:
                                                        Alignment.centerLeft,
                                                    child: FractionallySizedBox(
                                                      widthFactor: ratio,
                                                      child: DecoratedBox(
                                                        decoration:
                                                            BoxDecoration(
                                                              gradient: _gPri,
                                                            ),
                                                        child: const SizedBox(
                                                          height: 6,
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                            Row(
                                              mainAxisAlignment: _mSB,
                                              children: <Widget>[
                                                _txt(
                                                  c,
                                                  expDt != null
                                                      ? '到期 ${expDt.year}-${expDt.month.toString().padLeft(2, "0")}-${expDt.day.toString().padLeft(2, "0")} ($daysLeft天)'
                                                      : '长期有效',
                                                  cap: true,
                                                ),
                                                _txt(
                                                  c,
                                                  '同步 ${_fmtAgo(cur.lastUpdateMs)}',
                                                  cap: true,
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  Row(
                                    spacing: 8,
                                    children: <Widget>[
                                      Expanded(
                                        child: _bentoActionTile(
                                          c,
                                          glyph: AppGlyphs.code,
                                          label: '查看源码',
                                          onTap: () =>
                                              _upd(() => _subTab = 'extend'),
                                          height: 46,
                                        ),
                                      ),
                                      Expanded(
                                        child: _bentoActionTile(
                                          c,
                                          glyph: AppGlyphs.export,
                                          label: '导出 YAML',
                                          onTap: () => unawaited(
                                            _FB.exportSubYaml(
                                              cur.id,
                                              cur.fileName,
                                            ),
                                          ),
                                          height: 46,
                                        ),
                                      ),
                                      Expanded(
                                        child: _bentoActionTile(
                                          c,
                                          glyph: AppGlyphs.delete,
                                          label: _subConfirmDel
                                              ? '确认删除'
                                              : '删除订阅',
                                          onTap: () async {
                                            if (!_subConfirmDel) {
                                              _upd(() => _subConfirmDel = true);
                                              return;
                                            }
                                            final delName = cur.label;
                                            _upd(() => _subOpen = false);
                                            await _FB.deleteSubById(
                                              _gRef,
                                              cur.id,
                                            );
                                            _showBottomToast(
                                              '已删除「$delName」',
                                              'info',
                                            );
                                          },
                                          solid: _subConfirmDel,
                                          active: true,
                                          activeColor: _cR,
                                          height: 46,
                                        ),
                                      ),
                                    ],
                                  ),
                                ] else ...<Widget>[
                                  Row(
                                    spacing: 4,
                                    children: <Widget>[
                                      Expanded(
                                        child: _bentoActionTile(
                                          c,
                                          glyph: AppGlyphs.rules,
                                          label: '标准规则覆写',
                                          onTap: () =>
                                              _upd(() => _subExt = 'standard'),
                                          solid: _subExt == 'standard',
                                          height: 44,
                                          customRadius: _subExt == 'standard'
                                              ? BorderRadius.circular(18)
                                              : const BorderRadius.horizontal(
                                                  left: Radius.circular(18),
                                                  right: Radius.circular(8),
                                                ),
                                        ),
                                      ),
                                      Expanded(
                                        child: _bentoActionTile(
                                          c,
                                          glyph: AppGlyphs.code,
                                          label: 'JS 脚本覆写',
                                          onTap: () =>
                                              _upd(() => _subExt = 'script'),
                                          solid: _subExt == 'script',
                                          height: 44,
                                          customRadius: _subExt == 'script'
                                              ? BorderRadius.circular(18)
                                              : const BorderRadius.horizontal(
                                                  left: Radius.circular(8),
                                                  right: Radius.circular(18),
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: _caS,
                                    spacing: 6,
                                    children: <Widget>[
                                      Row(
                                        mainAxisAlignment: _mSB,
                                        children: <Widget>[
                                          Text('YAML 源码', style: _sC1(c)),
                                          if (_subYamlTrunc)
                                            _badge(c, '文件过大 · 仅预览', _cW)
                                          else if (_subYamlDirty)
                                            _badge(c, '已修改', _cW),
                                        ],
                                      ),
                                      DecoratedBox(
                                        decoration: _blockDeco(c, r: 16),
                                        child: Padding(
                                          padding: _ehv(13, 11),
                                          child: TextField(
                                            key: ValueKey<Object>(_subYamlCtrl),
                                            controller: _subYamlCtrl,
                                            focusNode: _subYamlFocus,
                                            readOnly: _subYamlTrunc,
                                            maxLines: 8,
                                            minLines: 5,
                                            autocorrect: false,
                                            onChanged: (_) {
                                              if (!_subYamlDirty) {
                                                _upd(
                                                  () => _subYamlDirty = true,
                                                );
                                              }
                                            },
                                            cursorColor: _cB,
                                            style: AppTextStyle.caption1
                                                .of(c)
                                                .copyWith(color: _fg(c)),
                                            decoration:
                                                InputDecoration.collapsed(
                                                  border: const NoInputBorder(),
                                                  hintText: 'proxies: ...',
                                                  hintStyle: AppTextStyle
                                                      .caption1
                                                      .of(c)
                                                      .copyWith(color: _mu(c)),
                                                ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: _fg(c).withValues(alpha: 0.08),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: _ehv(18, 12),
                            child: Row(
                              mainAxisAlignment: _mSB,
                              children: <Widget>[
                                _pBtn(c, '取消', () {
                                  FocusManager.instance.primaryFocus?.unfocus();
                                  _upd(() => _subOpen = false);
                                }, height: 38),
                                Row(
                                  spacing: 8,
                                  children: <Widget>[
                                    _pBtn(
                                      c,
                                      _subSaving ? '保存中' : '保存',
                                      _subSaving
                                          ? null
                                          : () => unawaited(
                                              _doSaveSub(cur, false),
                                            ),
                                      active: true,
                                      activeColor: _cB,
                                      height: 38,
                                    ),
                                    _pBtn(
                                      c,
                                      _subSaving ? '同步中' : '保存并更新',
                                      _subSaving
                                          ? null
                                          : () => unawaited(
                                              _doSaveSub(cur, true),
                                            ),
                                      glyph: AppGlyphs.sync,
                                      solid: true,
                                      activeColor: _cB,
                                      height: 38,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCountryPage(
    BuildContext c,
    GuardianState st,
    List<SubRichItem> richSubs,
    bool isDesktop,
  ) {
    final allCodes = _cfgRegs(st);
    final byCode = <String, RegionBucket>{for (final r in st.regs) r.code: r};
    final buckets = <RegionBucket>[
      for (final code in allCodes)
        byCode[code] ??
            (
              code: code,
              label: _FB.regLblOf(code),
              nodes: const <String>[],
              bestMs: 0,
            ),
    ];
    final appsByCountry = <String, List<AppRuleEntry>>{};
    for (final w in st.appRules) {
      if (w.exit == 'DIRECT' || w.exit == 'FOLLOW') continue;
      (appsByCountry[w.exit] ??= <AppRuleEntry>[]).add(w);
    }
    final topActive = buckets.where((b) {
      final hasApps = (appsByCountry[b.code]?.isNotEmpty ?? false);
      final hasExtras = (_FB.countryExtraRoutes[b.code]?.isNotEmpty ?? false);
      final hasPref = (st.countrySubPref[b.code] ?? 0) > 0;
      return hasApps || hasExtras || hasPref;
    }).toList();
    final usedList = topActive.isNotEmpty
        ? topActive
        : buckets.take(4).toList();
    for (final b in buckets.take(4)) {
      if (!usedList.any((x) => x.code == b.code)) usedList.add(b);
    }
    final q = _cQ.trim().toLowerCase();
    final sourceList = (_cShowAll || q.isNotEmpty) ? buckets : usedList;
    final visible = sourceList.where((b) {
      if (q.isEmpty) return true;
      final apps = appsByCountry[b.code] ?? const <AppRuleEntry>[];
      final hay =
          '${b.label} ${b.code} ${apps.map((a) => "${a.label} ${a.pkg} ${a.exe}").join(" ")}'
              .toLowerCase();
      return hay.contains(q);
    }).toList();
    final totalBound = st.appRules
        .where((w) => w.exit != 'DIRECT' && w.exit != 'FOLLOW')
        .length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 12,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  spacing: 8,
                  children: <Widget>[
                    Flexible(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: _wC,
                        children: <Widget>[
                          _pBtn(
                            c,
                            '常用 (${usedList.length})',
                            () => _upd(() => _cShowAll = false),
                            solid: !_cShowAll,
                            height: 36,
                          ),
                          _pBtn(
                            c,
                            '全部 (${buckets.length})',
                            () => _upd(() => _cShowAll = true),
                            solid: _cShowAll,
                            height: 36,
                          ),
                          _badge(c, '已绑 $totalBound 款', _cN),
                        ],
                      ),
                    ),
                    _pBtn(
                      c,
                      '添加应用',
                      () => _openCountryPicker(
                        st,
                        buckets.isNotEmpty ? buckets.first.code : 'PH',
                      ),
                      glyph: AppGlyphs.add,
                      solid: true,
                      height: 36,
                    ),
                  ],
                ),
                _inp(
                  c,
                  _cSearchCtrl,
                  _cSearchFocus,
                  '搜索国家或应用...',
                  _cQ,
                  (v) => _upd(() => _cQ = v),
                ),
              ],
            ),
          ),
        ),
        if (visible.isEmpty)
          DecoratedBox(
            decoration: _cardDeco(c),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Center(child: _txt(c, '无匹配国家', cap: true)),
            ),
          )
        else
          for (final bk in visible)
            _countryWhitelistCard(
              c,
              st,
              bk,
              appsByCountry[bk.code] ?? const <AppRuleEntry>[],
              allCodes,
              richSubs,
              byCode,
              isDesktop,
            ),
      ],
    );
  }

  Widget _countryWhitelistCard(
    BuildContext c,
    GuardianState st,
    RegionBucket bk,
    List<AppRuleEntry> apps,
    List<String> allCodes,
    List<SubRichItem> richSubs,
    Map<String, RegionBucket> byCode,
    bool isDesktop,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    final extras = _FB.countryExtraRoutes[bk.code] ?? const <String>[];
    final mode = _FB.countryRouteMode[bk.code] ?? 'failover';
    final addOpen = _addRouteFor == bk.code;
    final remainCodes = allCodes
        .where((rc) => rc != bk.code && !extras.contains(rc))
        .toList();
    final prefId = st.countrySubPref[bk.code] ?? 0;
    final prefSub = prefId > 0
        ? richSubs.where((s) => s.id == prefId).firstOrNull
        : null;
    final remCols = isDesktop ? 5 : 3;
    final remRows = <Widget>[];
    if (addOpen && remainCodes.isNotEmpty) {
      for (var i = 0; i < remainCodes.length; i += remCols) {
        final chunk = remainCodes.skip(i).take(remCols).toList();
        remRows.add(
          Row(
            spacing: 8,
            children: <Widget>[
              for (final rc in chunk)
                Expanded(
                  child: _countryPickerTile(
                    c,
                    code: rc,
                    metaText: (byCode[rc]?.bestMs ?? 0) > 0
                        ? '${byCode[rc]!.bestMs}ms'
                        : '+',
                    selected: false,
                    onTap: () {
                      _upd(() => _addRouteFor = '');
                      unawaited(ntf.addCountryExtraRoute(bk.code, rc));
                    },
                  ),
                ),
              for (var k = chunk.length; k < remCols; k++)
                const Expanded(child: SizedBox()),
            ],
          ),
        );
      }
    }
    return DecoratedBox(
      decoration: _cardDeco(
        c,
        border: apps.isNotEmpty
            ? _cD.withValues(alpha: dk ? 0.30 : 0.22)
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: _caS,
          spacing: 12,
          children: <Widget>[
            Row(
              mainAxisAlignment: _mSB,
              spacing: 8,
              children: <Widget>[
                Expanded(
                  child: Row(
                    spacing: 10,
                    children: <Widget>[
                      DecoratedBox(
                        decoration: _rBox(
                          _cD.withValues(alpha: dk ? 0.16 : 0.10),
                          12,
                          border: _cD.withValues(alpha: 0.28),
                        ),
                        child: SizedBox.square(
                          dimension: 38,
                          child: Center(
                            child: Text(
                              bk.code.toUpperCase(),
                              style: _sC1(c).copyWith(color: dk ? _cD : _cB),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: _caS,
                          spacing: 2,
                          children: <Widget>[
                            Row(
                              spacing: 6,
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    _cleanRegName(bk.code),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _sSb(c),
                                  ),
                                ),
                                _badge(c, '${bk.nodes.length} 节点', _cN),
                              ],
                            ),
                            if (bk.bestMs > 0)
                              _txt(
                                c,
                                '${bk.bestMs} ms',
                                cap: true,
                                b: true,
                                col: _cP,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: <Widget>[
                    _pBtn(
                      c,
                      addOpen ? '收起' : '备选国',
                      () => _upd(() => _addRouteFor = addOpen ? '' : bk.code),
                      glyph: addOpen ? null : AppGlyphs.add,
                      solid: addOpen,
                      activeColor: _cW,
                      height: 34,
                    ),
                    _pBtn(
                      c,
                      '应用',
                      () => _openCountryPicker(st, bk.code),
                      glyph: AppGlyphs.add,
                      solid: true,
                      height: 34,
                    ),
                  ],
                ),
              ],
            ),
            if (extras.isNotEmpty ||
                addOpen ||
                (st.mergeSubs && richSubs.length > 1))
              DecoratedBox(
                decoration: _blockDeco(c, r: 18),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: _caS,
                    spacing: 10,
                    children: <Widget>[
                      if (extras.isNotEmpty)
                        Wrap(
                          alignment: _wSB,
                          crossAxisAlignment: _wC,
                          spacing: 8,
                          runSpacing: 6,
                          children: <Widget>[
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              crossAxisAlignment: _wC,
                              children: <Widget>[
                                _badge(
                                  c,
                                  '${bk.code} · ${_cleanRegName(bk.code)}',
                                  _cB,
                                ),
                                for (
                                  var i = 0;
                                  i < extras.length;
                                  i++
                                ) ...<Widget>[
                                  _txt(c, '→', cap: true),
                                  DecoratedBox(
                                    decoration: _rBox(
                                      _subBg(c),
                                      10,
                                      border: _fg(c).withValues(alpha: 0.10),
                                    ),
                                    child: SizedBox(
                                      height: 26,
                                      child: Padding(
                                        padding: _ehv(8, 0),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          spacing: 5,
                                          children: <Widget>[
                                            _isoTag(c, extras[i]),
                                            Text(
                                              _cleanRegName(extras[i]),
                                              style: _sC1(c),
                                            ),
                                            GestureDetector(
                                              behavior: _hOp,
                                              onTap: () => unawaited(
                                                ntf.removeCountryExtraRoute(
                                                  bk.code,
                                                  extras[i],
                                                ),
                                              ),
                                              child: GlyphIcon(
                                                AppGlyphs.close,
                                                size: 12,
                                                color: _cR,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            _pBtn(
                              c,
                              mode == 'lowest' ? '最低延迟' : '顺位容灾',
                              () => unawaited(
                                ntf.toggleCountryRouteStrategy(bk.code),
                              ),
                              glyph: AppGlyphs.swap,
                              active: true,
                              activeColor: mode == 'lowest' ? _cP : _cB,
                              height: 28,
                            ),
                          ],
                        ),
                      if (remRows.isNotEmpty) ...remRows,
                      if (st.mergeSubs && richSubs.length > 1)
                        Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            _txt(c, '优先订阅', cap: true, b: true),
                            PopupAnchor(
                              targetBuilder: (open) => _pBtn(
                                c,
                                prefSub != null ? prefSub.label : '自动按延迟',
                                open,
                                glyph: prefSub != null
                                    ? AppGlyphs.target
                                    : AppGlyphs.caretDown,
                                active: prefSub != null,
                                activeColor: _cD,
                                height: 30,
                              ),
                              popupBuilder: (_) => PopupMenu(
                                items: <PopupMenuItem>[
                                  PopupMenuItem(
                                    glyph: prefSub == null
                                        ? AppGlyphs.check
                                        : null,
                                    label: '自动按延迟选路',
                                    onPressed: () {
                                      unawaited(
                                        ntf.setCountrySubPref(bk.code, 0),
                                      );
                                      _showBottomToast(
                                        '已恢复「${_cleanRegName(bk.code)}」自动选路',
                                      );
                                    },
                                  ),
                                  for (final s in richSubs)
                                    PopupMenuItem(
                                      glyph: prefId == s.id
                                          ? AppGlyphs.check
                                          : null,
                                      label:
                                          '${s.label}${(_FB.subRegNodeCounts[s.id]?[bk.code] ?? 0) > 0 ? " (${_FB.subRegNodeCounts[s.id]![bk.code]}节点)" : ""}',
                                      onPressed: () {
                                        unawaited(
                                          ntf.setCountrySubPref(bk.code, s.id),
                                        );
                                        _showBottomToast(
                                          '${_cleanRegName(bk.code)} → 优先走「${s.label}」',
                                          'success',
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            if (apps.isEmpty)
              _txt(c, '暂无绑定应用', cap: true)
            else
              Column(
                spacing: 6,
                children: <Widget>[
                  for (final app in apps) _countryAppSingleLineRow(c, st, app),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _countryAppSingleLineRow(
    BuildContext c,
    GuardianState st,
    AppRuleEntry app,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final ident = app.pkg.isNotEmpty
        ? app.pkg
        : (app.exe.isNotEmpty ? app.exe : app.dir.split(RegExp(r'[/\\]')).last);
    final comps = _companionsForApp(st, ruleId: app.id, exe: app.exe);
    final hadBuilt =
        _FB.matchVendorProcess(app.exe, app.dir, app.pkg) != null ||
        _FB.findEnabledBrowserEnv(app.exe, app.dir, app.pkg) != null;
    final downR = _liveDownBpsFor(st, pkg: app.pkg, exe: app.exe, dir: app.dir);
    return DecoratedBox(
      decoration: _blockDeco(c, r: 14),
      child: SizedBox(
        height: 40,
        child: Padding(
          padding: _ehv(12, 0),
          child: Row(
            spacing: 8,
            children: <Widget>[
              Expanded(
                child: Row(
                  spacing: 7,
                  children: <Widget>[
                    Flexible(child: _txt(c, app.label, b: true, maxLines: 1)),
                    if (ident.isNotEmpty && ident != app.label)
                      Flexible(child: _txt(c, ident, cap: true, maxLines: 1)),
                    if (comps.isNotEmpty) _badge(c, '伴生 ${comps.length}', _cV),
                    if (hadBuilt) _badge(c, '覆盖', _cW),
                  ],
                ),
              ),
              if (downR > 0)
                _txt(c, '↓ ${fmtRate(downR)}', cap: true, b: true, col: _cP),
              GestureDetector(
                behavior: _hOp,
                onTap: () => unawaited(ntf.removeCountryWhitelistEntry(app.id)),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: GlyphIcon(AppGlyphs.close, size: 14, color: _cR),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAiVendorsPage(BuildContext c, GuardianState st, bool isDesktop) {
    final vendors = _aiVendors(st);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        for (final v in vendors) _aiVendorCard(c, st, v, isDesktop),
      ],
    );
  }

  Widget _aiVendorCard(
    BuildContext c,
    GuardianState st,
    VendorSpec v,
    bool isDesktop,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final expanded = !_foldedV.contains(v.id);
    final accent = Color(v.colVal);
    final regCodes = _cfgRegs(st, v.defEx);
    final vendorTargets = isDesktop
        ? _splitTargets
              .where((t) => t.kind == 'vendor' && t.ownerId == v.id)
              .toList()
        : const <SplitLaunchTarget>[];
    final vendorTarget =
        vendorTargets.where((t) => t.isRunning).firstOrNull ??
        vendorTargets.firstOrNull;
    final appRows =
        <
          ({
            String label,
            String ident,
            String pkg,
            String exe,
            String dir,
            String itemId,
            bool isManual,
          })
        >[];
    final seenKeys = <String>{};
    bool overriddenByAppRules(String pkg, String exe, String dir) {
      return st.appRules.any(
        (w) =>
            (pkg.isNotEmpty && w.pkg.toLowerCase() == pkg.toLowerCase()) ||
            (exe.isNotEmpty && w.exe.toLowerCase() == exe.toLowerCase()) ||
            (dir.isNotEmpty &&
                w.dir.isNotEmpty &&
                w.dir.toLowerCase() == dir.toLowerCase()),
      );
    }

    for (final a in st.catalogApps) {
      if (overriddenByAppRules(a.pkg, a.exe, a.dir)) continue;
      final hit = _FB.matchVendorProcess(a.exe, a.path, a.pkg);
      if (hit != null && hit.id == v.id && seenKeys.add(a.id)) {
        appRows.add((
          label: a.label,
          ident: a.ident,
          pkg: a.pkg,
          exe: a.exe,
          dir: a.dir,
          itemId: '',
          isManual: false,
        ));
      }
    }
    for (final ca in v.customApps) {
      if (overriddenByAppRules(ca.pkg, ca.exe, ca.dir)) continue;
      final k = ca.pkg.isNotEmpty
          ? 'pkg:${ca.pkg.toLowerCase()}'
          : (ca.exe.isNotEmpty
                ? 'exe:${ca.exe.toLowerCase()}'
                : 'dir:${ca.dir.toLowerCase()}');
      if (seenKeys.add(k)) {
        final ident = ca.pkg.isNotEmpty
            ? ca.pkg
            : (ca.exe.isNotEmpty
                  ? ca.exe
                  : ca.dir.split(RegExp(r'[/\\]')).last);
        appRows.add((
          label: ca.label,
          ident: ident,
          pkg: ca.pkg,
          exe: ca.exe,
          dir: ca.dir,
          itemId: ca.id,
          isManual: true,
        ));
      }
    }
    return Opacity(
      opacity: v.enabled ? 1.0 : 0.62,
      child: DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 12,
            children: <Widget>[
              Row(
                mainAxisAlignment: _mSB,
                spacing: 8,
                children: <Widget>[
                  Expanded(
                    child: GestureDetector(
                      behavior: _hOp,
                      onTap: () => _upd(() {
                        if (!_foldedV.remove(v.id)) _foldedV.add(v.id);
                      }),
                      child: Row(
                        spacing: 10,
                        children: <Widget>[
                          DecoratedBox(
                            decoration: _rBox(accent, 12),
                            child: SizedBox.square(
                              dimension: 36,
                              child: Center(
                                child: Text(
                                  v.badge,
                                  style: _sC1(c).copyWith(color: _cWht),
                                ),
                              ),
                            ),
                          ),
                          Flexible(
                            child: _txt(c, v.name, b: true, maxLines: 1),
                          ),
                          _badge(c, '${appRows.length} 款', _cN),
                          GlyphIcon(
                            expanded
                                ? AppGlyphs.chevronUp
                                : AppGlyphs.chevronDown,
                            size: 15,
                            color: _mu(c),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: <Widget>[
                      if (vendorTarget != null)
                        _pBtn(
                          c,
                          vendorTarget.isRunning ? '重启接入' : '启动',
                          () => unawaited(
                            _launchSplitApp(
                              vendorTarget,
                              restartIfRunning: vendorTarget.isRunning,
                            ),
                          ),
                          glyph: AppGlyphs.openExternal,
                          solid: vendorTarget.isRunning,
                          activeColor: vendorTarget.isRunning ? _cW : _cP,
                          height: 36,
                          padding: _ehv(10, 0),
                        ),
                      _exPill(
                        c,
                        st,
                        v.defEx,
                        regCodes,
                        (rc) => unawaited(ntf.setVEx(v.id, rc)),
                        active: v.enabled,
                        activeColor: accent,
                      ),
                      _pBtn(
                        c,
                        '应用',
                        () => _openVendorPicker(st, v.id),
                        glyph: AppGlyphs.add,
                        solid: true,
                        height: 36,
                      ),
                      _sw(v.enabled, _cP, () => unawaited(ntf.togVEn(v.id))),
                    ],
                  ),
                ],
              ),
              if (expanded) ...<Widget>[
                if (v.subs.isNotEmpty)
                  Column(
                    crossAxisAlignment: _caS,
                    spacing: 6,
                    children: <Widget>[
                      for (final sl in v.subs)
                        DecoratedBox(
                          decoration: _blockDeco(c, r: 14),
                          child: SizedBox(
                            height: 44,
                            child: Padding(
                              padding: _ehv(12, 0),
                              child: Row(
                                spacing: 8,
                                children: <Widget>[
                                  Expanded(
                                    child: _txt(
                                      c,
                                      sl.name,
                                      cap: true,
                                      b: true,
                                      maxLines: 1,
                                    ),
                                  ),
                                  _exPill(
                                    c,
                                    st,
                                    sl.exit,
                                    _exitOpts(st, sl.exit, 'DIRECT'),
                                    (rc) =>
                                        unawaited(ntf.setSEx(v.id, sl.id, rc)),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                if (appRows.isNotEmpty)
                  Column(
                    spacing: 6,
                    children: <Widget>[
                      for (final r in appRows)
                        () {
                          final downR = _liveDownBpsFor(
                            st,
                            pkg: r.pkg,
                            exe: r.exe,
                            dir: r.dir,
                          );
                          return DecoratedBox(
                            decoration: _blockDeco(c, r: 14),
                            child: SizedBox(
                              height: 40,
                              child: Padding(
                                padding: _ehv(12, 0),
                                child: Row(
                                  spacing: 8,
                                  children: <Widget>[
                                    Expanded(
                                      child: Row(
                                        spacing: 7,
                                        children: <Widget>[
                                          Flexible(
                                            child: _txt(
                                              c,
                                              r.label,
                                              b: true,
                                              maxLines: 1,
                                            ),
                                          ),
                                          if (r.ident.isNotEmpty &&
                                              r.ident != r.label)
                                            Flexible(
                                              child: _txt(
                                                c,
                                                r.ident,
                                                cap: true,
                                                maxLines: 1,
                                              ),
                                            ),
                                          if (r.isManual) _badge(c, '手动', _cW),
                                        ],
                                      ),
                                    ),
                                    if (downR > 0)
                                      _txt(
                                        c,
                                        '↓ ${fmtRate(downR)}',
                                        cap: true,
                                        b: true,
                                        col: _cP,
                                      )
                                    else
                                      _txt(
                                        c,
                                        _cleanRegName(v.defEx),
                                        cap: true,
                                      ),
                                    if (r.isManual)
                                      GestureDetector(
                                        behavior: _hOp,
                                        onTap: () => unawaited(
                                          ntf.rmVendorCustomApp(v.id, r.itemId),
                                        ),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: GlyphIcon(
                                            AppGlyphs.close,
                                            size: 14,
                                            color: _cR,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }(),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBrowsersPage(
    BuildContext c,
    GuardianState st,
    bool isDesktop,
    bool isCompact,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final activeList = st.browserEnvs.where((b) => b.enabled).toList();
    final regCodes = _cfgRegs(st);
    final nbEx = regCodes.isEmpty || regCodes.contains(_newBrowserExit)
        ? _newBrowserExit
        : regCodes.first;
    Widget browserCard(BrowserEnvSpec b) {
      final accent = Color(b.colVal);
      final isoTarget = isDesktop
          ? _splitTargets
                .where((t) => t.kind == 'browser' && t.id == b.id)
                .firstOrNull
          : null;
      return DecoratedBox(
        decoration: _cardDeco(
          c,
          border: b.enabled ? _cD.withValues(alpha: 0.36) : null,
        ),
        child: SizedBox(
          height: 70,
          child: Padding(
            padding: _ehv(15, 0),
            child: Row(
              spacing: 11,
              children: <Widget>[
                DecoratedBox(
                  decoration: _rBox(
                    b.enabled ? accent : _blockBg(c),
                    13,
                    gradient: b.enabled && accent == _cB ? _gPri : null,
                  ),
                  child: SizedBox.square(
                    dimension: 38,
                    child: Center(
                      child: Text(
                        b.badge,
                        style: _sC1(
                          c,
                        ).copyWith(color: b.enabled ? _cWht : _fg(c)),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: _mC,
                    crossAxisAlignment: _caS,
                    spacing: 2,
                    children: <Widget>[
                      _txt(c, b.name, b: true, maxLines: 1),
                      _txt(c, b.hint, cap: true, maxLines: 1),
                    ],
                  ),
                ),
                if (isoTarget != null)
                  _pBtn(
                    c,
                    '隔离',
                    () => unawaited(_launchSplitApp(isoTarget)),
                    glyph: AppGlyphs.openExternal,
                    height: 30,
                    padding: _ehv(9, 0),
                  ),
                _exPill(
                  c,
                  st,
                  b.exit,
                  _cfgRegs(st, b.exit),
                  (rc) => unawaited(ntf.setBrowserEnvExit(b.id, rc)),
                  active: b.enabled,
                  activeColor: _cD,
                ),
                if (b.custom)
                  GestureDetector(
                    behavior: _hOp,
                    onTap: () => unawaited(ntf.rmCustomBrowserEnv(b.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: GlyphIcon(AppGlyphs.close, size: 14, color: _cR),
                    ),
                  ),
                _sw(b.enabled, _cD, () => unawaited(ntf.togBrowserEnv(b.id))),
              ],
            ),
          ),
        ),
      );
    }

    final rows = <Widget>[];
    if (isDesktop) {
      for (var i = 0; i < st.browserEnvs.length; i += 2) {
        final hasSecond = i + 1 < st.browserEnvs.length;
        rows.add(
          Row(
            spacing: 12,
            children: <Widget>[
              Expanded(child: browserCard(st.browserEnvs[i])),
              Expanded(
                child: hasSecond
                    ? browserCard(st.browserEnvs[i + 1])
                    : const SizedBox(),
              ),
            ],
          ),
        );
      }
    } else {
      for (final b in st.browserEnvs) {
        rows.add(browserCard(b));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 12,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    _badge(
                      c,
                      activeList.isNotEmpty
                          ? '已锁定 ${activeList.length} 款浏览器'
                          : '未锁定浏览器',
                      activeList.isNotEmpty ? _cP : _cN,
                      dot: activeList.isNotEmpty,
                    ),
                    _pBtn(
                      c,
                      _bAddOpen ? '收起' : '添加浏览器',
                      () => _upd(() => _bAddOpen = !_bAddOpen),
                      glyph: _bAddOpen ? null : AppGlyphs.add,
                      solid: !_bAddOpen,
                      height: 36,
                    ),
                  ],
                ),
                if (_bAddOpen)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 8,
                    children: <Widget>[
                      _inp(
                        c,
                        _bAddCtrl,
                        _bAddFocus,
                        Platform.isAndroid ? '输入浏览器包名' : '输入进程名或安装目录',
                        _bIn,
                        (v) => _upd(() => _bIn = v),
                      ),
                      Row(
                        spacing: 8,
                        children: <Widget>[
                          Expanded(
                            child: _exPill(
                              c,
                              st,
                              nbEx,
                              regCodes,
                              (rc) => _upd(() => _newBrowserExit = rc),
                              active: true,
                              activeColor: _cD,
                            ),
                          ),
                          Expanded(
                            child: _bentoActionTile(
                              c,
                              glyph: AppGlyphs.check,
                              label: '锁定出口',
                              onTap: _bIn.trim().isEmpty
                                  ? null
                                  : () {
                                      final raw = _bIn;
                                      _bAddCtrl.clear();
                                      _upd(() {
                                        _bIn = '';
                                        _bAddOpen = false;
                                      });
                                      unawaited(
                                        ntf.addCustomBrowserEnv(raw, nbEx),
                                      );
                                    },
                              solid: _bIn.trim().isNotEmpty,
                              height: 40,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        ...rows,
      ],
    );
  }

  // v129_apps_bl_settings_qr
  Widget _buildActiveAppsPage(
    BuildContext c,
    GuardianState st,
    bool isCompact,
  ) {
    final pxCnt = st.procs.where((p) => p.proxied).length;
    final drCnt = st.procs.length - pxCnt;
    final wkCnt = st.procs
        .where(
          (p) => _FB.isAppBoundWakeup(
            id: p.key,
            exe: p.rawExe,
            path: p.path,
            pkg: p.pkg,
          ),
        )
        .length;
    final q = _appQ.trim().toLowerCase();
    final list = st.procs.where((p) {
      if (_appTab == 'proxied' && !p.proxied) return false;
      if (_appTab == 'direct' && p.proxied) return false;
      if (_appTab == 'wakeup' &&
          !_FB.isAppBoundWakeup(
            id: p.key,
            exe: p.rawExe,
            path: p.path,
            pkg: p.pkg,
          )) {
        return false;
      }
      if (q.isEmpty) return true;
      return '${p.name} ${p.rawExe} ${p.pkg} ${p.rLbl}'.toLowerCase().contains(
        q,
      );
    }).toList();
    _sortActiveProcs(st, list);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 10,
              children: <Widget>[
                Wrap(
                  alignment: _wSB,
                  crossAxisAlignment: _wC,
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        for (final (tk, tLbl) in <(String, String)>[
                          ('all', '全部 (${st.procs.length})'),
                          ('proxied', '代理 ($pxCnt)'),
                          ('direct', '直连 ($drCnt)'),
                          ('wakeup', '联动 ($wkCnt)'),
                        ])
                          _pBtn(
                            c,
                            tLbl,
                            () => _upd(() => _appTab = tk),
                            solid: _appTab == tk,
                            activeColor: _cB,
                            height: 34,
                            padding: _ehv(11, 0),
                          ),
                      ],
                    ),
                    Wrap(
                      spacing: 5,
                      runSpacing: 5,
                      children: <Widget>[
                        for (final (sk, sLbl) in const <(String, String)>[
                          ('traffic', '活跃度'),
                          ('name', '名称'),
                          ('mode', '方式'),
                          ('country', '国家'),
                        ])
                          _pBtn(
                            c,
                            '${sLbl}${_appSortBy == sk ? (_appSortAsc ? "↑" : "↓") : ""}',
                            () => _upd(() {
                              if (_appSortBy == sk) {
                                _appSortAsc = !_appSortAsc;
                              } else {
                                _appSortBy = sk;
                                _appSortAsc = sk == 'name';
                              }
                            }),
                            solid: _appSortBy == sk,
                            activeColor: _cB,
                            height: 30,
                            padding: _ehv(10, 0),
                          ),
                      ],
                    ),
                  ],
                ),
                _inp(
                  c,
                  _aSearchCtrl,
                  _aSearchFocus,
                  '筛选进程或包名...',
                  _appQ,
                  (v) => _upd(() => _appQ = v),
                ),
              ],
            ),
          ),
        ),
        if (list.isEmpty)
          DecoratedBox(
            decoration: _cardDeco(c),
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Center(child: _txt(c, '暂无匹配应用', cap: true)),
            ),
          )
        else
          for (final p in list) _activeProcCard(c, st, p, isCompact),
      ],
    );
  }

  Widget _activeProcCard(
    BuildContext c,
    GuardianState st,
    ProcStat p,
    bool isCompact,
  ) {
    final ntf = ref.read(guardianProvider.notifier);
    final exp = st.expA.contains(p.key);
    final isComp = p.companionId.isNotEmpty || p.lineageHint.isNotEmpty;
    final badgeCol = p.proxied
        ? (isComp ? _cV : (p.browserId.isNotEmpty ? _cD : _cP))
        : _cN;
    final cleanRouteLbl = p.rLbl
        .replaceFirst(RegExp(r'^[^\u4e00-\u9fffA-Za-z0-9]+'), '')
        .trim();
    final subTxt = p.pkg.isNotEmpty
        ? p.pkg
        : (p.rawExe.isNotEmpty ? p.rawExe : p.path);
    final quickAssignMenu = PopupAnchor(
      targetBuilder: (open) =>
          _pBtn(c, '归属', open, glyph: AppGlyphs.caretDown, height: 32),
      popupBuilder: (_) => PopupMenu(
        items: <PopupMenuItem>[
          for (final rc in _cfgRegs(st))
            PopupMenuItem(
              glyph: AppGlyphs.proxies,
              label: '${rc.toUpperCase()} · ${_cleanRegName(rc)}',
              onPressed: () => unawaited(
                ntf.setStandaloneAppProxy(
                  label: p.name,
                  exitCode: rc,
                  exe: p.rawExe,
                  path: p.path,
                  pkg: p.pkg,
                ),
              ),
            ),
          for (final v in _aiVendors(st))
            PopupMenuItem(
              glyph: AppGlyphs.sparkle,
              label: '${v.name} (${_cleanRegName(v.defEx)})',
              onPressed: () => unawaited(
                ntf.dispatchToVendor(
                  vendorId: v.id,
                  label: p.name,
                  exe: p.rawExe,
                  path: p.path,
                  pkg: p.pkg,
                ),
              ),
            ),
          if (!p.fixedDirect)
            PopupMenuItem(
              glyph: AppGlyphs.verified,
              label: '固定直连',
              onPressed: () => unawaited(
                ntf.setStandaloneAppProxy(
                  label: p.name,
                  exitCode: 'DIRECT',
                  exe: p.rawExe,
                  path: p.path,
                  pkg: p.pkg,
                ),
              ),
            ),
          if (p.proxied || p.fixedDirect)
            PopupMenuItem(
              glyph: AppGlyphs.reset,
              label: '恢复默认',
              onPressed: () => unawaited(
                ntf.moveAppToFallback(
                  label: p.name,
                  browserId: p.browserId,
                  companionId: p.companionId,
                  exe: p.rawExe,
                  path: p.path,
                  pkg: p.pkg,
                ),
              ),
            ),
        ],
      ),
    );
    return DecoratedBox(
      decoration: _cardDeco(c),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: _caS,
          spacing: 9,
          children: <Widget>[
            Wrap(
              alignment: _wSB,
              crossAxisAlignment: _wC,
              spacing: 8,
              runSpacing: 6,
              children: <Widget>[
                Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  crossAxisAlignment: _wC,
                  children: <Widget>[
                    Text(p.name, style: _sSb(c)),
                    _badge(
                      c,
                      cleanRouteLbl.isEmpty ? p.rLbl : cleanRouteLbl,
                      badgeCol,
                    ),
                    if (subTxt.isNotEmpty && subTxt != p.name)
                      _txt(c, subTxt, cap: true),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: <Widget>[
                    _txt(
                      c,
                      '↓ ${fmtRate(p.dnR)}',
                      cap: true,
                      b: p.dnR > 0,
                      col: p.dnR > 0 ? _cP : null,
                    ),
                    _pBtn(
                      c,
                      '联动',
                      () => unawaited(_toggleProcWakeup(p)),
                      active: _FB.isAppBoundWakeup(
                        id: p.key,
                        exe: p.rawExe,
                        path: p.path,
                        pkg: p.pkg,
                      ),
                      activeColor: _cP,
                      height: 32,
                    ),
                    quickAssignMenu,
                    _pBtn(
                      c,
                      '连接 (${p.conns.length})',
                      () => ntf.togAExp(p.key),
                      solid: exp,
                      height: 32,
                    ),
                  ],
                ),
              ],
            ),
            if (p.lineageHint.isNotEmpty)
              _badge(c, '伴生 · ${p.lineageHint}', _cV),
            if (exp)
              DecoratedBox(
                decoration: _blockDeco(c, r: 16),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: p.conns.isEmpty
                      ? _txt(c, '无活跃连接', cap: true)
                      : Column(
                          crossAxisAlignment: _caS,
                          spacing: 6,
                          children: <Widget>[
                            for (final cn in p.conns.take(25))
                              GestureDetector(
                                behavior: _hOp,
                                onTap: () {
                                  unawaited(
                                    Clipboard.setData(
                                      ClipboardData(text: cn.target),
                                    ),
                                  );
                                  _showBottomToast(
                                    '已复制 ${cn.target}',
                                    'success',
                                  );
                                },
                                child: DecoratedBox(
                                  decoration: _rBox(
                                    _subBg(c),
                                    12,
                                    border: _fg(c).withValues(alpha: 0.06),
                                  ),
                                  child: Padding(
                                    padding: _ehv(11, 8),
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 3,
                                      children: <Widget>[
                                        Row(
                                          crossAxisAlignment: _caS,
                                          spacing: 6,
                                          children: <Widget>[
                                            Expanded(
                                              child: Text(
                                                cn.target,
                                                softWrap: true,
                                                style: _sC1(c),
                                              ),
                                            ),
                                            _badge(c, cn.net, _cD),
                                          ],
                                        ),
                                        _txt(
                                          c,
                                          '↳ ${cn.dim} · ${cn.chain}',
                                          cap: true,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            if (p.conns.length > 25)
                              _txt(
                                c,
                                '还有 ${p.conns.length - 25} 条连接未显示',
                                cap: true,
                              ),
                          ],
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBatchPickerModal(BuildContext c, GuardianState st) {
    final ntf = ref.read(guardianProvider.notifier);
    final dk = _isDk(c);
    final isCountryMode = _pkKind == 'country';
    final rawRegs = _cfgRegs(st, _pkCountry);
    final regCodes = <String>[
      if (rawRegs.contains(_pkCountry)) _pkCountry,
      ...rawRegs.where((x) => x != _pkCountry),
    ];
    final aiList = _aiVendors(st);
    final curVendor =
        aiList.where((v) => v.id == _pkVendorId).firstOrNull ??
        (aiList.isNotEmpty ? aiList.first : null);
    final targetName = isCountryMode
        ? _cleanRegName(_pkCountry)
        : (curVendor?.name ?? 'AI 厂商');
    final basePool = st.catalogApps
        .where((a) => _pkShowSys || !a.system)
        .toList();
    final q = _pkQ.trim().toLowerCase();
    final visibleApps = basePool.where((a) {
      final stat = _appStatus(st, a);
      final inCur = _isInPickerTarget(st, a);
      final hasOther = !inCur && stat.kind != 'none';
      final unass = !inCur && !hasOther;
      if (_pkStatus == 'unassigned' && !unass) return false;
      if (_pkStatus == 'has_other' && !hasOther) return false;
      if (_pkStatus == 'in_current' && !inCur) return false;
      if (q.isNotEmpty &&
          !'${a.label} ${a.ident} ${stat.label}'.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    var addCnt = 0;
    var ovrCnt = 0;
    for (final a in basePool) {
      final inCur = _isInPickerTarget(st, a);
      final checked = _pkSelected.contains(a.id);
      if (checked && !inCur) {
        if (_appStatus(st, a).kind != 'none') {
          ovrCnt++;
        } else {
          addCnt++;
        }
      }
    }
    final kbB = MediaQuery.viewInsetsOf(c).bottom;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: () {
              FocusManager.instance.primaryFocus?.unfocus();
              _upd(() => _pkOpen = false);
            },
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(12, 12, 12, math.max(12.0, kbB + 8)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580, maxHeight: 670),
              child: ClipRSuperellipse(
                borderRadius: BorderRadius.circular(28),
                child: Surface(
                  color: _cardBg(c),
                  child: DecoratedBox(
                    decoration: _rBox(
                      _cardBg(c),
                      28,
                      border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                      shadows: _e2Shadows(c),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 15, 18, 12),
                          child: Column(
                            crossAxisAlignment: _caS,
                            spacing: 11,
                            children: <Widget>[
                              Row(
                                spacing: 8,
                                children: <Widget>[
                                  DecoratedBox(
                                    decoration: _rBox(
                                      _cD.withValues(alpha: dk ? 0.16 : 0.10),
                                      10,
                                    ),
                                    child: SizedBox.square(
                                      dimension: 30,
                                      child: Center(
                                        child: GlyphIcon(
                                          AppGlyphs.appsList,
                                          size: 16,
                                          color: dk ? _cD : _cB,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _txt(
                                      c,
                                      '分配应用 · $targetName',
                                      b: true,
                                      maxLines: 1,
                                    ),
                                  ),
                                  _iconBtn(
                                    c,
                                    AppGlyphs.refresh,
                                    () => unawaited(ntf.refreshCatalogApps()),
                                  ),
                                  _iconBtn(
                                    c,
                                    AppGlyphs.close,
                                    () => _upd(() => _pkOpen = false),
                                  ),
                                ],
                              ),
                              Row(
                                spacing: 4,
                                children: <Widget>[
                                  Expanded(
                                    child: _bentoActionTile(
                                      c,
                                      glyph: AppGlyphs.proxies,
                                      label: '国家白名单',
                                      onTap: () => _upd(() {
                                        _pkKind = 'country';
                                        _pkSelected = <String>{
                                          for (final a in basePool)
                                            if (_appStatus(st, a).kind ==
                                                    'country' &&
                                                _appStatus(st, a).ownerId ==
                                                    _pkCountry)
                                              a.id,
                                        };
                                      }),
                                      solid: isCountryMode,
                                      height: 42,
                                      customRadius: isCountryMode
                                          ? BorderRadius.circular(18)
                                          : const BorderRadius.horizontal(
                                              left: Radius.circular(18),
                                              right: Radius.circular(8),
                                            ),
                                    ),
                                  ),
                                  Expanded(
                                    child: _bentoActionTile(
                                      c,
                                      glyph: AppGlyphs.sparkle,
                                      label: 'AI 厂商',
                                      onTap: () => _upd(() {
                                        _pkKind = 'vendor';
                                        _pkSelected = <String>{
                                          for (final a in basePool)
                                            if ((_appStatus(st, a).kind ==
                                                        'vendor_manual' ||
                                                    _appStatus(st, a).kind ==
                                                        'vendor_builtin') &&
                                                _appStatus(st, a).ownerId ==
                                                    _pkVendorId)
                                              a.id,
                                        };
                                      }),
                                      solid: !isCountryMode,
                                      height: 42,
                                      customRadius: !isCountryMode
                                          ? BorderRadius.circular(18)
                                          : const BorderRadius.horizontal(
                                              left: Radius.circular(8),
                                              right: Radius.circular(18),
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  spacing: 6,
                                  children: isCountryMode
                                      ? <Widget>[
                                          for (final rc in regCodes)
                                            _pBtn(
                                              c,
                                              '${rc.toUpperCase()} · ${_cleanRegName(rc)}',
                                              () => _upd(() {
                                                _pkCountry = rc;
                                                _pkSelected = <String>{
                                                  for (final a in basePool)
                                                    if (_appStatus(
                                                              st,
                                                              a,
                                                            ).kind ==
                                                            'country' &&
                                                        _appStatus(
                                                              st,
                                                              a,
                                                            ).ownerId ==
                                                            rc)
                                                      a.id,
                                                };
                                              }),
                                              solid: _pkCountry == rc,
                                              height: 32,
                                            ),
                                        ]
                                      : <Widget>[
                                          for (final v in aiList)
                                            _pBtn(
                                              c,
                                              v.name,
                                              () => _upd(() {
                                                _pkVendorId = v.id;
                                                _pkSelected = <String>{
                                                  for (final a in basePool)
                                                    if ((_appStatus(
                                                                  st,
                                                                  a,
                                                                ).kind ==
                                                                'vendor_manual' ||
                                                            _appStatus(
                                                                  st,
                                                                  a,
                                                                ).kind ==
                                                                'vendor_builtin') &&
                                                        _appStatus(
                                                              st,
                                                              a,
                                                            ).ownerId ==
                                                            v.id)
                                                      a.id,
                                                };
                                              }),
                                              solid: _pkVendorId == v.id,
                                              activeColor: _cV,
                                              height: 32,
                                            ),
                                        ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border.symmetric(
                              horizontal: BorderSide(
                                color: _fg(c).withValues(alpha: 0.07),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: _ehv(18, 10),
                            child: Column(
                              crossAxisAlignment: _caS,
                              spacing: 8,
                              children: <Widget>[
                                _inp(
                                  c,
                                  _pkSearchCtrl,
                                  _pkSearchFocus,
                                  '搜索应用名或包名...',
                                  _pkQ,
                                  (v) => _upd(() => _pkQ = v),
                                ),
                                Wrap(
                                  alignment: _wSB,
                                  crossAxisAlignment: _wC,
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: <Widget>[
                                    Wrap(
                                      spacing: 5,
                                      runSpacing: 5,
                                      children: <Widget>[
                                        _pBtn(
                                          c,
                                          '全部 (${basePool.length})',
                                          () => _upd(() => _pkStatus = 'all'),
                                          solid: _pkStatus == 'all',
                                          height: 30,
                                        ),
                                        _pBtn(
                                          c,
                                          '未分配',
                                          () => _upd(
                                            () => _pkStatus = 'unassigned',
                                          ),
                                          solid: _pkStatus == 'unassigned',
                                          height: 30,
                                        ),
                                        _pBtn(
                                          c,
                                          '已分流',
                                          () => _upd(
                                            () => _pkStatus = 'has_other',
                                          ),
                                          solid: _pkStatus == 'has_other',
                                          height: 30,
                                        ),
                                        _pBtn(
                                          c,
                                          '当前组',
                                          () => _upd(
                                            () => _pkStatus = 'in_current',
                                          ),
                                          solid: _pkStatus == 'in_current',
                                          height: 30,
                                        ),
                                        if (Platform.isAndroid)
                                          _pBtn(
                                            c,
                                            '系统应用',
                                            () => _upd(
                                              () => _pkShowSys = !_pkShowSys,
                                            ),
                                            active: _pkShowSys,
                                            height: 30,
                                          ),
                                      ],
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      spacing: 5,
                                      children: <Widget>[
                                        _pBtn(
                                          c,
                                          '全选',
                                          () => _upd(() {
                                            for (final a in visibleApps) {
                                              _pkSelected.add(a.id);
                                            }
                                          }),
                                          height: 30,
                                        ),
                                        _pBtn(
                                          c,
                                          '重置',
                                          () => _upd(() {
                                            _pkSelected = <String>{
                                              for (final a in basePool)
                                                if (_isInPickerTarget(st, a))
                                                  a.id,
                                            };
                                          }),
                                          height: 30,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: visibleApps.isEmpty
                              ? Center(
                                  child: _txt(
                                    c,
                                    st.catalogApps.isEmpty
                                        ? '正在读取应用列表...'
                                        : '无匹配应用',
                                    cap: true,
                                  ),
                                )
                              : ListView.builder(
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding: _ehv(18, 10),
                                  itemCount: visibleApps.length,
                                  itemBuilder: (ctx, idx) => Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: _pickerAppRow(
                                      ctx,
                                      st,
                                      visibleApps[idx],
                                      targetName,
                                    ),
                                  ),
                                ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: _fg(c).withValues(alpha: 0.08),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: _ehv(18, 12),
                            child: Row(
                              mainAxisAlignment: _mSB,
                              children: <Widget>[
                                Flexible(
                                  child: Wrap(
                                    spacing: 6,
                                    crossAxisAlignment: _wC,
                                    children: <Widget>[
                                      Text(
                                        '已选 ${_pkSelected.length} 款',
                                        style: _sC1(c),
                                      ),
                                      if (addCnt > 0)
                                        _badge(c, '新增 $addCnt', _cB),
                                      if (ovrCnt > 0)
                                        _badge(c, '覆盖 $ovrCnt', _cW),
                                    ],
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  spacing: 8,
                                  children: <Widget>[
                                    _pBtn(
                                      c,
                                      '取消',
                                      () => _upd(() => _pkOpen = false),
                                      height: 38,
                                    ),
                                    _pBtn(
                                      c,
                                      _pkSaving ? '保存中' : '保存分配',
                                      _pkSaving
                                          ? null
                                          : () async {
                                              _upd(() => _pkSaving = true);
                                              try {
                                                if (isCountryMode) {
                                                  await ntf.applyBatchToCountry(
                                                    _pkCountry,
                                                    Set<String>.from(
                                                      _pkSelected,
                                                    ),
                                                    basePool,
                                                  );
                                                } else if (curVendor != null) {
                                                  await ntf.applyBatchToVendor(
                                                    curVendor.id,
                                                    Set<String>.from(
                                                      _pkSelected,
                                                    ),
                                                    basePool,
                                                  );
                                                }
                                                if (mounted) {
                                                  _upd(() => _pkOpen = false);
                                                  _showBottomToast(
                                                    '已保存至「$targetName」',
                                                    'success',
                                                  );
                                                }
                                              } finally {
                                                if (mounted) {
                                                  _upd(() => _pkSaving = false);
                                                }
                                              }
                                            },
                                      glyph: AppGlyphs.check,
                                      solid: true,
                                      height: 38,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _pickerAppRow(
    BuildContext c,
    GuardianState st,
    CatalogApp app,
    String targetName,
  ) {
    final checked = _pkSelected.contains(app.id);
    final stat = _appStatus(st, app);
    final inCur = _isInPickerTarget(st, app);
    final hasOther = !inCur && stat.kind != 'none';
    final borderCol = checked
        ? (hasOther ? _cW.withValues(alpha: 0.55) : _cD.withValues(alpha: 0.50))
        : _fg(c).withValues(alpha: 0.06);
    final rowBg = checked
        ? (hasOther ? _cW.withValues(alpha: 0.10) : _cD.withValues(alpha: 0.10))
        : _blockBg(c);
    void toggleApp() => _upd(() {
      if (!_pkSelected.remove(app.id)) _pkSelected.add(app.id);
    });
    return GestureDetector(
      behavior: _hOp,
      onTap: toggleApp,
      child: DecoratedBox(
        decoration: _rBox(rowBg, 16, border: borderCol),
        child: Padding(
          padding: _ehv(12, 10),
          child: Row(
            spacing: 10,
            children: <Widget>[
              _frontCheck(c, checked, toggleApp),
              Expanded(
                child: Column(
                  crossAxisAlignment: _caS,
                  spacing: 2,
                  children: <Widget>[
                    Row(
                      spacing: 6,
                      children: <Widget>[
                        Flexible(
                          child: _txt(c, app.label, b: true, maxLines: 1),
                        ),
                        if (inCur)
                          _badge(c, '当前组', _cP)
                        else if (hasOther)
                          _badge(
                            c,
                            checked ? '覆盖 ${stat.label}' : stat.label,
                            _cW,
                          ),
                      ],
                    ),
                    _txt(c, app.ident, cap: true, maxLines: 1),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const List<(int, String)> _blUpPresets = <(int, String)>[
    (0, '阻断'),
    (64, '64 KB/s'),
    (256, '256 KB/s'),
    (1024, '1 MB/s'),
    (5120, '5 MB/s'),
    (-1, '不限'),
  ];

  static const List<(int, String)> _blDnPresets = <(int, String)>[
    (0, '阻断'),
    (128, '128 KB/s'),
    (512, '512 KB/s'),
    (2048, '2 MB/s'),
    (10240, '10 MB/s'),
    (-1, '不限'),
  ];

  String _fmtBlLimit(int kbps) {
    if (kbps == 0) return '阻断';
    if (kbps < 0) return '不限';
    if (kbps >= 1024) {
      final mb = kbps / 1024.0;
      return mb == mb.roundToDouble()
          ? '${mb.toInt()} MB/s'
          : '${mb.toStringAsFixed(1)} MB/s';
    }
    return '$kbps KB/s';
  }

  String _fmtBlCompact(int kbps) {
    if (kbps == 0) return '阻断';
    if (kbps < 0) return '不限';
    if (kbps >= 1024) {
      final mb = kbps / 1024.0;
      return mb == mb.roundToDouble()
          ? '${mb.toInt()}M/s'
          : '${mb.toStringAsFixed(1)}M/s';
    }
    return '${kbps}K/s';
  }

  void _openBlAddModal() {
    _blTargetsCtrl.clear();
    _blNoteCtrl.clear();
    _upd(() {
      _blMatchSub = true;
      _blNewUpKbps = 0;
      _blNewDnKbps = 0;
      _blAddErr = '';
      _blAddOpen = true;
    });
  }

  Future<void> _pasteBlTargets() async {
    try {
      final d = await Clipboard.getData('text/plain');
      final t = (d?.text ?? '').trim();
      if (t.isEmpty) {
        _showBottomToast('剪贴板暂无文本内容', 'warn');
        return;
      }
      final cur = _blTargetsCtrl.text.trim();
      _blTargetsCtrl.text = cur.isEmpty ? t : '$cur\n$t';
      _upd(() => _blAddErr = '');
    } catch (_) {}
  }

  Future<void> _confirmAddBlRules() async {
    final rawTxt = _blTargetsCtrl.text;
    final parts = rawTxt
        .split(RegExp(r'[\r\n,;\s]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      _upd(() => _blAddErr = '请输入至少一个域名、泛域名、IP 或 CIDR 网段');
      return;
    }
    if (_blNewUpKbps < 0 && _blNewDnKbps < 0) {
      _upd(() => _blAddErr = '上传与下载不能同时设为「不限」，请至少限制一项');
      return;
    }
    final noteTxt = _blNoteCtrl.text.trim();
    final nextList = List<BlacklistRule>.from(_FB.blacklistRules);
    var added = 0;
    var updated = 0;
    var hasFullBlock = false;
    BlacklistRule? singleAdded;

    for (final raw in parts) {
      var kind = _FB.detectBlKind(raw);
      if (kind == 'DOM' && _blMatchSub) kind = 'SUFFIX';
      final disp = _FB.normalizeBlTarget(raw, kind, _blMatchSub);
      if (disp.isEmpty) continue;
      final bare = disp.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase();
      final idx = nextList.indexWhere(
        (x) =>
            x.target.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase() == bare,
      );
      if (_blNewUpKbps == 0 && _blNewDnKbps == 0) hasFullBlock = true;
      if (idx >= 0) {
        final old = nextList[idx];
        if (old.enabled && old.upLimitKbps == 0 && old.downLimitKbps == 0) {
          hasFullBlock = true;
        }
        final item = (
          id: old.id,
          target: disp,
          kind: kind,
          matchSubdomain: kind == 'SUFFIX',
          note: noteTxt.isNotEmpty ? noteTxt : old.note,
          enabled: true,
          upLimitKbps: _blNewUpKbps,
          downLimitKbps: _blNewDnKbps,
          blockedBytes: old.blockedBytes,
          hits: old.hits,
        );
        nextList[idx] = item;
        singleAdded = item;
        updated++;
      } else {
        final nid = 'bl_${DateTime.now().microsecondsSinceEpoch}_$added';
        final item = (
          id: nid,
          target: disp,
          kind: kind,
          matchSubdomain: kind == 'SUFFIX',
          note: noteTxt.isNotEmpty
              ? noteTxt
              : ((kind == 'IP' || kind == 'CIDR') ? 'IP 限制' : '域名限制'),
          enabled: true,
          upLimitKbps: _blNewUpKbps,
          downLimitKbps: _blNewDnKbps,
          blockedBytes: 0,
          hits: 0,
        );
        nextList.insert(0, item);
        if (parts.length == 1) _blExpandedIds.add(nid);
        singleAdded = item;
        added++;
      }
    }
    if (added == 0 && updated == 0) {
      _upd(() => _blAddErr = '未解析到有效域名或 IP');
      return;
    }
    _FB.blacklistRules = nextList;
    _upd(() {
      _blAddOpen = false;
      _blFilter = 'all';
    });
    await _FB.commitBlacklistChange(
      _gRef,
      reloadRules: hasFullBlock,
      killTarget: singleAdded,
    );
    _showBottomToast(
      '全局黑名单已生效（新增 $added${updated > 0 ? " · 更新 $updated" : ""} 条）',
      'success',
    );
  }

  Future<void> _quickRestrictLiveHost(
    String host,
    String kind,
    String mode,
  ) async {
    final upK = (mode == 'both' || mode == 'up') ? 0 : -1;
    final dnK = (mode == 'both' || mode == 'down') ? 0 : -1;
    final useKind = kind == 'DOM' ? 'SUFFIX' : kind;
    final disp = _FB.normalizeBlTarget(host, useKind, kind == 'DOM');
    final bare = disp.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase();
    final nextList = List<BlacklistRule>.from(_FB.blacklistRules);
    final idx = nextList.indexWhere(
      (x) => x.target.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase() == bare,
    );
    late BlacklistRule targetRule;
    var wasFull = false;
    if (idx >= 0) {
      final old = nextList[idx];
      wasFull = old.enabled && old.upLimitKbps == 0 && old.downLimitKbps == 0;
      targetRule = (
        id: old.id,
        target: old.target,
        kind: old.kind,
        matchSubdomain: old.matchSubdomain,
        note: old.note,
        enabled: true,
        upLimitKbps: upK,
        downLimitKbps: dnK,
        blockedBytes: old.blockedBytes,
        hits: old.hits,
      );
      nextList[idx] = targetRule;
      _blExpandedIds.add(old.id);
    } else {
      final nid = 'bl_${DateTime.now().microsecondsSinceEpoch}';
      targetRule = (
        id: nid,
        target: disp,
        kind: useKind,
        matchSubdomain: useKind == 'SUFFIX',
        note: '活跃连接快选',
        enabled: true,
        upLimitKbps: upK,
        downLimitKbps: dnK,
        blockedBytes: 0,
        hits: 1,
      );
      nextList.insert(0, targetRule);
      _blExpandedIds.add(nid);
    }
    _FB.blacklistRules = nextList;
    _upd(() {});
    await _FB.commitBlacklistChange(
      _gRef,
      reloadRules: wasFull || (upK == 0 && dnK == 0),
      killTarget: targetRule,
    );
    final mLbl = mode == 'both' ? '双向拉黑' : (mode == 'up' ? '仅禁上传' : '仅禁下载');
    _showBottomToast('已限制 $disp（$mLbl）', 'success');
  }

  Widget _blKindBadge(BuildContext c, String kind) {
    final dk = _isDk(c);
    final (lbl, col) = switch (kind) {
      'SUFFIX' => ('泛域', _cV),
      'IP' => ('IP', _cW),
      'CIDR' => ('CIDR', _cP),
      _ => ('DOM', _cD),
    };
    return DecoratedBox(
      decoration: _rBox(
        col.withValues(alpha: dk ? 0.18 : 0.11),
        6,
        border: col.withValues(alpha: dk ? 0.34 : 0.24),
      ),
      child: SizedBox(
        height: 19,
        child: Padding(
          padding: _ehv(6, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[Text(lbl, style: _sC2(c).copyWith(color: col))],
          ),
        ),
      ),
    );
  }

  Widget _blDirPill(BuildContext c, bool isUp, int kbps, bool activeRow) {
    final dk = _isDk(c);
    final arrow = isUp ? '↑' : '↓';
    final txt = _fmtBlCompact(kbps);
    final Color ac = (!activeRow || kbps < 0) ? _cN : (kbps == 0 ? _cR : _cW);
    final bg = (!activeRow || kbps < 0)
        ? _fg(c).withValues(alpha: dk ? 0.05 : 0.04)
        : ac.withValues(alpha: dk ? 0.18 : 0.11);
    final bdr = (!activeRow || kbps < 0)
        ? _fg(c).withValues(alpha: dk ? 0.10 : 0.08)
        : ac.withValues(alpha: dk ? 0.36 : 0.26);
    final fg = (!activeRow || kbps < 0) ? _mu(c) : ac;
    return DecoratedBox(
      decoration: _rBox(bg, 8, border: bdr),
      child: SizedBox(
        height: 24,
        child: Padding(
          padding: _ehv(7, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 2,
            children: <Widget>[
              Text(arrow, style: _sC2(c).copyWith(color: fg)),
              Text(txt, style: _sC2(c).copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _blGrid(int cols, List<Widget> items, {double gap = 8}) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += cols) {
      final slice = items.skip(i).take(cols).toList();
      rows.add(
        Row(
          spacing: gap,
          children: <Widget>[
            for (final w in slice) Expanded(child: w),
            for (var pad = slice.length; pad < cols; pad++)
              const Expanded(child: SizedBox.shrink()),
          ],
        ),
      );
    }
    return Column(spacing: gap, children: rows);
  }

  Widget _blPresetTile(
    BuildContext c, {
    required String label,
    required bool selected,
    required Color selectedColor,
    required VoidCallback onTap,
    Glyph? glyph,
    double height = 40,
  }) {
    final dk = _isDk(c);
    final grad = selected && selectedColor == _cB ? _gPri : null;
    final bg = selected ? selectedColor : _blockBg(c);
    final fg = selected ? _cWht : _fg(c).withValues(alpha: 0.90);
    final bdr = selected ? null : _fg(c).withValues(alpha: dk ? 0.08 : 0.06);
    return ElasticPress(
      child: GestureDetector(
        behavior: _hOp,
        onTap: onTap,
        child: DecoratedBox(
          decoration: _rBox(
            bg,
            14,
            gradient: grad,
            border: bdr,
            shadows: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: selectedColor.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: SizedBox(
            height: height,
            child: Padding(
              padding: _ehv(6, 0),
              child: Row(
                mainAxisAlignment: _mC,
                spacing: 4,
                children: <Widget>[
                  if (glyph != null) GlyphIcon(glyph, size: 13.5, color: fg),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _sC1(c).copyWith(color: fg),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBlacklistPage(BuildContext c, GuardianState st, bool isDesktop) {
    final dk = _isDk(c);
    final rules = _FB.blacklistRules;
    final activeRules = rules.where((r) => r.enabled).toList();
    final upCnt = activeRules.where((r) => r.upLimitKbps >= 0).length;
    final dnCnt = activeRules.where((r) => r.downLimitKbps >= 0).length;
    final fullCnt = activeRules
        .where((r) => r.upLimitKbps == 0 && r.downLimitKbps == 0)
        .length;
    final totalBlocked = rules.fold<int>(0, (s, r) => s + r.blockedBytes);

    final q = _blQ.trim().toLowerCase();
    final filtered = rules.where((r) {
      final meta = _FB.blRuleMetaOf(r);
      if (_blFilter == 'domain' && r.kind != 'DOM' && r.kind != 'SUFFIX') {
        return false;
      }
      if (_blFilter == 'ip' && r.kind != 'IP' && r.kind != 'CIDR') {
        return false;
      }
      if (_blFilter == 'up' && r.upLimitKbps < 0) return false;
      if (_blFilter == 'down' && r.downLimitKbps < 0) return false;
      if (_blFilter == 'proxy' && !meta.viaProxy) return false;
      if (_blFilter == 'direct' && meta.viaProxy) return false;
      if (_blCountryFilter != 'ALL' && meta.country != _blCountryFilter) {
        return false;
      }
      if (q.isNotEmpty &&
          !r.target.toLowerCase().contains(q) &&
          !r.note.toLowerCase().contains(q) &&
          !meta.country.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    _sortBlRules(filtered);
    final blCountryOpts = <String>{
      for (final r in rules) _FB.blRuleMetaOf(r).country,
      for (final h in _FB.liveHostItems) _FB.liveHostMetaOf(h.host).country,
      if (_blCountryFilter != 'ALL') _blCountryFilter,
    }..remove('DIRECT');
    final filteredLiveHosts = _FB.liveHostItems.where((it) {
      if (_blCollapseRules) return true;
      final meta = _FB.liveHostMetaOf(it.host);
      if (_blFilter == 'domain' && it.kind != 'DOM') return false;
      if (_blFilter == 'ip' && it.kind != 'IP') return false;
      if (_blFilter == 'proxy' && !meta.viaProxy) return false;
      if (_blFilter == 'direct' && meta.viaProxy) return false;
      if (_blCountryFilter != 'ALL' && meta.country != _blCountryFilter) {
        return false;
      }
      if (q.isNotEmpty &&
          !it.host.toLowerCase().contains(q) &&
          !it.proc.toLowerCase().contains(q) &&
          !meta.country.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();
    _sortLiveHosts(filteredLiveHosts);
    final anyExpanded = rules.any((r) => _blExpandedIds.contains(r.id));
    final speedCols = isDesktop ? 6 : 3;

    Widget statTile(String title, String val, Glyph g, Color col) {
      return DecoratedBox(
        decoration: _blockDeco(c, r: 20),
        child: SizedBox(
          height: 74,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              mainAxisAlignment: _mSB,
              crossAxisAlignment: _caS,
              children: <Widget>[
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: <Widget>[
                    GlyphIcon(g, size: 13.5, color: col),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _sC2(c).copyWith(color: col),
                      ),
                    ),
                  ],
                ),
                Text(
                  val,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyle.headline
                      .of(c, emphasized: true)
                      .copyWith(
                        color: _fg(c),
                        fontFeatures: const <FontFeature>[
                          FontFeature.tabularFigures(),
                        ],
                      ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        // 模块 1：全局上传/下载限制总控
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 10,
                        children: <Widget>[
                          _frontCheck(c, _FB.blacklistMasterEnabled, () async {
                            _FB.blacklistMasterEnabled =
                                !_FB.blacklistMasterEnabled;
                            _upd(() {});
                            await _FB.commitBlacklistChange(
                              _gRef,
                              reloadRules: true,
                            );
                            _showBottomToast(
                              _FB.blacklistMasterEnabled
                                  ? '已开启全局域名 / IP 流量限制'
                                  : '已暂停全局流量限制（规则保留）',
                              _FB.blacklistMasterEnabled ? 'success' : 'info',
                            );
                          }),
                          Text(
                            '全局限制',
                            style: AppTextStyle.headline.of(
                              c,
                              emphasized: true,
                            ),
                          ),
                          Flexible(
                            child: _badge(
                              c,
                              _FB.blacklistMasterEnabled
                                  ? '生效 ${activeRules.length} 条'
                                  : '已暂停',
                              _FB.blacklistMasterEnabled ? _cP : _cN,
                              dot: _FB.blacklistMasterEnabled,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 6,
                      children: <Widget>[
                        _badge(c, '代理+直连全局', _cD),
                        _iconBtn(c, AppGlyphs.clearAll, () async {
                          _FB.blacklistResetEpoch++;
                          _FB.blacklistRules = <BlacklistRule>[
                            for (final r in _FB.blacklistRules)
                              (
                                id: r.id,
                                target: r.target,
                                kind: r.kind,
                                matchSubdomain: r.matchSubdomain,
                                note: r.note,
                                enabled: r.enabled,
                                upLimitKbps: r.upLimitKbps,
                                downLimitKbps: r.downLimitKbps,
                                blockedBytes: 0,
                                hits: 0,
                              ),
                          ];
                          _upd(() {});
                          await _FB.commitBlacklistChange(_gRef);
                          _showBottomToast('已清零拦截流量统计', 'info');
                        }),
                      ],
                    ),
                  ],
                ),
                Row(
                  spacing: 9,
                  children: <Widget>[
                    Expanded(
                      child: statTile(
                        '限制上传',
                        '$upCnt 条',
                        AppGlyphs.arrowUp,
                        _cR,
                      ),
                    ),
                    Expanded(
                      child: statTile(
                        '限制下载',
                        '$dnCnt 条',
                        AppGlyphs.arrowDown,
                        _cW,
                      ),
                    ),
                    Expanded(
                      child: statTile(
                        '累计拦截',
                        fmtBytes(totalBlocked),
                        AppGlyphs.block,
                        _cD,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 模块 2：域名 / IP 规则列表（支持收纳与名字前勾选启用）
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 18,
              vertical: _blCollapseRules ? 14 : 18,
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 230),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: <Widget>[
                  GestureDetector(
                    behavior: _hOp,
                    onTap: () =>
                        _upd(() => _blCollapseRules = !_blCollapseRules),
                    child: Row(
                      mainAxisAlignment: _mSB,
                      children: <Widget>[
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: <Widget>[
                              Text(
                                '域名 / IP 列表',
                                style: AppTextStyle.headline.of(
                                  c,
                                  emphasized: true,
                                ),
                              ),
                              Flexible(
                                child: _badge(
                                  c,
                                  '${rules.length} 条 · 全禁 $fullCnt',
                                  _cN,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: <Widget>[
                            if (!_blCollapseRules && rules.isNotEmpty)
                              _pBtn(
                                c,
                                anyExpanded ? '收纳详情' : '展开详情',
                                () => _upd(() {
                                  if (anyExpanded) {
                                    _blExpandedIds.clear();
                                  } else {
                                    for (final r in rules) {
                                      _blExpandedIds.add(r.id);
                                    }
                                  }
                                }),
                                height: 32,
                                padding: _ehv(10, 0),
                              ),
                            _iconBtn(
                              c,
                              _blCollapseRules
                                  ? AppGlyphs.chevronDown
                                  : AppGlyphs.chevronUp,
                              () => _upd(
                                () => _blCollapseRules = !_blCollapseRules,
                              ),
                              active: !_blCollapseRules,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_blCollapseRules) ...<Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: _fg(c).withValues(alpha: dk ? 0.07 : 0.05),
                          ),
                        ),
                      ),
                      child: const SizedBox(height: 2),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: <Widget>[
                        for (final (fk, fl) in const <(String, String)>[
                          ('all', '全部'),
                          ('domain', '域名'),
                          ('ip', 'IP/网段'),
                          ('up', '限上传'),
                          ('down', '限下载'),
                          ('proxy', '代理'),
                          ('direct', '直连'),
                        ])
                          _pBtn(
                            c,
                            fl,
                            () => _upd(() => _blFilter = fk),
                            solid: _blFilter == fk,
                            active: _blFilter == fk,
                            height: 32,
                            padding: _ehv(11, 0),
                          ),
                      ],
                    ),
                    Wrap(
                      alignment: _wSB,
                      crossAxisAlignment: _wC,
                      spacing: 8,
                      runSpacing: 6,
                      children: <Widget>[
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: <Widget>[
                            for (final (ck, clbl) in <(String, String)>[
                              ('ALL', '全地区'),
                              ('DIRECT', '直连'),
                              for (final cc in blCountryOpts) (cc, cc),
                            ])
                              _pBtn(
                                c,
                                clbl,
                                () => _upd(() => _blCountryFilter = ck),
                                solid: _blCountryFilter == ck,
                                activeColor: _cB,
                                height: 29,
                                padding: _ehv(9.5, 0),
                              ),
                          ],
                        ),
                        Wrap(
                          spacing: 5,
                          runSpacing: 5,
                          children: <Widget>[
                            for (final (sk, slbl) in const <(String, String)>[
                              ('traffic', '活跃度'),
                              ('name', '名称'),
                              ('mode', '方式'),
                              ('country', '国家'),
                            ])
                              _pBtn(
                                c,
                                '${slbl}${_blSortBy == sk ? (_blSortAsc ? "↑" : "↓") : ""}',
                                () => _upd(() {
                                  if (_blSortBy == sk) {
                                    _blSortAsc = !_blSortAsc;
                                  } else {
                                    _blSortBy = sk;
                                    _blSortAsc = sk == 'name';
                                  }
                                }),
                                solid: _blSortBy == sk,
                                activeColor: _cB,
                                height: 29,
                                padding: _ehv(9.5, 0),
                              ),
                          ],
                        ),
                      ],
                    ),
                    if (rules.isNotEmpty || _blQ.isNotEmpty)
                      _inp(
                        c,
                        _blSearchCtrl,
                        _blSearchFocus,
                        '搜索域名、IP 或备注...',
                        _blQ,
                        (v) => _upd(() => _blQ = v),
                      ),
                    if (filtered.isEmpty)
                      DecoratedBox(
                        decoration: _blockDeco(c, r: 18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 22,
                          ),
                          child: Column(
                            spacing: 10,
                            children: <Widget>[
                              _txt(
                                c,
                                rules.isEmpty
                                    ? '尚未添加域名或 IP 限制规则'
                                    : '没有符合筛选条件的规则',
                                cap: true,
                              ),
                              if (rules.isEmpty)
                                _pBtn(
                                  c,
                                  '新增第一条规则',
                                  _openBlAddModal,
                                  glyph: AppGlyphs.add,
                                  solid: true,
                                  height: 34,
                                ),
                            ],
                          ),
                        ),
                      )
                    else
                      Column(
                        spacing: 9,
                        children: <Widget>[
                          for (final r in filtered)
                            _buildBlRuleRow(c, r, speedCols),
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),

        // 模块 3：活跃连接快选（实时读取当前连接域名与 IP 一键限制）
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 18,
              vertical: _blCollapseLive ? 14 : 18,
            ),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 230),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: <Widget>[
                  GestureDetector(
                    behavior: _hOp,
                    onTap: () => _upd(() => _blCollapseLive = !_blCollapseLive),
                    child: Row(
                      mainAxisAlignment: _mSB,
                      children: <Widget>[
                        Flexible(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 8,
                            children: <Widget>[
                              Text(
                                '活跃连接快选',
                                style: AppTextStyle.headline.of(
                                  c,
                                  emphasized: true,
                                ),
                              ),
                              _badge(
                                c,
                                filteredLiveHosts.length ==
                                        _FB.liveHostItems.length
                                    ? '${_FB.liveHostItems.length} 项'
                                    : '${filteredLiveHosts.length}/${_FB.liveHostItems.length} 项',
                                _cD,
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          spacing: 6,
                          children: <Widget>[
                            _iconBtn(c, AppGlyphs.refresh, () async {
                              await _FB.refreshLiveHostsAndBlStats(_gRef);
                              if (mounted) _upd(() {});
                            }),
                            _iconBtn(
                              c,
                              _blCollapseLive
                                  ? AppGlyphs.chevronDown
                                  : AppGlyphs.chevronUp,
                              () => _upd(
                                () => _blCollapseLive = !_blCollapseLive,
                              ),
                              active: !_blCollapseLive,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (!_blCollapseLive) ...<Widget>[
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          top: BorderSide(
                            color: _fg(c).withValues(alpha: dk ? 0.07 : 0.05),
                          ),
                        ),
                      ),
                      child: const SizedBox(height: 2),
                    ),
                    if (_FB.liveHostItems.isEmpty)
                      DecoratedBox(
                        decoration: _blockDeco(c, r: 18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 18,
                          ),
                          child: Center(
                            child: _txt(
                              c,
                              _FB.isRunning(_gRef)
                                  ? '等待活跃网络连接产生后自动列出域名与 IP'
                                  : '开启代理运行后，此处实时显示活跃域名与 IP 供一键限制',
                              cap: true,
                            ),
                          ),
                        ),
                      )
                    else if (filteredLiveHosts.isEmpty)
                      DecoratedBox(
                        decoration: _blockDeco(c, r: 18),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 18,
                          ),
                          child: Center(
                            child: _txt(c, '没有符合当前筛选条件的活跃连接', cap: true),
                          ),
                        ),
                      )
                    else
                      Column(
                        spacing: 8,
                        children: <Widget>[
                          for (final item in filteredLiveHosts)
                            _buildLiveHostQuickCard(c, item),
                        ],
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBlRuleRow(BuildContext c, BlacklistRule r, int speedCols) {
    final dk = _isDk(c);
    final exp = _blExpandedIds.contains(r.id);
    final activeRow = _FB.blacklistMasterEnabled && r.enabled;
    final modeBoth = r.upLimitKbps == 0 && r.downLimitKbps == 0;
    final wasFull = r.enabled && modeBoth;
    final modeUpOnly = r.upLimitKbps == 0 && r.downLimitKbps < 0;
    final modeDnOnly = r.upLimitKbps < 0 && r.downLimitKbps == 0;

    Future<void> updateRule(
      BlacklistRule next, {
      String? toast,
      bool reload = false,
      bool kill = false,
    }) async {
      _FB.blacklistRules = <BlacklistRule>[
        for (final x in _FB.blacklistRules)
          if (x.id == r.id) next else x,
      ];
      _upd(() {});
      await _FB.commitBlacklistChange(
        _gRef,
        reloadRules: reload,
        killTarget: kill ? next : null,
      );
      if (toast != null && toast.isNotEmpty) {
        _showBottomToast(toast, 'success');
      }
    }

    return Opacity(
      opacity: r.enabled ? 1.0 : 0.62,
      child: DecoratedBox(
        decoration: _blockDeco(c, r: 20),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: 13,
            vertical: exp ? 13 : 11,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: <Widget>[
              GestureDetector(
                behavior: _hOp,
                onTap: () => _upd(() {
                  if (!_blExpandedIds.remove(r.id)) _blExpandedIds.add(r.id);
                }),
                child: Row(
                  spacing: 9,
                  children: <Widget>[
                    _frontCheck(c, r.enabled, () {
                      final nxt = (
                        id: r.id,
                        target: r.target,
                        kind: r.kind,
                        matchSubdomain: r.matchSubdomain,
                        note: r.note,
                        enabled: !r.enabled,
                        upLimitKbps: r.upLimitKbps,
                        downLimitKbps: r.downLimitKbps,
                        blockedBytes: r.blockedBytes,
                        hits: r.hits,
                      );
                      unawaited(
                        updateRule(
                          nxt,
                          toast: '${nxt.enabled ? "已启用" : "已停用"} ${r.target}',
                          reload: r.upLimitKbps == 0 && r.downLimitKbps == 0,
                          kill:
                              nxt.enabled &&
                              r.upLimitKbps == 0 &&
                              r.downLimitKbps == 0,
                        ),
                      );
                    }),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: _caS,
                        spacing: 3,
                        children: <Widget>[
                          Text(
                            r.target,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sSb(c),
                          ),
                          Row(
                            spacing: 6,
                            children: <Widget>[
                              _blKindBadge(c, r.kind),
                              () {
                                final m = _FB.blRuleMetaOf(r);
                                return _badge(
                                  c,
                                  m.country == 'DIRECT' ? '直连' : m.country,
                                  m.viaProxy ? _cB : _cN,
                                );
                              }(),
                              if (r.note.isNotEmpty)
                                Flexible(
                                  child: _txt(
                                    c,
                                    r.note,
                                    cap: true,
                                    maxLines: 1,
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 5,
                      children: <Widget>[
                        _blDirPill(c, true, r.upLimitKbps, activeRow),
                        _blDirPill(c, false, r.downLimitKbps, activeRow),
                        GlyphIcon(
                          exp ? AppGlyphs.chevronUp : AppGlyphs.chevronDown,
                          size: 14,
                          color: _mu(c),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (exp) ...<Widget>[
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: _fg(c).withValues(alpha: dk ? 0.07 : 0.05),
                      ),
                    ),
                  ),
                  child: const SizedBox(height: 1),
                ),
                // 3 列快捷模式方砖
                Row(
                  spacing: 8,
                  children: <Widget>[
                    Expanded(
                      child: _blPresetTile(
                        c,
                        label: '双向拉黑',
                        glyph: AppGlyphs.block,
                        selected: modeBoth,
                        selectedColor: _cR,
                        height: 42,
                        onTap: () => unawaited(
                          updateRule(
                            (
                              id: r.id,
                              target: r.target,
                              kind: r.kind,
                              matchSubdomain: r.matchSubdomain,
                              note: r.note,
                              enabled: true,
                              upLimitKbps: 0,
                              downLimitKbps: 0,
                              blockedBytes: r.blockedBytes,
                              hits: r.hits,
                            ),
                            toast: '${r.target} 已设为双向拉黑',
                            reload: true,
                            kill: true,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _blPresetTile(
                        c,
                        label: '仅禁上传',
                        glyph: AppGlyphs.arrowUp,
                        selected: modeUpOnly,
                        selectedColor: _cB,
                        height: 42,
                        onTap: () => unawaited(
                          updateRule(
                            (
                              id: r.id,
                              target: r.target,
                              kind: r.kind,
                              matchSubdomain: r.matchSubdomain,
                              note: r.note,
                              enabled: true,
                              upLimitKbps: 0,
                              downLimitKbps: -1,
                              blockedBytes: r.blockedBytes,
                              hits: r.hits,
                            ),
                            toast: '${r.target} 已设为仅禁上传',
                            reload: modeBoth,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: _blPresetTile(
                        c,
                        label: '仅禁下载',
                        glyph: AppGlyphs.arrowDown,
                        selected: modeDnOnly,
                        selectedColor: _cB,
                        height: 42,
                        onTap: () => unawaited(
                          updateRule(
                            (
                              id: r.id,
                              target: r.target,
                              kind: r.kind,
                              matchSubdomain: r.matchSubdomain,
                              note: r.note,
                              enabled: true,
                              upLimitKbps: -1,
                              downLimitKbps: 0,
                              blockedBytes: r.blockedBytes,
                              hits: r.hits,
                            ),
                            toast: '${r.target} 已设为仅禁下载',
                            reload: modeBoth,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                // 上传限制 3 列网格
                DecoratedBox(
                  decoration: _rBox(
                    _subBg(c),
                    16,
                    border: _fg(c).withValues(alpha: dk ? 0.06 : 0.04),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4,
                              children: <Widget>[
                                GlyphIcon(
                                  AppGlyphs.arrowUp,
                                  size: 13.5,
                                  color: _cR,
                                ),
                                Text(
                                  '上传限制',
                                  style: _sC1(c).copyWith(color: _cR),
                                ),
                              ],
                            ),
                            _txt(
                              c,
                              '当前：${_fmtBlLimit(r.upLimitKbps)}',
                              cap: true,
                            ),
                          ],
                        ),
                        _blGrid(speedCols, <Widget>[
                          for (final (kb, lbl) in _blUpPresets)
                            _blPresetTile(
                              c,
                              label: lbl,
                              selected: r.upLimitKbps == kb,
                              selectedColor: kb == 0 ? _cR : _cB,
                              onTap: () {
                                final nextDn = kb < 0 && r.downLimitKbps < 0
                                    ? 0
                                    : r.downLimitKbps;
                                final nextBoth = kb == 0 && nextDn == 0;
                                unawaited(
                                  updateRule(
                                    (
                                      id: r.id,
                                      target: r.target,
                                      kind: r.kind,
                                      matchSubdomain: r.matchSubdomain,
                                      note: r.note,
                                      enabled: true,
                                      upLimitKbps: kb,
                                      downLimitKbps: nextDn,
                                      blockedBytes: r.blockedBytes,
                                      hits: r.hits,
                                    ),
                                    toast:
                                        '${r.target} 上传设为 ${_fmtBlLimit(kb)}',
                                    reload: wasFull != nextBoth,
                                    kill: nextBoth,
                                  ),
                                );
                              },
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),
                // 下载限制 3 列网格
                DecoratedBox(
                  decoration: _rBox(
                    _subBg(c),
                    16,
                    border: _fg(c).withValues(alpha: dk ? 0.06 : 0.04),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 8,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              spacing: 4,
                              children: <Widget>[
                                GlyphIcon(
                                  AppGlyphs.arrowDown,
                                  size: 13.5,
                                  color: _cW,
                                ),
                                Text(
                                  '下载限制',
                                  style: _sC1(c).copyWith(color: _cW),
                                ),
                              ],
                            ),
                            _txt(
                              c,
                              '当前：${_fmtBlLimit(r.downLimitKbps)}',
                              cap: true,
                            ),
                          ],
                        ),
                        _blGrid(speedCols, <Widget>[
                          for (final (kb, lbl) in _blDnPresets)
                            _blPresetTile(
                              c,
                              label: lbl,
                              selected: r.downLimitKbps == kb,
                              selectedColor: kb == 0 ? _cR : _cB,
                              onTap: () {
                                final nextUp = kb < 0 && r.upLimitKbps < 0
                                    ? 0
                                    : r.upLimitKbps;
                                final nextBoth = nextUp == 0 && kb == 0;
                                unawaited(
                                  updateRule(
                                    (
                                      id: r.id,
                                      target: r.target,
                                      kind: r.kind,
                                      matchSubdomain: r.matchSubdomain,
                                      note: r.note,
                                      enabled: true,
                                      upLimitKbps: nextUp,
                                      downLimitKbps: kb,
                                      blockedBytes: r.blockedBytes,
                                      hits: r.hits,
                                    ),
                                    toast:
                                        '${r.target} 下载设为 ${_fmtBlLimit(kb)}',
                                    reload: wasFull != nextBoth,
                                    kill: nextBoth,
                                  ),
                                );
                              },
                            ),
                        ]),
                      ],
                    ),
                  ),
                ),
                // 底部辅助与删除栏
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Flexible(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 8,
                        children: <Widget>[
                          if (r.kind == 'DOM' || r.kind == 'SUFFIX')
                            _pBtn(
                              c,
                              r.matchSubdomain ? '含子域名 (*.xx)' : '仅精确域名',
                              () {
                                final nextSub = !r.matchSubdomain;
                                final bare = r.target.replaceFirst(
                                  RegExp(r'^\*\.'),
                                  '',
                                );
                                unawaited(
                                  updateRule(
                                    (
                                      id: r.id,
                                      target: nextSub ? '*.$bare' : bare,
                                      kind: nextSub ? 'SUFFIX' : 'DOM',
                                      matchSubdomain: nextSub,
                                      note: r.note,
                                      enabled: r.enabled,
                                      upLimitKbps: r.upLimitKbps,
                                      downLimitKbps: r.downLimitKbps,
                                      blockedBytes: r.blockedBytes,
                                      hits: r.hits,
                                    ),
                                    toast: '已切换为${nextSub ? "含子域名" : "精确域名"}匹配',
                                    reload: modeBoth,
                                  ),
                                );
                              },
                              active: r.matchSubdomain,
                              height: 30,
                              padding: _ehv(10, 0),
                            ),
                          Flexible(
                            child: _txt(
                              c,
                              '已拦 ${fmtBytes(r.blockedBytes)} · ${r.hits} 次',
                              cap: true,
                              maxLines: 1,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _pBtn(
                      c,
                      '删除',
                      () async {
                        _FB.blacklistRules = _FB.blacklistRules
                            .where((x) => x.id != r.id)
                            .toList();
                        _blExpandedIds.remove(r.id);
                        _upd(() {});
                        await _FB.commitBlacklistChange(
                          _gRef,
                          reloadRules: modeBoth,
                        );
                        _showBottomToast('已移除规则：${r.target}', 'info');
                      },
                      glyph: AppGlyphs.delete,
                      active: true,
                      activeColor: _cR,
                      height: 30,
                      padding: _ehv(10, 0),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLiveHostQuickCard(BuildContext c, LiveHostItem item) {
    final bare = item.host.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase();
    final hit = _FB.blacklistRules
        .where(
          (r) =>
              r.enabled &&
              r.target.replaceFirst(RegExp(r'^\*\.'), '').toLowerCase() == bare,
        )
        .firstOrNull;
    final upOnly = hit != null && hit.upLimitKbps == 0 && hit.downLimitKbps < 0;
    final dnOnly = hit != null && hit.upLimitKbps < 0 && hit.downLimitKbps == 0;
    final both = hit != null && hit.upLimitKbps == 0 && hit.downLimitKbps == 0;

    return DecoratedBox(
      decoration: _blockDeco(c, r: 18),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 9,
          children: <Widget>[
            Row(
              mainAxisAlignment: _mSB,
              spacing: 8,
              children: <Widget>[
                Expanded(
                  child: Row(
                    spacing: 6,
                    children: <Widget>[
                      _blKindBadge(c, item.kind),
                      Flexible(
                        child: Text(
                          item.host,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _sC1(c),
                        ),
                      ),
                      _badge(c, item.proc, _cN),
                      () {
                        final m = _FB.liveHostMetaOf(item.host);
                        return _badge(
                          c,
                          m.country == 'DIRECT' ? '直连' : m.country,
                          m.viaProxy ? _cB : _cN,
                        );
                      }(),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 8,
                  children: <Widget>[
                    Text(
                      '↑ ${fmtRate(item.upBps)}',
                      style: _sC2(c).copyWith(color: _cR),
                    ),
                    Text(
                      '↓ ${fmtRate(item.downBps)}',
                      style: _sC2(c).copyWith(color: _cD),
                    ),
                  ],
                ),
              ],
            ),
            Row(
              spacing: 7,
              children: <Widget>[
                Expanded(
                  child: _blPresetTile(
                    c,
                    label: '↑ 禁上传',
                    selected: upOnly,
                    selectedColor: _cB,
                    height: 36,
                    onTap: () => unawaited(
                      _quickRestrictLiveHost(item.host, item.kind, 'up'),
                    ),
                  ),
                ),
                Expanded(
                  child: _blPresetTile(
                    c,
                    label: '↓ 禁下载',
                    selected: dnOnly,
                    selectedColor: _cB,
                    height: 36,
                    onTap: () => unawaited(
                      _quickRestrictLiveHost(item.host, item.kind, 'down'),
                    ),
                  ),
                ),
                Expanded(
                  child: _blPresetTile(
                    c,
                    label: '双向拉黑',
                    selected: both,
                    selectedColor: _cR,
                    height: 36,
                    onTap: () => unawaited(
                      _quickRestrictLiveHost(item.host, item.kind, 'both'),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBlAddModal(BuildContext c) {
    final dk = _isDk(c);
    final modeBoth = _blNewUpKbps == 0 && _blNewDnKbps == 0;
    final modeUp = _blNewUpKbps == 0 && _blNewDnKbps < 0;
    final modeDn = _blNewUpKbps < 0 && _blNewDnKbps == 0;
    final baseSty = AppTextStyle.subheadline.of(c);

    return GestureDetector(
      behavior: _hOp,
      onTap: () => _upd(() => _blAddOpen = false),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF000000).withValues(alpha: 0.68),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: GestureDetector(
                behavior: _hOp,
                onTap: () {},
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 460,
                    maxHeight: 680,
                  ),
                  child: DecoratedBox(
                    decoration: _rBox(
                      _cardBg(c),
                      28,
                      border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                      shadows: _e2Shadows(c),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 16, 16, 13),
                          child: Row(
                            mainAxisAlignment: _mSB,
                            children: <Widget>[
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                spacing: 9,
                                children: <Widget>[
                                  DecoratedBox(
                                    decoration: _rBox(
                                      _cR.withValues(alpha: dk ? 0.18 : 0.11),
                                      10,
                                    ),
                                    child: SizedBox.square(
                                      dimension: 32,
                                      child: Center(
                                        child: GlyphIcon(
                                          AppGlyphs.block,
                                          size: 16,
                                          color: _cR,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '新增域名 / IP 限制',
                                    style: AppTextStyle.headline.of(
                                      c,
                                      emphasized: true,
                                    ),
                                  ),
                                ],
                              ),
                              _iconBtn(
                                c,
                                AppGlyphs.close,
                                () => _upd(() => _blAddOpen = false),
                              ),
                            ],
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: _fg(
                                  c,
                                ).withValues(alpha: dk ? 0.08 : 0.06),
                              ),
                            ),
                          ),
                          child: const SizedBox(height: 1),
                        ),
                        Flexible(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 13,
                              children: <Widget>[
                                if (_blAddErr.isNotEmpty)
                                  DecoratedBox(
                                    decoration: _rBox(
                                      _cR.withValues(alpha: 0.14),
                                      14,
                                      border: _cR.withValues(alpha: 0.35),
                                    ),
                                    child: Padding(
                                      padding: _ehv(12, 9),
                                      child: Row(
                                        spacing: 8,
                                        children: <Widget>[
                                          GlyphIcon(
                                            AppGlyphs.warning,
                                            size: 15,
                                            color: _cR,
                                          ),
                                          Expanded(
                                            child: _txt(
                                              c,
                                              _blAddErr,
                                              b: true,
                                              cap: true,
                                              col: _cR,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                Row(
                                  mainAxisAlignment: _mSB,
                                  children: <Widget>[
                                    _txt(
                                      c,
                                      '域名 / 泛域名 / IP / CIDR（支持多行）',
                                      b: true,
                                      cap: true,
                                    ),
                                    _pBtn(
                                      c,
                                      '粘贴剪贴板',
                                      () => unawaited(_pasteBlTargets()),
                                      glyph: AppGlyphs.paste,
                                      height: 28,
                                      padding: _ehv(9, 0),
                                    ),
                                  ],
                                ),
                                DecoratedBox(
                                  decoration: _rBox(
                                    _subBg(c),
                                    16,
                                    border: _fg(
                                      c,
                                    ).withValues(alpha: dk ? 0.10 : 0.07),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: TextField(
                                      controller: _blTargetsCtrl,
                                      focusNode: _blTargetsFocus,
                                      maxLines: 3,
                                      autocorrect: false,
                                      cursorColor: _cB,
                                      style: baseSty.copyWith(color: _fg(c)),
                                      onChanged: (_) {
                                        if (_blAddErr.isNotEmpty) {
                                          _upd(() => _blAddErr = '');
                                        }
                                      },
                                      decoration: InputDecoration.collapsed(
                                        border: const NoInputBorder(),
                                        hintText:
                                            '例如：\n*.pcdn.bilivideo.com\n45.134.26.0/24',
                                        hintStyle: baseSty.copyWith(
                                          color: _mu(c),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                GestureDetector(
                                  behavior: _hOp,
                                  onTap: () =>
                                      _upd(() => _blMatchSub = !_blMatchSub),
                                  child: Row(
                                    spacing: 9,
                                    children: <Widget>[
                                      _frontCheck(
                                        c,
                                        _blMatchSub,
                                        () => _upd(
                                          () => _blMatchSub = !_blMatchSub,
                                        ),
                                      ),
                                      Expanded(
                                        child: _txt(
                                          c,
                                          '域名自动覆盖子域名 (*.domain)',
                                          b: true,
                                          cap: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: _caS,
                                  spacing: 6,
                                  children: <Widget>[
                                    _txt(c, '备注（选填）', b: true, cap: true),
                                    _inp(
                                      c,
                                      _blNoteCtrl,
                                      _blNoteFocus,
                                      '例如：PCDN 偷跑上传 / 遥测拦截',
                                      _blNoteCtrl.text,
                                      (_) => _upd(() {}),
                                    ),
                                  ],
                                ),
                                Row(
                                  spacing: 8,
                                  children: <Widget>[
                                    Expanded(
                                      child: _blPresetTile(
                                        c,
                                        label: '双向拉黑',
                                        glyph: AppGlyphs.block,
                                        selected: modeBoth,
                                        selectedColor: _cR,
                                        height: 42,
                                        onTap: () => _upd(() {
                                          _blNewUpKbps = 0;
                                          _blNewDnKbps = 0;
                                        }),
                                      ),
                                    ),
                                    Expanded(
                                      child: _blPresetTile(
                                        c,
                                        label: '仅禁上传',
                                        glyph: AppGlyphs.arrowUp,
                                        selected: modeUp,
                                        selectedColor: _cB,
                                        height: 42,
                                        onTap: () => _upd(() {
                                          _blNewUpKbps = 0;
                                          _blNewDnKbps = -1;
                                        }),
                                      ),
                                    ),
                                    Expanded(
                                      child: _blPresetTile(
                                        c,
                                        label: '仅禁下载',
                                        glyph: AppGlyphs.arrowDown,
                                        selected: modeDn,
                                        selectedColor: _cB,
                                        height: 42,
                                        onTap: () => _upd(() {
                                          _blNewUpKbps = -1;
                                          _blNewDnKbps = 0;
                                        }),
                                      ),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 7,
                                  children: <Widget>[
                                    Row(
                                      mainAxisAlignment: _mSB,
                                      children: <Widget>[
                                        Text(
                                          '↑ 上传限制',
                                          style: _sC1(c).copyWith(color: _cR),
                                        ),
                                        _txt(
                                          c,
                                          _fmtBlLimit(_blNewUpKbps),
                                          cap: true,
                                        ),
                                      ],
                                    ),
                                    _blGrid(3, <Widget>[
                                      for (final (kb, lbl) in _blUpPresets)
                                        _blPresetTile(
                                          c,
                                          label: lbl,
                                          selected: _blNewUpKbps == kb,
                                          selectedColor: kb == 0 ? _cR : _cB,
                                          onTap: () =>
                                              _upd(() => _blNewUpKbps = kb),
                                        ),
                                    ]),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 7,
                                  children: <Widget>[
                                    Row(
                                      mainAxisAlignment: _mSB,
                                      children: <Widget>[
                                        Text(
                                          '↓ 下载限制',
                                          style: _sC1(c).copyWith(color: _cW),
                                        ),
                                        _txt(
                                          c,
                                          _fmtBlLimit(_blNewDnKbps),
                                          cap: true,
                                        ),
                                      ],
                                    ),
                                    _blGrid(3, <Widget>[
                                      for (final (kb, lbl) in _blDnPresets)
                                        _blPresetTile(
                                          c,
                                          label: lbl,
                                          selected: _blNewDnKbps == kb,
                                          selectedColor: kb == 0 ? _cR : _cB,
                                          onTap: () =>
                                              _upd(() => _blNewDnKbps = kb),
                                        ),
                                    ]),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: _fg(
                                  c,
                                ).withValues(alpha: dk ? 0.08 : 0.06),
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 13,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              spacing: 10,
                              children: <Widget>[
                                _pBtn(
                                  c,
                                  '取消',
                                  () => _upd(() => _blAddOpen = false),
                                  height: 38,
                                ),
                                _pBtn(
                                  c,
                                  '添加并生效',
                                  () => unawaited(_confirmAddBlRules()),
                                  glyph: AppGlyphs.check,
                                  solid: true,
                                  activeColor: _cB,
                                  height: 38,
                                  padding: _ehv(16, 0),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _doImportUrl() async {
    if (_impBusy) return;
    final u = _impUrlCtrl.text.trim();
    if (u.isEmpty) {
      _upd(() => _impErr = '请粘贴订阅 URL 或 vless/vmess/hy2/ss 分享链接');
      return;
    }
    _upd(() {
      _impBusy = true;
      _impErr = '';
    });
    final res = await _FB.importSubFromUrl(
      _gRef,
      url: u,
      label: _impNameCtrl.text.trim(),
      ageKey: _impAgeCtrl.text.trim(),
    );
    if (!mounted) return;
    if (res.ok) {
      FocusManager.instance.primaryFocus?.unfocus();
      _upd(() {
        _impBusy = false;
        _impOpen = false;
      });
      _showBottomToast(res.msg, 'success');
    } else {
      _upd(() {
        _impBusy = false;
        _impErr = res.msg;
      });
    }
  }

  Future<void> _doBackupExport() async {
    if (_bakBusy) return;
    _upd(() => _bakBusy = true);
    final res = await _FB.exportFullBackupZip(_gRef);
    if (!mounted) return;
    _upd(() => _bakBusy = false);
    if (res.msg.isNotEmpty)
      _showBottomToast(res.msg, res.ok ? 'success' : 'error');
  }

  Future<void> _doBackupRestore() async {
    if (_bakBusy) return;
    _upd(() => _bakBusy = true);
    final res = await _FB.restoreFullBackupZip(_gRef);
    if (!mounted) return;
    if (res.ok) await ref.read(guardianProvider.notifier).reloadAfterRestore();
    if (!mounted) return;
    _upd(() => _bakBusy = false);
    if (res.msg.isNotEmpty)
      _showBottomToast(res.msg, res.ok ? 'success' : 'error');
  }

  Widget _buildSubDelConfirmModal(BuildContext c) {
    final dk = _isDk(c), subId = _delSubId, subLbl = _delSubLbl;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: _delSubBusy ? null : () => _upd(() => _delSubId = 0),
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Surface(
                color: _cardBg(c),
                child: DecoratedBox(
                  decoration: _rBox(
                    _cardBg(c),
                    24,
                    border: _cR.withValues(alpha: dk ? 0.36 : 0.28),
                    shadows: _e2Shadows(c),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: _caS,
                      spacing: 14,
                      children: <Widget>[
                        Row(
                          spacing: 10,
                          children: <Widget>[
                            DecoratedBox(
                              decoration: _rBox(
                                _cR.withValues(alpha: 0.14),
                                12,
                              ),
                              child: SizedBox.square(
                                dimension: 36,
                                child: Center(
                                  child: GlyphIcon(
                                    AppGlyphs.delete,
                                    size: 18,
                                    color: _cR,
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '删除订阅',
                                style: AppTextStyle.headline.of(
                                  c,
                                  emphasized: true,
                                ),
                              ),
                            ),
                            _iconBtn(
                              c,
                              AppGlyphs.close,
                              _delSubBusy
                                  ? null
                                  : () => _upd(() => _delSubId = 0),
                            ),
                          ],
                        ),
                        Text(
                          '确定要删除订阅「$subLbl」吗？删除后将同步移除该订阅的本地节点缓存及国家优先绑定。',
                          style: AppTextStyle.body
                              .of(c)
                              .copyWith(color: _mu(c), height: 1.45),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          spacing: 10,
                          children: <Widget>[
                            _pBtn(
                              c,
                              '取消',
                              _delSubBusy
                                  ? null
                                  : () => _upd(() => _delSubId = 0),
                              height: 38,
                            ),
                            _pBtn(
                              c,
                              _delSubBusy ? '删除中...' : '确认删除',
                              _delSubBusy
                                  ? null
                                  : () async {
                                      _upd(() => _delSubBusy = true);
                                      try {
                                        await _FB.deleteSubById(_gRef, subId);
                                      } catch (e) {
                                        if (!mounted) return;
                                        _upd(() => _delSubBusy = false);
                                        _showBottomToast('删除订阅失败：$e', 'error');
                                        return;
                                      }
                                      if (!mounted) return;
                                      _expandedSubIds.remove(subId);
                                      if (_bindPopSubId == subId) {
                                        _bindPopSubId = 0;
                                      }
                                      _upd(() {
                                        _delSubBusy = false;
                                        _delSubId = 0;
                                      });
                                      _showBottomToast(
                                        '已删除订阅「$subLbl」',
                                        'info',
                                      );
                                    },
                              glyph: AppGlyphs.delete,
                              solid: true,
                              activeColor: _cR,
                              height: 38,
                              padding: _ehv(16, 0),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubImportModal(BuildContext c) {
    final dk = _isDk(c),
        kbB = MediaQuery.viewInsetsOf(c).bottom,
        isMob = Platform.isAndroid || Platform.isIOS;
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: _impBusy
                ? null
                : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    _upd(() => _impOpen = false);
                  },
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(12, 12, 12, math.max(12.0, kbB + 8)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520, maxHeight: 620),
              child: Surface(
                color: _cardBg(c),
                child: DecoratedBox(
                  decoration: _rBox(
                    _cardBg(c),
                    28,
                    border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                    shadows: _e2Shadows(c),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(18, 15, 18, 10),
                        child: Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            Row(
                              spacing: 8,
                              children: <Widget>[
                                DecoratedBox(
                                  decoration: _rBox(
                                    _cB.withValues(alpha: dk ? 0.18 : 0.10),
                                    10,
                                  ),
                                  child: SizedBox.square(
                                    dimension: 30,
                                    child: Center(
                                      child: GlyphIcon(
                                        AppGlyphs.cloudDownload,
                                        size: 16,
                                        color: dk ? _cD : _cB,
                                      ),
                                    ),
                                  ),
                                ),
                                Text(
                                  '新增订阅',
                                  style: AppTextStyle.headline.of(
                                    c,
                                    emphasized: true,
                                  ),
                                ),
                              ],
                            ),
                            _iconBtn(
                              c,
                              AppGlyphs.close,
                              _impBusy
                                  ? null
                                  : () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      _upd(() => _impOpen = false);
                                    },
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 12,
                            children: <Widget>[
                              if (_impErr.isNotEmpty)
                                DecoratedBox(
                                  decoration: _rBox(
                                    _cR.withValues(alpha: 0.14),
                                    14,
                                    border: _cR.withValues(alpha: 0.36),
                                  ),
                                  child: Padding(
                                    padding: _ehv(12, 9),
                                    child: Row(
                                      spacing: 8,
                                      children: <Widget>[
                                        GlyphIcon(
                                          AppGlyphs.warning,
                                          size: 15,
                                          color: _cR,
                                        ),
                                        Expanded(
                                          child: Text(
                                            _impErr,
                                            style: _sC1(c).copyWith(color: _cR),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              Column(
                                crossAxisAlignment: _caS,
                                spacing: 6,
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment: _mSB,
                                    children: <Widget>[
                                      Text('订阅地址 / 节点分享链接', style: _sC1(c)),
                                      GestureDetector(
                                        behavior: _hOp,
                                        onTap: () async {
                                          final data = await Clipboard.getData(
                                            'text/plain',
                                          );
                                          final txt = data?.text?.trim() ?? '';
                                          if (txt.isNotEmpty && mounted) {
                                            _impUrlCtrl.text = txt;
                                            _upd(() => _impErr = '');
                                          }
                                        },
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          spacing: 4,
                                          children: <Widget>[
                                            GlyphIcon(
                                              AppGlyphs.paste,
                                              size: 13,
                                              color: dk ? _cD : _cB,
                                            ),
                                            Text(
                                              '粘贴剪贴板',
                                              style: _sC1(
                                                c,
                                              ).copyWith(color: dk ? _cD : _cB),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  DecoratedBox(
                                    decoration: _blockDeco(c, r: 14),
                                    child: Padding(
                                      padding: _ehv(12, 9),
                                      child: TextField(
                                        controller: _impUrlCtrl,
                                        focusNode: _impUrlFocus,
                                        minLines: 2,
                                        maxLines: 4,
                                        autocorrect: false,
                                        cursorColor: _cB,
                                        onChanged: (_) {
                                          if (_impErr.isNotEmpty)
                                            _upd(() => _impErr = '');
                                        },
                                        style: AppTextStyle.body
                                            .of(c)
                                            .copyWith(color: _fg(c)),
                                        decoration: InputDecoration.collapsed(
                                          border: const NoInputBorder(),
                                          hintText:
                                              'https://... 或多行 vless:// vmess:// hy2:// ss://',
                                          hintStyle: AppTextStyle.body
                                              .of(c)
                                              .copyWith(color: _mu(c)),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                spacing: 8,
                                children: <Widget>[
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 5,
                                      children: <Widget>[
                                        Text('显示名称（选填）', style: _sC1(c)),
                                        _inp(
                                          c,
                                          _impNameCtrl,
                                          _impNameFocus,
                                          '自动识别名称',
                                          _impNameCtrl.text,
                                          (_) {},
                                        ),
                                      ],
                                    ),
                                  ),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 5,
                                      children: <Widget>[
                                        Text('Age 私钥（选填）', style: _sC1(c)),
                                        _inp(
                                          c,
                                          _impAgeCtrl,
                                          _impAgeFocus,
                                          'AGE-SECRET-KEY...',
                                          _impAgeCtrl.text,
                                          (_) {},
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              _bentoActionTile(
                                c,
                                glyph: AppGlyphs.cloudDownload,
                                label: _impBusy ? '正在拉取并校验订阅...' : '立即拉取并导入',
                                onTap: _impBusy
                                    ? null
                                    : () => unawaited(_doImportUrl()),
                                solid: true,
                                activeColor: _cB,
                                height: 46,
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  border: Border(
                                    top: BorderSide(
                                      color: _fg(
                                        c,
                                      ).withValues(alpha: dk ? 0.08 : 0.06),
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: Column(
                                    crossAxisAlignment: _caS,
                                    spacing: 8,
                                    children: <Widget>[
                                      _txt(c, '其他导入方式', cap: true, b: true),
                                      Row(
                                        spacing: 8,
                                        children: <Widget>[
                                          Expanded(
                                            child: _bentoActionTile(
                                              c,
                                              glyph: AppGlyphs.importFile,
                                              label: '本地 YAML 文件',
                                              onTap: _impBusy
                                                  ? null
                                                  : () async {
                                                      _upd(
                                                        () => _impOpen = false,
                                                      );
                                                      final r = await _FB
                                                          .importSubFromLocalFile(
                                                            _gRef,
                                                          );
                                                      if (mounted &&
                                                          r.msg.isNotEmpty)
                                                        _showBottomToast(
                                                          r.msg,
                                                          r.ok
                                                              ? 'success'
                                                              : 'error',
                                                        );
                                                    },
                                              height: 44,
                                            ),
                                          ),
                                          if (isMob)
                                            Expanded(
                                              child: _bentoActionTile(
                                                c,
                                                glyph: AppGlyphs.camera,
                                                label: '相机扫码',
                                                onTap: _impBusy
                                                    ? null
                                                    : () async {
                                                        _upd(
                                                          () =>
                                                              _impOpen = false,
                                                        );
                                                        final r = await _FB
                                                            .importSubFromQr(
                                                              c,
                                                              _gRef,
                                                            );
                                                        if (mounted &&
                                                            r.msg.isNotEmpty)
                                                          _showBottomToast(
                                                            r.msg,
                                                            r.ok
                                                                ? 'success'
                                                                : 'error',
                                                          );
                                                      },
                                                height: 44,
                                              ),
                                            ),
                                          Expanded(
                                            child: _bentoActionTile(
                                              c,
                                              glyph: AppGlyphs.qrCode,
                                              label: isMob ? '相册识码' : '识别二维码图',
                                              onTap: _impBusy
                                                  ? null
                                                  : () async {
                                                      _upd(
                                                        () => _impOpen = false,
                                                      );
                                                      final r = await _FB
                                                          .importSubFromQr(
                                                            c,
                                                            _gRef,
                                                            fromGallery: true,
                                                          );
                                                      if (mounted &&
                                                          r.msg.isNotEmpty)
                                                        _showBottomToast(
                                                          r.msg,
                                                          r.ok
                                                              ? 'success'
                                                              : 'error',
                                                        );
                                                    },
                                              height: 44,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHkRecorderModal(BuildContext c) {
    final dk = _isDk(c), act = _hkRecAct;
    if (act == null) return const SizedBox.shrink();
    final labels = ShortcutLabels.host();
    final hasKey = _hkRecKey != null,
        valid = isValidHotKey(_hkRecMods, _hkRecKey);
    final invalid = hasKey && !valid;
    final conflict = valid
        ? _FB.checkHotKeyConflictTitle(ref, act, _hkRecMods, _hkRecKey)
        : null;
    final capParts = hasKey
        ? labels.parts(_hkRecMods, _hkRecKey!)
        : (_hkRecMods.isNotEmpty
              ? <String>[...labels.modifierParts(_hkRecMods), '…']
              : const <String>[]);
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: _closeHkRecorder,
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Focus(
                autofocus: true,
                onKeyEvent: (_, _) => KeyEventResult.handled,
                child: Surface(
                  color: _cardBg(c),
                  child: DecoratedBox(
                    decoration: _rBox(
                      _cardBg(c),
                      26,
                      border: (invalid ? _cR : _cB).withValues(alpha: 0.42),
                      shadows: _e2Shadows(c),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: _caS,
                        spacing: 14,
                        children: <Widget>[
                          Row(
                            mainAxisAlignment: _mSB,
                            children: <Widget>[
                              Row(
                                spacing: 8,
                                children: <Widget>[
                                  GlyphIcon(
                                    AppGlyphs.keyboard,
                                    size: 18,
                                    color: dk ? _cD : _cB,
                                  ),
                                  Text(
                                    _hkRecTitle,
                                    style: AppTextStyle.headline.of(
                                      c,
                                      emphasized: true,
                                    ),
                                  ),
                                ],
                              ),
                              _iconBtn(c, AppGlyphs.close, _closeHkRecorder),
                            ],
                          ),
                          DecoratedBox(
                            decoration: _rBox(
                              _blockBg(c),
                              18,
                              border: (invalid ? _cR : (valid ? _cP : _cB))
                                  .withValues(alpha: 0.45),
                              borderWidth: 1.4,
                            ),
                            child: SizedBox(
                              height: 86,
                              child: Center(
                                child: capParts.isEmpty
                                    ? Text(
                                        '请直接按下组合键（如 Ctrl + Alt + S）',
                                        style: AppTextStyle.body
                                            .of(c)
                                            .copyWith(color: _mu(c)),
                                      )
                                    : Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        alignment: WrapAlignment.center,
                                        children: <Widget>[
                                          for (final p in capParts)
                                            DecoratedBox(
                                              decoration: _rBox(
                                                invalid
                                                    ? _cR.withValues(
                                                        alpha: 0.16,
                                                      )
                                                    : _cardBg(c),
                                                10,
                                                border: _fg(c).withValues(
                                                  alpha: dk ? 0.16 : 0.10,
                                                ),
                                              ),
                                              child: Padding(
                                                padding: _ehv(12, 8),
                                                child: Text(
                                                  p,
                                                  style: AppTextStyle.headline
                                                      .of(c, emphasized: true)
                                                      .copyWith(
                                                        color: invalid
                                                            ? _cR
                                                            : _fg(c),
                                                      ),
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                              ),
                            ),
                          ),
                          if (invalid)
                            Text(
                              '全局快捷键必须至少包含一个修饰键（${labels.modifierParts(primaryHotKeyModifiers).join(" / ")}）',
                              style: _sC1(c).copyWith(color: _cR),
                            )
                          else if (conflict != null)
                            Text(
                              '提示：该组合键当前已被「$conflict」使用，保存后将自动接管。',
                              style: _sC1(c).copyWith(color: _cW),
                            ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            spacing: 8,
                            children: <Widget>[
                              if (_hkRecHadOld)
                                _pBtn(
                                  c,
                                  '清除绑定',
                                  () {
                                    _FB.saveHotKeyRow(
                                      ref,
                                      act,
                                      const <KeyboardModifier>{},
                                      null,
                                    );
                                    _closeHkRecorder();
                                    _showBottomToast(
                                      '已清除「$_hkRecTitle」快捷键',
                                      'info',
                                    );
                                  },
                                  active: true,
                                  activeColor: _cR,
                                  height: 38,
                                ),
                              _pBtn(c, '取消', _closeHkRecorder, height: 38),
                              _pBtn(
                                c,
                                '保存快捷键',
                                valid
                                    ? () {
                                        final savedText = labels.text(
                                          _hkRecMods,
                                          _hkRecKey!,
                                        );
                                        _FB.saveHotKeyRow(
                                          ref,
                                          act,
                                          _hkRecMods,
                                          _hkRecKey,
                                        );
                                        _closeHkRecorder();
                                        _showBottomToast(
                                          '已绑定 $_hkRecTitle：$savedText',
                                          'success',
                                        );
                                      }
                                    : null,
                                glyph: AppGlyphs.check,
                                solid: true,
                                activeColor: _cB,
                                height: 38,
                                padding: _ehv(15, 0),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSettingsPage(
    BuildContext c,
    WidgetRef tRef,
    GuardianState st,
    bool run,
    bool isDesktop,
  ) {
    final dk = _isDk(c),
        sysCfg = _FB.watchSysSettings(tRef),
        themeCfg = _FB.watchThemeCfg(tRef),
        tunOn = _FB.watchTunEnabled(tRef);
    Widget segTab(String id, Glyph glyph, String lbl, {String? badgeTxt}) {
      final sel = _setSect == id;
      return Expanded(
        child: ElasticPress(
          child: GestureDetector(
            behavior: _hOp,
            onTap: () {
              if (_setSect == id) return;
              HapticFeedback.selectionClick();
              _upd(() => _setSect = id);
              if (id == 'conns') unawaited(_refreshConnsSnapshot());
              if (id == 'wakeup' && st.catalogApps.isEmpty) {
                unawaited(
                  ref.read(guardianProvider.notifier).refreshCatalogApps(),
                );
              }
            },
            child: DecoratedBox(
              decoration: _rBox(
                sel ? _cB : const Color(0x00000000),
                14,
                gradient: sel ? _gPri : null,
              ),
              child: SizedBox(
                height: 40,
                child: Center(
                  child: Padding(
                    padding: _ehv(5, 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 5,
                        children: <Widget>[
                          GlyphIcon(
                            glyph,
                            size: 15,
                            color: sel ? _cWht : _mu(c),
                          ),
                          Text(
                            lbl,
                            style: _sC1(
                              c,
                            ).copyWith(color: sel ? _cWht : _fg(c)),
                          ),
                          if (badgeTxt != null && badgeTxt.isNotEmpty)
                            DecoratedBox(
                              decoration: _rBox(
                                sel
                                    ? _cWht.withValues(alpha: 0.22)
                                    : _fg(c).withValues(alpha: 0.08),
                                99,
                              ),
                              child: Padding(
                                padding: _ehv(5.5, 1),
                                child: Text(
                                  badgeTxt,
                                  style: _sC2(
                                    c,
                                  ).copyWith(color: sel ? _cWht : _mu(c)),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    Widget slimSwRow({
      required Glyph glyph,
      required String title,
      required bool val,
      required VoidCallback onToggle,
      Color? accent,
    }) {
      final ac = accent ?? _cP;
      return GestureDetector(
        behavior: _hOp,
        onTap: () {
          HapticFeedback.selectionClick();
          onToggle();
        },
        child: DecoratedBox(
          decoration: _blockDeco(c, r: 15),
          child: SizedBox(
            height: 44,
            child: Padding(
              padding: _ehv(13, 0),
              child: Row(
                spacing: 10,
                children: <Widget>[
                  GlyphIcon(glyph, size: 16, color: val ? ac : _mu(c)),
                  Expanded(child: Text(title, style: _sC1(c))),
                  _sw(val, ac, () {
                    HapticFeedback.selectionClick();
                    onToggle();
                  }),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget buildSysAndBackupSection() {
      Widget themeChip(ThemeMode m, Glyph g, String lbl) {
        final sel = themeCfg.mode == m;
        return Expanded(
          child: _bentoActionTile(
            c,
            glyph: g,
            label: lbl,
            onTap: () {
              HapticFeedback.selectionClick();
              _FB.updateThemeCfg(ref, mode: m);
            },
            solid: sel,
            activeColor: _cB,
            height: 42,
          ),
        );
      }

      final backupCard = DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 10,
            children: <Widget>[
              Text('备份与恢复', style: _sSb(c)),
              Row(
                spacing: 8,
                children: <Widget>[
                  Expanded(
                    child: _bentoActionTile(
                      c,
                      glyph: AppGlyphs.qrCode,
                      label: '生成二维码',
                      onTap: () => unawaited(_openQrModal('generate')),
                      solid: true,
                      activeColor: _cB,
                      height: 44,
                    ),
                  ),
                  Expanded(
                    child: _bentoActionTile(
                      c,
                      glyph: AppGlyphs.locate,
                      label: '扫码恢复',
                      onTap: () => unawaited(_openQrModal('scan')),
                      active: true,
                      activeColor: _cP,
                      height: 44,
                    ),
                  ),
                ],
              ),
              Row(
                spacing: 8,
                children: <Widget>[
                  Expanded(
                    child: _bentoActionTile(
                      c,
                      glyph: AppGlyphs.export,
                      label: _bakBusy ? '打包中...' : '导出 ZIP',
                      onTap: _bakBusy
                          ? null
                          : () => unawaited(_doBackupExport()),
                      height: 42,
                    ),
                  ),
                  Expanded(
                    child: _bentoActionTile(
                      c,
                      glyph: AppGlyphs.importFile,
                      label: _bakBusy ? '恢复中...' : '恢复 ZIP',
                      onTap: _bakBusy
                          ? null
                          : () => unawaited(_doBackupRestore()),
                      height: 42,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      final themeCard = DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 10,
            children: <Widget>[
              Row(
                mainAxisAlignment: _mSB,
                children: <Widget>[
                  Text('外观', style: _sSb(c)),
                  _badge(c, switch (themeCfg.mode) {
                    ThemeMode.system => '跟随系统',
                    ThemeMode.light => '浅色',
                    ThemeMode.dark => '深色',
                  }, _cB),
                ],
              ),
              Row(
                spacing: 8,
                children: <Widget>[
                  themeChip(ThemeMode.system, AppGlyphs.devices, '跟随系统'),
                  themeChip(ThemeMode.light, AppGlyphs.sun, '浅色'),
                  themeChip(ThemeMode.dark, AppGlyphs.pureBlack, '深色'),
                ],
              ),
              if (_sk.fixedBrightness)
                _txt(
                  c,
                  '当前主题「${_sk.name}」固定为${_isDk(c) ? '深色' : '浅色'}外观，切回其他主题后此处设置生效。',
                  cap: true,
                ),
              if (themeCfg.mode != ThemeMode.light)
                slimSwRow(
                  glyph: AppGlyphs.pureBlack,
                  title: '纯黑背景 (OLED)',
                  val: themeCfg.pureBlack,
                  accent: _cB,
                  onToggle: () =>
                      _FB.updateThemeCfg(ref, pureBlack: !themeCfg.pureBlack),
                ),
            ],
          ),
        ),
      );

      final bootCard = DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 8,
            children: <Widget>[
              Row(
                mainAxisAlignment: _mSB,
                children: <Widget>[
                  Text('启动与托盘', style: _sSb(c)),
                  _pBtn(
                    c,
                    '首次向导',
                    _openFirstSubWizard,
                    active: true,
                    activeColor: _cB,
                    height: 30,
                    padding: _ehv(10, 0),
                  ),
                ],
              ),
              slimSwRow(
                glyph: AppGlyphs.bolt,
                title: '打开自动开启代理',
                val: sysCfg.autoRun,
                onToggle: () =>
                    _FB.updateSysSetting(ref, autoRun: !sysCfg.autoRun),
              ),
              if (_kDesktop) ...<Widget>[
                slimSwRow(
                  glyph: AppGlyphs.verified,
                  title: '开机自启',
                  val: sysCfg.autoLaunch,
                  onToggle: () =>
                      _FB.updateSysSetting(ref, autoLaunch: !sysCfg.autoLaunch),
                ),
                slimSwRow(
                  glyph: AppGlyphs.eyeOff,
                  title: '静默启动',
                  val: sysCfg.silentLaunch,
                  accent: _cB,
                  onToggle: () => _FB.updateSysSetting(
                    ref,
                    silentLaunch: !sysCfg.silentLaunch,
                  ),
                ),
                slimSwRow(
                  glyph: AppGlyphs.pin,
                  title: '关闭最小化到托盘',
                  val: sysCfg.minimizeOnExit,
                  accent: _cB,
                  onToggle: () => _FB.updateSysSetting(
                    ref,
                    minimizeOnExit: !sysCfg.minimizeOnExit,
                  ),
                ),
                slimSwRow(
                  glyph: AppGlyphs.speed,
                  title: '托盘显示网速',
                  val: sysCfg.showTrayTitle,
                  accent: _cD,
                  onToggle: () => _FB.updateSysSetting(
                    ref,
                    showTrayTitle: !sysCfg.showTrayTitle,
                  ),
                ),
              ],
              if (Platform.isAndroid)
                slimSwRow(
                  glyph: AppGlyphs.vpn,
                  title: '通知栏停止按钮',
                  val: sysCfg.notifStop,
                  accent: _cB,
                  onToggle: () =>
                      _FB.updateSysSetting(ref, notifStop: !sysCfg.notifStop),
                ),
            ],
          ),
        ),
      );

      Widget? hotKeyCard;
      if (_kDesktop) {
        final hkRows = _FB.watchHotKeyRows(tRef);
        hotKeyCard = DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 8,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Text('全局快捷键', style: _sSb(c)),
                    _badge(c, '点击录制', _cD),
                  ],
                ),
                for (final r in hkRows)
                  ElasticPress(
                    child: GestureDetector(
                      behavior: _hOp,
                      onTap: () => _openHkRecorder(
                        r.action,
                        r.title,
                        r.modifiers,
                        r.key,
                      ),
                      child: DecoratedBox(
                        decoration: _blockDeco(c, r: 14),
                        child: SizedBox(
                          height: 44,
                          child: Padding(
                            padding: _ehv(13, 0),
                            child: Row(
                              spacing: 10,
                              children: <Widget>[
                                Expanded(
                                  child: Text(
                                    r.err != null ? '${r.title}（冲突）' : r.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: _sC1(c).copyWith(
                                      color: r.err != null ? _cR : _fg(c),
                                    ),
                                  ),
                                ),
                                if (r.caps.isEmpty)
                                  _badge(c, '未设置', _cN)
                                else
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    spacing: 5,
                                    children: <Widget>[
                                      for (final cp in r.caps)
                                        DecoratedBox(
                                          decoration: _rBox(
                                            r.err != null
                                                ? _cR.withValues(alpha: 0.15)
                                                : _cardBg(c),
                                            8,
                                            border: _fg(c).withValues(
                                              alpha: dk ? 0.14 : 0.09,
                                            ),
                                          ),
                                          child: Padding(
                                            padding: _ehv(7, 3),
                                            child: Text(
                                              cp,
                                              style: _sC2(c).copyWith(
                                                color: r.err != null
                                                    ? _cR
                                                    : _fg(c),
                                              ),
                                            ),
                                          ),
                                        ),
                                      GestureDetector(
                                        behavior: _hOp,
                                        onTap: () {
                                          _FB.saveHotKeyRow(
                                            ref,
                                            r.action,
                                            const <KeyboardModifier>{},
                                            null,
                                          );
                                          _showBottomToast(
                                            '已清除「${r.title}」',
                                            'info',
                                          );
                                        },
                                        child: DecoratedBox(
                                          decoration: _rBox(
                                            _cR.withValues(alpha: 0.12),
                                            8,
                                          ),
                                          child: SizedBox.square(
                                            dimension: 24,
                                            child: Center(
                                              child: GlyphIcon(
                                                AppGlyphs.close,
                                                size: 13,
                                                color: _cR,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      }

      final splitTunnelCard = _splitTunnelCard(c, tRef, run);
      final updateCard = _updateSettingsCard(c, sysCfg.autoCheckUpdate);
      final aboutCard = _aboutSettingsCard(c);
      if (isDesktop && hotKeyCard != null) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: <Widget>[
            splitTunnelCard,
            _skinGalleryCard(c),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: <Widget>[backupCard, themeCard, aboutCard],
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 14,
                    children: <Widget>[updateCard, bootCard, hotKeyCard],
                  ),
                ),
              ],
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: <Widget>[
          splitTunnelCard,
          updateCard,
          _skinGalleryCard(c),
          backupCard,
          themeCard,
          bootCard,
          if (hotKeyCard != null) hotKeyCard,
          aboutCard,
        ],
      );
    }

    Widget buildWakeupSection() =>
        _buildWakeupSettingsBody(c, st, run, tunOn, sysCfg.minimizeOnExit);
    Widget buildLiveConnsSection() {
      final q = _connQ.trim().toLowerCase();
      final filtered = q.isEmpty
          ? _liveConns
          : <BridgeConn>[
              for (final cn in _liveConns)
                if (cn.target.toLowerCase().contains(q) ||
                    cn.host.toLowerCase().contains(q) ||
                    cn.ip.toLowerCase().contains(q) ||
                    cn.proc.toLowerCase().contains(q) ||
                    cn.net.toLowerCase().contains(q) ||
                    cn.chains.any((x) => x.toLowerCase().contains(q)))
                  cn,
            ];
      return DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 12,
            children: <Widget>[
              Row(
                mainAxisAlignment: _mSB,
                spacing: 8,
                children: <Widget>[
                  Flexible(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 8,
                      children: <Widget>[
                        GlyphIcon(
                          AppGlyphs.connections,
                          size: 17,
                          color: dk ? _cD : _cB,
                        ),
                        Flexible(
                          child: Text(
                            '全局实时域名连接流水',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _sSb(c),
                          ),
                        ),
                        _badge(
                          c,
                          '${filtered.length}/${_liveConns.length}',
                          run ? _cP : _cN,
                          dot: run && !_connPaused,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: <Widget>[
                      _pBtn(
                        c,
                        _connPaused ? '继续' : '暂停',
                        () {
                          _upd(() => _connPaused = !_connPaused);
                          if (!_connPaused) unawaited(_refreshConnsSnapshot());
                        },
                        active: _connPaused,
                        activeColor: _cW,
                        height: 32,
                      ),
                      _pBtn(
                        c,
                        '刷新',
                        () => unawaited(_refreshConnsSnapshot()),
                        glyph: AppGlyphs.refresh,
                        height: 32,
                      ),
                      if (_liveConns.isNotEmpty)
                        _pBtn(
                          c,
                          '全断',
                          () async {
                            final n = await _FB.closeAllActiveConns(_gRef);
                            await _refreshConnsSnapshot();
                            if (mounted)
                              _showBottomToast('已断开 $n 条活跃连接', 'info');
                          },
                          glyph: AppGlyphs.close,
                          active: true,
                          activeColor: _cR,
                          height: 32,
                        ),
                    ],
                  ),
                ],
              ),
              _inp(
                c,
                _connSearchCtrl,
                _connSearchFocus,
                '搜索域名 / 目标 IP / 进程名 / 出口节点 / TCP·UDP...',
                _connQ,
                (v) => _upd(() => _connQ = v),
              ),
              if (!run && _liveConns.isEmpty)
                DecoratedBox(
                  decoration: _blockDeco(c, r: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Center(
                      child: _txt(c, '代理尚未运行，开启接管后将在此实时显示全局域名与连接流向', cap: true),
                    ),
                  ),
                )
              else if (filtered.isEmpty)
                DecoratedBox(
                  decoration: _blockDeco(c, r: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Center(
                      child: _txt(
                        c,
                        q.isEmpty ? '当前暂无活跃连接' : '无匹配的连接记录',
                        cap: true,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: <Widget>[
                    for (final cn in filtered.take(100))
                      () {
                        final isDir = cn.chains.contains('DIRECT'),
                            isRej = cn.chains.any(
                              (x) => x.toUpperCase().contains('REJECT'),
                            );
                        final routeCol = isRej ? _cR : (isDir ? _cD : _cP);
                        final chainTxt = cn.chains.isEmpty
                            ? 'DIRECT'
                            : cn.chains.reversed.join(' → ');
                        final procName = cn.proc.trim().isNotEmpty
                            ? cn.proc.trim().split(RegExp(r'[/\\]')).last
                            : '系统/未知进程';
                        return DecoratedBox(
                          decoration: _blockDeco(c, r: 15),
                          child: Padding(
                            padding: _ehv(12, 10),
                            child: Row(
                              spacing: 10,
                              children: <Widget>[
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: _caS,
                                    spacing: 4,
                                    children: <Widget>[
                                      Row(
                                        spacing: 6,
                                        children: <Widget>[
                                          _badge(
                                            c,
                                            cn.net.toUpperCase(),
                                            routeCol,
                                          ),
                                          Expanded(
                                            child: Text(
                                              cn.target.isNotEmpty
                                                  ? cn.target
                                                  : (cn.ip.isNotEmpty
                                                        ? cn.ip
                                                        : '未知目标'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _sC1(c),
                                            ),
                                          ),
                                        ],
                                      ),
                                      Text(
                                        '$procName${cn.ip.isNotEmpty && cn.host.isNotEmpty ? " · ${cn.ip}" : ""} · $chainTxt',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: _sC2(
                                          c,
                                          b: false,
                                        ).copyWith(color: _mu(c)),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  '↑${fmtBytes(cn.up)}\n↓${fmtBytes(cn.down)}',
                                  textAlign: TextAlign.right,
                                  style: _sC2(c).copyWith(
                                    color: _mu(c),
                                    fontFeatures: const <FontFeature>[
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  behavior: _hOp,
                                  onTap: () async {
                                    await _FB.closeConn(_gRef, cn.id);
                                    await _refreshConnsSnapshot();
                                  },
                                  child: DecoratedBox(
                                    decoration: _rBox(
                                      _cR.withValues(alpha: 0.12),
                                      8,
                                    ),
                                    child: SizedBox.square(
                                      dimension: 26,
                                      child: Center(
                                        child: GlyphIcon(
                                          AppGlyphs.close,
                                          size: 13.5,
                                          color: _cR,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }(),
                    if (filtered.length > 100)
                      _txt(
                        c,
                        '仅显示流量最高的 100 条，共 ${filtered.length} 条，可搜索定位其余连接',
                        cap: true,
                      ),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    Widget buildCoreLogsSection() {
      final curLv = _FB.watchCoreLogLevel(tRef),
          rawLogs = _FB.watchCoreLogsFull(tRef),
          q = _logQ.trim().toLowerCase();
      final logs = q.isEmpty
          ? rawLogs
          : <BridgeLog>[
              for (final lg in rawLogs)
                if (lg.payload.toLowerCase().contains(q) ||
                    lg.level.toLowerCase().contains(q))
                  lg,
            ];
      return DecoratedBox(
        decoration: _cardDeco(c),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: _caS,
            spacing: 12,
            children: <Widget>[
              Row(
                mainAxisAlignment: _mSB,
                spacing: 8,
                children: <Widget>[
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: <Widget>[
                      GlyphIcon(
                        AppGlyphs.logs,
                        size: 17,
                        color: dk ? _cD : _cB,
                      ),
                      Text('Mihomo 内核日志', style: _sSb(c)),
                      _badge(c, '${logs.length} 条', _cB),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: <Widget>[
                      _pBtn(
                        c,
                        '复制',
                        logs.isEmpty
                            ? null
                            : () {
                                final txt = logs
                                    .take(120)
                                    .map(
                                      (e) =>
                                          '[${e.time}] [${e.level.toUpperCase()}] ${e.payload}',
                                    )
                                    .join('\n');
                                Clipboard.setData(ClipboardData(text: txt));
                                _showBottomToast(
                                  '已复制最近 ${math.min(120, logs.length)} 条内核日志',
                                  'success',
                                );
                              },
                        glyph: AppGlyphs.copy,
                        height: 32,
                      ),
                      _pBtn(
                        c,
                        '导出',
                        () => unawaited(
                          _FB.exportCoreLogsFile(ref, <String>[
                            for (final g in st.logs)
                              '[${g.time.toIso8601String()}] [${g.cat.name}] ${g.title} | ${g.detail}',
                          ]),
                        ),
                        glyph: AppGlyphs.export,
                        solid: true,
                        activeColor: _cB,
                        height: 32,
                      ),
                      if (rawLogs.isNotEmpty)
                        _pBtn(
                          c,
                          '清空',
                          () {
                            _FB.clearCoreLogs(ref);
                            _showBottomToast('已清空当前日志缓存', 'info');
                          },
                          glyph: AppGlyphs.broom,
                          height: 32,
                        ),
                    ],
                  ),
                ],
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 6,
                  children: <Widget>[
                    _txt(c, '日志级别：', cap: true, b: true),
                    for (final lv in const <LogLevel>[
                      LogLevel.info,
                      LogLevel.warning,
                      LogLevel.error,
                      LogLevel.debug,
                      LogLevel.silent,
                    ])
                      _pBtn(
                        c,
                        lv.name.toUpperCase(),
                        () => _FB.setCoreLogLevel(ref, lv),
                        solid: curLv == lv,
                        activeColor: _cB,
                        height: 28,
                        padding: _ehv(10, 0),
                      ),
                  ],
                ),
              ),
              _inp(
                c,
                _logSearchCtrl,
                _logSearchFocus,
                '过滤日志关键词 / 域名 / 错误类型（点击单条可复制）...',
                _logQ,
                (v) => _upd(() => _logQ = v),
              ),
              if (logs.isEmpty)
                DecoratedBox(
                  decoration: _blockDeco(c, r: 16),
                  child: Padding(
                    padding: const EdgeInsets.all(22),
                    child: Center(
                      child: _txt(
                        c,
                        rawLogs.isEmpty ? '暂无内核日志输出' : '未匹配到相关日志',
                        cap: true,
                      ),
                    ),
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 7,
                  children: <Widget>[
                    for (final lg in logs.take(120))
                      () {
                        final lvLow = lg.level.toLowerCase();
                        final lvCol = lvLow.contains('err')
                            ? _cR
                            : (lvLow.contains('warn')
                                  ? _cW
                                  : (lvLow.contains('debug') ? _cN : _cB));
                        final shortTime = lg.time.length >= 19
                            ? lg.time.substring(11, 19)
                            : lg.time;
                        return GestureDetector(
                          behavior: _hOp,
                          onTap: () {
                            Clipboard.setData(
                              ClipboardData(
                                text:
                                    '[${lg.time}] [${lg.level.toUpperCase()}] ${lg.payload}',
                              ),
                            );
                            _showBottomToast('已复制该条日志', 'success');
                          },
                          child: DecoratedBox(
                            decoration: _blockDeco(c, r: 13),
                            child: Padding(
                              padding: _ehv(11, 8.5),
                              child: Column(
                                crossAxisAlignment: _caS,
                                spacing: 4,
                                children: <Widget>[
                                  Row(
                                    mainAxisAlignment: _mSB,
                                    children: <Widget>[
                                      _badge(c, lg.level.toUpperCase(), lvCol),
                                      Text(
                                        shortTime,
                                        style: _sC2(c, b: false).copyWith(
                                          color: _mu(c),
                                          fontFeatures: const <FontFeature>[
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    lg.payload,
                                    style: _sC2(
                                      c,
                                      b: false,
                                    ).copyWith(color: _fg(c), height: 1.38),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }(),
                  ],
                ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              spacing: 4,
              children: <Widget>[
                segTab('sys', AppGlyphs.settings, '通用'),
                segTab(
                  'wakeup',
                  AppGlyphs.bolt,
                  '联动',
                  badgeTxt: _FB.wakeupApps.isNotEmpty
                      ? '${_FB.wakeupApps.length}'
                      : null,
                ),
                segTab(
                  'conns',
                  AppGlyphs.connections,
                  '连接',
                  badgeTxt: _liveConns.isNotEmpty
                      ? '${_liveConns.length}'
                      : null,
                ),
                segTab('logs', AppGlyphs.logs, '日志'),
              ],
            ),
          ),
        ),
        if (_setSect == 'wakeup')
          buildWakeupSection()
        else if (_setSect == 'conns')
          buildLiveConnsSection()
        else if (_setSect == 'logs')
          buildCoreLogsSection()
        else
          buildSysAndBackupSection(),
      ],
    );
  }

  String _procExitCountry(GuardianState st, ProcStat p) {
    if (p.fixedDirect) return 'DIRECT';
    if (p.pinExit.isNotEmpty) return p.pinExit;
    if (p.browserId.isNotEmpty) {
      final b = st.browserEnvs.where((x) => x.id == p.browserId).firstOrNull;
      if (b != null) return b.exit;
    }
    if (p.vendorId.isNotEmpty) {
      final v = st.vendors.where((x) => x.id == p.vendorId).firstOrNull;
      if (v != null) return _FB.effVendorExitCode(v);
    }
    if (!p.proxied) return st.fbDir ? 'DIRECT' : st.reg;
    return st.reg;
  }

  int _procModeRank(ProcStat p) {
    if (p.pinExit.isNotEmpty && p.pinExit != 'DIRECT') return 1;
    if (p.vendorId.isNotEmpty && p.dispatched) return 2;
    if (p.vendorId.isNotEmpty) return 3;
    if (p.browserId.isNotEmpty) return 4;
    if (p.companionId.isNotEmpty || p.lineageHint.isNotEmpty) return 5;
    if (!p.fixedDirect) return 6;
    return 7;
  }

  int _regSortRank(String rc) {
    if (rc == 'DIRECT' || rc.isEmpty) return 999;
    for (var i = 0; i < _FB.rDefs.length; i++) {
      if (_FB.rDefs[i].$1 == rc) return i;
    }
    return 500;
  }

  void _sortActiveProcs(GuardianState st, List<ProcStat> list) {
    final asc = _appSortAsc;
    list.sort((a, b) {
      if (_appSortBy == 'name') {
        final cmp = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        return asc ? cmp : -cmp;
      }
      if (_appSortBy == 'mode') {
        final d = _procModeRank(a) - _procModeRank(b);
        if (d != 0) return asc ? -d : d;
        return (b.upR + b.dnR).compareTo(a.upR + a.dnR);
      }
      if (_appSortBy == 'country') {
        final d =
            _regSortRank(_procExitCountry(st, a)) -
            _regSortRank(_procExitCountry(st, b));
        if (d != 0) return asc ? -d : d;
        return (b.upR + b.dnR).compareTo(a.upR + a.dnR);
      }
      final ta = (a.upR + a.dnR) * 1000 + (a.up + a.dn) + a.conns.length * 4096;
      final tb = (b.upR + b.dnR) * 1000 + (b.up + b.dn) + b.conns.length * 4096;
      final cmp = tb.compareTo(ta);
      return asc ? -cmp : cmp;
    });
  }

  void _sortBlRules(List<BlacklistRule> list) {
    final asc = _blSortAsc;
    list.sort((a, b) {
      final ma = _FB.blRuleMetaOf(a), mb = _FB.blRuleMetaOf(b);
      if (_blSortBy == 'name') {
        final cmp = a.target.toLowerCase().compareTo(b.target.toLowerCase());
        return asc ? cmp : -cmp;
      }
      if (_blSortBy == 'mode') {
        final d = (ma.viaProxy ? 0 : 1) - (mb.viaProxy ? 0 : 1);
        if (d != 0) return asc ? -d : d;
        return b.blockedBytes.compareTo(a.blockedBytes);
      }
      if (_blSortBy == 'country') {
        final d = _regSortRank(ma.country) - _regSortRank(mb.country);
        if (d != 0) return asc ? -d : d;
        return b.blockedBytes.compareTo(a.blockedBytes);
      }
      final ta = ma.liveBps * 1000 + a.blockedBytes + a.hits * 1024;
      final tb = mb.liveBps * 1000 + b.blockedBytes + b.hits * 1024;
      final cmp = tb.compareTo(ta);
      return asc ? -cmp : cmp;
    });
  }

  void _sortLiveHosts(List<LiveHostItem> list) {
    final asc = _blSortAsc;
    list.sort((a, b) {
      final ma = _FB.liveHostMetaOf(a.host), mb = _FB.liveHostMetaOf(b.host);
      if (_blSortBy == 'name') {
        final cmp = a.host.toLowerCase().compareTo(b.host.toLowerCase());
        return asc ? cmp : -cmp;
      }
      if (_blSortBy == 'mode') {
        final d = (ma.viaProxy ? 0 : 1) - (mb.viaProxy ? 0 : 1);
        if (d != 0) return asc ? -d : d;
        return (b.upBps + b.downBps).compareTo(a.upBps + a.downBps);
      }
      if (_blSortBy == 'country') {
        final d = _regSortRank(ma.country) - _regSortRank(mb.country);
        if (d != 0) return asc ? -d : d;
        return (b.upBps + b.downBps).compareTo(a.upBps + a.downBps);
      }
      final cmp = (b.upBps + b.downBps).compareTo(a.upBps + a.downBps);
      return asc ? -cmp : cmp;
    });
  }

  Future<void> _toggleProcWakeup(ProcStat p) async {
    final item = (
      id: p.key,
      label: p.name,
      exe: p.rawExe,
      path: p.path,
      pkg: p.pkg,
      isMobile: Platform.isAndroid || Platform.isIOS,
    );
    final on = await _FB.toggleWakeupApp(item);
    if (!mounted) return;
    _upd(() {});
    _showBottomToast(
      on ? '已绑定启动联动：${p.name}' : '已解除联动：${p.name}',
      on ? 'success' : 'info',
    );
  }

  Widget _buildWakeupSettingsBody(
    BuildContext c,
    GuardianState st,
    bool run,
    bool tunOn,
    bool minimizeOnExit,
  ) {
    final isMob = Platform.isAndroid || Platform.isIOS;
    final silentOk = isMob ? true : minimizeOnExit;
    final pool = <WakeupAppItem>[];
    final seen = <String>{};
    for (final w in _FB.wakeupApps) {
      if (seen.add(w.id)) pool.add(w);
    }
    for (final p in st.procs) {
      if (p.companionId.isNotEmpty) continue;
      if (!_FB.isAppBoundWakeup(
            id: p.key,
            exe: p.rawExe,
            path: p.path,
            pkg: p.pkg,
          ) &&
          seen.add(p.key)) {
        pool.add((
          id: p.key,
          label: p.name,
          exe: p.rawExe,
          path: p.path,
          pkg: p.pkg,
          isMobile: isMob,
        ));
      }
    }
    for (final a in st.catalogApps) {
      if (a.system) continue;
      if (!_FB.isAppBoundWakeup(
            id: a.id,
            exe: a.exe,
            path: a.path,
            pkg: a.pkg,
          ) &&
          seen.add(a.id)) {
        pool.add((
          id: a.id,
          label: a.label,
          exe: a.exe,
          path: a.path,
          pkg: a.pkg,
          isMobile: a.isMobile,
        ));
      }
    }
    final q = _wakeQ.trim().toLowerCase();
    final filtered = q.isEmpty
        ? pool.take(40).toList()
        : pool
              .where(
                (x) => '${x.label} ${x.exe} ${x.pkg}'.toLowerCase().contains(q),
              )
              .take(50)
              .toList();

    Widget permTile(
      String title,
      String statusTxt,
      bool ok,
      VoidCallback onTap,
    ) {
      return Expanded(
        child: ElasticPress(
          child: GestureDetector(
            behavior: _hOp,
            onTap: onTap,
            child: DecoratedBox(
              decoration: _blockDeco(c, r: 14),
              child: SizedBox(
                height: 44,
                child: Padding(
                  padding: _ehv(12, 0),
                  child: Row(
                    mainAxisAlignment: _mSB,
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _sC1(c),
                        ),
                      ),
                      Text(
                        statusTxt,
                        style: _sC2(c).copyWith(color: ok ? _cP : _cW),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: <Widget>[
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 10,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      spacing: 9,
                      children: <Widget>[
                        _frontCheck(c, _FB.wakeupEnabled, () async {
                          _FB.wakeupEnabled = !_FB.wakeupEnabled;
                          _upd(() {});
                          await _FB.savePrefs();
                        }),
                        Text('软件启动联动', style: _sSb(c)),
                      ],
                    ),
                    _badge(
                      c,
                      _FB.wakeupEnabled ? (silentOk ? '就绪' : '受限') : '已关',
                      !_FB.wakeupEnabled ? _cN : (silentOk ? _cP : _cW),
                      dot: _FB.wakeupEnabled,
                    ),
                  ],
                ),
                Row(
                  spacing: 6,
                  children: <Widget>[
                    Expanded(
                      child: _bentoActionTile(
                        c,
                        glyph: AppGlyphs.bolt,
                        label: '后台静默启动',
                        onTap: () async {
                          _FB.wakeupActionMode = 'direct_start';
                          _upd(() {});
                          await _FB.savePrefs();
                        },
                        solid: _FB.wakeupActionMode == 'direct_start',
                        activeColor: _cB,
                        height: 42,
                      ),
                    ),
                    Expanded(
                      child: _bentoActionTile(
                        c,
                        glyph: AppGlyphs.appsList,
                        label: '唤起界面启动',
                        onTap: () async {
                          _FB.wakeupActionMode = 'wake_app_first';
                          _upd(() {});
                          await _FB.savePrefs();
                        },
                        solid: _FB.wakeupActionMode == 'wake_app_first',
                        activeColor: _cB,
                        height: 42,
                      ),
                    ),
                  ],
                ),
                GestureDetector(
                  behavior: _hOp,
                  onTap: () async {
                    _FB.wakeupAutoStop = !_FB.wakeupAutoStop;
                    _upd(() {});
                    await _FB.savePrefs();
                  },
                  child: DecoratedBox(
                    decoration: _blockDeco(c, r: 14),
                    child: SizedBox(
                      height: 44,
                      child: Padding(
                        padding: _ehv(13, 0),
                        child: Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            Text('绑定软件退出后自动停代理', style: _sC1(c)),
                            _frontCheck(c, _FB.wakeupAutoStop, () async {
                              _FB.wakeupAutoStop = !_FB.wakeupAutoStop;
                              _upd(() {});
                              await _FB.savePrefs();
                            }),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 10,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Text(isMob ? 'Android 权限' : '桌面端权限', style: _sSb(c)),
                    if (_FB.wakeupLastEvent.isNotEmpty)
                      Flexible(child: _badge(c, _FB.wakeupLastEvent, _cD)),
                  ],
                ),
                if (!isMob) ...<Widget>[
                  Row(
                    spacing: 8,
                    children: <Widget>[
                      permTile(
                        '托盘静默感知',
                        minimizeOnExit ? '已就绪' : '点击开启',
                        minimizeOnExit,
                        () => _FB.updateSysSetting(
                          ref,
                          minimizeOnExit: !minimizeOnExit,
                        ),
                      ),
                      permTile(
                        'TUN 免弹窗',
                        tunOn ? '已开启' : '系统代理',
                        tunOn,
                        () =>
                            ref.read(guardianProvider.notifier).setTun(!tunOn),
                      ),
                    ],
                  ),
                  _bentoActionTile(
                    c,
                    glyph: AppGlyphs.link,
                    label: '生成桌面联动快捷方式',
                    onTap: () => unawaited(_FB.exportDesktopWakeupShortcuts()),
                    active: true,
                    activeColor: _cB,
                    height: 42,
                  ),
                ] else ...<Widget>[
                  Row(
                    spacing: 8,
                    children: <Widget>[
                      permTile('VPN 预授权', run ? '运行中' : '待启动', true, () {
                        if (!run) {
                          unawaited(
                            ref.read(guardianProvider.notifier).togRun(false),
                          );
                        }
                      }),
                      permTile(
                        '应用列表权限',
                        st.apps.isNotEmpty ? '已授权' : '点击授权',
                        st.apps.isNotEmpty,
                        () async {
                          await _FB.requestAndroidAppsPerm();
                          await ref
                              .read(guardianProvider.notifier)
                              .refreshCatalogApps();
                        },
                      ),
                    ],
                  ),
                  _bentoActionTile(
                    c,
                    glyph: AppGlyphs.copy,
                    label: '复制应用联动链接',
                    onTap: () => unawaited(_FB.copyAndroidWakeupLink()),
                    active: true,
                    activeColor: _cB,
                    height: 42,
                  ),
                ],
              ],
            ),
          ),
        ),
        DecoratedBox(
          decoration: _cardDeco(c),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: _caS,
              spacing: 10,
              children: <Widget>[
                Row(
                  mainAxisAlignment: _mSB,
                  children: <Widget>[
                    Text('绑定应用', style: _sSb(c)),
                    _badge(c, run ? '运行中' : '已停止', run ? _cP : _cN, dot: run),
                  ],
                ),
                _inp(
                  c,
                  _wakeSearchCtrl,
                  _wakeSearchFocus,
                  '搜索已安装或活跃应用...',
                  _wakeQ,
                  (v) => _upd(() => _wakeQ = v),
                ),
                if (filtered.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(child: _txt(c, '暂无可绑定应用', cap: true)),
                  )
                else
                  Column(
                    spacing: 7,
                    children: <Widget>[
                      for (final appIt in filtered)
                        () {
                          final bound = _FB.isAppBoundWakeup(
                            id: appIt.id,
                            exe: appIt.exe,
                            path: appIt.path,
                            pkg: appIt.pkg,
                          );
                          final sub = appIt.pkg.isNotEmpty
                              ? appIt.pkg
                              : appIt.exe;
                          return DecoratedBox(
                            decoration: _blockDeco(c, r: 14),
                            child: SizedBox(
                              height: 48,
                              child: Padding(
                                padding: _ehv(12, 0),
                                child: Row(
                                  spacing: 9,
                                  children: <Widget>[
                                    _frontCheck(c, bound, () async {
                                      await _FB.toggleWakeupApp(appIt);
                                      if (mounted) _upd(() {});
                                    }),
                                    Expanded(
                                      child: Row(
                                        spacing: 6,
                                        children: <Widget>[
                                          Flexible(
                                            child: Text(
                                              appIt.label,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: _sC1(c),
                                            ),
                                          ),
                                          if (sub.isNotEmpty &&
                                              sub != appIt.label)
                                            Flexible(
                                              child: _txt(
                                                c,
                                                sub,
                                                cap: true,
                                                maxLines: 1,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (bound)
                                      _pBtn(
                                        c,
                                        '测试唤起',
                                        () async {
                                          await _FB.triggerWakeupForApp(
                                            _gRef,
                                            appIt,
                                          );
                                          if (mounted) _upd(() {});
                                        },
                                        solid: true,
                                        activeColor: _cB,
                                        height: 30,
                                        padding: _ehv(10, 0),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }(),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _finishFirstSubWizardAndStart() async {
    await _FB.markFirstSubWizardDone();
    _FB.fbDir = true;
    _FB.setSystemProxy(_gRef, true);
    _FB.setTunEnabled(_gRef, true);
    await ref.read(guardianProvider.notifier).syncAndApplyNow(force: true);
    if (!_FB.isRunning(_gRef)) {
      await _FB.setRunning(_gRef, true);
    }
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _upd(() {
      _wizBusy = false;
      _wizOpen = false;
    });
    _showBottomToast('订阅已导入并启用代理', 'success');
  }

  Future<void> _skipFirstSubWizard() async {
    if (_wizBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await _FB.markFirstSubWizardDone();
    if (!mounted) return;
    _upd(() => _wizOpen = false);
  }

  Future<void> _submitFirstSubUrl() async {
    if (_wizBusy) return;
    final u = _wizUrlCtrl.text.trim();
    if (u.isEmpty) {
      _upd(() => _wizErr = '请输入订阅链接');
      return;
    }
    _upd(() {
      _wizBusy = true;
      _wizErr = '';
      _wizStage = '正在拉取并配置...';
    });
    final res = await _FB.importSubFromUrl(
      _gRef,
      url: u,
      label: _wizNameCtrl.text.trim(),
    );
    if (!mounted) return;
    if (!res.ok) {
      _upd(() {
        _wizBusy = false;
        _wizErr = res.msg;
      });
      return;
    }
    await _finishFirstSubWizardAndStart();
  }

  Widget _buildFirstSubWizardModal(BuildContext c) {
    final dk = _isDk(c),
        kbB = MediaQuery.viewInsetsOf(c).bottom,
        isMob = Platform.isAndroid || Platform.isIOS;
    return Stack(
      children: <Widget>[
        const Positioned.fill(child: ColoredBox(color: Color(0xB3000000))),
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          padding: EdgeInsets.fromLTRB(12, 12, 12, math.max(12.0, kbB + 8)),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Surface(
                color: _cardBg(c),
                child: DecoratedBox(
                  decoration: _rBox(
                    _cardBg(c),
                    26,
                    border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                    shadows: _e2Shadows(c),
                  ),
                  child: _wizBusy
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            spacing: 14,
                            children: <Widget>[
                              DecoratedBox(
                                decoration: _rBox(_cB, 16, gradient: _gPri),
                                child: SizedBox.square(
                                  dimension: 44,
                                  child: Center(
                                    child: _SpinningGlyph(
                                      glyph: AppGlyphs.sync,
                                      size: 20,
                                      color: _cWht,
                                      spinning: true,
                                    ),
                                  ),
                                ),
                              ),
                              Text(
                                _wizStage.isEmpty ? '正在拉取并配置...' : _wizStage,
                                style: _sSb(c),
                              ),
                            ],
                          ),
                        )
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                18,
                                15,
                                18,
                                11,
                              ),
                              child: Row(
                                mainAxisAlignment: _mSB,
                                children: <Widget>[
                                  Row(
                                    spacing: 8,
                                    children: <Widget>[
                                      _badge(c, '2 / 2', _cP),
                                      Text(
                                        '导入订阅',
                                        style: AppTextStyle.headline.of(
                                          c,
                                          emphasized: true,
                                        ),
                                      ),
                                    ],
                                  ),
                                  _pBtn(
                                    c,
                                    '跳过',
                                    () => unawaited(_skipFirstSubWizard()),
                                    height: 30,
                                    padding: _ehv(11, 0),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                spacing: 12,
                                children: <Widget>[
                                  Row(
                                    spacing: 5,
                                    children: <Widget>[
                                      for (final (mk, ml, mg)
                                          in const <(String, String, Glyph)>[
                                            ('url', '链接', AppGlyphs.link),
                                            ('file', 'YAML', AppGlyphs.code),
                                            ('qr', '扫码', AppGlyphs.qrCode),
                                          ])
                                        Expanded(
                                          child: _bentoActionTile(
                                            c,
                                            glyph: mg,
                                            label: ml,
                                            onTap: () => _upd(() {
                                              _wizMode = mk;
                                              _wizErr = '';
                                            }),
                                            solid: _wizMode == mk,
                                            activeColor: _cB,
                                            height: 38,
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (_wizErr.isNotEmpty)
                                    DecoratedBox(
                                      decoration: _rBox(
                                        _cR.withValues(alpha: 0.14),
                                        12,
                                        border: _cR.withValues(alpha: 0.35),
                                      ),
                                      child: Padding(
                                        padding: _ehv(11, 8),
                                        child: Text(
                                          _wizErr,
                                          style: _sC1(c).copyWith(color: _cR),
                                        ),
                                      ),
                                    ),
                                  if (_wizMode == 'url') ...<Widget>[
                                    Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 5,
                                      children: <Widget>[
                                        Row(
                                          mainAxisAlignment: _mSB,
                                          children: <Widget>[
                                            Text('订阅地址', style: _sC1(c)),
                                            GestureDetector(
                                              behavior: _hOp,
                                              onTap: () async {
                                                final d =
                                                    await Clipboard.getData(
                                                      'text/plain',
                                                    );
                                                final t = d?.text?.trim() ?? '';
                                                if (t.isNotEmpty && mounted) {
                                                  _wizUrlCtrl.text = t;
                                                  _upd(() => _wizErr = '');
                                                }
                                              },
                                              child: Text(
                                                '粘贴',
                                                style: _sC1(c).copyWith(
                                                  color: dk ? _cD : _cB,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        _inp(
                                          c,
                                          _wizUrlCtrl,
                                          _wizUrlFocus,
                                          'htt'
                                          'ps://...',
                                          _wizUrlCtrl.text,
                                          (_) {
                                            if (_wizErr.isNotEmpty) {
                                              _upd(() => _wizErr = '');
                                            }
                                          },
                                        ),
                                      ],
                                    ),
                                    Column(
                                      crossAxisAlignment: _caS,
                                      spacing: 5,
                                      children: <Widget>[
                                        Text('名称（选填）', style: _sC1(c)),
                                        _inp(
                                          c,
                                          _wizNameCtrl,
                                          _wizNameFocus,
                                          '自动识别',
                                          _wizNameCtrl.text,
                                          (_) {},
                                        ),
                                      ],
                                    ),
                                  ] else if (_wizMode == 'file')
                                    _bentoActionTile(
                                      c,
                                      glyph: AppGlyphs.importFile,
                                      label: '选择 YAML 文件',
                                      solid: true,
                                      activeColor: _cB,
                                      height: 50,
                                      onTap: () async {
                                        _upd(() {
                                          _wizBusy = true;
                                          _wizErr = '';
                                          _wizStage = '正在校验并启用...';
                                        });
                                        final r = await _FB
                                            .importSubFromLocalFile(_gRef);
                                        if (!mounted) return;
                                        if (!r.ok) {
                                          _upd(() {
                                            _wizBusy = false;
                                            if (r.msg.isNotEmpty)
                                              _wizErr = r.msg;
                                          });
                                          return;
                                        }
                                        await _finishFirstSubWizardAndStart();
                                      },
                                    )
                                  else
                                    Row(
                                      spacing: 8,
                                      children: <Widget>[
                                        if (isMob)
                                          Expanded(
                                            child: _bentoActionTile(
                                              c,
                                              glyph: AppGlyphs.camera,
                                              label: '相机扫码',
                                              solid: true,
                                              activeColor: _cB,
                                              height: 50,
                                              onTap: () async {
                                                _upd(() {
                                                  _wizBusy = true;
                                                  _wizErr = '';
                                                  _wizStage = '正在扫码导入...';
                                                });
                                                final r = await _FB
                                                    .importSubFromQr(c, _gRef);
                                                if (!mounted) return;
                                                if (!r.ok) {
                                                  _upd(() {
                                                    _wizBusy = false;
                                                    if (r.msg.isNotEmpty) {
                                                      _wizErr = r.msg;
                                                    }
                                                  });
                                                  return;
                                                }
                                                await _finishFirstSubWizardAndStart();
                                              },
                                            ),
                                          ),
                                        Expanded(
                                          child: _bentoActionTile(
                                            c,
                                            glyph: AppGlyphs.qrCode,
                                            label: '识别图片',
                                            solid: !isMob,
                                            active: isMob,
                                            activeColor: _cB,
                                            height: 50,
                                            onTap: () async {
                                              _upd(() {
                                                _wizBusy = true;
                                                _wizErr = '';
                                                _wizStage = '正在识别二维码...';
                                              });
                                              final raw = await _FB
                                                  .scanQrRawFromCameraOrFile(
                                                    c,
                                                    fromCamera: false,
                                                  );
                                              if (!mounted) return;
                                              if (raw == null || raw.isEmpty) {
                                                _upd(() => _wizBusy = false);
                                                return;
                                              }
                                              final res = await _FB
                                                  .importSubFromUrl(
                                                    _gRef,
                                                    url: raw,
                                                  );
                                              if (!mounted) return;
                                              if (!res.ok) {
                                                _upd(() {
                                                  _wizBusy = false;
                                                  _wizErr = res.msg;
                                                });
                                                return;
                                              }
                                              await _finishFirstSubWizardAndStart();
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border(
                                  top: BorderSide(
                                    color: _fg(
                                      c,
                                    ).withValues(alpha: dk ? 0.08 : 0.06),
                                  ),
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  12,
                                  18,
                                  14,
                                ),
                                child: Row(
                                  mainAxisAlignment: _mSB,
                                  children: <Widget>[
                                    _pBtn(
                                      c,
                                      '跳过',
                                      () => unawaited(_skipFirstSubWizard()),
                                      height: 38,
                                      padding: _ehv(15, 0),
                                    ),
                                    if (_wizMode == 'url')
                                      _pBtn(
                                        c,
                                        '导入并启用',
                                        () => unawaited(_submitFirstSubUrl()),
                                        glyph: AppGlyphs.bolt,
                                        solid: true,
                                        activeColor: _cB,
                                        height: 38,
                                        padding: _ehv(16, 0),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _feedQrInput(String? raw) async {
    if (raw == null || raw.trim().isEmpty) return;
    final res = _FB.parseQrBackupChunk(raw, _qrSliceBuf);
    _upd(() {
      _qrParsed = res.summary;
      _qrGotSlices = res.gotSlices;
      _qrTotSlices = res.totalSlices;
      _qrErr = res.error;
    });
    if (!res.complete && res.totalSlices > 0 && res.error.isEmpty) {
      _showBottomToast('已读取分片 ${res.gotSlices}/${res.totalSlices}', 'info');
    }
  }

  Widget _buildQrBackupModal(BuildContext c) {
    final dk = _isDk(c), isMob = Platform.isAndroid || Platform.isIOS;
    final curQrStr = _qrGran == 'sliced' && _qrSlices.isNotEmpty
        ? _qrSlices[_qrSliceIdx % _qrSlices.length]
        : _qrSlimStr;
    final matrix = (_qrMode == 'generate' && curQrStr.isNotEmpty)
        ? _FB.encodeQrMatrix(curQrStr)
        : const <List<bool>>[];
    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: _hOp,
            onTap: _qrBusy ? null : _closeQrModal,
            child: const ColoredBox(color: Color(0xB3000000)),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Surface(
                color: _cardBg(c),
                child: DecoratedBox(
                  decoration: _rBox(
                    _cardBg(c),
                    26,
                    border: _fg(c).withValues(alpha: dk ? 0.12 : 0.08),
                    shadows: _e2Shadows(c),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 13,
                      children: <Widget>[
                        Row(
                          mainAxisAlignment: _mSB,
                          children: <Widget>[
                            Text(
                              _qrMode == 'generate' ? '备份二维码' : '扫码恢复',
                              style: AppTextStyle.headline.of(
                                c,
                                emphasized: true,
                              ),
                            ),
                            _iconBtn(
                              c,
                              AppGlyphs.close,
                              _qrBusy ? null : _closeQrModal,
                            ),
                          ],
                        ),
                        if (_qrMode == 'generate') ...<Widget>[
                          Row(
                            spacing: 6,
                            children: <Widget>[
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.qrCode,
                                  label: '单码极简',
                                  onTap: () => _upd(() => _qrGran = 'slim'),
                                  solid: _qrGran == 'slim',
                                  activeColor: _cB,
                                  height: 38,
                                ),
                              ),
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.layers,
                                  label:
                                      '全量分片 (${_qrSlices.isEmpty ? 1 : (_qrSliceIdx % _qrSlices.length) + 1}/${_qrSlices.isEmpty ? 1 : _qrSlices.length})',
                                  onTap: () => _upd(() {
                                    if (_qrGran == 'sliced' &&
                                        _qrSlices.length > 1) {
                                      _qrSliceIdx =
                                          (_qrSliceIdx + 1) % _qrSlices.length;
                                    } else {
                                      _qrGran = 'sliced';
                                    }
                                  }),
                                  solid: _qrGran == 'sliced',
                                  activeColor: _cB,
                                  height: 38,
                                ),
                              ),
                            ],
                          ),
                          Center(
                            child: DecoratedBox(
                              decoration: _rBox(const Color(0xFFFFFFFF), 22),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: SizedBox.square(
                                  dimension: 196,
                                  child: matrix.isEmpty
                                      ? Center(
                                          child: _SpinningGlyph(
                                            glyph: AppGlyphs.sync,
                                            size: 22,
                                            color: _cB,
                                            spinning: true,
                                          ),
                                        )
                                      : CustomPaint(
                                          painter: _QrMatrixPainter(matrix),
                                        ),
                                ),
                              ),
                            ),
                          ),
                          Row(
                            spacing: 8,
                            children: <Widget>[
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.export,
                                  label: '保存图片',
                                  height: 42,
                                  onTap: curQrStr.isEmpty
                                      ? null
                                      : () => unawaited(
                                          _FB.saveQrPngFile(
                                            curQrStr,
                                            _qrSlimStr,
                                          ),
                                        ),
                                ),
                              ),
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.copy,
                                  label: '复制配置码',
                                  solid: true,
                                  activeColor: _cB,
                                  height: 42,
                                  onTap: _qrSlimStr.isEmpty
                                      ? null
                                      : () {
                                          Clipboard.setData(
                                            ClipboardData(text: _qrSlimStr),
                                          );
                                          _showBottomToast('已复制配置码', 'success');
                                        },
                                ),
                              ),
                            ],
                          ),
                        ] else ...<Widget>[
                          Row(
                            spacing: 8,
                            children: <Widget>[
                              if (isMob)
                                Expanded(
                                  child: _bentoActionTile(
                                    c,
                                    glyph: AppGlyphs.camera,
                                    label: '相机扫码',
                                    height: 48,
                                    onTap: _qrBusy
                                        ? null
                                        : () async {
                                            final raw = await _FB
                                                .scanQrRawFromCameraOrFile(
                                                  c,
                                                  fromCamera: true,
                                                );
                                            await _feedQrInput(raw);
                                          },
                                  ),
                                ),
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.qrCode,
                                  label: '识别图片',
                                  height: 48,
                                  onTap: _qrBusy
                                      ? null
                                      : () async {
                                          final raw = await _FB
                                              .scanQrRawFromCameraOrFile(
                                                c,
                                                fromCamera: false,
                                              );
                                          await _feedQrInput(raw);
                                        },
                                ),
                              ),
                              Expanded(
                                child: _bentoActionTile(
                                  c,
                                  glyph: AppGlyphs.paste,
                                  label: '粘贴代码',
                                  height: 48,
                                  onTap: _qrBusy
                                      ? null
                                      : () async {
                                          final d = await Clipboard.getData(
                                            'text/plain',
                                          );
                                          await _feedQrInput(d?.text);
                                        },
                                ),
                              ),
                            ],
                          ),
                          if (_qrTotSlices > 1 && _qrParsed == null)
                            _badge(
                              c,
                              '分片进度 $_qrGotSlices / $_qrTotSlices',
                              _cD,
                            ),
                          if (_qrErr.isNotEmpty)
                            DecoratedBox(
                              decoration: _rBox(
                                _cR.withValues(alpha: 0.14),
                                12,
                                border: _cR.withValues(alpha: 0.35),
                              ),
                              child: Padding(
                                padding: _ehv(11, 8),
                                child: Text(
                                  _qrErr,
                                  style: _sC1(c).copyWith(color: _cR),
                                ),
                              ),
                            ),
                          if (_qrParsed != null)
                            DecoratedBox(
                              decoration: _rBox(
                                _blockBg(c),
                                16,
                                border: _cP.withValues(alpha: 0.45),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  spacing: 10,
                                  children: <Widget>[
                                    Row(
                                      mainAxisAlignment: _mSB,
                                      children: <Widget>[
                                        Text(
                                          '已识别',
                                          style: _sC1(c).copyWith(color: _cP),
                                        ),
                                        Text(
                                          '${_qrParsed!.subs} 订阅 · ${_qrParsed!.bl} 黑名单 · ${_qrParsed!.wake} 联动',
                                          style: _sC2(c),
                                        ),
                                      ],
                                    ),
                                    _bentoActionTile(
                                      c,
                                      glyph: AppGlyphs.check,
                                      label: _qrBusy ? '正在恢复...' : '立即恢复',
                                      solid: true,
                                      activeColor: _cB,
                                      height: 40,
                                      onTap: _qrBusy
                                          ? null
                                          : () async {
                                              _upd(() => _qrBusy = true);
                                              final r = await _FB
                                                  .applyDecodedQrBackup(
                                                    _gRef,
                                                    _qrParsed!.rawJson,
                                                  );
                                              if (!mounted) return;
                                              if (r.ok) {
                                                await ref
                                                    .read(
                                                      guardianProvider.notifier,
                                                    )
                                                    .reloadAfterRestore();
                                              }
                                              if (!mounted) return;
                                              _upd(() {
                                                _qrBusy = false;
                                                if (r.ok) _qrOpen = false;
                                                if (!r.ok) _qrErr = r.msg;
                                              });
                                              if (r.ok) {
                                                _showBottomToast(
                                                  r.msg,
                                                  'success',
                                                );
                                              }
                                            },
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
