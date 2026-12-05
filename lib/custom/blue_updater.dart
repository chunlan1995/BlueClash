import 'dart:async';
import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:blue_clash/common/common.dart';
import 'package:blue_clash/common/release_asset.dart';
import 'package:blue_clash/common/release_version.dart';
import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/plugins/app.dart';
import 'package:blue_clash/state.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

enum BlueUpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  staging,
  ready,
  installing,
  error,
}

class BlueReleaseInfo {
  const BlueReleaseInfo({
    required this.tag,
    required this.version,
    required this.title,
    required this.notes,
    required this.htmlUrl,
    this.publishedAt,
    this.assetName,
    this.assetSize,
    this.autoInstall = false,
  });

  final String tag;
  final ReleaseVersion version;
  final String title;
  final List<String> notes;
  final String htmlUrl;
  final DateTime? publishedAt;
  final String? assetName;
  final int? assetSize;
  final bool autoInstall;

  bool get canDownload => assetName != null && assetName!.isNotEmpty;

  String get shortSummary =>
      notes.isNotEmpty ? notes.first : '已发布 $tag，包含新功能与问题修复';
}

typedef BlueReleaseFetcher = Future<Map<String, dynamic>> Function();
typedef BlueAssetDownloader =
    Future<String> Function({
      required String tag,
      required String name,
      required String directory,
      ProgressCallback? onReceiveProgress,
      CancelToken? cancelToken,
    });
typedef BlueAssetStager = Future<String> Function(String path, String dir);
typedef BlueAssetInstaller =
    Future<({bool ok, bool shouldExit, String message})> Function(
      BlueReleaseInfo info,
      String path,
    );

class BlueUpdater extends ChangeNotifier {
  BlueUpdater({
    BlueReleaseFetcher? fetchLatest,
    BlueAssetDownloader? downloadAsset,
    BlueAssetStager? stageAsset,
    BlueAssetInstaller? installAsset,
    Future<bool> Function(Uri uri)? openExternalUrl,
    String Function()? currentVersionReader,
    DownloadableReleaseAsset? Function()? resolveDownloadAsset,
    Future<String> Function()? resolveUpdateDir,
    Future<void> Function()? clearDownloads,
  }) : _fetchLatest = fetchLatest ?? request.latestRelease,
       _downloadAsset = downloadAsset ?? request.downloadVerifiedRelease,
       _stageAsset = stageAsset,
       _installAsset = installAsset,
       _openExternalUrl = openExternalUrl ?? launchUrl,
       _currentVersionReader = currentVersionReader,
       _resolveDownloadAsset = resolveDownloadAsset,
       _resolveUpdateDir = resolveUpdateDir,
       _clearDownloads = clearDownloads;

  static final BlueUpdater instance = BlueUpdater();

  final BlueReleaseFetcher _fetchLatest;
  final BlueAssetDownloader _downloadAsset;
  final BlueAssetStager? _stageAsset;
  final BlueAssetInstaller? _installAsset;
  final Future<bool> Function(Uri uri) _openExternalUrl;
  final String Function()? _currentVersionReader;
  final DownloadableReleaseAsset? Function()? _resolveDownloadAsset;
  final Future<String> Function()? _resolveUpdateDir;
  final Future<void> Function()? _clearDownloads;

  BlueUpdatePhase _phase = BlueUpdatePhase.idle;
  BlueReleaseInfo? _latest;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  String? _downloadedPath;
  String? _errorMessage;
  String? _dismissedTag;
  DateTime? _lastCheckedAt;
  CancelToken? _cancelToken;
  bool _autoCheckedOnce = false;
  bool _autoCheckFailed = false;
  bool _retriedOnProxy = false;

  BlueUpdatePhase get phase => _phase;
  BlueReleaseInfo? get latest => _latest;
  int get receivedBytes => _receivedBytes;
  int get totalBytes => _totalBytes;
  String? get downloadedPath => _downloadedPath;
  String? get errorMessage => _errorMessage;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  double? get progress =>
      _totalBytes > 0 ? (_receivedBytes / _totalBytes).clamp(0.0, 1.0) : null;

  bool get isBusy =>
      _phase == BlueUpdatePhase.checking ||
      _phase == BlueUpdatePhase.downloading ||
      _phase == BlueUpdatePhase.staging ||
      _phase == BlueUpdatePhase.installing;

  bool get hasUpdate =>
      _latest != null &&
      (_phase == BlueUpdatePhase.available ||
          _phase == BlueUpdatePhase.downloading ||
          _phase == BlueUpdatePhase.staging ||
          _phase == BlueUpdatePhase.ready ||
          _phase == BlueUpdatePhase.installing);

  bool get showBanner {
    final info = _latest;
    if (info == null) return false;
    if (_phase == BlueUpdatePhase.downloading ||
        _phase == BlueUpdatePhase.staging ||
        _phase == BlueUpdatePhase.ready ||
        _phase == BlueUpdatePhase.installing) {
      return true;
    }
    if (_phase == BlueUpdatePhase.available && _dismissedTag != info.tag) {
      return true;
    }
    return false;
  }

  String get currentVersionLabel {
    final override = _currentVersionReader?.call();
    if (override != null && override.isNotEmpty) {
      return override.startsWith('v') ? override : 'v$override';
    }
    try {
      return installedVersionLabel(globalState.packageInfo.version);
    } catch (_) {
      return installedVersionLabel('0.0.0');
    }
  }

  ReleaseVersion _installedVersion() {
    final override = _currentVersionReader?.call();
    if (override != null && override.isNotEmpty) {
      return ReleaseVersion.tryParse(override) ?? const ReleaseVersion(0, 0, 0);
    }
    try {
      return installedReleaseVersion(globalState.packageInfo.version);
    } catch (_) {
      return installedReleaseVersion('0.0.0');
    }
  }

  DownloadableReleaseAsset? _platformAsset() {
    final custom = _resolveDownloadAsset;
    if (custom != null) return custom();
    final replaceable = system.isWindows
        ? isInstalledWindowsBuild
        : macosAppUpdate?.canReplace ?? false;
    return releaseDownloadAssetFor(Abi.current(), replaceable: replaceable);
  }

  static List<String> parseReleaseNotes(String? body) {
    if (body == null || body.trim().isEmpty) return const <String>[];
    final out = <String>[];
    for (final raw in body.split('\n')) {
      var line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#') || line.startsWith('```')) continue;
      line = line
          .replaceFirst(RegExp(r'^[-*•]\s+'), '')
          .replaceAll('**', '')
          .replaceAll('`', '')
          .trim();
      if (line.length < 4) continue;
      out.add(line);
      if (out.length >= 6) break;
    }
    return out;
  }

  BlueReleaseInfo? _parseRelease(Map<String, dynamic> data) {
    final tag = (data['tag_name'] as String?)?.trim() ?? '';
    final version = ReleaseVersion.tryParse(tag);
    if (version == null) return null;
    final title = (data['name'] as String?)?.trim();
    final htmlUrl =
        (data['html_url'] as String?)?.trim() ??
        'https://github.com/$repository/releases/tag/$tag';
    final publishedAt = DateTime.tryParse(
      (data['published_at'] as String?) ?? '',
    );
    final platform = _platformAsset();
    String? assetName;
    int? assetSize;
    var autoInstall = false;
    if (platform != null && namesReleaseFiles(tag)) {
      final expected = updateAssetName(tag, platform.asset);
      final rawAssets = data['assets'];
      if (rawAssets is List && rawAssets.isNotEmpty) {
        for (final item in rawAssets) {
          if (item is Map && item['name'] == expected) {
            assetName = expected;
            final sz = item['size'];
            if (sz is int && sz > 0) assetSize = sz;
            autoInstall = platform.autoInstall;
            break;
          }
        }
      } else {
        assetName = expected;
        autoInstall = platform.autoInstall;
      }
    }
    return BlueReleaseInfo(
      tag: tag,
      version: version,
      title: (title != null && title.isNotEmpty) ? title : 'BlueClash $tag',
      notes: parseReleaseNotes(data['body'] as String?),
      htmlUrl: htmlUrl,
      publishedAt: publishedAt,
      assetName: assetName,
      assetSize: assetSize,
      autoInstall: autoInstall,
    );
  }

  Future<void> maybeAutoCheck({
    required bool enabled,
    bool onProxyConnected = false,
  }) async {
    if (!enabled) return;
    if (onProxyConnected) {
      if (!_autoCheckFailed || _retriedOnProxy || hasUpdate || isBusy) return;
      _retriedOnProxy = true;
      await checkForUpdates(manual: false);
      return;
    }
    if (_autoCheckedOnce || isBusy) return;
    _autoCheckedOnce = true;
    await checkForUpdates(manual: false);
  }

  Future<bool> checkForUpdates({bool manual = false}) async {
    if (isBusy) return false;
    if (_phase == BlueUpdatePhase.ready && _downloadedPath != null && !manual) {
      return true;
    }
    final prevLatest = _latest;
    final prevReadyPath = _phase == BlueUpdatePhase.ready
        ? _downloadedPath
        : null;
    _phase = BlueUpdatePhase.checking;
    _errorMessage = null;
    notifyListeners();
    try {
      final raw = await _fetchLatest();
      final info = _parseRelease(raw);
      _lastCheckedAt = DateTime.now();
      if (info == null) {
        throw const FormatException('无法解析 Release 版本号');
      }
      _autoCheckFailed = false;
      final installed = _installedVersion();
      if (info.version > installed) {
        _latest = info;
        if (manual) _dismissedTag = null;
        if (prevLatest?.tag == info.tag &&
            prevReadyPath != null &&
            File(prevReadyPath).existsSync()) {
          _downloadedPath = prevReadyPath;
          _phase = BlueUpdatePhase.ready;
        } else {
          _downloadedPath = null;
          _receivedBytes = 0;
          _totalBytes = info.assetSize ?? 0;
          _phase = BlueUpdatePhase.available;
        }
        notifyListeners();
        return true;
      }
      _latest = null;
      _downloadedPath = null;
      _phase = BlueUpdatePhase.upToDate;
      notifyListeners();
      return false;
    } catch (error) {
      commonPrint.log(
        'BlueUpdater check failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      if (manual) {
        _errorMessage = _friendlyError(error, checking: true);
        _phase = BlueUpdatePhase.error;
      } else {
        _autoCheckFailed = true;
        _phase = prevLatest != null
            ? (prevReadyPath != null
                  ? BlueUpdatePhase.ready
                  : BlueUpdatePhase.available)
            : BlueUpdatePhase.idle;
      }
      notifyListeners();
      return false;
    }
  }

  Future<bool> downloadLatest() async {
    final info = _latest;
    if (info == null || isBusy) return false;
    if (!info.canDownload) {
      await openReleasePage();
      return false;
    }
    final cancelToken = CancelToken();
    _cancelToken = cancelToken;
    _phase = BlueUpdatePhase.downloading;
    _errorMessage = null;
    _receivedBytes = 0;
    _totalBytes = info.assetSize ?? 0;
    _downloadedPath = null;
    notifyListeners();
    try {
      final dir = await (_resolveUpdateDir?.call() ?? appPath.updateDirPath);
      await (_clearDownloads?.call() ?? clearUpdateDownloads());
      await Directory(dir).create(recursive: true);
      final assetUri = releaseAssetUri(info.tag, info.assetName!);
      final route = _redactedProxyRoute(assetUri);
      commonPrint.log('BlueUpdater downloading ${info.assetName} via $route');
      var lastNotified = 0;
      final path = await _downloadAsset(
        tag: info.tag,
        name: info.assetName!,
        directory: dir,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          final effTotal = total > 0 ? total : (info.assetSize ?? 0);
          final step = effTotal > 0 ? effTotal ~/ 100 : 262144;
          if (received - lastNotified < step &&
              (effTotal <= 0 || received < effTotal)) {
            return;
          }
          lastNotified = received;
          _receivedBytes = received;
          if (effTotal > 0) _totalBytes = effTotal;
          notifyListeners();
        },
      );
      if (cancelToken.isCancelled) {
        await (_clearDownloads?.call() ?? clearUpdateDownloads());
        _phase = BlueUpdatePhase.available;
        notifyListeners();
        return false;
      }
      var readyPath = path;
      if (info.autoInstall) {
        final stager =
            _stageAsset ??
            (macosAppUpdate != null
                ? (String p, String d) => macosAppUpdate!.stage(p, d)
                : null);
        if (stager != null) {
          _phase = BlueUpdatePhase.staging;
          notifyListeners();
          readyPath = await stager(path, dir);
        }
      }
      if (cancelToken.isCancelled) {
        await (_clearDownloads?.call() ?? clearUpdateDownloads());
        _phase = BlueUpdatePhase.available;
        notifyListeners();
        return false;
      }
      _downloadedPath = readyPath;
      if (_totalBytes > 0) _receivedBytes = _totalBytes;
      _phase = BlueUpdatePhase.ready;
      notifyListeners();
      return true;
    } catch (error) {
      await (_clearDownloads?.call() ?? clearUpdateDownloads());
      if (error is DioException && CancelToken.isCancel(error)) {
        _phase = BlueUpdatePhase.available;
        _receivedBytes = 0;
        notifyListeners();
        return false;
      }
      commonPrint.log(
        'BlueUpdater download failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      _errorMessage = _friendlyError(error, checking: false);
      _phase = BlueUpdatePhase.error;
      notifyListeners();
      return false;
    } finally {
      if (identical(_cancelToken, cancelToken)) {
        _cancelToken = null;
      }
    }
  }

  void cancelDownload() {
    _cancelToken?.cancel();
  }

  Future<({bool ok, String message})> installDownloaded({
    required Future<void> Function() onExit,
  }) async {
    final info = _latest;
    final path = _downloadedPath;
    if (info == null || path == null || _phase != BlueUpdatePhase.ready) {
      return (ok: false, message: '暂无已就绪的更新包');
    }
    _phase = BlueUpdatePhase.installing;
    _errorMessage = null;
    notifyListeners();
    try {
      final customInstaller = _installAsset;
      if (customInstaller != null) {
        final res = await customInstaller(info, path);
        if (!res.ok) {
          _errorMessage = res.message;
          _phase = BlueUpdatePhase.error;
          notifyListeners();
          return (ok: false, message: res.message);
        }
        if (res.shouldExit) {
          await onExit();
        } else {
          _phase = BlueUpdatePhase.ready;
          notifyListeners();
        }
        return (ok: true, message: res.message);
      }

      if (system.isAndroid) {
        final status = await app?.installPackage(path);
        await (_clearDownloads?.call() ?? clearUpdateDownloads());
        if (status != null && packageInstallFailed(status)) {
          _errorMessage = '拉起系统安装器失败，请前往 Release 页面手动安装';
          _phase = BlueUpdatePhase.error;
          notifyListeners();
          return (ok: false, message: _errorMessage!);
        }
        _downloadedPath = null;
        _phase = BlueUpdatePhase.available;
        notifyListeners();
        return (ok: true, message: '已拉起 Android 安装程序');
      }

      if (system.isMacOS) {
        if (info.autoInstall && macosAppUpdate != null) {
          final started = await macosAppUpdate!.install(
            staged: path,
            tag: info.tag,
            marker: await macosInstallFailurePath,
          );
          if (!started) {
            _phase = BlueUpdatePhase.ready;
            notifyListeners();
            return (ok: false, message: '更新程序已在执行中');
          }
          await onExit();
          return (ok: true, message: '正在替换应用并重启');
        }
        await Process.start('/usr/bin/open', <String>[
          path,
        ], mode: ProcessStartMode.detached);
        _phase = BlueUpdatePhase.ready;
        notifyListeners();
        return (ok: true, message: '已打开新版 DMG，拖入应用程序目录即可完成更新');
      }

      if (system.isWindows) {
        if (info.autoInstall) {
          final started = windows?.runas(path, windowsUpdateArguments(pid));
          if (started == true) {
            await onExit();
            return (ok: true, message: '正在启动安装程序并重启');
          }
          _errorMessage = '启动安装程序失败，请点击重试或手动打开 Release 页面';
          _phase = BlueUpdatePhase.error;
          notifyListeners();
          return (ok: false, message: _errorMessage!);
        }
        await Process.start('explorer.exe', <String>[
          '/select,$path',
        ], mode: ProcessStartMode.detached);
        _phase = BlueUpdatePhase.ready;
        notifyListeners();
        return (ok: true, message: '已定位新版便携包，解压覆盖即可完成更新');
      }

      await openReleasePage();
      _phase = BlueUpdatePhase.ready;
      notifyListeners();
      return (ok: true, message: '已打开 Release 下载页');
    } catch (error) {
      commonPrint.log(
        'BlueUpdater install failed: ${compactError(error)}',
        logLevel: LogLevel.warning,
      );
      _errorMessage = _friendlyError(error, checking: false);
      _phase = BlueUpdatePhase.error;
      notifyListeners();
      return (ok: false, message: _errorMessage!);
    }
  }

  Future<bool> openReleasePage() {
    final tag = _latest?.tag;
    final uri = tag != null && tag.isNotEmpty
        ? Uri.https('github.com', '/$repository/releases/tag/$tag')
        : Uri.https('github.com', '/$repository/releases');
    return _openExternalUrl(uri);
  }

  void dismissBanner() {
    final tag = _latest?.tag;
    if (tag == null) return;
    _dismissedTag = tag;
    notifyListeners();
  }

  String _redactedProxyRoute(Uri uri) {
    final route = request.findReleaseProxyFor(uri);
    final at = route.lastIndexOf('@');
    if (route.startsWith('PROXY ') && at >= 0) {
      return 'PROXY ${route.substring(at + 1)}';
    }
    return route;
  }

  String _friendlyError(Object error, {required bool checking}) {
    if (error is ReleaseNotVerifiedException) {
      return '安装包 SHA-256 校验未通过，已放弃安装，请重试';
    }
    if (error is ReleaseFileMissingException) {
      return '当前平台的安装包尚未上传完毕，可稍后重试或前往 Release 页';
    }
    if (error is DioException) {
      final viaProxy =
          request.findReleaseProxyFor(Uri.https('github.com', '/')) != 'DIRECT';
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        if (checking) {
          return viaProxy
              ? '经代理连接 GitHub 超时，请切换可用节点后重试'
              : '直连 GitHub 超时，开启代理后会自动重试';
        }
        return viaProxy ? '经代理下载超时，请切换可用节点后重试' : '直连下载超时，请先开启代理后再下载更新';
      }
      if (checking) {
        return viaProxy
            ? '经代理连接 GitHub Releases 失败，请切换可用节点后重试'
            : '无法直连 GitHub Releases，请开启代理后重试';
      }
      final detail = error.response?.statusCode ?? '网络异常';
      return viaProxy
          ? '经代理下载中断（$detail），请切换可用节点后重试'
          : '直连下载中断（$detail），请先开启代理后再下载更新';
    }
    return checking ? '检查更新失败，请稍后重试' : '更新处理失败，可前往 Release 页手动下载';
  }
}
