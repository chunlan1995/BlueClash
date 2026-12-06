import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:blue_clash/custom/blue_skin.dart';
import 'package:blue_clash/custom/blue_skin_assets.dart';
import 'package:blue_clash/custom/blue_skin_paint.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

final Uint8List _kTinyPng = Uint8List.fromList(<int>[
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0xF8,
  0xCF,
  0xC0,
  0xF0,
  0x1F,
  0x00,
  0x05,
  0x00,
  0x01,
  0xFF,
  0x89,
  0x99,
  0x3D,
  0x1D,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

Uint8List _buildSyntheticRct2G1() {
  final paletteData = Uint8List(4 * 3)
    ..[3] = 0x20
    ..[4] = 0xB0
    ..[5] = 0x50
    ..[6] = 0xF0
    ..[7] = 0x40
    ..[8] = 0x20
    ..[9] = 0x30
    ..[10] = 0x90
    ..[11] = 0xF0;

  const directW = 24;
  const directH = 24;
  final directData = Uint8List(directW * directH)
    ..fillRange(0, directW * directH, 1);

  const rleW = 32;
  const rleH = 32;
  final rleBuilder = BytesBuilder();
  final rowTableOffset = rleH * 2;
  for (var y = 0; y < rleH; y++) {
    final rowOff = rowTableOffset + y * (2 + 16);
    rleBuilder.add(<int>[rowOff & 0xFF, (rowOff >> 8) & 0xFF]);
  }
  for (var y = 0; y < rleH; y++) {
    rleBuilder.addByte(0x80 | 16);
    rleBuilder.addByte(8);
    for (var x = 0; x < 16; x++) {
      rleBuilder.addByte((x + y) % 2 == 0 ? 2 : 3);
    }
  }
  final rleData = rleBuilder.toBytes();

  final dataBlock = BytesBuilder()
    ..add(paletteData)
    ..add(directData)
    ..add(rleData);
  final dataBytes = dataBlock.toBytes();

  final off0 = 0;
  final off1 = paletteData.length;
  final off2 = paletteData.length + directData.length;

  final out = BytesBuilder();
  final hdr = ByteData(8 + 3 * 16);
  hdr.setUint32(0, 3, Endian.little);
  hdr.setUint32(4, dataBytes.length, Endian.little);

  void writeEntry(int idx, int off, int w, int h, int xOff, int flags) {
    final b = 8 + idx * 16;
    hdr.setUint32(b, off, Endian.little);
    hdr.setInt16(b + 4, w, Endian.little);
    hdr.setInt16(b + 6, h, Endian.little);
    hdr.setInt16(b + 8, xOff, Endian.little);
    hdr.setInt16(b + 10, 0, Endian.little);
    hdr.setUint16(b + 12, flags, Endian.little);
    hdr.setUint16(b + 14, 0, Endian.little);
  }

  writeEntry(0, off0, 4, 1, 0, 0x08);
  writeEntry(1, off1, directW, directH, 0, 0x01);
  writeEntry(2, off2, rleW, rleH, 0, 0x04);

  out.add(hdr.buffer.asUint8List());
  out.add(dataBytes);
  return out.toBytes();
}

void main() {
  late Directory tempHome;

  setUp(() async {
    tempHome = await Directory.systemTemp.createTemp('blueclash_skin_packs_');
    BlueSkinController.instance.replaceSkinAssets(
      const <BlueSkinId, Map<SkinAssetSlot, String>>{},
    );
  });

  tearDown(() async {
    BlueSkinController.instance.replaceSkinAssets(
      const <BlueSkinId, Map<SkinAssetSlot, String>>{},
    );
    if (tempHome.existsSync()) {
      await tempHome.delete(recursive: true);
    }
  });

  test(
    'classic game skins use requested official titles and pixel-art flags',
    () {
      expect(BlueSkins.paladin.name, '仙剑奇侠传 1');
      expect(BlueSkins.rct.name, '过山车大亨 2');
      expect(BlueSkins.minecraft.name, 'Minecraft');
      expect(BlueSkinController.isPixelArtSkin(BlueSkinId.rct), isTrue);
      expect(BlueSkinController.isPixelArtSkin(BlueSkinId.minecraft), isTrue);
      expect(BlueSkinController.isPixelArtSkin(BlueSkinId.win11), isFalse);
    },
  );

  test('resolves English, Chinese, and game-engine skin/slot aliases', () {
    expect(SkinAssetPackManager.resolveSkinAlias('仙剑1'), BlueSkinId.paladin);
    expect(SkinAssetPackManager.resolveSkinAlias('SDLPal'), BlueSkinId.paladin);
    expect(SkinAssetPackManager.resolveSkinAlias('过山车大亨2'), BlueSkinId.rct);
    expect(SkinAssetPackManager.resolveSkinAlias('OpenRCT2'), BlueSkinId.rct);
    expect(SkinAssetPackManager.resolveSkinAlias('MC'), BlueSkinId.minecraft);
    expect(
      SkinAssetPackManager.resolveSkinAlias('玉桂狗'),
      BlueSkinId.cinnamoroll,
    );
    expect(SkinAssetPackManager.resolveSkinAlias('美乐蒂'), BlueSkinId.melody);
    expect(SkinAssetPackManager.resolveSkinAlias('库洛米'), BlueSkinId.kuromi);
    expect(
      SkinAssetPackManager.resolveSkinAlias('布丁狗'),
      BlueSkinId.pompompurin,
    );

    expect(
      SkinAssetPackManager.resolveSlotAlias('backdrop.png'),
      SkinAssetSlot.backdrop,
    );
    expect(
      SkinAssetPackManager.resolveSlotAlias('wallpaper.jpg'),
      SkinAssetSlot.backdrop,
    );
    expect(
      SkinAssetPackManager.resolveSlotAlias('sprite.png'),
      SkinAssetSlot.emblem,
    );
    expect(
      SkinAssetPackManager.resolveSlotAlias('orb_running.png'),
      SkinAssetSlot.orbRunning,
    );
    expect(
      SkinAssetPackManager.resolveSlotAlias('titlebar.webp'),
      SkinAssetSlot.titlebar,
    );
  });

  test('installs, reloads from disk, and clears skin slots', () async {
    final res = await SkinAssetPackManager.installSlotBytes(
      BlueSkinId.paladin,
      SkinAssetSlot.backdrop,
      _kTinyPng,
      homeOverride: tempHome,
    );
    expect(res.ok, isTrue);
    expect(
      BlueSkinController.instance.assetPathFor(
        BlueSkinId.paladin,
        SkinAssetSlot.backdrop,
      ),
      isNotNull,
    );

    BlueSkinController.instance.replaceSkinAssets(
      const <BlueSkinId, Map<SkinAssetSlot, String>>{},
    );
    expect(BlueSkinController.instance.totalAssetCount, 0);

    await SkinAssetPackManager.loadFromDisk(homeOverride: tempHome);
    expect(BlueSkinController.instance.totalAssetCount, 1);
    expect(
      BlueSkinController.instance.hasRealAssets(BlueSkinId.paladin),
      isTrue,
    );

    await SkinAssetPackManager.clearSlot(
      BlueSkinId.paladin,
      SkinAssetSlot.backdrop,
      homeOverride: tempHome,
    );
    expect(BlueSkinController.instance.totalAssetCount, 0);
  });

  test(
    'auto-extracts Minecraft .jar / resource pack ZIP into minecraft skin',
    () async {
      final archive = Archive()
        ..addFile(
          ArchiveFile(
            'assets/minecraft/textures/gui/title/background/panorama_0.png',
            _kTinyPng.length,
            _kTinyPng,
          ),
        )
        ..addFile(
          ArchiveFile(
            'assets/minecraft/textures/block/grass_block_side.png',
            _kTinyPng.length,
            _kTinyPng,
          ),
        )
        ..addFile(
          ArchiveFile(
            'assets/minecraft/textures/block/diamond_block.png',
            _kTinyPng.length,
            _kTinyPng,
          ),
        )
        ..addFile(
          ArchiveFile(
            'assets/minecraft/textures/block/oak_planks.png',
            _kTinyPng.length,
            _kTinyPng,
          ),
        );
      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
      final res = await SkinAssetPackManager.importArchiveBytes(
        zipBytes,
        homeOverride: tempHome,
      );
      expect(res.ok, isTrue);
      expect(res.skinsUpdated, contains(BlueSkinId.minecraft));
      final ctrl = BlueSkinController.instance;
      expect(
        ctrl.assetPathFor(BlueSkinId.minecraft, SkinAssetSlot.backdrop),
        isNotNull,
      );
      expect(
        ctrl.assetPathFor(BlueSkinId.minecraft, SkinAssetSlot.emblem),
        isNotNull,
      );
      expect(
        ctrl.assetPathFor(BlueSkinId.minecraft, SkinAssetSlot.orbRunning),
        isNotNull,
      );
      expect(
        ctrl.assetPathFor(BlueSkinId.minecraft, SkinAssetSlot.titlebar),
        isNotNull,
      );
    },
  );

  test(
    'imports multi-skin ZIP with Chinese & English folder aliases',
    () async {
      final archive = Archive()
        ..addFile(
          ArchiveFile('skins/仙剑1/backdrop.png', _kTinyPng.length, _kTinyPng),
        )
        ..addFile(
          ArchiveFile('skins/玉桂狗/emblem.png', _kTinyPng.length, _kTinyPng),
        )
        ..addFile(
          ArchiveFile('skins/过山车大亨2/orb_idle.png', _kTinyPng.length, _kTinyPng),
        );
      final zipBytes = Uint8List.fromList(ZipEncoder().encode(archive));
      final res = await SkinAssetPackManager.importArchiveBytes(
        zipBytes,
        homeOverride: tempHome,
      );
      expect(res.ok, isTrue);
      expect(res.filesInstalled, 3);
      expect(
        res.skinsUpdated,
        containsAll(<BlueSkinId>[
          BlueSkinId.paladin,
          BlueSkinId.cinnamoroll,
          BlueSkinId.rct,
        ]),
      );
    },
  );

  test(
    'decodes RCT2 g1.dat direct & RLE sprites into valid PNGs for rct skin',
    () async {
      final g1Bytes = _buildSyntheticRct2G1();
      final extracted = SkinAssetPackManager.extractRct2G1Sprites(g1Bytes);
      expect(extracted.isNotEmpty, isTrue);
      for (final png in extracted.values) {
        expect(png.length, greaterThan(24));
        expect(png.sublist(0, 8), <int>[
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
        ]);
      }

      final rctDir = Directory(p.join(tempHome.path, 'mock_rct2'));
      final dataDir = Directory(p.join(rctDir.path, 'Data'));
      await dataDir.create(recursive: true);
      await File(p.join(dataDir.path, 'g1.dat')).writeAsBytes(g1Bytes);

      final res = await SkinAssetPackManager.importLocalDirectory(
        rctDir,
        homeOverride: tempHome,
      );
      expect(res.ok, isTrue);
      expect(res.skinsUpdated, contains(BlueSkinId.rct));
      expect(BlueSkinController.instance.hasRealAssets(BlueSkinId.rct), isTrue);
    },
  );

  test(
    'imports local Windows wallpaper directory into Windows skins',
    () async {
      final webDir = Directory(p.join(tempHome.path, 'WebWallpaper'));
      await Directory(p.join(webDir.path, 'Windows')).create(recursive: true);
      await Directory(p.join(webDir.path, 'ThemeA')).create(recursive: true);
      await File(
        p.join(webDir.path, 'Windows', 'img0.png'),
      ).writeAsBytes(_kTinyPng);
      await File(
        p.join(webDir.path, 'ThemeA', 'img19.png'),
      ).writeAsBytes(_kTinyPng);

      final res = await SkinAssetPackManager.importLocalWindowsWallpapers(
        webRootOverride: webDir,
        homeOverride: tempHome,
      );
      expect(res.ok, isTrue);
      expect(
        res.skinsUpdated,
        containsAll(<BlueSkinId>[BlueSkinId.win11, BlueSkinId.win10]),
      );
    },
  );

  testWidgets(
    'SkinEmblem, SkinBackdrop, and SkinThumb render real Image assets with pixel-art FilterQuality.none',
    (tester) async {
      await tester.runAsync(() async {
        await SkinAssetPackManager.installSlotBytes(
          BlueSkinId.rct,
          SkinAssetSlot.backdrop,
          _kTinyPng,
          homeOverride: tempHome,
        );
        await SkinAssetPackManager.installSlotBytes(
          BlueSkinId.rct,
          SkinAssetSlot.emblem,
          _kTinyPng,
          homeOverride: tempHome,
        );
      });

      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 320,
            height: 240,
            child: Stack(
              children: <Widget>[
                Positioned.fill(
                  child: SkinBackdrop(
                    skin: BlueSkins.rct,
                    dark: false,
                    page: Color(0xFFFFFFFF),
                    animate: true,
                  ),
                ),
                SkinEmblem(id: BlueSkinId.rct, dark: false, size: 24),
                SizedBox(
                  width: 120,
                  height: 80,
                  child: SkinThumb(skin: BlueSkins.rct, dark: false),
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      final images = tester.widgetList<Image>(find.byType(Image)).toList();
      expect(images.length, greaterThanOrEqualTo(3));
      for (final img in images) {
        expect(img.filterQuality, FilterQuality.none);
      }
    },
  );
}
