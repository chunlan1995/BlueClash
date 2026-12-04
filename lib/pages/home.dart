import 'package:blue_clash/custom/simple_workbench.dart';
import 'package:blue_clash/providers/providers.dart';
import 'package:blue_clash/widgets/widgets.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopGuard(
      onPop: (ctx) async {
        if (Navigator.canPop(ctx)) {
          Navigator.of(ctx).pop();
        } else {
          await ref.read(systemActionProvider.notifier).handleClose();
        }
        return false;
      },
      child: const SimpleModeHost(),
    );
  }
}
