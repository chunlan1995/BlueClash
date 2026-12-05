import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:blue_clash/common/release_asset.dart';
import 'package:blue_clash/custom/blue_updater.dart';
import 'package:blue_clash/custom/blueclash_bridge.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('release_asset extensions', () {
    test('releaseChecksum matches entries with or without ./ prefix', () {
      const hash =
          '08fca65b460265e8a01b7d003bda9341f1b868f5bf2da471936480facb2d5158';
      const sums =
          '$hash  ./BlueClash-3.0.2-windows-amd64-setup.exe\n'
          '68f2efe12bf75c8c7dbe37cde2efb2d1910e803a35119bf6710c5c8dd4f5ed66  BlueClash-3.0.2-android-arm64.apk\n';
      expect(
        releaseChecksum(sums, 'BlueClash-3.0.2-windows-amd64-setup.exe'),
        hash,
      );
      expect(
        releaseChecksum(sums, 'BlueClash-3.0.2-android-arm64.apk'),
        '68f2efe12bf75c8c7dbe37cde2efb2d1910e803a35119bf6710c5c8dd4f5ed66',
      );
    });

    test(
      'releaseDownloadAssetFor covers installed, portable, and read-only macOS',
      () {
        final winSetup = releaseDownloadAssetFor(
          Abi.windowsX64,
          replaceable: true,
        )!;
        expect(winSetup.autoInstall, isTrue);
        expect(
          updateAssetName('v3.0.3', winSetup.asset),
          'BlueClash-3.0.3-windows-amd64-setup.exe',
        );

        final winPortable = releaseDownloadAssetFor(
          Abi.windowsX64,
          replaceable: false,
        )!;
        expect(winPortable.autoInstall, isFalse);
        expect(
          updateAssetName('v3.0.3', winPortable.asset),
          'BlueClash-3.0.3-windows-amd64-portable.zip',
        );

        final macReadOnly = releaseDownloadAssetFor(
          Abi.macosArm64,
          replaceable: false,
        )!;
        expect(macReadOnly.autoInstall, isFalse);
        expect(
          updateAssetName('v3.0.3', macReadOnly.asset),
          'BlueClash-3.0.3-macos-arm64.dmg',
        );

        final android = releaseDownloadAssetFor(
          Abi.androidArm64,
          replaceable: false,
        )!;
        expect(android.autoInstall, isTrue);
        expect(
          updateAssetName('v3.0.3', android.asset),
          'BlueClash-3.0.3-android-arm64.apk',
        );
      },
    );
  });

  group('BlueUpdater', () {
    late Directory tmpDir;

    setUp(() {
      tmpDir = Directory.systemTemp.createTempSync('blue_updater_test_');
    });

    tearDown(() {
      if (tmpDir.existsSync()) tmpDir.deleteSync(recursive: true);
    });

    const winSetupAsset = (
      asset: (
        os: ReleaseOs.windows,
        arch: ReleaseArch.amd64,
        form: ReleaseForm.setup,
        extension: 'exe',
      ),
      autoInstall: true,
    );

    Map<String, dynamic> fakeRelease(String tag) => <String, dynamic>{
      'tag_name': tag,
      'name': 'BlueClash $tag',
      'html_url': 'https://github.com/chunlan1995/BlueClash/releases/tag/$tag',
      'body': '## 更新说明\n- **界面性能优化**：大幅提升帧率\n- 自动检测 Release 并支持一键下载安装',
      'assets': <Map<String, dynamic>>[
        <String, dynamic>{
          'name':
              'BlueClash-${releaseVersionOfTag(tag)}-windows-amd64-setup.exe',
          'size': 24000000,
        },
      ],
    };

    test(
      'detects newer release, downloads, stages, and installs with exit',
      () async {
        var cleared = 0;
        var exited = false;
        String? installedPath;
        final updater = BlueUpdater(
          currentVersionReader: () => 'v3.0.2',
          resolveDownloadAsset: () => winSetupAsset,
          resolveUpdateDir: () async => tmpDir.path,
          clearDownloads: () async => cleared++,
          fetchLatest: () async => fakeRelease('v3.1.0'),
          downloadAsset:
              ({
                required String tag,
                required String name,
                required String directory,
                ProgressCallback? onReceiveProgress,
                CancelToken? cancelToken,
              }) async {
                onReceiveProgress?.call(12000000, 24000000);
                onReceiveProgress?.call(24000000, 24000000);
                final f = File('$directory/$name')..writeAsStringSync('bin');
                return f.path;
              },
          installAsset: (info, path) async {
            installedPath = path;
            return (ok: true, shouldExit: true, message: '正在重启安装');
          },
        );

        final found = await updater.checkForUpdates(manual: true);
        expect(found, isTrue);
        expect(updater.phase, BlueUpdatePhase.available);
        expect(updater.showBanner, isTrue);
        expect(updater.latest?.tag, 'v3.1.0');
        expect(
          updater.latest?.assetName,
          'BlueClash-3.1.0-windows-amd64-setup.exe',
        );
        expect(updater.latest?.assetSize, 24000000);
        expect(updater.latest?.notes.first, contains('界面性能优化'));

        final downloaded = await updater.downloadLatest();
        expect(downloaded, isTrue);
        expect(updater.phase, BlueUpdatePhase.ready);
        expect(updater.progress, 1.0);
        expect(cleared, 1);

        final res = await updater.installDownloaded(
          onExit: () async => exited = true,
        );
        expect(res.ok, isTrue);
        expect(exited, isTrue);
        expect(
          installedPath,
          endsWith('BlueClash-3.1.0-windows-amd64-setup.exe'),
        );
      },
    );

    test(
      'marks upToDate when installed version matches latest release',
      () async {
        final updater = BlueUpdater(
          currentVersionReader: () => 'v3.0.2',
          resolveDownloadAsset: () => winSetupAsset,
          fetchLatest: () async => fakeRelease('v3.0.2'),
        );

        final found = await updater.checkForUpdates(manual: true);
        expect(found, isFalse);
        expect(updater.phase, BlueUpdatePhase.upToDate);
        expect(updater.hasUpdate, isFalse);
        expect(updater.showBanner, isFalse);
      },
    );

    test(
      'retries auto-check once on proxy connect after cold-start network failure',
      () async {
        var calls = 0;
        final updater = BlueUpdater(
          currentVersionReader: () => 'v3.0.2',
          resolveDownloadAsset: () => winSetupAsset,
          fetchLatest: () async {
            calls++;
            if (calls == 1) {
              throw DioException.connectionTimeout(
                timeout: const Duration(seconds: 5),
                requestOptions: RequestOptions(path: '/releases/latest'),
              );
            }
            return fakeRelease('v3.0.3');
          },
        );

        await updater.maybeAutoCheck(enabled: true);
        expect(calls, 1);
        expect(updater.phase, BlueUpdatePhase.idle);

        await updater.maybeAutoCheck(enabled: true, onProxyConnected: true);
        expect(calls, 2);
        expect(updater.phase, BlueUpdatePhase.available);
        expect(updater.latest?.tag, 'v3.0.3');

        updater.dismissBanner();
        expect(updater.showBanner, isFalse);
        expect(updater.hasUpdate, isTrue);
      },
    );

    test('cancelling download returns cleanly to available state', () async {
      final updater = BlueUpdater(
        currentVersionReader: () => 'v3.0.2',
        resolveDownloadAsset: () => winSetupAsset,
        resolveUpdateDir: () async => tmpDir.path,
        clearDownloads: () async {},
        fetchLatest: () async => fakeRelease('v3.0.5'),
        downloadAsset:
            ({
              required String tag,
              required String name,
              required String directory,
              ProgressCallback? onReceiveProgress,
              CancelToken? cancelToken,
            }) async {
              cancelToken?.cancel('user cancelled');
              throw DioException.requestCancelled(
                requestOptions: RequestOptions(path: name),
                reason: 'cancelled',
              );
            },
      );

      await updater.checkForUpdates(manual: true);
      final ok = await updater.downloadLatest();
      expect(ok, isFalse);
      expect(updater.phase, BlueUpdatePhase.available);
    });

    test(
      'simpleRules routes BlueClash self-update GitHub traffic through hubGroup',
      () {
        final prevFbDir = BlueClashBridge.fbDir;
        addTearDown(() => BlueClashBridge.fbDir = prevFbDir);

        BlueClashBridge.fbDir = true;
        final rules = BlueClashBridge.simpleRules();
        const hub = BlueClashBridge.hubGroup;
        expect(
          rules,
          contains(
            'AND,((PROCESS-NAME,BlueClash.exe),(DOMAIN-SUFFIX,github.com)),$hub',
          ),
        );
        expect(
          rules,
          contains(
            'AND,((PROCESS-NAME,BlueClash.exe),(DOMAIN-SUFFIX,githubusercontent.com)),$hub',
          ),
        );
        expect(
          rules,
          contains('DOMAIN,release-assets.githubusercontent.com,$hub'),
        );
        expect(rules, contains('DOMAIN,objects.githubusercontent.com,$hub'));
        expect(rules, contains('DOMAIN,api.github.com,$hub'));
        expect(rules.last, 'MATCH,DIRECT');
      },
    );
  });
}
