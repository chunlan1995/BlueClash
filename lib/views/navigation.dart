import 'package:blue_clash/common/app_ports.dart';
import 'package:blue_clash/enum/enum.dart';
import 'package:blue_clash/models/models.dart';
import 'package:blue_clash/ui/icons/app_glyphs.dart';
import 'package:flutter/widgets.dart';

class Navigation implements NavigationPort {
  static Navigation? _instance;

  @override
  List<NavigationItem> getItems({
    bool openLogs = false,
    bool hasProxies = false,
    bool capturing = false,
  }) => <NavigationItem>[
    NavigationItem(
      glyph: AppGlyphs.dashboard,
      label: PageLabel.dashboard,
      builder: (_) => const SizedBox.shrink(),
    ),
  ];

  Navigation._internal();

  factory Navigation() => _instance ??= Navigation._internal();
}

final navigation = Navigation();
