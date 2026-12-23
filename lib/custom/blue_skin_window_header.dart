import 'dart:io';

import 'package:blue_clash/common/common.dart';
import 'package:blue_clash/ui/icons/icons.dart';
import 'package:blue_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

import 'blue_skin.dart';
import 'blue_skin_paint.dart';

class SkinWindowHeaderBar extends StatelessWidget {
  const SkinWindowHeaderBar({
    super.key,
    required this.skin,
    required this.title,
    required this.height,
    required this.onDragStart,
    this.onDoubleTap,
    this.isMacOS = false,
    this.isPinned = false,
    this.isMaximized = false,
    this.isFullScreen = false,
    this.onPin,
    this.onMinimize,
    this.onMaximize,
    this.onClose,
  });

  final BlueSkin skin;
  final String title;
  final double height;
  final VoidCallback onDragStart;
  final VoidCallback? onDoubleTap;
  final bool isMacOS;
  final bool isPinned;
  final bool isMaximized;
  final bool isFullScreen;
  final VoidCallback? onPin;
  final VoidCallback? onMinimize;
  final VoidCallback? onMaximize;
  final VoidCallback? onClose;

  bool get _centeredTitle => switch (skin.id) {
    BlueSkinId.dos || BlueSkinId.platinum || BlueSkinId.aqua => true,
    _ => false,
  };

  double get _actionsReserve => switch (skin.id) {
    BlueSkinId.win95 || BlueSkinId.win98 => 96,
    BlueSkinId.dos => 112,
    BlueSkinId.winxp => 104,
    BlueSkinId.vista || BlueSkinId.win7 => 142,
    BlueSkinId.platinum => 96,
    BlueSkinId.aqua => 92,
    _ => height + captionButtonWidth * 3 + 8,
  };

  Widget _appIcon() => Image.asset(
    'assets/images/icon.png',
    width: 16,
    height: 16,
    cacheWidth: 48,
    cacheHeight: 48,
    fit: BoxFit.cover,
    errorBuilder: (ctx, err, stk) => const SizedBox.square(dimension: 16),
  );

  TextStyle _titleStyle(
    BuildContext context, {
    required Color color,
    bool bold = true,
    List<Shadow>? shadows,
  }) => AppTextStyle.caption1
      .of(context, emphasized: bold)
      .copyWith(
        color: color,
        fontFamily: skin.fontFamily,
        fontFamilyFallback: skin.fontFallback,
        shadows: shadows,
      );

  Widget _buildBackground(BuildContext context, bool dk, SkinSurfaces sf) {
    final ctrl = BlueSkinController.instance;
    final tbPath = ctrl.assetPathFor(skin.id, SkinAssetSlot.titlebar);
    if (tbPath != null) {
      final pixelArt = BlueSkinController.isPixelArtSkin(skin.id);
      return Stack(
        fit: StackFit.expand,
        children: <Widget>[
          Image.file(
            File(tbPath),
            key: ValueKey<String>('$tbPath#${ctrl.assetRevFor(skin.id)}'),
            fit: BoxFit.cover,
            cacheWidth: 1024,
            gaplessPlayback: true,
            filterQuality: pixelArt ? FilterQuality.none : FilterQuality.low,
            errorBuilder: (_, _, _) => ColoredBox(color: sf.card),
          ),
          ColoredBox(
            color: (dk ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
                .withValues(alpha: dk ? 0.24 : 0.14),
          ),
        ],
      );
    }
    return switch (skin.id) {
      BlueSkinId.win95 => const DecoratedBox(
        decoration: ShapeDecoration(
          color: Color(0xFFC0C0C0),
          shape: SkinBorder(edge: SkinEdge.bevel),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(3, 3, 3, 2),
          child: ColoredBox(color: Color(0xFF000080)),
        ),
      ),
      BlueSkinId.win98 => const DecoratedBox(
        decoration: ShapeDecoration(
          color: Color(0xFFC0C0C0),
          shape: SkinBorder(edge: SkinEdge.bevel),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(3, 3, 3, 2),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[Color(0xFF000080), Color(0xFF1084D0)],
              ),
            ),
          ),
        ),
      ),
      BlueSkinId.dos => CustomPaint(
        painter: _DosHeaderPainter(isMacOS: isMacOS),
        child: const SizedBox.expand(),
      ),
      BlueSkinId.winxp => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[
              Color(0xFF5A9EFF),
              Color(0xFF0058EE),
              Color(0xFF0050DC),
              Color(0xFF0058EE),
            ],
            stops: <double>[0, 0.18, 0.82, 1],
          ),
          border: Border(
            top: BorderSide(color: Color(0xFF7CB4FF)),
            left: BorderSide(color: Color(0xFF0831D9)),
            right: BorderSide(color: Color(0xFF0831D9)),
            bottom: BorderSide(color: Color(0xFF003C9E)),
          ),
        ),
      ),
      BlueSkinId.vista => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFF243C4B),
              Color(0xFF0F1E28),
              Color(0xFF1A2F3D),
              Color(0xFF0A141B),
            ],
            stops: <double>[0, 0.46, 0.54, 1],
          ),
          border: Border(bottom: BorderSide(color: Color(0x667AD7E8))),
        ),
      ),
      BlueSkinId.win7 => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              Color(0xFFD4E6F8),
              Color(0xFFA2C2E4),
              Color(0xFFC6DCF2),
              Color(0xFF9ABBE0),
            ],
            stops: <double>[0, 0.45, 0.52, 1],
          ),
          border: Border(bottom: BorderSide(color: Color(0x80607890))),
        ),
      ),
      BlueSkinId.win10 => ColoredBox(color: skin.primaryFor(dk)),
      BlueSkinId.platinum => CustomPaint(
        painter: _PlatinumHeaderPainter(isMacOS: isMacOS),
        child: const SizedBox.expand(),
      ),
      BlueSkinId.aqua => const CustomPaint(
        painter: _AquaHeaderPainter(),
        child: SizedBox.expand(),
      ),
      BlueSkinId.cyberpunk => DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xFF090D1A),
          border: Border(
            bottom: BorderSide(color: skin.primary.withValues(alpha: 0.72)),
          ),
        ),
      ),
      BlueSkinId.vaporwave => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF1C0C33), Color(0xFF331254)],
          ),
          border: Border(bottom: BorderSide(color: Color(0xB3FF2A85))),
        ),
      ),
      BlueSkinId.terminal => const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF050E07),
          border: Border(bottom: BorderSide(color: Color(0x992BFF6A))),
        ),
      ),
      BlueSkinId.gameboy => const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF8BAC0F),
          border: Border(
            bottom: BorderSide(color: Color(0xFF0F380F), width: 2),
          ),
        ),
      ),
      BlueSkinId.eink => DecoratedBox(
        decoration: BoxDecoration(
          color: sf.card,
          border: const Border(
            bottom: BorderSide(color: Color(0xFF111111), width: 1.5),
          ),
        ),
      ),
      BlueSkinId.steampunk => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: <Color>[Color(0xFF28190E), Color(0xFF170F08)],
          ),
          border: Border(bottom: BorderSide(color: Color(0xB3C88A36))),
        ),
      ),
      BlueSkinId.blueprint => const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF0A2E5C),
          border: Border(bottom: BorderSide(color: Color(0x66FFFFFF))),
        ),
      ),
      BlueSkinId.cinnamoroll => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: dk
                ? const <Color>[Color(0xFF1A2D42), Color(0xFF213A54)]
                : const <Color>[Color(0xFFD9F0FF), Color(0xFFF3FAFF)],
          ),
          border: Border(
            bottom: BorderSide(
              color: dk ? const Color(0x668BD3FF) : const Color(0x885DB7F0),
            ),
          ),
        ),
      ),
      BlueSkinId.melody => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: dk
                ? const <Color>[Color(0xFF331B28), Color(0xFF26141E)]
                : const <Color>[Color(0xFFFFD6E5), Color(0xFFFFEEF4)],
          ),
          border: Border(
            bottom: BorderSide(
              color: dk ? const Color(0x66FF8DB0) : const Color(0x88E85D8A),
            ),
          ),
        ),
      ),
      BlueSkinId.kuromi => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF191026), Color(0xFF2B1B40)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xCCFF5CA8), width: 1.5),
          ),
        ),
      ),
      BlueSkinId.pompompurin => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF8C4E27), Color(0xFF733E1E)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xFFF5B82E), width: 2),
          ),
        ),
      ),
      BlueSkinId.paladin => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF142A2E), Color(0xFF1E4443)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xCCD4AC62), width: 1.5),
          ),
        ),
      ),
      BlueSkinId.rct => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF2F7D32), Color(0xFF439447)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xFFD93829), width: 2),
          ),
        ),
      ),
      BlueSkinId.minecraft => const DecoratedBox(
        decoration: BoxDecoration(
          color: Color(0xFF4F8930),
          border: Border(
            bottom: BorderSide(color: Color(0xFF77543A), width: 3),
          ),
        ),
      ),
      BlueSkinId.zelda => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFF111821), Color(0xFF1A2533)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xCC38C9FF), width: 1.5),
          ),
        ),
      ),
      BlueSkinId.pokemon => const DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[Color(0xFFE03434), Color(0xFFC42323)],
          ),
          border: Border(
            bottom: BorderSide(color: Color(0xFF1E2430), width: 2),
          ),
        ),
      ),
      BlueSkinId.animalcrossing => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: dk
                ? const <Color>[Color(0xFF1E332B), Color(0xFF254036)]
                : const <Color>[Color(0xFFE5F6EB), Color(0xFFF9F2DE)],
          ),
          border: Border(
            bottom: BorderSide(
              color: dk ? const Color(0x665AD4A1) : const Color(0x882EA374),
            ),
          ),
        ),
      ),
      _ => DecoratedBox(
        decoration: BoxDecoration(
          color: Color.alphaBlend(sf.card, sf.page),
          border: Border(bottom: BorderSide(color: sf.line)),
        ),
      ),
    };
  }

  Widget _buildTitle(BuildContext context, bool dk, SkinSurfaces sf) {
    final (fg, bold, shadows) = switch (skin.id) {
      BlueSkinId.win95 ||
      BlueSkinId.win98 => (const Color(0xFFFFFFFF), true, null),
      BlueSkinId.dos => (const Color(0xFF000000), true, null),
      BlueSkinId.winxp => (
        const Color(0xFFFFFFFF),
        true,
        const <Shadow>[
          Shadow(color: Color(0x99000000), offset: Offset(1, 1), blurRadius: 1),
        ],
      ),
      BlueSkinId.vista => (
        const Color(0xFFEBF6FF),
        false,
        const <Shadow>[Shadow(color: Color(0x9928B8A0), blurRadius: 8)],
      ),
      BlueSkinId.win7 => (
        const Color(0xFF0B1A2A),
        false,
        const <Shadow>[Shadow(color: Color(0xE6FFFFFF), blurRadius: 8)],
      ),
      BlueSkinId.win10 => (const Color(0xFFFFFFFF), false, null),
      BlueSkinId.platinum => (const Color(0xFF111111), true, null),
      BlueSkinId.aqua => (const Color(0xFF1E2430), true, null),
      BlueSkinId.pompompurin => (const Color(0xFFFFF6D6), true, null),
      BlueSkinId.paladin => (const Color(0xFFF3E9D2), true, null),
      BlueSkinId.rct ||
      BlueSkinId.minecraft ||
      BlueSkinId.pokemon => (const Color(0xFFFFFFFF), true, null),
      _ => (sf.fg, skin.square, null),
    };

    if (skin.id == BlueSkinId.dos) {
      return Center(
        child: ColoredBox(
          color: const Color(0xFF00AAAA),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _titleStyle(context, color: fg),
            ),
          ),
        ),
      );
    }

    if (skin.id == BlueSkinId.platinum) {
      return Center(
        child: ColoredBox(
          color: const Color(0xFFDDDDDD),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _titleStyle(context, color: fg),
            ),
          ),
        ),
      );
    }

    if (skin.id == BlueSkinId.aqua) {
      return Center(
        child: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: _titleStyle(context, color: fg),
        ),
      );
    }

    final displayTitle = skin.id == BlueSkinId.terminal ? '>_ $title' : title;
    return Row(
      spacing: 6,
      children: <Widget>[
        if (hasSkinEmblemOrAsset(skin.id))
          SkinEmblem(id: skin.id, dark: dk, size: 17)
        else if (skin.id != BlueSkinId.terminal &&
            skin.id != BlueSkinId.gameboy)
          _appIcon(),
        Expanded(
          child: Text(
            displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: _titleStyle(
              context,
              color: fg,
              bold: bold,
              shadows: shadows,
            ),
          ),
        ),
      ],
    );
  }

  ButtonStyle _retroBoxStyle({
    required Size size,
    required Color fg,
    required ButtonLayerBuilder bg,
  }) => ButtonStyle(
    tapTargetSize: TapTargetSize.shrinkWrap,
    visualDensity: VisualDensity.standard,
    minimumSize: size,
    maximumSize: size,
    padding: EdgeInsets.zero,
    shape: AppShape.none,
    foregroundColor: WidgetStatePropertyAll(fg),
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    backgroundBuilder: bg,
    pressLook: PressLook.none,
    iconSize: pinIconSize - 3,
  );

  Widget _buildActions(BuildContext context, bool dk, SkinSurfaces sf) {
    final l10n = context.appLocalizations;
    final (maxGlyph, maxTip) = switch ((isFullScreen, isMaximized)) {
      (true, _) => (CaptionGlyph.restore, l10n.exitFullScreen),
      (_, true) => (CaptionGlyph.restore, l10n.unmaximize),
      _ => (CaptionGlyph.maximize, l10n.maximize),
    };
    final pinTip = isPinned ? l10n.unpinWindow : l10n.pinWindow;
    final pinGlyph = AnimatedGlyph(glyph: AppGlyphs.pin, filled: isPinned);

    switch (skin.id) {
      case BlueSkinId.win95 || BlueSkinId.win98:
        ButtonStyle bevel({bool active = false}) => _retroBoxStyle(
          size: const Size(20, 18),
          fg: const Color(0xFF000000),
          bg: (ctx, states, child) => DecoratedBox(
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.hovered)
                  ? const Color(0xFFD4D4D4)
                  : const Color(0xFFC0C0C0),
              shape: SkinBorder(
                edge: SkinEdge.bevel,
                role: SkinRole.button,
                pressed: states.contains(WidgetState.pressed) || active,
              ),
            ),
            child: child,
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: bevel(active: isPinned),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: l10n.minimize,
                  style: bevel(),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: bevel(),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: l10n.close,
                  style: bevel(),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      case BlueSkinId.dos:
        ButtonStyle dosBtn({bool close = false, bool active = false}) =>
            ButtonStyle(
              tapTargetSize: TapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.standard,
              minimumSize: const Size(24, 20),
              maximumSize: const Size(24, 20),
              padding: EdgeInsets.zero,
              shape: AppShape.none,
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                final hot =
                    states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed);
                if (close && hot) return const Color(0xFFFFFF55);
                return const Color(0xFF000000);
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              backgroundBuilder: (ctx, states, child) {
                final hot =
                    states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed);
                final fill = close && hot
                    ? const Color(0xFFAA0000)
                    : (active || hot
                          ? const Color(0xFF55FFFF)
                          : const Color(0xFF00AAAA));
                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: fill,
                    border: Border.all(color: const Color(0xFF000000)),
                  ),
                  child: child,
                );
              },
              pressLook: PressLook.none,
              iconSize: pinIconSize - 3,
            );
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: dosBtn(active: isPinned),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                IconButton(
                  tooltip: l10n.minimize,
                  style: dosBtn(),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: dosBtn(),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                IconButton(
                  tooltip: l10n.close,
                  style: dosBtn(close: true),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      case BlueSkinId.winxp:
        ButtonStyle lunaBtn({bool close = false, bool active = false}) =>
            _retroBoxStyle(
              size: const Size(22, 22),
              fg: const Color(0xFFFFFFFF),
              bg: (ctx, states, child) {
                final hov = states.contains(WidgetState.hovered);
                final prs = states.contains(WidgetState.pressed) || active;
                final cols = close
                    ? (prs
                          ? const <Color>[Color(0xFFB92612), Color(0xFF8F1808)]
                          : (hov
                                ? const <Color>[
                                    Color(0xFFFF9682),
                                    Color(0xFFEB4B31),
                                    Color(0xFFC82812),
                                  ]
                                : const <Color>[
                                    Color(0xFFF17865),
                                    Color(0xFFE0442B),
                                    Color(0xFFB92612),
                                  ]))
                    : (prs
                          ? const <Color>[Color(0xFF0E45B5), Color(0xFF082E82)]
                          : (hov
                                ? const <Color>[
                                    Color(0xFF74AEFF),
                                    Color(0xFF2872F0),
                                    Color(0xFF1450C8),
                                  ]
                                : const <Color>[
                                    Color(0xFF4F93FC),
                                    Color(0xFF1B63E2),
                                    Color(0xFF1048B8),
                                  ]));
                return DecoratedBox(
                  decoration: ShapeDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: cols,
                    ),
                    shape: const RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(Radius.circular(4)),
                      side: BorderSide(color: Color(0xD9FFFFFF)),
                    ),
                  ),
                  child: child,
                );
              },
            );
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: lunaBtn(active: isPinned),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                IconButton(
                  tooltip: l10n.minimize,
                  style: lunaBtn(),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: lunaBtn(),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                IconButton(
                  tooltip: l10n.close,
                  style: lunaBtn(close: true),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      case BlueSkinId.vista || BlueSkinId.win7:
        final darkBar = skin.id == BlueSkinId.vista;
        final idleFg = darkBar
            ? const Color(0xFFEBF6FF)
            : const Color(0xFF16283B);
        final lineCol = darkBar
            ? const Color(0x667AD7E8)
            : const Color(0x80546E8A);
        ButtonStyle aeroBtn({
          required double width,
          bool close = false,
          bool active = false,
          BorderRadius radius = BorderRadius.zero,
        }) => ButtonStyle(
          tapTargetSize: TapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.standard,
          minimumSize: Size(width, 21),
          maximumSize: Size(width, 21),
          padding: EdgeInsets.zero,
          shape: AppShape.none,
          foregroundColor: WidgetStatePropertyAll(
            close ? const Color(0xFFFFFFFF) : idleFg,
          ),
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          backgroundBuilder: (ctx, states, child) {
            final hov = states.contains(WidgetState.hovered);
            final prs = states.contains(WidgetState.pressed) || active;
            final grad = close
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: prs
                        ? const <Color>[Color(0xFFA81E14), Color(0xFF780E07)]
                        : (hov
                              ? const <Color>[
                                  Color(0xFFF7897E),
                                  Color(0xFFDF3628),
                                  Color(0xFFA8190E),
                                ]
                              : const <Color>[
                                  Color(0xFFE86A5F),
                                  Color(0xFFC92A1D),
                                  Color(0xFF9E140B),
                                ]),
                  )
                : LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: prs
                        ? const <Color>[Color(0x4D3BA0E8), Color(0x331E6FD9)]
                        : (hov
                              ? const <Color>[
                                  Color(0x66FFFFFF),
                                  Color(0x33FFFFFF),
                                ]
                              : const <Color>[
                                  Color(0x2EFFFFFF),
                                  Color(0x12FFFFFF),
                                ]),
                  );
            return DecoratedBox(
              decoration: ShapeDecoration(
                gradient: grad,
                shape: RoundedSuperellipseBorder(
                  borderRadius: radius,
                  side: BorderSide(color: lineCol, width: 0.8),
                ),
              ),
              child: child,
            );
          },
          pressLook: PressLook.none,
          iconSize: pinIconSize - 3,
        );
        return Padding(
          padding: const EdgeInsets.only(right: 7),
          child: Align(
            alignment: Alignment.topRight,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: aeroBtn(
                    width: 28,
                    active: isPinned,
                    radius: const BorderRadius.only(
                      bottomLeft: Radius.circular(5),
                    ),
                  ),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                IconButton(
                  tooltip: l10n.minimize,
                  style: aeroBtn(width: 29),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: aeroBtn(width: 29),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                IconButton(
                  tooltip: l10n.close,
                  style: aeroBtn(
                    width: 44,
                    close: true,
                    radius: const BorderRadius.only(
                      bottomRight: Radius.circular(5),
                    ),
                  ),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      case BlueSkinId.platinum:
        ButtonStyle platBtn({bool active = false}) => _retroBoxStyle(
          size: const Size(20, 18),
          fg: const Color(0xFF111111),
          bg: (ctx, states, child) => DecoratedBox(
            decoration: ShapeDecoration(
              color: states.contains(WidgetState.hovered)
                  ? const Color(0xFFDADADA)
                  : const Color(0xFFCCCCCC),
              shape: SkinBorder(
                edge: SkinEdge.platinum,
                role: SkinRole.button,
                pressed: states.contains(WidgetState.pressed) || active,
              ),
            ),
            child: child,
          ),
        );
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 3,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: platBtn(active: isPinned),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                IconButton(
                  tooltip: l10n.minimize,
                  style: platBtn(),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: platBtn(),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                IconButton(
                  tooltip: l10n.close,
                  style: platBtn(),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      case BlueSkinId.aqua:
        ButtonStyle orbBtn(Color base, Color border, {bool active = false}) =>
            _retroBoxStyle(
              size: const Size(18, 18),
              fg: const Color(0xFF2B1410),
              bg: (ctx, states, child) {
                final hov = states.contains(WidgetState.hovered);
                final prs = states.contains(WidgetState.pressed) || active;
                final top = Color.lerp(
                  base,
                  const Color(0xFFFFFFFF),
                  prs ? 0.15 : (hov ? 0.58 : 0.44),
                )!;
                final bot = Color.lerp(
                  base,
                  const Color(0xFF000000),
                  prs ? 0.22 : 0.04,
                )!;
                return DecoratedBox(
                  decoration: ShapeDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[top, bot],
                    ),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(99),
                      side: BorderSide(color: border),
                    ),
                  ),
                  child: child,
                );
              },
            );
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 5,
              children: <Widget>[
                IconButton(
                  tooltip: pinTip,
                  style: orbBtn(
                    const Color(0xFF4CA3FF),
                    const Color(0xFF1D6EC9),
                    active: isPinned,
                  ),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
                IconButton(
                  tooltip: l10n.minimize,
                  style: orbBtn(
                    const Color(0xFFFEBC2E),
                    const Color(0xFFD18E10),
                  ),
                  onPressed: onMinimize,
                  icon: const CaptionIcon(CaptionGlyph.minimize),
                ),
                IconButton(
                  tooltip: maxTip,
                  style: orbBtn(
                    const Color(0xFF28C840),
                    const Color(0xFF159929),
                  ),
                  onPressed: onMaximize,
                  icon: CaptionIcon(maxGlyph),
                ),
                IconButton(
                  tooltip: l10n.close,
                  style: orbBtn(
                    const Color(0xFFFF5F57),
                    const Color(0xFFD13830),
                  ),
                  onPressed: onClose,
                  icon: const CaptionIcon(CaptionGlyph.close),
                ),
              ],
            ),
          ),
        );

      default:
        final win10 = skin.id == BlueSkinId.win10;
        final lightInkBar =
            win10 ||
            skin.id == BlueSkinId.pompompurin ||
            skin.id == BlueSkinId.paladin ||
            skin.id == BlueSkinId.rct ||
            skin.id == BlueSkinId.minecraft ||
            skin.id == BlueSkinId.pokemon;
        final fg = lightInkBar ? const Color(0xFFFFFFFF) : sf.fg;
        final hoverOverlay = fg.withValues(alpha: 0.12);
        final pressOverlay = fg.withValues(alpha: 0.18);
        final closeFill = win10 ? const Color(0xFFE81123) : skin.danger;
        final closeFg = skin.id == BlueSkinId.gameboy
            ? const Color(0xFF9BBC0F)
            : (closeFill.computeLuminance() > 0.45
                  ? const Color(0xFF000000)
                  : const Color(0xFFFFFFFF));
        final slot = getCaptionButtonSize(height);
        return ButtonTheme(
          data: ButtonThemeData(
            icon: ButtonStyle(
              tapTargetSize: TapTargetSize.shrinkWrap,
              minimumSize: slot,
              maximumSize: slot,
              padding: EdgeInsets.zero,
              shape: AppShape.none,
              foregroundColor: WidgetStatePropertyAll(fg),
              overlayColor:
                  WidgetStateProperty.fromMap(<WidgetStatesConstraint, Color?>{
                    WidgetState.pressed: pressOverlay,
                    WidgetState.hovered: hoverOverlay,
                    WidgetState.focused: pressOverlay,
                  }),
              pressLook: PressLook.none,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              AspectRatio(
                aspectRatio: 1,
                child: IconButton(
                  tooltip: pinTip,
                  style: ButtonStyle(
                    shape: skin.square ? AppShape.none : AppShape.circle,
                    minimumSize: Size.zero,
                    maximumSize: Size.infinite,
                    iconSize: pinIconSize,
                    backgroundColor: isPinned
                        ? WidgetStatePropertyAll(fg.withValues(alpha: 0.16))
                        : null,
                  ),
                  onPressed: onPin,
                  icon: pinGlyph,
                ),
              ),
              IconButton(
                tooltip: l10n.minimize,
                onPressed: onMinimize,
                icon: const CaptionIcon(CaptionGlyph.minimize),
              ),
              IconButton(
                tooltip: maxTip,
                onPressed: onMaximize,
                icon: CaptionIcon(maxGlyph),
              ),
              IconButton(
                tooltip: l10n.close,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    final active =
                        states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed);
                    return active ? closeFill : null;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    final active =
                        states.contains(WidgetState.hovered) ||
                        states.contains(WidgetState.pressed);
                    return active ? closeFg : null;
                  }),
                  overlayColor: WidgetStateProperty.resolveWith((states) {
                    return states.contains(WidgetState.pressed)
                        ? closeFg.withValues(alpha: 0.14)
                        : Colors.transparent;
                  }),
                ),
                onPressed: onClose,
                icon: const CaptionIcon(CaptionGlyph.close),
              ),
            ],
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = skin.resolve(Theme.brightnessOf(context));
    final dk = brightness == Brightness.dark;
    final sf =
        skin.surfacesFor(brightness) ??
        const SkinSurfaces(
          page: Color(0xFFFFFFFF),
          card: Color(0xFFFFFFFF),
          block: Color(0xFFF3F4F6),
          inset: Color(0xFFFFFFFF),
          fg: Color(0xFF111827),
          muted: Color(0xFF6B7280),
          line: Color(0x1F000000),
        );
    final leftInset = isMacOS
        ? 82.0
        : (_centeredTitle ? _actionsReserve : 10.0);
    final rightInset = isMacOS
        ? (_centeredTitle ? 82.0 : 16.0)
        : _actionsReserve;
    return SizedBox(
      height: height,
      width: double.infinity,
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: <Widget>[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanStart: (_) => onDragStart(),
              onDoubleTap: onDoubleTap,
              child: _buildBackground(context, dk, sf),
            ),
          ),
          Positioned(
            top: 0,
            bottom: 0,
            left: leftInset,
            right: rightInset,
            child: IgnorePointer(child: _buildTitle(context, dk, sf)),
          ),
          if (!isMacOS)
            Positioned(
              top: 0,
              bottom: 0,
              right: 0,
              child: _buildActions(context, dk, sf),
            ),
        ],
      ),
    );
  }
}

class _DosHeaderPainter extends CustomPainter {
  const _DosHeaderPainter({this.isMacOS = false});
  final bool isMacOS;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF0000AA),
    );
    final rule = Paint()
      ..color = const Color(0xFF55FFFF)
      ..strokeWidth = 1.4;
    final left = isMacOS ? 78.0 : 6.0;
    final mid = size.height / 2;
    if (size.width > left + 6) {
      canvas.drawLine(
        Offset(left, mid - 2),
        Offset(size.width - 6, mid - 2),
        rule,
      );
      canvas.drawLine(
        Offset(left, mid + 2),
        Offset(size.width - 6, mid + 2),
        rule,
      );
    }
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      rule,
    );
  }

  @override
  bool shouldRepaint(covariant _DosHeaderPainter oldDelegate) =>
      oldDelegate.isMacOS != isMacOS;
}

class _PlatinumHeaderPainter extends CustomPainter {
  const _PlatinumHeaderPainter({this.isMacOS = false});
  final bool isMacOS;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFDDDDDD),
    );
    canvas.drawLine(
      const Offset(0, 0.5),
      Offset(size.width, 0.5),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final left = isMacOS ? 78.0 : 8.0;
    if (size.width > left + 8) {
      final hi = Paint()..color = const Color(0xFFF5F5F5);
      final lo = Paint()..color = const Color(0xFF9A9A9A);
      for (var y = 6.5; y <= size.height - 6; y += 3) {
        canvas.drawLine(Offset(left, y), Offset(size.width - 8, y), lo);
        canvas.drawLine(Offset(left, y + 1), Offset(size.width - 8, y + 1), hi);
      }
    }
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()..color = const Color(0xFF777777),
    );
  }

  @override
  bool shouldRepaint(covariant _PlatinumHeaderPainter oldDelegate) =>
      oldDelegate.isMacOS != isMacOS;
}

class _AquaHeaderPainter extends CustomPainter {
  const _AquaHeaderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[Color(0xFFF6F8FB), Color(0xFFDCE2EC)],
        ).createShader(rect),
    );
    final stripe = Paint()..color = const Color(0x40FFFFFF);
    for (var y = 2.5; y < size.height - 1; y += 3) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), stripe);
    }
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()..color = const Color(0xFFB4C0D0),
    );
  }

  @override
  bool shouldRepaint(covariant _AquaHeaderPainter oldDelegate) => false;
}
