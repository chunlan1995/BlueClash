import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:blue_clash/common/common.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart' show FileImage;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import 'blue_skin.dart';
import 'blueclash_bridge.dart';

final RegExp _aliasStripRx = RegExp(r'[\s_\-\.]+');
final RegExp _slotStemRx = RegExp(r'[\s\-]+');
final RegExp _leadingSlashRx = RegExp(r'^/+');

typedef SkinAssetImportResult = ({
  bool ok,
  String msg,
  int filesInstalled,
  Set<BlueSkinId> skinsUpdated,
});

class SkinAssetPackManager {
  SkinAssetPackManager._();

  static const int maxSingleAssetBytes = 20 * 1024 * 1024;
  static const int maxArchiveBytes = 128 * 1024 * 1024;
  static const int maxArchiveFiles = 256;

  static const String packStructureGuide = '''
BlueClash 原版真实资源包（.zip 或本地文件夹）结构说明：

方式 1：多皮肤整包 ZIP / 文件夹
  skins/
    paladin/       (或 仙剑1 / 仙剑奇侠传1)
      backdrop.png
      emblem.png
      orb_idle.png
      orb_running.png
      titlebar.png
    rct/           (或 过山车大亨2 / openrct2)
      backdrop.png
      emblem.png
      orb_idle.png
      orb_running.png
      titlebar.png
    minecraft/     (或 直接导入 Minecraft 原版 .jar / 材质包 .zip)
    cinnamoroll/   (或 玉桂狗)
    melody/        (或 美乐蒂)
    kuromi/        (或 库洛米)
    pompompurin/   (或 布丁狗)
    win11/ win10/ win7/ vista/ winxp/ win98/ win95/

方式 2：游戏原生资源直读（OpenRCT2 模式）
  - Minecraft：直接选择本地 .minecraft/versions/<版本>/<版本>.jar 或任意材质包 .zip
  - 过山车大亨 2：直接选择本地 RCT2 / OpenRCT2 安装目录（自动识别 Data/g1.dat 或导出图片）
  - Windows 系列：在 Windows 上点击「读取本机 Windows 壁纸」直接读取系统 Web/Wallpaper
''';

  static Future<Directory> _packsRoot({Directory? homeOverride}) async {
    final home = homeOverride ?? Directory(await appPath.homeDirPath);
    return Directory(p.join(home.path, 'skin_packs'));
  }

  static Future<void> loadFromDisk({Directory? homeOverride}) async {
    try {
      final root = await _packsRoot(homeOverride: homeOverride);
      if (!root.existsSync()) {
        BlueSkinController.instance.replaceSkinAssets(
          const <BlueSkinId, Map<SkinAssetSlot, String>>{},
        );
        return;
      }
      final loaded = <BlueSkinId, Map<SkinAssetSlot, String>>{};
      await for (final sub in root.list(followLinks: false)) {
        if (sub is! Directory) continue;
        final skinId = resolveSkinAlias(p.basename(sub.path));
        if (skinId == null) continue;
        final slots = <SkinAssetSlot, String>{};
        await for (final ent in sub.list(followLinks: false)) {
          if (ent is! File) continue;
          final slot = resolveSlotAlias(p.basename(ent.path));
          if (slot == null) continue;
          slots[slot] = ent.path;
        }
        if (slots.isNotEmpty) loaded[skinId] = slots;
      }
      BlueSkinController.instance.replaceSkinAssets(loaded);
    } catch (_) {}
  }

  static BlueSkinId? resolveSkinAlias(String raw) {
    final norm = raw.trim().toLowerCase().replaceAll(_aliasStripRx, '');
    if (norm.isEmpty) return null;
    for (final id in BlueSkinId.values) {
      if (id.name == norm) return id;
    }
    for (final skin in BlueSkins.all) {
      final nm = skin.name.trim().toLowerCase().replaceAll(_aliasStripRx, '');
      if (nm == norm) return skin.id;
    }
    return switch (norm) {
      'pal' ||
      'pal1' ||
      'sdlpal' ||
      '仙剑' ||
      '仙剑1' ||
      '仙剑奇侠传' ||
      '仙剑奇侠传1' => BlueSkinId.paladin,
      'rct1' ||
      'rct2' ||
      'openrct' ||
      'openrct2' ||
      '过山车' ||
      '过山车大亨' ||
      '过山车大亨2' => BlueSkinId.rct,
      'mc' || '我的世界' || '方块世界' => BlueSkinId.minecraft,
      '玉桂狗' || '大耳狗' || 'cinna' => BlueSkinId.cinnamoroll,
      '美乐蒂' || 'mymelody' => BlueSkinId.melody,
      '库洛米' => BlueSkinId.kuromi,
      '布丁狗' || 'purin' => BlueSkinId.pompompurin,
      '塞尔达' || '海拉鲁' || '海拉鲁圣殿' || 'botw' || 'totk' => BlueSkinId.zelda,
      '宝可梦' || '口袋妖怪' || '口袋冒险' || 'pikachu' => BlueSkinId.pokemon,
      '动森' || '动物森友会' || '无人岛物语' || 'acnh' => BlueSkinId.animalcrossing,
      'windows95' || 'w95' => BlueSkinId.win95,
      'windows98' || 'w98' => BlueSkinId.win98,
      'windowsxp' || 'xp' || 'wxp' => BlueSkinId.winxp,
      'windowsvista' => BlueSkinId.vista,
      'windows7' || 'w7' => BlueSkinId.win7,
      'windows8' || 'w8' => BlueSkinId.metro,
      'windows10' || 'w10' => BlueSkinId.win10,
      'windows11' || 'w11' => BlueSkinId.win11,
      'macos' || 'macosx' || 'mac' => BlueSkinId.aqua,
      '赛博朋克' => BlueSkinId.cyberpunk,
      '樱花' => BlueSkinId.sakura,
      _ => null,
    };
  }

  static SkinAssetSlot? resolveSlotAlias(String fileName) {
    final lower = p.basename(fileName).toLowerCase();
    final dot = lower.lastIndexOf('.');
    final stem = (dot > 0 ? lower.substring(0, dot) : lower).trim().replaceAll(
      _slotStemRx,
      '_',
    );
    if (stem.isEmpty) return null;
    for (final slot in SkinAssetSlot.values) {
      if (stem == slot.fileStem || stem.startsWith('${slot.fileStem}_')) {
        return slot;
      }
    }
    if (stem == 'bg' ||
        stem == 'background' ||
        stem == 'wallpaper' ||
        stem == 'wall' ||
        stem.startsWith('backdrop') ||
        stem.startsWith('bg_') ||
        stem.startsWith('background_') ||
        stem.startsWith('wallpaper_')) {
      return SkinAssetSlot.backdrop;
    }
    if (stem == 'logo' ||
        stem == 'icon' ||
        stem == 'badge' ||
        stem == 'sprite' ||
        stem == 'char' ||
        stem == 'character' ||
        stem == 'mascot' ||
        stem.startsWith('emblem')) {
      return SkinAssetSlot.emblem;
    }
    if (stem == 'orb_running' ||
        stem == 'orb_run' ||
        stem == 'orb_on' ||
        stem == 'orb_active' ||
        stem == 'power_running' ||
        stem == 'power_on' ||
        stem == 'btn_running') {
      return SkinAssetSlot.orbRunning;
    }
    if (stem == 'orb' ||
        stem == 'orb_idle' ||
        stem == 'orb_off' ||
        stem == 'power' ||
        stem == 'power_idle' ||
        stem == 'power_off' ||
        stem == 'button') {
      return SkinAssetSlot.orbIdle;
    }
    if (stem == 'title' ||
        stem == 'titlebar' ||
        stem == 'header' ||
        stem == 'topbar' ||
        stem == 'bar') {
      return SkinAssetSlot.titlebar;
    }
    if (stem == 'thumb' || stem == 'cover' || stem == 'preview') {
      return SkinAssetSlot.thumb;
    }
    return null;
  }

  static Future<({bool ok, String msg, String? path})> installSlotBytes(
    BlueSkinId skin,
    SkinAssetSlot slot,
    Uint8List bytes, {
    Directory? homeOverride,
  }) async {
    if (bytes.isEmpty) return (ok: false, msg: '图片内容为空', path: null);
    if (bytes.length > maxSingleAssetBytes) {
      return (ok: false, msg: '图片体积超过 20 MB 限制', path: null);
    }
    final ext = BlueClashBridge.detectImageExtension(bytes);
    if (ext == null) {
      return (
        ok: false,
        msg: '仅支持 PNG / JPG / WebP / GIF / BMP 图片',
        path: null,
      );
    }
    final root = await _packsRoot(homeOverride: homeOverride);
    final skinDir = Directory(p.join(root.path, skin.name));
    if (!skinDir.existsSync()) await skinDir.create(recursive: true);
    await _deleteSlotFiles(skinDir, slot);
    final dest = File(p.join(skinDir.path, '${slot.fileStem}.$ext'));
    final tmp = File('${dest.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(dest.path);
    try {
      await FileImage(dest).evict();
    } catch (_) {}
    BlueSkinController.instance.setSkinAsset(skin, slot, dest.path);
    return (
      ok: true,
      msg: '已替换「${BlueSkins.of(skin.name).name}」的${slot.label}',
      path: dest.path,
    );
  }

  static Future<void> _deleteSlotFiles(
    Directory skinDir,
    SkinAssetSlot slot,
  ) async {
    if (!skinDir.existsSync()) return;
    await for (final ent in skinDir.list(followLinks: false)) {
      if (ent is! File) continue;
      if (resolveSlotAlias(p.basename(ent.path)) != slot) continue;
      try {
        await FileImage(ent).evict();
      } catch (_) {}
      try {
        await ent.delete();
      } catch (_) {}
    }
  }

  static Future<void> clearSlot(
    BlueSkinId skin,
    SkinAssetSlot slot, {
    Directory? homeOverride,
  }) async {
    final root = await _packsRoot(homeOverride: homeOverride);
    final skinDir = Directory(p.join(root.path, skin.name));
    await _deleteSlotFiles(skinDir, slot);
    BlueSkinController.instance.setSkinAsset(skin, slot, null);
  }

  static Future<void> clearSkin(
    BlueSkinId skin, {
    Directory? homeOverride,
  }) async {
    final root = await _packsRoot(homeOverride: homeOverride);
    final skinDir = Directory(p.join(root.path, skin.name));
    if (skinDir.existsSync()) {
      await for (final ent in skinDir.list(followLinks: false)) {
        if (ent is File) {
          try {
            await FileImage(ent).evict();
          } catch (_) {}
        }
      }
      try {
        await skinDir.delete(recursive: true);
      } catch (_) {}
    }
    BlueSkinController.instance.clearSkinAssets(skin);
  }

  static Future<void> clearAll({Directory? homeOverride}) async {
    final root = await _packsRoot(homeOverride: homeOverride);
    if (root.existsSync()) {
      await for (final ent in root.list(recursive: true, followLinks: false)) {
        if (ent is File) {
          try {
            await FileImage(ent).evict();
          } catch (_) {}
        }
      }
      try {
        await root.delete(recursive: true);
      } catch (_) {}
    }
    BlueSkinController.instance.clearAllSkinAssets();
  }

  static Future<SkinAssetImportResult> importArchiveBytes(
    Uint8List bytes, {
    BlueSkinId? fallbackSkin,
    Directory? homeOverride,
  }) async {
    if (bytes.isEmpty) {
      return (
        ok: false,
        msg: '压缩包为空',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    if (bytes.length > maxArchiveBytes) {
      return (
        ok: false,
        msg: '资源包超过 128 MB 限制',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    final decoded = await Isolate.run(
      () => _decodeArchiveInIsolate(bytes, fallbackSkin),
    );
    if (!decoded.ok) {
      return (
        ok: false,
        msg: decoded.msg,
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }

    final updated = <BlueSkinId>{};
    var count = 0;
    for (final (skinId, slot, data) in decoded.items) {
      final res = await installSlotBytes(
        skinId,
        slot,
        data,
        homeOverride: homeOverride,
      );
      if (res.ok) {
        count++;
        updated.add(skinId);
      }
    }
    if (count == 0) {
      return (
        ok: false,
        msg: decoded.emptyMsg,
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    return (
      ok: true,
      msg: decoded.isMinecraft
          ? '已从 Minecraft 原版/材质包提取 $count 项真实贴图'
          : '已导入 ${updated.length} 套皮肤的 $count 项真实素材',
      filesInstalled: count,
      skinsUpdated: updated,
    );
  }

  static ({
    bool ok,
    String msg,
    String emptyMsg,
    bool isMinecraft,
    List<(BlueSkinId, SkinAssetSlot, Uint8List)> items,
  })
  _decodeArchiveInIsolate(Uint8List bytes, BlueSkinId? fallbackSkin) {
    late final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      return (
        ok: false,
        msg: '无法解压所选文件，请提供标准 .zip 或 Minecraft .jar 资源包',
        emptyMsg: '',
        isMinecraft: false,
        items: const <(BlueSkinId, SkinAssetSlot, Uint8List)>[],
      );
    }

    final fileMap = <String, ArchiveFile>{};
    for (final f in archive.files) {
      if (!f.isFile) continue;
      final norm = f.name
          .replaceAll('\\', '/')
          .replaceFirst(_leadingSlashRx, '');
      if (norm.contains('..') || norm.startsWith('__MACOSX/')) continue;
      fileMap[norm.toLowerCase()] = f;
    }

    if (_looksLikeMinecraftPack(fileMap.keys)) {
      final items = <(BlueSkinId, SkinAssetSlot, Uint8List)>[];
      Uint8List? pickFirst(List<String> suffixes) {
        for (final suffix in suffixes) {
          for (final entry in fileMap.entries) {
            if (entry.key == suffix || entry.key.endsWith('/$suffix')) {
              final b = _archiveFileBytes(entry.value);
              if (b != null && b.isNotEmpty) return b;
            }
          }
        }
        return null;
      }

      for (final entry in _minecraftMapping.entries) {
        final raw = pickFirst(entry.value);
        if (raw != null) items.add((BlueSkinId.minecraft, entry.key, raw));
      }
      if (items.isEmpty) {
        return (
          ok: false,
          msg: '未在 Minecraft 资源包中找到可用贴图',
          emptyMsg: '未在 Minecraft 资源包中找到可用贴图',
          isMinecraft: true,
          items: const <(BlueSkinId, SkinAssetSlot, Uint8List)>[],
        );
      }
      return (
        ok: true,
        msg: '',
        emptyMsg: '未在 Minecraft 资源包中找到可用贴图',
        isMinecraft: true,
        items: items,
      );
    }

    final items = <(BlueSkinId, SkinAssetSlot, Uint8List)>[];
    for (final entry in fileMap.entries) {
      if (items.length >= maxArchiveFiles) break;
      final norm = entry.key;
      final af = entry.value;
      if (p.basename(norm) == 'g1.dat') {
        final raw = _archiveFileBytes(af);
        if (raw != null) {
          final extracted = extractRct2G1Sprites(raw);
          for (final e in extracted.entries) {
            items.add((BlueSkinId.rct, e.key, e.value));
          }
        }
        continue;
      }
      final parts = norm.split('/').where((x) => x.isNotEmpty).toList();
      if (parts.isEmpty) continue;
      final slot = resolveSlotAlias(parts.last);
      if (slot == null) continue;
      BlueSkinId? targetSkin;
      for (var i = parts.length - 2; i >= 0; i--) {
        final hit = resolveSkinAlias(parts[i]);
        if (hit != null) {
          targetSkin = hit;
          break;
        }
      }
      targetSkin ??= fallbackSkin;
      if (targetSkin == null) continue;
      final data = _archiveFileBytes(af);
      if (data == null || data.length > maxSingleAssetBytes) continue;
      items.add((targetSkin, slot, data));
    }
    const emptyMsg =
        '压缩包中未识别到皮肤素材（支持 Minecraft .jar/材质包、RCT2 g1.dat 或 skins/<皮肤名>/<槽位>.png）';
    if (items.isEmpty) {
      return (
        ok: false,
        msg: emptyMsg,
        emptyMsg: emptyMsg,
        isMinecraft: false,
        items: const <(BlueSkinId, SkinAssetSlot, Uint8List)>[],
      );
    }
    return (
      ok: true,
      msg: '',
      emptyMsg: emptyMsg,
      isMinecraft: false,
      items: items,
    );
  }

  static bool _looksLikeMinecraftPack(Iterable<String> lowerPaths) {
    for (final path in lowerPaths) {
      if (path.contains('assets/minecraft/textures/')) return true;
    }
    return false;
  }

  static Uint8List? _archiveFileBytes(ArchiveFile file) {
    final content = file.content;
    return content.isEmpty ? null : content;
  }

  static const Map<SkinAssetSlot, List<String>> _minecraftMapping =
      <SkinAssetSlot, List<String>>{
        SkinAssetSlot.backdrop: <String>[
          'assets/minecraft/textures/gui/title/background/panorama_0.png',
          'assets/minecraft/textures/gui/title/background/panorama_1.png',
          'assets/minecraft/textures/block/grass_block_side.png',
          'assets/minecraft/textures/blocks/grass_side.png',
          'assets/minecraft/textures/block/dirt.png',
          'assets/minecraft/textures/blocks/dirt.png',
        ],
        SkinAssetSlot.emblem: <String>[
          'assets/minecraft/textures/block/grass_block_side.png',
          'assets/minecraft/textures/blocks/grass_side.png',
          'assets/minecraft/textures/item/diamond_sword.png',
          'assets/minecraft/textures/items/diamond_sword.png',
          'assets/minecraft/textures/item/diamond.png',
        ],
        SkinAssetSlot.orbIdle: <String>[
          'assets/minecraft/textures/block/grass_block_top.png',
          'assets/minecraft/textures/block/grass_block_side.png',
          'assets/minecraft/textures/blocks/grass_top.png',
          'assets/minecraft/textures/block/oak_log.png',
        ],
        SkinAssetSlot.orbRunning: <String>[
          'assets/minecraft/textures/block/diamond_block.png',
          'assets/minecraft/textures/blocks/diamond_block.png',
          'assets/minecraft/textures/block/redstone_block.png',
          'assets/minecraft/textures/block/emerald_block.png',
        ],
        SkinAssetSlot.titlebar: <String>[
          'assets/minecraft/textures/block/oak_planks.png',
          'assets/minecraft/textures/blocks/planks_oak.png',
          'assets/minecraft/textures/block/stone_bricks.png',
          'assets/minecraft/textures/block/dirt.png',
        ],
      };

  static Future<SkinAssetImportResult> _installMinecraftFromPicker(
    Future<Uint8List?> Function(List<String> suffixes) pickFirst, {
    Directory? homeOverride,
  }) async {
    var count = 0;
    for (final entry in _minecraftMapping.entries) {
      final raw = await pickFirst(entry.value);
      if (raw == null) continue;
      final res = await installSlotBytes(
        BlueSkinId.minecraft,
        entry.key,
        raw,
        homeOverride: homeOverride,
      );
      if (res.ok) count++;
    }
    if (count == 0) {
      return (
        ok: false,
        msg: '未在 Minecraft 资源包中找到可用贴图',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    return (
      ok: true,
      msg: '已从 Minecraft 原版/材质包提取 $count 项真实贴图',
      filesInstalled: count,
      skinsUpdated: const <BlueSkinId>{BlueSkinId.minecraft},
    );
  }

  static Future<SkinAssetImportResult> importLocalDirectory(
    Directory dir, {
    BlueSkinId? fallbackSkin,
    Directory? homeOverride,
  }) async {
    if (!dir.existsSync()) {
      return (
        ok: false,
        msg: '目录不存在',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }

    final mcTexturesDir = Directory(
      p.join(dir.path, 'assets', 'minecraft', 'textures'),
    );
    if (mcTexturesDir.existsSync()) {
      Future<Uint8List?> pickLocal(List<String> suffixes) async {
        for (final rel in suffixes) {
          final f = File(p.joinAll(<String>[dir.path, ...rel.split('/')]));
          if (f.existsSync()) {
            try {
              return await f.readAsBytes();
            } catch (_) {}
          }
        }
        return null;
      }

      return _installMinecraftFromPicker(pickLocal, homeOverride: homeOverride);
    }

    final updated = <BlueSkinId>{};
    var count = 0;

    for (final g1Candidate in <File>[
      File(p.join(dir.path, 'g1.dat')),
      File(p.join(dir.path, 'Data', 'g1.dat')),
      File(p.join(dir.path, 'data', 'g1.dat')),
    ]) {
      if (g1Candidate.existsSync()) {
        try {
          final raw = await g1Candidate.readAsBytes();
          final got = await _installRct2G1Bytes(
            raw,
            homeOverride: homeOverride,
          );
          if (got > 0) {
            count += got;
            updated.add(BlueSkinId.rct);
          }
        } catch (_) {}
        break;
      }
    }

    Future<void> walk(Directory cur, int depth, BlueSkinId? inherited) async {
      if (depth > 3 || count >= maxArchiveFiles) return;
      final dirSkin = resolveSkinAlias(p.basename(cur.path)) ?? inherited;
      await for (final ent in cur.list(followLinks: false)) {
        if (count >= maxArchiveFiles) break;
        if (ent is Directory) {
          await walk(ent, depth + 1, dirSkin);
          continue;
        }
        if (ent is! File) continue;
        final slot = resolveSlotAlias(p.basename(ent.path));
        if (slot == null) continue;
        final target = dirSkin ?? fallbackSkin;
        if (target == null) continue;
        try {
          final len = await ent.length();
          if (len <= 0 || len > maxSingleAssetBytes) continue;
          final data = await ent.readAsBytes();
          final res = await installSlotBytes(
            target,
            slot,
            data,
            homeOverride: homeOverride,
          );
          if (res.ok) {
            count++;
            updated.add(target);
          }
        } catch (_) {}
      }
    }

    await walk(dir, 0, null);

    if (count == 0) {
      return (
        ok: false,
        msg:
            '目录中未识别到皮肤素材（支持 RCT2 g1.dat、Minecraft 材质目录或按槽位命名的 PNG/JPG/WebP/GIF）',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    return (
      ok: true,
      msg: '已从本地目录挂载 ${updated.length} 套皮肤的 $count 项真实素材',
      filesInstalled: count,
      skinsUpdated: updated,
    );
  }

  static Future<SkinAssetImportResult> importLocalWindowsWallpapers({
    Directory? webRootOverride,
    Directory? homeOverride,
  }) async {
    final winDir =
        webRootOverride ??
        Directory(
          p.join(
            Platform.environment['SystemRoot'] ?? r'C:\Windows',
            'Web',
            'Wallpaper',
          ),
        );
    if (!winDir.existsSync()) {
      return (
        ok: false,
        msg: '未找到 Windows 官方壁纸目录（${winDir.path}）',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
    final images = <File>[];
    await for (final ent in winDir.list(recursive: true, followLinks: false)) {
      if (ent is! File) continue;
      final lower = ent.path.toLowerCase();
      if (lower.endsWith('.jpg') ||
          lower.endsWith('.jpeg') ||
          lower.endsWith('.png') ||
          lower.endsWith('.webp')) {
        images.add(ent);
      }
    }
    images.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
    if (images.isEmpty) {
      return (
        ok: false,
        msg: 'Windows 壁纸目录中未找到可用图片',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }

    File? pickByHints(List<String> hints, Set<String> used) {
      for (final hint in hints) {
        for (final f in images) {
          if (used.contains(f.path)) continue;
          if (f.path.toLowerCase().contains(hint)) {
            used.add(f.path);
            return f;
          }
        }
      }
      for (final f in images) {
        if (!used.contains(f.path)) {
          used.add(f.path);
          return f;
        }
      }
      return images.first;
    }

    final targets = <(BlueSkinId, List<String>)>[
      (BlueSkinId.win11, const <String>['img0', 'windows\\', 'windows/']),
      (BlueSkinId.win10, const <String>['img19', 'themea', 'themec']),
      (BlueSkinId.win7, const <String>['themeb', 'theme1', 'nature']),
      (BlueSkinId.vista, const <String>['themed', 'theme2', 'glow']),
      (BlueSkinId.winxp, const <String>['bliss', 'landscape', 'flower']),
    ];

    final used = <String>{};
    final updated = <BlueSkinId>{};
    var count = 0;
    for (final (skinId, hints) in targets) {
      final file = pickByHints(hints, used);
      if (file == null) continue;
      try {
        final bytes = await file.readAsBytes();
        final res = await installSlotBytes(
          skinId,
          SkinAssetSlot.backdrop,
          bytes,
          homeOverride: homeOverride,
        );
        if (res.ok) {
          count++;
          updated.add(skinId);
        }
      } catch (_) {}
    }

    return (
      ok: count > 0,
      msg: count > 0
          ? '已从本机 Windows 壁纸目录挂载 $count 套 Windows 皮肤真实背景'
          : '未能读取本机 Windows 壁纸',
      filesInstalled: count,
      skinsUpdated: updated,
    );
  }

  static Map<SkinAssetSlot, Uint8List> extractRct2G1Sprites(Uint8List g1) {
    if (g1.length < 8) return const <SkinAssetSlot, Uint8List>{};
    final bd = ByteData.sublistView(g1);
    final numEntries = bd.getUint32(0, Endian.little);
    if (numEntries == 0 || numEntries > 100000) {
      return const <SkinAssetSlot, Uint8List>{};
    }
    final tableBytes = 8 + numEntries * 16;
    if (g1.length <= tableBytes) return const <SkinAssetSlot, Uint8List>{};

    final palette = Uint8List(256 * 3);
    var hasPalette = false;
    final candidates =
        <({int index, int offset, int width, int height, int flags})>[];

    for (var i = 0; i < numEntries; i++) {
      final base = 8 + i * 16;
      final offset = bd.getUint32(base, Endian.little);
      final width = bd.getInt16(base + 4, Endian.little);
      final height = bd.getInt16(base + 6, Endian.little);
      final xOff = bd.getInt16(base + 8, Endian.little);
      final flags = bd.getUint16(base + 12, Endian.little);
      final absOff = tableBytes + offset;
      if (absOff < tableBytes || absOff >= g1.length) continue;

      if ((flags & 0x08) != 0 && width > 0 && width <= 256) {
        final startIdx = xOff.clamp(0, 255);
        final count = (width).clamp(0, 256 - startIdx);
        if (absOff + count * 3 <= g1.length) {
          for (var c = 0; c < count; c++) {
            final src = absOff + c * 3;
            final dst = (startIdx + c) * 3;
            palette[dst] = g1[src + 2];
            palette[dst + 1] = g1[src + 1];
            palette[dst + 2] = g1[src];
          }
          hasPalette = true;
        }
      } else if (((flags & 0x01) != 0 || (flags & 0x04) != 0) &&
          width >= 16 &&
          width <= 512 &&
          height >= 16 &&
          height <= 512) {
        candidates.add((
          index: i,
          offset: absOff,
          width: width,
          height: height,
          flags: flags,
        ));
      }
    }

    if (!hasPalette || candidates.isEmpty) {
      return const <SkinAssetSlot, Uint8List>{};
    }

    Uint8List? decodeEntry(
      ({int index, int offset, int width, int height, int flags}) e,
    ) {
      final rgba = Uint8List(e.width * e.height * 4);
      if ((e.flags & 0x04) != 0) {
        final rowTableEnd = e.offset + e.height * 2;
        if (rowTableEnd > g1.length) return null;
        for (var y = 0; y < e.height; y++) {
          final rel = bd.getUint16(e.offset + y * 2, Endian.little);
          var pos = e.offset + rel;
          var guard = 0;
          while (pos + 2 <= g1.length && guard++ < 512) {
            final header = g1[pos++];
            final xStart = g1[pos++];
            final len = header & 0x7F;
            final isLast = (header & 0x80) != 0;
            if (pos + len > g1.length) break;
            for (var k = 0; k < len; k++) {
              final px = xStart + k;
              final palIdx = g1[pos + k];
              if (px < e.width && palIdx != 0) {
                final out = (y * e.width + px) * 4;
                rgba[out] = palette[palIdx * 3];
                rgba[out + 1] = palette[palIdx * 3 + 1];
                rgba[out + 2] = palette[palIdx * 3 + 2];
                rgba[out + 3] = 255;
              }
            }
            pos += len;
            if (isLast) break;
          }
        }
      } else {
        final needed = e.width * e.height;
        if (e.offset + needed > g1.length) return null;
        for (var i = 0; i < needed; i++) {
          final palIdx = g1[e.offset + i];
          if (palIdx == 0) continue;
          final out = i * 4;
          rgba[out] = palette[palIdx * 3];
          rgba[out + 1] = palette[palIdx * 3 + 1];
          rgba[out + 2] = palette[palIdx * 3 + 2];
          rgba[out + 3] = 255;
        }
      }
      var opaque = 0;
      for (var i = 3; i < rgba.length; i += 4) {
        if (rgba[i] > 0) opaque++;
      }
      if (opaque < (e.width * e.height * 0.12)) return null;
      return _encodeRgbaPng(e.width, e.height, rgba);
    }

    final out = <SkinAssetSlot, Uint8List>{};
    final bySize = candidates.toList()
      ..sort((a, b) => (b.width * b.height).compareTo(a.width * a.height));
    for (final c in bySize) {
      if (out.containsKey(SkinAssetSlot.emblem)) break;
      final png = decodeEntry(c);
      if (png != null) out[SkinAssetSlot.emblem] = png;
    }
    final squareLike = candidates
        .where(
          (c) =>
              c.width >= 24 &&
              c.height >= 24 &&
              (c.width - c.height).abs() <= 16,
        )
        .toList();
    for (final c in squareLike) {
      if (!out.containsKey(SkinAssetSlot.orbIdle)) {
        final png = decodeEntry(c);
        if (png != null) {
          out[SkinAssetSlot.orbIdle] = png;
          continue;
        }
      }
      if (!out.containsKey(SkinAssetSlot.orbRunning)) {
        final png = decodeEntry(c);
        if (png != null) {
          out[SkinAssetSlot.orbRunning] = png;
          break;
        }
      }
    }
    return out;
  }

  static Future<int> _installRct2G1Bytes(
    Uint8List g1Bytes, {
    Directory? homeOverride,
  }) async {
    final extracted = await Isolate.run(() => extractRct2G1Sprites(g1Bytes));
    var count = 0;
    for (final entry in extracted.entries) {
      final res = await installSlotBytes(
        BlueSkinId.rct,
        entry.key,
        entry.value,
        homeOverride: homeOverride,
      );
      if (res.ok) count++;
    }
    return count;
  }

  static Uint8List _encodeRgbaPng(int width, int height, Uint8List rgba) {
    final raw = BytesBuilder(copy: false);
    final stride = width * 4;
    for (var y = 0; y < height; y++) {
      raw.addByte(0);
      raw.add(Uint8List.sublistView(rgba, y * stride, (y + 1) * stride));
    }
    final compressed = Uint8List.fromList(zlib.encode(raw.takeBytes()));
    final out = BytesBuilder(copy: false)
      ..add(const <int>[137, 80, 78, 71, 13, 10, 26, 10]);

    void writeChunk(String type, Uint8List data) {
      final len = ByteData(4)..setUint32(0, data.length, Endian.big);
      final typeBytes = Uint8List.fromList(ascii.encode(type));
      out
        ..add(len.buffer.asUint8List())
        ..add(typeBytes)
        ..add(data);
      final crcVal = _crc32(typeBytes, data);
      final crc = ByteData(4)..setUint32(0, crcVal, Endian.big);
      out.add(crc.buffer.asUint8List());
    }

    final ihdr = ByteData(13)
      ..setUint32(0, width, Endian.big)
      ..setUint32(4, height, Endian.big)
      ..setUint8(8, 8)
      ..setUint8(9, 6)
      ..setUint8(10, 0)
      ..setUint8(11, 0)
      ..setUint8(12, 0);
    writeChunk('IHDR', ihdr.buffer.asUint8List());
    writeChunk('IDAT', compressed);
    writeChunk('IEND', Uint8List(0));
    return out.takeBytes();
  }

  static int _crc32(Uint8List a, Uint8List b) {
    var crc = 0xFFFFFFFF;
    void feed(Uint8List buf) {
      for (var i = 0; i < buf.length; i++) {
        crc ^= buf[i];
        for (var k = 0; k < 8; k++) {
          crc = (crc & 1) != 0 ? ((crc >>> 1) ^ 0xEDB88320) : (crc >>> 1);
        }
      }
    }

    feed(a);
    feed(b);
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  static Future<({bool ok, String msg})> pickAndInstallSlot(
    BlueSkinId skin,
    SkinAssetSlot slot,
  ) async {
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
      final res = await installSlotBytes(skin, slot, bytes);
      return (ok: res.ok, msg: res.msg);
    } catch (e) {
      return (ok: false, msg: '导入图片失败：$e');
    }
  }

  static Future<SkinAssetImportResult> pickAndImportArchive({
    BlueSkinId? fallbackSkin,
  }) async {
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['zip', 'jar'],
      );
      if (picked == null) {
        return (
          ok: false,
          msg: '',
          filesInstalled: 0,
          skinsUpdated: const <BlueSkinId>{},
        );
      }
      final bytes = await picked.readAsBytes();
      return await importArchiveBytes(bytes, fallbackSkin: fallbackSkin);
    } catch (e) {
      return (
        ok: false,
        msg: '导入资源包失败：$e',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
  }

  static Future<SkinAssetImportResult> pickAndImportDirectory({
    BlueSkinId? fallbackSkin,
  }) async {
    try {
      final dirPath = await FilePicker.getDirectoryPath(
        dialogTitle: '选择游戏或主题真实资源目录（支持 RCT2/OpenRCT2、Minecraft、仙剑1 等）',
      );
      if (dirPath == null || dirPath.trim().isEmpty) {
        return (
          ok: false,
          msg: '',
          filesInstalled: 0,
          skinsUpdated: const <BlueSkinId>{},
        );
      }
      return await importLocalDirectory(
        Directory(dirPath),
        fallbackSkin: fallbackSkin,
      );
    } catch (e) {
      return (
        ok: false,
        msg: '导入目录失败：$e',
        filesInstalled: 0,
        skinsUpdated: const <BlueSkinId>{},
      );
    }
  }
}
